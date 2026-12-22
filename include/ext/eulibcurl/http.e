-- =============================================================================
-- http.e - Simple Layer 1 ("Euphoria style") HTTP API for Threaded Euphoria
--
-- Thread-safe by design:
--   - Ensures `curl_global_init(CURL_GLOBAL_ALL)` runs once safely.
--   - Uses a dedicated `CURL*` handle per call (never shared across threads).
--   - Enables `CURLOPT_NOSIGNAL = 1` by default on non-Windows platforms.
--   - Enables `CURLSSLOPT_NATIVE_CA` on Windows when no CA override is set.
--   - Falls back to bundled `cacert.pem` (`find_ext_cacert()`) on Unix when
--     the library has no readable default CA store.
--   - Returns pure-sequence response records safe for `chan_send()`,
--     `thread_join()`, and `shared_freeze()`.
-- =============================================================================

--**
-- **Layer 1 — Simple HTTP API** (`namespace curl_http`, "Euphoria style").
-- Provides zero-boilerplate, thread-safe `http_get`, `http_post`, `http_post_json`,
-- `http_download`, and `http_request` helpers returning pure sequences indexed
-- by `HTTP_*` constants (safe to pass across OS threads, `chan_send()`, and
-- `shared_freeze()`). Automatically enables `CURLOPT_NOSIGNAL = 1` on Unix,
-- `CURLSSLOPT_NATIVE_CA` on Windows, `find_ext_cacert()` fallback on Unix,
-- redirect following, and lazy `output_file` creation.
namespace curl_http

public include ext/eulibcurl/euLibCurl.ew as curl

include ext/eulibcurl/loader.e
include std/filesys.e
include std/io.e
include std/machine.e
include std/map.e
include std/os.e
include std/text.e
include std/thread.e

-- =============================================================================
-- Public Response Layout Constants
-- =============================================================================

public constant
    --** `1` when `curl_code = CURLE_OK` and HTTP status is `200..299` (or `0` for non-HTTP protocols).
    HTTP_OK            = 1,
    --** HTTP status code (e.g. `200`, `404`, or `0` on transport error).
    HTTP_STATUS        = 2,
    --** Response body bytes (`""` when streaming to `output_file`).
    HTTP_BODY          = 3,
    --** Sequence of response header lines for the final response (after redirects).
    HTTP_HEADERS       = 4,
    --** Human-readable error message (`""` on `CURLE_OK`).
    HTTP_ERROR         = 5,
    --** Raw libcurl `CURLcode` (`CURLE_OK = 0` on transport success).
    HTTP_CURL_CODE     = 6,
    --** Final URL after following redirects.
    HTTP_EFFECTIVE_URL = 7,
    --** Response `Content-Type` header value (or `""`).
    HTTP_CONTENT_TYPE  = 8,
    --** Total response bytes received.
    HTTP_BYTES         = 9,
    --** Elapsed transfer time in seconds.
    HTTP_ELAPSED       = 10,
    --** Number of fields in an `http_*` / `curl_pool_*` response record.
    HTTP_RESP_SIZE     = 10

-- =============================================================================
-- Internal Per-Thread Callback Context (pure sequence, zero shared mutable state)
-- =============================================================================

enum
    CTX_BODY = 1,
    CTX_HEADERS,
    CTX_OUT_PATH,
    CTX_OUT_FH,
    CTX_RESUME_FROM,
    CTX_FILE_ERR,
    CTX_BYTES,
    CTX_REQ_ID,
    CTX_PROG_CHAN,
    CTX_THROTTLE_SEC,
    CTX_LAST_PROG_TIME,
    CTX_SENT_START,
    CTX_CANCEL_FLAG,
    CTX_CANCEL_TOKEN,
    CTX_CANCEL_CHAN,
    CTX_CANCELLED,
    CTX_SIZE

-- Per-OS-thread active transfer stack (isolated by Threaded Euphoria TLS heap).
sequence g_ctx_stack = {}

function kv_set(sequence kv, sequence key, object val)
    for i = 1 to length(kv) do
        if equal(kv[i][1], key) then
            kv[i][2] = val
            return kv
        end if
    end for
    return append(kv, {key, val})
end function

function kv_has(sequence kv, sequence key)
    for i = 1 to length(kv) do
        if equal(kv[i][1], key) then
            return 1
        end if
    end for
    return 0
end function

function kv_get(sequence kv, sequence key, object def_val = 0)
    for i = 1 to length(kv) do
        if equal(kv[i][1], key) then
            return kv[i][2]
        end if
    end for
    return def_val
end function

--**
-- Normalize request options (`std/map.e` or `{{key, value}, ...}`) into a
-- pure sequence safe to pass across OS threads.
--
-- Parameters:
-- - `opts`: either a `std/map.e` map or a sequence of `{key, value}` pairs.
--
-- Returns:
-- Pure sequence of `{key, value}` pairs.
public function http_normalize_opts(object opts)
    sequence kv = {}
    if map:map(opts) then
        return map:pairs(opts)
    end if
    if sequence(opts) then
        for i = 1 to length(opts) do
            if sequence(opts[i]) and length(opts[i]) >= 2 then
                kv = kv_set(kv, opts[i][1], opts[i][2])
            end if
        end for
    end if
    return kv
end function

--**
-- Merge two option sets; keys in `override_opts` replace keys in `base_opts`.
public function http_merge_opts(object base_opts, object override_opts)
    sequence kv = http_normalize_opts(base_opts)
    sequence ov = http_normalize_opts(override_opts)
    for i = 1 to length(ov) do
        kv = kv_set(kv, ov[i][1], ov[i][2])
    end for
    return kv
end function

function has_header_ci(sequence headers, sequence target_name)
    sequence needle = text:lower(target_name) & ":"
    integer nlen = length(needle)
    for i = 1 to length(headers) do
        sequence h = headers[i]
        if sequence(h) and length(h) >= nlen then
            if equal(text:lower(h[1..nlen]), needle) then
                return 1
            end if
        end if
    end for
    return 0
end function

function is_cancel_requested(object cancel_flag, object cancel_token, object cancel_chan)
    if atom(cancel_flag) and cancel_flag > 0 then
        if shared_get(cancel_flag) != 0 then
            return 1
        end if
    end if
    if sequence(cancel_token) and length(cancel_token) > 0 then
        if cancel_is_set(cancel_token) then
            return 1
        end if
    end if
    if atom(cancel_chan) and cancel_chan > 0 then
        if chan_is_closed(cancel_chan) then
            return 1
        end if
        sequence tr = chan_try_recv(cancel_chan)
        if tr[1] = CHAN_OK or tr[1] = CHAN_CLOSED then
            return 1
        end if
    end if
    return 0
end function

procedure emit_progress(atom prog_chan, object req_id, atom dl_now, atom dl_total, atom ul_now, atom ul_total)
    if prog_chan <= 0 then
        return
    end if
    sequence msg = {req_id, dl_now, dl_total, ul_now, ul_total}
    {} = chan_try_send(prog_chan, msg)
end procedure

function http_open_output_file(sequence path, atom resume_from)
    sequence mode = "wb"
    if resume_from > 0 then
        mode = "ab"
    end if
    return open(path, mode)
end function

function resolve_unix_cacert()
    sequence vi = curl:curl_version_info()
    if length(vi) >= curl:VI_CAPATH then
        sequence cainfo = vi[curl:VI_CAINFO]
        sequence capath = vi[curl:VI_CAPATH]
        if length(cainfo) > 0 and file_exists(cainfo) then
            return ""
        end if
        if length(capath) > 0 and file_exists(capath) then
            return ""
        end if
    end if
    return find_ext_cacert()
end function

-- =============================================================================
-- Internal libcurl CDECL Callbacks (thread-local context stack)
-- =============================================================================

function http_write_cb(atom buf_ptr, atom sz, atom nmemb, atom slot)
    atom total = sz * nmemb
    if total = 0 then
        return 0
    end if
    if slot < 1 or slot > length(g_ctx_stack) then
        return 0
    end if
    sequence ctx = g_ctx_stack[slot]
    if ctx[CTX_CANCELLED] or is_cancel_requested(ctx[CTX_CANCEL_FLAG], ctx[CTX_CANCEL_TOKEN], ctx[CTX_CANCEL_CHAN]) then
        ctx[CTX_CANCELLED] = 1
        g_ctx_stack[slot] = ctx
        return 0
    end if

    sequence chunk = peek({buf_ptr, total})
    if length(ctx[CTX_OUT_PATH]) > 0 then
        integer fh = ctx[CTX_OUT_FH]
        if fh = -1 then
            fh = http_open_output_file(ctx[CTX_OUT_PATH], ctx[CTX_RESUME_FROM])
            if fh = -1 then
                ctx[CTX_FILE_ERR] = 1
                g_ctx_stack[slot] = ctx
                return 0
            end if
            ctx[CTX_OUT_FH] = fh
        end if
        puts(fh, chunk)
    else
        ctx[CTX_BODY] &= chunk
    end if

    ctx[CTX_BYTES] += total
    g_ctx_stack[slot] = ctx
    return total
end function

function http_header_cb(atom buf_ptr, atom sz, atom nmemb, atom slot)
    atom total = sz * nmemb
    if total = 0 then
        return 0
    end if
    if slot < 1 or slot > length(g_ctx_stack) then
        return total
    end if
    sequence ctx = g_ctx_stack[slot]
    sequence line = text:trim(peek({buf_ptr, total}), "\r\n")
    if length(line) >= 5 and equal(line[1..5], "HTTP/") then
        ctx[CTX_HEADERS] = {line}
    elsif length(line) > 0 then
        ctx[CTX_HEADERS] = append(ctx[CTX_HEADERS], line)
    end if
    g_ctx_stack[slot] = ctx
    return total
end function

function handle_http_xferinfo(atom slot, atom dltotal, atom dlnow, atom ultotal, atom ulnow)
    if slot < 1 or slot > length(g_ctx_stack) then
        return 0
    end if
    sequence ctx = g_ctx_stack[slot]
    if is_cancel_requested(ctx[CTX_CANCEL_FLAG], ctx[CTX_CANCEL_TOKEN], ctx[CTX_CANCEL_CHAN]) then
        ctx[CTX_CANCELLED] = 1
        g_ctx_stack[slot] = ctx
        return 1
    end if

    atom pch = ctx[CTX_PROG_CHAN]
    if pch > 0 then
        atom now = time()
        integer send_it = 0
        if not ctx[CTX_SENT_START] then
            ctx[CTX_SENT_START] = 1
            send_it = 1
        elsif (now - ctx[CTX_LAST_PROG_TIME]) >= ctx[CTX_THROTTLE_SEC] then
            send_it = 1
        end if
        if send_it then
            ctx[CTX_LAST_PROG_TIME] = now
            g_ctx_stack[slot] = ctx
            emit_progress(pch, ctx[CTX_REQ_ID], dlnow, dltotal, ulnow, ultotal)
        end if
    end if
    return 0
end function

ifdef BITS32 then

function u32_pair_to_s64(atom lo, atom hi)
    if hi >= #80000000 then
        hi -= #100000000
    end if
    return hi * #100000000 + lo
end function

function http_xferinfo_cb(atom slot,
        atom dlt_lo, atom dlt_hi, atom dln_lo, atom dln_hi,
        atom ult_lo, atom ult_hi, atom uln_lo, atom uln_hi)
    return handle_http_xferinfo(
        slot,
        u32_pair_to_s64(dlt_lo, dlt_hi),
        u32_pair_to_s64(dln_lo, dln_hi),
        u32_pair_to_s64(ult_lo, ult_hi),
        u32_pair_to_s64(uln_lo, uln_hi)
    )
end function

elsedef

function http_xferinfo_cb(atom slot, atom dltotal, atom dlnow, atom ultotal, atom ulnow)
    return handle_http_xferinfo(slot, dltotal, dlnow, ultotal, ulnow)
end function

end ifdef

constant
    HTTP_CB_WRITE    = curl:curl_callback(routine_id("http_write_cb")),
    HTTP_CB_HEADER   = curl:curl_callback(routine_id("http_header_cb")),
    HTTP_CB_XFERINFO = curl:curl_callback(routine_id("http_xferinfo_cb"))

function make_error_response(sequence url, integer curl_code, sequence err_msg, atom elapsed = 0)
    sequence resp = repeat("", HTTP_RESP_SIZE)
    resp[HTTP_OK]            = 0
    resp[HTTP_STATUS]        = 0
    resp[HTTP_BODY]          = ""
    resp[HTTP_HEADERS]       = {}
    resp[HTTP_ERROR]         = err_msg
    resp[HTTP_CURL_CODE]     = curl_code
    resp[HTTP_EFFECTIVE_URL] = url
    resp[HTTP_CONTENT_TYPE]  = ""
    resp[HTTP_BYTES]         = 0
    resp[HTTP_ELAPSED]       = elapsed
    return resp
end function

-- =============================================================================
-- Public Response Accessors
-- =============================================================================

--**
-- Returns `1` if the response succeeded (`CURLE_OK` and HTTP 2xx, or status 0).
public function http_is_ok(sequence resp)
    if length(resp) < HTTP_OK then
        return 0
    end if
    return resp[HTTP_OK] != 0
end function

--**
-- Returns the HTTP status code from a response record.
public function http_status(sequence resp)
    if length(resp) < HTTP_STATUS then
        return 0
    end if
    return resp[HTTP_STATUS]
end function

--**
-- Returns the response body bytes from a response record.
public function http_body(sequence resp)
    if length(resp) < HTTP_BODY then
        return ""
    end if
    return resp[HTTP_BODY]
end function

--**
-- Returns the response header lines from a response record.
public function http_headers(sequence resp)
    if length(resp) < HTTP_HEADERS then
        return {}
    end if
    return resp[HTTP_HEADERS]
end function

--**
-- Returns the error message string from a response record (`""` on success).
public function http_error(sequence resp)
    if length(resp) < HTTP_ERROR then
        return ""
    end if
    return resp[HTTP_ERROR]
end function

--**
-- Perform a case-insensitive lookup for a response header value.
--
-- Parameters:
-- - `resp`: response record returned by `http_*` / `curl_pool_*`.
-- - `name`: header name (e.g. `"Content-Type"`).
-- - `default_val`: returned when the header is absent.
--
-- Returns:
-- Trimmed header value string, or `default_val`.
public function http_header(sequence resp, sequence name, sequence default_val = "")
    if length(resp) < HTTP_HEADERS then
        return default_val
    end if
    sequence headers = resp[HTTP_HEADERS]
    sequence needle = text:lower(name) & ":"
    integer nlen = length(needle)
    for i = 1 to length(headers) do
        sequence h = headers[i]
        if sequence(h) and length(h) >= nlen and equal(text:lower(h[1..nlen]), needle) then
            return text:trim(h[nlen + 1 .. $])
        end if
    end for
    return default_val
end function

-- =============================================================================
-- Public Layer 1 HTTP API
-- =============================================================================

--**
-- Execute an HTTP request synchronously on the current OS thread using a
-- dedicated `CURL*` handle. Safe to invoke concurrently from many threads.
--
-- Parameters:
-- - `url`: target URL.
-- - `opts_in`: optional sequence of `{key, value}` pairs or `std/map.e` map.
--   Common keys: `"method"`, `"body"`, `"headers"`, `"timeout"`, `"connect_timeout"`,
--   `"follow_redirects"`, `"max_redirects"`, `"ssl_verify"`, `"ca_info"`, `"ca_path"`,
--   `"proxy"`, `"user_agent"`, `"output_file"`, `"resume_from"`, `"http_version"`,
--   `"progress_chan"`, `"req_id"`, `"throttle_ms"`, `"cancel_flag"`, `"cancel_token"`,
--   `"cancel_chan"`, `"curl_opts"`.
--
-- Returns:
-- Pure sequence indexed by `HTTP_OK`, `HTTP_STATUS`, `HTTP_BODY`, `HTTP_HEADERS`,
-- `HTTP_ERROR`, `HTTP_CURL_CODE`, `HTTP_EFFECTIVE_URL`, `HTTP_CONTENT_TYPE`,
-- `HTTP_BYTES`, and `HTTP_ELAPSED`.
--
-- Example:
-- ```euphoria
-- sequence resp = http_get("https://httpbin.org/get")
-- if resp[HTTP_OK] then
--     puts(1, resp[HTTP_BODY])
-- end if
-- ```
public function http_request(sequence url, object opts_in = {})
    sequence opts = http_normalize_opts(opts_in)
    atom t_start = time()

    object cancel_flag  = kv_get(opts, "cancel_flag", 0)
    object cancel_token = kv_get(opts, "cancel_token", {})
    object cancel_chan  = kv_get(opts, "cancel_chan", 0)
    if is_cancel_requested(cancel_flag, cancel_token, cancel_chan) then
        return make_error_response(url, curl:CURLE_ABORTED_BY_CALLBACK, "Request cancelled", 0)
    end if

    integer grc = curl:curl_global_init(curl:CURL_GLOBAL_ALL)
    if grc != curl:CURLE_OK then
        return make_error_response(url, grc, curl:curl_easy_strerror(grc), time() - t_start)
    end if

    atom eh = curl:curl_easy_init()
    if eh = 0 then
        return make_error_response(url, curl:CURLE_FAILED_INIT, "curl_easy_init failed", time() - t_start)
    end if

    sequence method = text:upper(kv_get(opts, "method", "GET"))
    sequence out_path = kv_get(opts, "output_file", "")
    atom resume_from = kv_get(opts, "resume_from", 0)
    atom prog_chan = kv_get(opts, "progress_chan", 0)
    object req_id = kv_get(opts, "req_id", 0)
    atom throttle_ms = kv_get(opts, "throttle_ms", 100)
    if throttle_ms < 0 then
        throttle_ms = 0
    end if

    sequence ctx = repeat(0, CTX_SIZE)
    ctx[CTX_BODY]           = ""
    ctx[CTX_HEADERS]        = {}
    ctx[CTX_OUT_PATH]       = out_path
    ctx[CTX_OUT_FH]         = -1
    ctx[CTX_RESUME_FROM]    = resume_from
    ctx[CTX_FILE_ERR]       = 0
    ctx[CTX_BYTES]          = 0
    ctx[CTX_REQ_ID]         = req_id
    ctx[CTX_PROG_CHAN]      = prog_chan
    ctx[CTX_THROTTLE_SEC]   = throttle_ms / 1000.0
    ctx[CTX_LAST_PROG_TIME] = 0
    ctx[CTX_SENT_START]     = 0
    ctx[CTX_CANCEL_FLAG]    = cancel_flag
    ctx[CTX_CANCEL_TOKEN]   = cancel_token
    ctx[CTX_CANCEL_CHAN]    = cancel_chan
    ctx[CTX_CANCELLED]      = 0

    g_ctx_stack = append(g_ctx_stack, ctx)
    integer slot = length(g_ctx_stack)

    atom errbuf = allocate(curl:CURL_ERROR_SIZE)
    poke(errbuf, 0)
    atom slist = 0

    integer rc = curl:curl_easy_setopt(eh, curl:CURLOPT_URL, url)
    ifdef not WINDOWS then
        if rc = curl:CURLE_OK then
            rc = curl:curl_easy_setopt(eh, curl:CURLOPT_NOSIGNAL, 1)
        end if
    end ifdef
    if rc = curl:CURLE_OK then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_ERRORBUFFER, errbuf)
    end if
    if rc = curl:CURLE_OK then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_WRITEFUNCTION, HTTP_CB_WRITE)
    end if
    if rc = curl:CURLE_OK then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_WRITEDATA, slot)
    end if
    if rc = curl:CURLE_OK then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_HEADERFUNCTION, HTTP_CB_HEADER)
    end if
    if rc = curl:CURLE_OK then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_HEADERDATA, slot)
    end if

    integer need_xferinfo = (prog_chan > 0) or
        (atom(cancel_flag) and cancel_flag > 0) or
        (sequence(cancel_token) and length(cancel_token) > 0) or
        (atom(cancel_chan) and cancel_chan > 0)
    if rc = curl:CURLE_OK and need_xferinfo then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_NOPROGRESS, 0)
        if rc = curl:CURLE_OK then
            rc = curl:curl_easy_setopt(eh, curl:CURLOPT_XFERINFOFUNCTION, HTTP_CB_XFERINFO)
        end if
        if rc = curl:CURLE_OK then
            rc = curl:curl_easy_setopt(eh, curl:CURLOPT_XFERINFODATA, slot)
        end if
    end if

    -- Defaults: follow redirects, enable compression
    integer follow = kv_get(opts, "follow_redirects", 1)
    if rc = curl:CURLE_OK then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_FOLLOWLOCATION, follow)
    end if
    if rc = curl:CURLE_OK and follow then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_MAXREDIRS, kv_get(opts, "max_redirects", 10))
    end if
    if rc = curl:CURLE_OK then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_ACCEPT_ENCODING, kv_get(opts, "accept_encoding", ""))
    end if

    -- TLS verification & portable CA bundle fallback
    integer ssl_verify = kv_get(opts, "ssl_verify", 1)
    sequence ca_info = kv_get(opts, "ca_info", "")
    sequence ca_path = kv_get(opts, "ca_path", "")
    if rc = curl:CURLE_OK then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_SSL_VERIFYPEER, ssl_verify)
    end if
    if rc = curl:CURLE_OK then
        integer verify_host = 0
        if ssl_verify then
            verify_host = 2
        end if
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_SSL_VERIFYHOST, verify_host)
    end if
    if rc = curl:CURLE_OK and length(ca_info) > 0 then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_CAINFO, ca_info)
    end if
    if rc = curl:CURLE_OK and length(ca_path) > 0 then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_CAPATH, ca_path)
    end if
    if rc = curl:CURLE_OK and ssl_verify and length(ca_info) = 0 and length(ca_path) = 0 then
        ifdef WINDOWS then
            rc = curl:curl_easy_setopt(eh, curl:CURLOPT_SSL_OPTIONS, curl:CURLSSLOPT_NATIVE_CA)
        elsedef
            sequence fallback_ca = resolve_unix_cacert()
            if length(fallback_ca) > 0 then
                rc = curl:curl_easy_setopt(eh, curl:CURLOPT_CAINFO, fallback_ca)
            end if
        end ifdef
    end if

    -- Method & request body
    object body_opt = kv_get(opts, "body", "")
    integer has_body = kv_has(opts, "body")
    atom ul_total = 0
    if rc = curl:CURLE_OK then
        if equal(method, "HEAD") then
            rc = curl:curl_easy_setopt(eh, curl:CURLOPT_NOBODY, 1)
        elsif equal(method, "POST") then
            rc = curl:curl_easy_setopt(eh, curl:CURLOPT_POST, 1)
            if rc = curl:CURLE_OK then
                if sequence(body_opt) then
                    ul_total = length(body_opt)
                    rc = curl:curl_easy_setopt(eh, curl:CURLOPT_POSTFIELDSIZE_LARGE, ul_total)
                    if rc = curl:CURLE_OK then
                        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_POSTFIELDS, body_opt)
                    end if
                else
                    rc = curl:curl_easy_setopt(eh, curl:CURLOPT_POSTFIELDSIZE_LARGE, 0)
                end if
            end if
        elsif not equal(method, "GET") then
            rc = curl:curl_easy_setopt(eh, curl:CURLOPT_CUSTOMREQUEST, method)
            if rc = curl:CURLE_OK and has_body and sequence(body_opt) then
                ul_total = length(body_opt)
                rc = curl:curl_easy_setopt(eh, curl:CURLOPT_POSTFIELDSIZE_LARGE, ul_total)
                if rc = curl:CURLE_OK then
                    rc = curl:curl_easy_setopt(eh, curl:CURLOPT_POSTFIELDS, body_opt)
                end if
            end if
        end if
    end if

    -- Headers
    sequence headers_opt = kv_get(opts, "headers", {})
    if rc = curl:CURLE_OK and length(headers_opt) > 0 then
        slist = curl:curl_slist_from_sequence(headers_opt)
        if slist = 0 then
            rc = curl:CURLE_OUT_OF_MEMORY
        else
            rc = curl:curl_easy_setopt(eh, curl:CURLOPT_HTTPHEADER, slist)
        end if
    end if

    -- Timeouts, proxy, auth, cookies, speed limits
    if rc = curl:CURLE_OK and kv_has(opts, "timeout") then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_TIMEOUT_MS, floor(kv_get(opts, "timeout", 0) * 1000))
    end if
    if rc = curl:CURLE_OK and kv_has(opts, "connect_timeout") then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_CONNECTTIMEOUT_MS, floor(kv_get(opts, "connect_timeout", 0) * 1000))
    end if
    if rc = curl:CURLE_OK and kv_has(opts, "proxy") then
        sequence pxy = kv_get(opts, "proxy", "")
        if length(pxy) > 0 then
            rc = curl:curl_easy_setopt(eh, curl:CURLOPT_PROXY, pxy)
        end if
    end if
    if rc = curl:CURLE_OK and kv_has(opts, "proxy_type") then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_PROXYTYPE, kv_get(opts, "proxy_type", curl:CURLPROXY_HTTP))
    end if
    if rc = curl:CURLE_OK and kv_has(opts, "proxy_userpwd") then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_PROXYUSERPWD, kv_get(opts, "proxy_userpwd", ""))
    end if
    if rc = curl:CURLE_OK and kv_has(opts, "userpwd") then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_USERPWD, kv_get(opts, "userpwd", ""))
    end if
    if rc = curl:CURLE_OK and kv_has(opts, "user_agent") then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_USERAGENT, kv_get(opts, "user_agent", ""))
    end if
    if rc = curl:CURLE_OK and kv_has(opts, "cookie") then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_COOKIE, kv_get(opts, "cookie", ""))
    end if
    if rc = curl:CURLE_OK and kv_has(opts, "cookie_file") then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_COOKIEFILE, kv_get(opts, "cookie_file", ""))
    end if
    if rc = curl:CURLE_OK and kv_has(opts, "cookie_jar") then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_COOKIEJAR, kv_get(opts, "cookie_jar", ""))
    end if
    if rc = curl:CURLE_OK and kv_has(opts, "max_recv_speed") then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_MAX_RECV_SPEED_LARGE, kv_get(opts, "max_recv_speed", 0))
    end if
    if rc = curl:CURLE_OK and kv_has(opts, "max_send_speed") then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_MAX_SEND_SPEED_LARGE, kv_get(opts, "max_send_speed", 0))
    end if
    if rc = curl:CURLE_OK and resume_from > 0 then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_RESUME_FROM_LARGE, resume_from)
    end if
    if rc = curl:CURLE_OK and kv_has(opts, "http_version") then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_HTTP_VERSION, kv_get(opts, "http_version", 0))
    end if
    if rc = curl:CURLE_OK and kv_has(opts, "verbose") then
        rc = curl:curl_easy_setopt(eh, curl:CURLOPT_VERBOSE, kv_get(opts, "verbose", 0))
    end if

    sequence extra_opts = kv_get(opts, "curl_opts", {})
    for i = 1 to length(extra_opts) do
        if rc != curl:CURLE_OK then
            exit
        end if
        rc = curl:curl_easy_setopt(eh, extra_opts[i][1], extra_opts[i][2])
    end for

    integer perf_rc = rc
    if perf_rc = curl:CURLE_OK then
        if prog_chan > 0 then
            g_ctx_stack[slot][CTX_SENT_START] = 1
            g_ctx_stack[slot][CTX_LAST_PROG_TIME] = time()
            emit_progress(prog_chan, req_id, 0, -1, 0, ul_total)
        end if
        perf_rc = curl:curl_easy_perform(eh)
    end if

    ctx = g_ctx_stack[slot]
    g_ctx_stack = g_ctx_stack[1 .. slot - 1]

    if ctx[CTX_OUT_FH] != -1 then
        close(ctx[CTX_OUT_FH])
        ctx[CTX_OUT_FH] = -1
    end if

    integer http_code = 0
    sequence eff_url = url
    sequence ctype = ""
    atom dl_total = ctx[CTX_BYTES]
    atom elapsed = time() - t_start

    sequence gi = curl:curl_easy_getinfo(eh, curl:CURLINFO_RESPONSE_CODE)
    if gi[1] = curl:CURLE_OK then
        http_code = gi[2]
    end if
    gi = curl:curl_easy_getinfo(eh, curl:CURLINFO_EFFECTIVE_URL)
    if gi[1] = curl:CURLE_OK and length(gi[2]) > 0 then
        eff_url = gi[2]
    end if
    gi = curl:curl_easy_getinfo(eh, curl:CURLINFO_CONTENT_TYPE)
    if gi[1] = curl:CURLE_OK and length(gi[2]) > 0 then
        ctype = gi[2]
    end if
    gi = curl:curl_easy_getinfo(eh, curl:CURLINFO_CONTENT_LENGTH_DOWNLOAD_T)
    if gi[1] = curl:CURLE_OK and gi[2] > 0 then
        dl_total = gi[2]
    end if
    gi = curl:curl_easy_getinfo(eh, curl:CURLINFO_TOTAL_TIME)
    if gi[1] = curl:CURLE_OK and gi[2] > 0 then
        elapsed = gi[2]
    end if

    sequence err_msg = ""
    integer final_code = perf_rc
    if ctx[CTX_CANCELLED] then
        final_code = curl:CURLE_ABORTED_BY_CALLBACK
        err_msg = "Request cancelled"
    elsif ctx[CTX_FILE_ERR] then
        final_code = curl:CURLE_CANT_OPEN_FILE
        err_msg = "Unable to open output file: " & out_path
    elsif final_code = curl:CURLE_OK then
        -- Empty 200/204 response to disk (excluding HEAD): create 0-byte file
        if length(out_path) > 0 and ctx[CTX_BYTES] = 0 and not equal(method, "HEAD") and not file_exists(out_path) then
            integer empty_fh = http_open_output_file(out_path, resume_from)
            if empty_fh = -1 then
                final_code = curl:CURLE_CANT_OPEN_FILE
                err_msg = "Unable to open output file: " & out_path
            else
                close(empty_fh)
            end if
        end if
    else
        err_msg = peek_string(errbuf)
        if length(err_msg) = 0 then
            err_msg = curl:curl_easy_strerror(final_code)
        end if
    end if

    if prog_chan > 0 then
        emit_progress(prog_chan, req_id, ctx[CTX_BYTES], dl_total, ul_total, ul_total)
    end if

    if slist != 0 then
        curl:curl_slist_free_all(slist)
    end if
    free(errbuf)
    curl:curl_easy_cleanup(eh)

    integer is_ok = 0
    if final_code = curl:CURLE_OK then
        if http_code = 0 or (http_code >= 200 and http_code < 300) then
            is_ok = 1
        end if
    end if

    sequence resp = repeat("", HTTP_RESP_SIZE)
    resp[HTTP_OK]            = is_ok
    resp[HTTP_STATUS]        = http_code
    resp[HTTP_BODY]          = ctx[CTX_BODY]
    resp[HTTP_HEADERS]       = ctx[CTX_HEADERS]
    resp[HTTP_ERROR]         = err_msg
    resp[HTTP_CURL_CODE]     = final_code
    resp[HTTP_EFFECTIVE_URL] = eff_url
    resp[HTTP_CONTENT_TYPE]  = ctype
    resp[HTTP_BYTES]         = ctx[CTX_BYTES]
    resp[HTTP_ELAPSED]       = elapsed
    return resp
end function

--**
-- Perform a simple HTTP GET request.
--
-- Example:
-- ```euphoria
-- sequence resp = http_get("https://httpbin.org/get")
-- ```
public function http_get(sequence url, object opts_in = {})
    sequence opts = http_normalize_opts(opts_in)
    opts = kv_set(opts, "method", "GET")
    return http_request(url, opts)
end function

--**
-- Perform a simple HTTP POST request with a raw body payload.
public function http_post(sequence url, sequence body = "", object opts_in = {})
    sequence opts = http_normalize_opts(opts_in)
    opts = kv_set(opts, "method", "POST")
    opts = kv_set(opts, "body", body)
    return http_request(url, opts)
end function

--**
-- Perform an HTTP POST request with `Content-Type: application/json`
-- (unless the caller already provided a `Content-Type` header).
public function http_post_json(sequence url, sequence json_body, object opts_in = {})
    sequence opts = http_normalize_opts(opts_in)
    sequence hdrs = kv_get(opts, "headers", {})
    if not has_header_ci(hdrs, "Content-Type") then
        hdrs = append(hdrs, "Content-Type: application/json")
        opts = kv_set(opts, "headers", hdrs)
    end if
    opts = kv_set(opts, "method", "POST")
    opts = kv_set(opts, "body", json_body)
    return http_request(url, opts)
end function

--**
-- Download a URL directly to `out_path` using lazy file creation
-- (pre-data errors never leave behind 0-byte ghost files).
public function http_download(sequence url, sequence out_path, object opts_in = {})
    sequence opts = http_normalize_opts(opts_in)
    opts = kv_set(opts, "method", "GET")
    opts = kv_set(opts, "output_file", out_path)
    return http_request(url, opts)
end function
