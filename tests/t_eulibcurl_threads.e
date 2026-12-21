-- =============================================================================
-- t_eulibcurl_threads.e - Layer 1 (http_*) & multithreaded pool tests
--
-- Usage:
--   eui tests/t_eulibcurl_threads.e http://127.0.0.1:<PORT>
-- =============================================================================

include std/cmdline.e
include std/error.e
include std/filesys.e
include std/map.e
include std/os.e
include std/thread.e
include std/unittest.e
include ext/eulibcurl/eulibcurl.e

sequence args = command_line()
sequence base_url = ""
for ai = 3 to length(args) do
    if match("http", args[ai]) = 1 then
        base_url = args[ai]
        exit
    end if
end for
if length(base_url) = 0 then
    error:crash("Provide the local HTTP test server base URL as an argument.", {})
end if
if base_url[$] = '/' then
    base_url = base_url[1..$-1]
end if

-- -----------------------------------------------------------------------------
-- 1. Layer 1 simple API: http_get, http_post, http_post_json, http_download
-- -----------------------------------------------------------------------------
sequence r_get = http_get(base_url & "/echo", {{"headers", {"X-Layer1: Simple"}}})
test_equal("http_get HTTP_OK == 1", 1, r_get[HTTP_OK])
test_equal("http_get HTTP_STATUS == 200", 200, http_status(r_get))
test_equal("http_get CURL_CODE == CURLE_OK", curl:CURLE_OK, r_get[HTTP_CURL_CODE])
test_true("http_get echoed header", match("X-Layer1: Simple", http_body(r_get)) > 0)
test_equal("http_header case-insensitive lookup", "euLibCurl-8.15", http_header(r_get, "x-server-header"))
test_equal("http_header missing returns default", "none", http_header(r_get, "X-Does-Not-Exist", "none"))

sequence r_post = http_post(base_url & "/echo", "hello-body")
test_equal("http_post HTTP_OK == 1", 1, http_is_ok(r_post))
test_true("http_post method & body", match("METHOD=POST", r_post[HTTP_BODY]) > 0 and match("hello-body", r_post[HTTP_BODY]) > 0)

sequence r_json = http_post_json(base_url & "/echo", `{"msg":"hi"}`)
test_equal("http_post_json HTTP_OK == 1", 1, r_json[HTTP_OK])
test_true("http_post_json content-type & body",
    match("application/json", r_json[HTTP_BODY]) > 0 and match(`{"msg":"hi"}`, r_json[HTTP_BODY]) > 0)

-- Redirect handling
sequence r_redir = http_get(base_url & "/redirect")
test_equal("http_get redirect HTTP_OK == 1", 1, r_redir[HTTP_OK])
test_equal("http_get redirect HTTP_STATUS == 200", 200, r_redir[HTTP_STATUS])
test_true("http_get redirect effective_url ends with /echo", match("/echo", r_redir[HTTP_EFFECTIVE_URL]) > 0)

-- Options passed via std/map.e
map opt_map = map:new()
map:put(opt_map, "headers", {"X-From-Map: yes"})
sequence r_map = http_get(base_url & "/echo", opt_map)
test_equal("http_get with map opts OK", 1, r_map[HTTP_OK])
test_true("http_get map header sent", match("X-From-Map: yes", r_map[HTTP_BODY]) > 0)

-- Download + lazy file creation on error
sequence dl_ok_path = current_dir() & SLASH & "t_http_dl_ok.bin"
if file_exists(dl_ok_path) then delete_file(dl_ok_path) end if
sequence r_dl = http_download(base_url & "/file", dl_ok_path)
test_equal("http_download HTTP_OK == 1", 1, r_dl[HTTP_OK])
test_equal("http_download bytes == 16384", 16384, r_dl[HTTP_BYTES])
test_equal("http_download file length == 16384", 16384, file_length(dl_ok_path))
if file_exists(dl_ok_path) then delete_file(dl_ok_path) end if

sequence dl_err_path = current_dir() & SLASH & "t_http_dl_err.bin"
if file_exists(dl_err_path) then delete_file(dl_err_path) end if
sequence r_dl_err = http_download(base_url & "/delay?ms=1200", dl_err_path, {{"timeout", 0.12}})
test_equal("http_download timeout HTTP_OK == 0", 0, r_dl_err[HTTP_OK])
test_equal("http_download timeout did NOT create ghost file", 0, file_exists(dl_err_path))

-- Empty 200 response to disk creates 0-byte file
sequence dl_empty_path = current_dir() & SLASH & "t_http_dl_empty.bin"
if file_exists(dl_empty_path) then delete_file(dl_empty_path) end if
sequence r_dl_empty = http_download(base_url & "/empty", dl_empty_path)
test_equal("http_download empty HTTP_OK == 1", 1, r_dl_empty[HTTP_OK])
test_equal("http_download empty created file", 1, file_exists(dl_empty_path))
test_equal("http_download empty length == 0", 0, file_length(dl_empty_path))
if file_exists(dl_empty_path) then delete_file(dl_empty_path) end if

-- -----------------------------------------------------------------------------
-- 2. Native OS-thread pool: curl_pool_get (20 parallel GETs)
-- -----------------------------------------------------------------------------
sequence urls = {}
for i = 1 to 20 do
    urls = append(urls, sprintf("%s/echo?n=%d", {base_url, i}))
end for
sequence pool_res = curl_pool_get(urls, 6)
test_equal("curl_pool_get returned 20 results", 20, length(pool_res))
integer pool_get_ok = 1
for i = 1 to 20 do
    sequence expected = sprintf("PATH=/echo?n=%d", {i})
    if not pool_res[i][HTTP_OK] or match(expected, pool_res[i][HTTP_BODY]) = 0 then
        pool_get_ok = 0
    end if
end for
test_equal("curl_pool_get all 20 OK and in order", 1, pool_get_ok)

-- -----------------------------------------------------------------------------
-- 3. curl_pool_request: mixed methods + fault isolation
-- -----------------------------------------------------------------------------
sequence mixed_reqs = {
    base_url & "/echo?k=1",
    {base_url & "/echo?k=2", {{"method", "POST"}, {"body", "pool-post"}}},
    {base_url & "/delay?ms=1000", {{"timeout", 0.1}}},
    {base_url & "/echo?k=4", {{"method", "PUT"}, {"body", "pool-put"}}}
}
sequence mixed_res = curl_pool_request(mixed_reqs, 4)
test_equal("mixed #1 GET OK", 1, mixed_res[1][HTTP_OK])
test_true("mixed #2 POST body", mixed_res[2][HTTP_OK] and match("pool-post", mixed_res[2][HTTP_BODY]) > 0)
test_equal("mixed #3 timeout isolated error", 0, mixed_res[3][HTTP_OK])
test_true("mixed #3 error message populated", length(mixed_res[3][HTTP_ERROR]) > 0)
test_true("mixed #4 PUT unaffected by #3", mixed_res[4][HTTP_OK] and match("pool-put", mixed_res[4][HTTP_BODY]) > 0)

-- -----------------------------------------------------------------------------
-- 4. curl_pool_download: parallel downloads + no ghost file on error
-- -----------------------------------------------------------------------------
sequence dl_items = {}
sequence dl_paths = {}
for i = 1 to 4 do
    sequence p = sprintf("%s%st_pool_dl_%d.bin", {current_dir(), SLASH, i})
    if file_exists(p) then delete_file(p) end if
    dl_paths = append(dl_paths, p)
    dl_items = append(dl_items, {base_url & "/file", p})
end for
sequence bad_dl_path = current_dir() & SLASH & "t_pool_dl_bad.bin"
if file_exists(bad_dl_path) then delete_file(bad_dl_path) end if
dl_items = append(dl_items, {base_url & "/file\r", bad_dl_path})

sequence dl_res = curl_pool_download(dl_items, 3)
integer dl_all_ok = 1
for i = 1 to 4 do
    if not dl_res[i][HTTP_OK] or not file_exists(dl_paths[i]) or file_length(dl_paths[i]) != 16384 then
        dl_all_ok = 0
    end if
    if file_exists(dl_paths[i]) then delete_file(dl_paths[i]) end if
end for
test_equal("curl_pool_download 4 valid files complete (16384B)", 1, dl_all_ok)
test_equal("curl_pool_download bad url HTTP_OK == 0", 0, dl_res[5][HTTP_OK])
test_equal("curl_pool_download bad url no ghost file", 0, file_exists(bad_dl_path))

-- -----------------------------------------------------------------------------
-- 5. Throttled progress channel & cooperative cancellation (RISK-011)
-- -----------------------------------------------------------------------------
atom pch = chan_create(64)
sequence r_prog = http_get(base_url & "/slow", {
    {"req_id", 42},
    {"progress_chan", pch},
    {"throttle_ms", 100}
})
test_equal("progress /slow HTTP_OK == 1", 1, r_prog[HTTP_OK])

integer prog_count = 0
integer saw_req_id = 1
integer saw_start = 0
integer saw_finish = 0
sequence tr = chan_try_recv(pch)
while tr[1] = CHAN_OK do
    prog_count += 1
    sequence msg = tr[2]
    if not equal(msg[1], 42) then
        saw_req_id = 0
    end if
    if msg[2] = 0 then
        saw_start = 1
    end if
    if msg[2] >= 30000 then
        saw_finish = 1
    end if
    tr = chan_try_recv(pch)
end while
chan_destroy(pch)
test_equal("progress messages tagged with req_id=42", 1, saw_req_id)
test_equal("progress guaranteed start (0 bytes)", 1, saw_start)
test_equal("progress guaranteed finish (30000 bytes)", 1, saw_finish)
test_true("progress throttled (<= 10 messages for ~300ms transfer)", prog_count >= 2 and prog_count <= 10)

-- Cooperative cancel via cancel_token (when supported by Threaded Euphoria runtime)
integer rid_cancel_create = routine_id("cancel_create")
integer rid_cancel_destroy = routine_id("cancel_destroy")
if rid_cancel_create >= 0 and rid_cancel_destroy >= 0 then
    sequence ctok = call_func(rid_cancel_create, {0.08})
    sequence r_cancel_tok = http_get(base_url & "/delay?ms=1500", {{"cancel_token", ctok}})
    call_proc(rid_cancel_destroy, {ctok})
    test_equal("cancel_token aborted request", 0, r_cancel_tok[HTTP_OK])
    test_equal("cancel_token CURL_CODE == CURLE_ABORTED_BY_CALLBACK",
        curl:CURLE_ABORTED_BY_CALLBACK, r_cancel_tok[HTTP_CURL_CODE])
end if

-- Cooperative cancel via shared cancel_flag
atom cflag = shared_create(0)
function canceller(atom flag)
    thread_sleep(0.08)
    shared_set(flag, 1)
    return 1
end function
atom ctid = thread_create(routine_id("canceller"), {cflag}, 1)
sequence r_cancel_flag = http_get(base_url & "/delay?ms=1500", {{"cancel_flag", cflag}})
{} = thread_join(ctid)
shared_destroy(cflag)
test_equal("cancel_flag aborted request", 0, r_cancel_flag[HTTP_OK])
test_equal("cancel_flag CURL_CODE == CURLE_ABORTED_BY_CALLBACK",
    curl:CURLE_ABORTED_BY_CALLBACK, r_cancel_flag[HTTP_CURL_CODE])

-- Cooperative cancel via cancel_chan
atom cch = chan_create(1)
function chan_canceller(atom ch)
    thread_sleep(0.08)
    chan_close(ch)
    return 1
end function
atom cctid = thread_create(routine_id("chan_canceller"), {cch}, 1)
sequence r_cancel_chan = http_get(base_url & "/delay?ms=1500", {{"cancel_chan", cch}})
{} = thread_join(cctid)
chan_destroy(cch)
test_equal("cancel_chan aborted request", 0, r_cancel_chan[HTTP_OK])
test_equal("cancel_chan CURL_CODE == CURLE_ABORTED_BY_CALLBACK",
    curl:CURLE_ABORTED_BY_CALLBACK, r_cancel_chan[HTTP_CURL_CODE])

-- Empty pool edge cases
test_equal("curl_pool_get({}) == {}", {}, curl_pool_get({}))
test_equal("curl_pool_request({}) == {}", {}, curl_pool_request({}))
test_equal("curl_pool_download({}) == {}", {}, curl_pool_download({}))

curl:curl_global_cleanup()
test_report()
