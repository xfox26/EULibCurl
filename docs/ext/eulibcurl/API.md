# EULibCurl — API Reference

> Auto-generated from `--**` docstrings in `include/ext/eulibcurl/` by `gen_ext_docs.py`.

## Modules

| Module | Summary | Exports |
| :--- | :--- | :--- |
| [`eulibcurl.e`](#eulibcurle) | **Official entrypoint** (`namespace eulibcurl`) for the **EULibCurl** extension. | entrypoint / re-exports |
| [`http.e`](#httpe) | **Layer 1 — Simple HTTP API** (`namespace curl_http`, "Euphoria style"). | 13 routines, 11 constants |
| [`euLibCurlThreaded.ew`](#eulibcurlthreadedew) | **Layer 2 — Native Multithreaded Worker Pools** (`namespace curl_threaded`). | 3 routines, 0 constants |
| [`euLibCurlAsync.ew`](#eulibcurlasyncew) | **Layer 2 — Cooperative Single-Thread Async (`curl_multi`)** (`namespace curl_async`). | 40 routines, 42 constants |
| [`euLibCurl.ew`](#eulibcurlew) | **Layer 2 — Complete Low-Level libcurl Wrapper** (`namespace curl`). | 108 routines, 48 constants |
| [`curl_constants.e`](#curl_constantse) | **Layer 2 — libcurl Constants Catalog** (`namespace curl_const`). | 0 routines, 1139 constants |
| [`loader.e`](#loadere) | **Portable shared-library and CA bundle loader** (`namespace eulibcurl_loader`). | 2 routines, 0 constants |

## `eulibcurl.e`

**Official entrypoint** (`namespace eulibcurl`) for the **EULibCurl** extension.
Including `ext/eulibcurl/eulibcurl.e` exposes all API layers in one line:

| Layer | Module | Namespace / Prefix | Best For |
| :--- | :--- | :--- | :--- |
| **1. Simple** | `http.e` | unprefixed (`http_*`, `HTTP_*`) | Quick GET/POST/JSON/download in 2–5 lines with safe defaults. |
| **2. Threaded (Parallel)** | `euLibCurlThreaded.ew` | unprefixed (`curl_pool_*`) | Parallel batches across real 1:1 OS threads with throttled progress & cancellation. |
| **2. Cooperative Async** | `euLibCurlAsync.ew` | `curl_async:*` | Single-thread non-blocking `curl_multi`, FIFO queue, pause/resume, `std/task.e`. |
| **2. Complete Low-Level** | `euLibCurl.ew` + `curl_constants.e` | `curl:*` | Full access to all 96 `libcurl` C exports (WebSockets, MIME, Share, URL API, SSL, etc.). |

## `http.e`

**Layer 1 — Simple HTTP API** (`namespace curl_http`, "Euphoria style").
Provides zero-boilerplate, thread-safe `http_get`, `http_post`, `http_post_json`,
`http_download`, and `http_request` helpers returning pure sequences indexed
by `HTTP_*` constants (safe to pass across OS threads, `chan_send()`, and
`shared_freeze()`). Automatically enables `CURLOPT_NOSIGNAL = 1` on Unix,
`CURLSSLOPT_NATIVE_CA` on Windows, `find_ext_cacert()` fallback on Unix,
redirect following, and lazy `output_file` creation.

### Constants

| Name | Value | Description |
| :--- | :--- | :--- |
| `HTTP_OK` | `1` | `1` when `curl_code = CURLE_OK` and HTTP status is `200..299` (or `0` for non-HTTP protocols). |
| `HTTP_STATUS` | `2` | HTTP status code (e.g. `200`, `404`, or `0` on transport error). |
| `HTTP_BODY` | `3` | Response body bytes (`""` when streaming to `output_file`). |
| `HTTP_HEADERS` | `4` | Sequence of response header lines for the final response (after redirects). |
| `HTTP_ERROR` | `5` | Human-readable error message (`""` on `CURLE_OK`). |
| `HTTP_CURL_CODE` | `6` | Raw libcurl `CURLcode` (`CURLE_OK = 0` on transport success). |
| `HTTP_EFFECTIVE_URL` | `7` | Final URL after following redirects. |
| `HTTP_CONTENT_TYPE` | `8` | Response `Content-Type` header value (or `""`). |
| `HTTP_BYTES` | `9` | Total response bytes received. |
| `HTTP_ELAPSED` | `10` | Elapsed transfer time in seconds. |
| `HTTP_RESP_SIZE` | `10` | Number of fields in an `http_*` / `curl_pool_*` response record. |

### Routines

#### `http_normalize_opts`

```euphoria
public function http_normalize_opts(object opts)
```

Normalize request options (`std/map.e` or `{{key, value}, ...}`) into a
pure sequence safe to pass across OS threads.

Parameters:
- `opts`: either a `std/map.e` map or a sequence of `{key, value}` pairs.

Returns:
Pure sequence of `{key, value}` pairs.

#### `http_merge_opts`

```euphoria
public function http_merge_opts(object base_opts, object override_opts)
```

Merge two option sets; keys in `override_opts` replace keys in `base_opts`.

#### `http_is_ok`

```euphoria
public function http_is_ok(sequence resp)
```

Returns `1` if the response succeeded (`CURLE_OK` and HTTP 2xx, or status 0).

#### `http_status`

```euphoria
public function http_status(sequence resp)
```

Returns the HTTP status code from a response record.

#### `http_body`

```euphoria
public function http_body(sequence resp)
```

Returns the response body bytes from a response record.

#### `http_headers`

```euphoria
public function http_headers(sequence resp)
```

Returns the response header lines from a response record.

#### `http_error`

```euphoria
public function http_error(sequence resp)
```

Returns the error message string from a response record (`""` on success).

#### `http_header`

```euphoria
public function http_header(sequence resp, sequence name, sequence default_val = "")
```

Perform a case-insensitive lookup for a response header value.

Parameters:
- `resp`: response record returned by `http_*` / `curl_pool_*`.
- `name`: header name (e.g. `"Content-Type"`).
- `default_val`: returned when the header is absent.

Returns:
Trimmed header value string, or `default_val`.

#### `http_request`

```euphoria
public function http_request(sequence url, object opts_in = {})
```

Execute an HTTP request synchronously on the current OS thread using a
dedicated `CURL*` handle. Safe to invoke concurrently from many threads.

Parameters:
- `url`: target URL.
- `opts_in`: optional sequence of `{key, value}` pairs or `std/map.e` map.
  Common keys: `"method"`, `"body"`, `"headers"`, `"timeout"`, `"connect_timeout"`,
  `"follow_redirects"`, `"max_redirects"`, `"ssl_verify"`, `"ca_info"`, `"ca_path"`,
  `"proxy"`, `"user_agent"`, `"output_file"`, `"resume_from"`, `"http_version"`,
  `"progress_chan"`, `"req_id"`, `"throttle_ms"`, `"cancel_flag"`, `"cancel_token"`,
  `"cancel_chan"`, `"curl_opts"`.

Returns:
Pure sequence indexed by `HTTP_OK`, `HTTP_STATUS`, `HTTP_BODY`, `HTTP_HEADERS`,
`HTTP_ERROR`, `HTTP_CURL_CODE`, `HTTP_EFFECTIVE_URL`, `HTTP_CONTENT_TYPE`,
`HTTP_BYTES`, and `HTTP_ELAPSED`.

Example:
```euphoria
sequence resp = http_get("https://httpbin.org/get")
if resp[HTTP_OK] then
    puts(1, resp[HTTP_BODY])
end if
```

#### `http_get`

```euphoria
public function http_get(sequence url, object opts_in = {})
```

Perform a simple HTTP GET request.

Example:
```euphoria
sequence resp = http_get("https://httpbin.org/get")
```

#### `http_post`

```euphoria
public function http_post(sequence url, sequence body = "", object opts_in = {})
```

Perform a simple HTTP POST request with a raw body payload.

#### `http_post_json`

```euphoria
public function http_post_json(sequence url, sequence json_body, object opts_in = {})
```

Perform an HTTP POST request with `Content-Type: application/json`
(unless the caller already provided a `Content-Type` header).

#### `http_download`

```euphoria
public function http_download(sequence url, sequence out_path, object opts_in = {})
```

Download a URL directly to `out_path` using lazy file creation
(pre-data errors never leave behind 0-byte ghost files).

## `euLibCurlThreaded.ew`

**Layer 2 — Native Multithreaded Worker Pools** (`namespace curl_threaded`).
Runs parallel HTTP GET, generic requests, and lazy-created disk downloads
across real 1:1 OS threads via `std/thread.e`, with dedicated `CURL*` handles
per request, throttled `progress_chan` updates (~100 ms, guaranteeing start
and finish), cooperative cancellation (`cancel_flag`, `cancel_token`,
`cancel_chan`), and per-request fault isolation.

### Routines

#### `curl_pool_get`

```euphoria
public function curl_pool_get(sequence urls, integer max_workers = 4, object opts_in = {})
```

Fetch multiple URLs concurrently across up to `max_workers` OS threads.
Results are returned in the exact same order as `urls`.

Parameters:
- `urls`: sequence of URL strings.
- `max_workers`: maximum OS worker threads (`0` uses `thread_cpu_count()`).
- `opts_in`: shared options applied to all requests (e.g. `"timeout"`,
  `"progress_chan"`, `"throttle_ms"`, `"cancel_flag"`, `"cancel_token"`,
  `"cancel_chan"`, `"headers"`).

Returns:
Sequence of `HTTP_*` response records aligned with `urls`.

#### `curl_pool_request`

```euphoria
public function curl_pool_request(sequence requests, integer max_workers = 4, object default_opts = {})
```

Execute a batch of arbitrary HTTP requests concurrently across OS threads.
Each element of `requests` may be:
- a URL string (`"https://..."`), or
- `{url}`, or
- `{url, item_opts}` (merged over `default_opts`).

Returns:
Sequence of `HTTP_*` response records aligned with `requests`.

#### `curl_pool_download`

```euphoria
public function curl_pool_download(sequence items, integer max_workers = 4, object opts_in = {})
```

Download multiple URLs to disk concurrently across up to `max_workers` OS
threads, using lazy file creation (zero 0-byte ghost files on pre-data errors).
Each element of `items` must be `{url, out_path}` or `{url, out_path, item_opts}`.

Returns:
Sequence of `HTTP_*` response records aligned with `items`.

## `euLibCurlAsync.ew`

**Layer 2 — Cooperative Single-Thread Async (`curl_multi`)** (`namespace curl_async`).
Dispatches non-blocking HTTP requests and downloads into memory or directly
to disk with real-time progress/status queries, auto-pump, FIFO concurrency
queue (`max_concurrent`), lazy `output_file` creation, pause/resume/cancel,
callbacks (`on_progress`, `on_chunk`, `on_complete`), and optional `std/task.e`
integration. Re-exports `euLibCurl.ew` as `curl`.

Thread-safety: `curl_multi` handles must be driven from a single thread.
For true parallel OS-thread transfers, use `euLibCurlThreaded.ew` (`curl_pool_*`).

### Constants

| Name | Value | Description |
| :--- | :--- | :--- |
| `ASYNC_STATUS_PENDING` | `1` | Waiting in FIFO queue for a `max_concurrent` slot. |
| `ASYNC_STATUS_RUNNING` | — | Actively executing inside `curl_multi`. |
| `ASYNC_STATUS_PAUSED` | — | Paused via `curl_async_pause()` (still occupies a slot). |
| `ASYNC_STATUS_DONE` | — | Completed with `CURLE_OK (0)`. |
| `ASYNC_STATUS_ERROR` | — | Failed due to network/DNS/TLS/file error, timeout, or callback abort. |
| `ASYNC_STATUS_CANCELLED` | — | Explicitly cancelled via `curl_async_cancel()`. |
| `INFO_ID` | `1` | Unique integer `req_id` (`>= 1`). |
| `INFO_STATUS` | — | Current lifecycle state (`ASYNC_STATUS_*`). |
| `INFO_METHOD` | — | Uppercase HTTP verb (`"GET"`, `"POST"`, etc.). |
| `INFO_URL` | — | Original requested URL. |
| `INFO_EFFECTIVE_URL` | — | Final URL after `3xx` redirects. |
| `INFO_HTTP_CODE` | — | HTTP status code (e.g., `200`, `206`, `404`). |
| `INFO_CURL_CODE` | — | Final `CURLcode` (or `CURLE_OK` while active). |
| `INFO_ERROR` | — | Detailed error message (`""` on success). |
| `INFO_DL_NOW` | — | Downloaded body bytes so far. |
| `INFO_DL_TOTAL` | — | Expected total download bytes (`-1` if unknown). |
| `INFO_DL_PERCENT` | — | Download percentage `0.0 .. 100.0` (or `-1`). |
| `INFO_DL_SPEED` | — | Download speed in bytes/second. |
| `INFO_UL_NOW` | — | Uploaded bytes so far. |
| `INFO_UL_TOTAL` | — | Expected total upload bytes (`-1` if unknown). |
| `INFO_UL_PERCENT` | — | Upload percentage `0.0 .. 100.0` (or `-1`). |
| `INFO_UL_SPEED` | — | Upload speed in bytes/second. |
| `INFO_ELAPSED` | — | Elapsed time in seconds (`0` while `PENDING`). |
| `INFO_CONTENT_TYPE` | — | Response `Content-Type` header value. |
| `INFO_HEADERS` | — | Header lines for the final response (after redirects). |
| `INFO_OUTPUT_FILE` | — | Destination file path (`""` when buffered in memory). |
| `INFO_BODY_SIZE` | — | Total bytes delivered to the write callback. |
| `PROG_DL_NOW` | `1` | Bytes downloaded so far. |
| `PROG_DL_TOTAL` | — | Expected total download bytes (`-1` if unknown). |
| `PROG_DL_PERCENT` | — | Download percentage `0.0 .. 100.0` (or `-1`). |
| `PROG_DL_SPEED` | — | Download speed in bytes/second. |
| `PROG_UL_NOW` | — | Bytes uploaded so far. |
| `PROG_UL_TOTAL` | — | Expected total upload bytes (`-1` if unknown). |
| `PROG_UL_PERCENT` | — | Upload percentage `0.0 .. 100.0` (or `-1`). |
| `PROG_UL_SPEED` | — | Upload speed in bytes/second. |
| `PROG_ELAPSED` | — | Elapsed time in seconds. |
| `RESP_STATUS` | `1` | Final state (`ASYNC_STATUS_*`). |
| `RESP_CURL_CODE` | — | `CURLcode` (`0` = success). |
| `RESP_HTTP_CODE` | — | HTTP status code returned by the server. |
| `RESP_BODY` | — | Response body in memory (`""` when `output_file` is used). |
| `RESP_HEADERS` | — | List of final response HTTP header strings. |
| `RESP_ERROR` | — | Descriptive error message (`""` on success). |

### Routines

#### `curl_async_set_max_concurrent`

```euphoria
public procedure curl_async_set_max_concurrent(integer limit)
```

Sets the maximum number of requests running simultaneously in curl_multi.
limit <= 0 means unlimited (all requests start immediately).
Excess requests remain in the FIFO queue in ASYNC_STATUS_PENDING without opening
output files, allocating easy handles, or starting timeout/elapsed timers.

#### `curl_async_get_max_concurrent`

```euphoria
public function curl_async_get_max_concurrent()
```

Returns the current concurrency queue limit (0 = unlimited).

#### `curl_async_set_limits`

```euphoria
public procedure curl_async_set_limits(integer max_total_conns = 0, integer max_host_conns = 0, integer max_concurrent_reqs = -1)
```

Configures curl_multi connection limits and optionally the FIFO
concurrency queue limit (max_concurrent_reqs >= 0; -1 keeps current value).

#### `curl_async_init`

```euphoria
public procedure curl_async_init(integer max_total_conns = 0, integer max_host_conns = 0, integer max_concurrent_reqs = -1)
```

Initializes the async manager (called automatically on the first request if omitted).
max_total_conns / max_host_conns configure curl_multi TCP connection limits.
max_concurrent_reqs >= 0 configures the FIFO concurrency queue limit (0 = unlimited).

#### `curl_async_shutdown`

```euphoria
public procedure curl_async_shutdown()
```

Stops the cooperative task (if active), cancels pending requests,
and releases all handles/files and the `curl_multi` instance.
Note: never calls `curl_global_cleanup()` so other threads or callers
sharing the process remain unaffected.

#### `curl_async_poll`

```euphoria
public function curl_async_poll()
```

Runs one non-blocking step of curl_multi, promotes queued FIFO items
as slots open, processes ready chunks, finalizes completed transfers,
and invokes on_complete callbacks.
Returns the number of still-active requests (running + paused + pending).

#### `curl_async_wait_step`

```euphoria
public function curl_async_wait_step(integer timeout_ms = 50)
```

Waits up to timeout_ms for network activity via curl_multi_poll and calls curl_async_poll().
Returns the number of still-active requests (running + paused + pending).

#### `curl_async_wakeup`

```euphoria
public function curl_async_wakeup()
```

Immediately wakes a blocked curl_multi_poll / curl_async_wait_step call.

#### `curl_async_request`

```euphoria
public function curl_async_request(sequence url, object opts_in = {})
```

Creates and enqueues an async HTTP request/download without blocking.
If a slot is available (max_concurrent = 0 or in_flight < max_concurrent), starts immediately;
otherwise stays in ASYNC_STATUS_PENDING in the FIFO queue until a slot opens.
Returns an integer req_id (>= 1) to track progress and retrieve the response.

#### `curl_async_get`

```euphoria
public function curl_async_get(sequence url, sequence output_file = "", object opts_in = {})
```

Enqueues a non-blocking HTTP GET request (optionally streaming directly to `output_file`). Returns `req_id`.

#### `curl_async_download`

```euphoria
public function curl_async_download(sequence url, sequence output_file, object opts_in = {})
```

Enqueues a non-blocking file download (`method = "GET"`, lazy `output_file` creation). Returns `req_id`.

#### `curl_async_post`

```euphoria
public function curl_async_post(sequence url, sequence body = "", object opts_in = {})
```

Enqueues a non-blocking HTTP POST request with optional raw `body`. Returns `req_id`.

#### `curl_async_put`

```euphoria
public function curl_async_put(sequence url, sequence body = "", object opts_in = {})
```

Enqueues a non-blocking HTTP PUT request with optional raw `body`. Returns `req_id`.

#### `curl_async_patch`

```euphoria
public function curl_async_patch(sequence url, sequence body = "", object opts_in = {})
```

Enqueues a non-blocking HTTP PATCH request with optional raw `body`. Returns `req_id`.

#### `curl_async_delete`

```euphoria
public function curl_async_delete(sequence url, object opts_in = {})
```

Enqueues a non-blocking HTTP DELETE request. Returns `req_id`.

#### `curl_async_head`

```euphoria
public function curl_async_head(sequence url, object opts_in = {})
```

Enqueues a non-blocking HTTP HEAD request (`CURLOPT_NOBODY = 1`). Returns `req_id`.

#### `curl_async_status_name`

```euphoria
public function curl_async_status_name(integer status)
```

Converts an `ASYNC_STATUS_*` code into `"PENDING"`, `"RUNNING"`, `"PAUSED"`, `"DONE"`, `"ERROR"`, `"CANCELLED"`, or `"UNKNOWN"`.

#### `curl_async_status`

```euphoria
public function curl_async_status(integer req_id, integer auto_poll = 1)
```

Returns `ASYNC_STATUS_*` for `req_id` (or `0` if missing/released). Pumps first when `auto_poll = 1`.

#### `curl_async_is_running`

```euphoria
public function curl_async_is_running(integer req_id, integer auto_poll = 1)
```

Returns `1` if `req_id` is `PENDING`, `RUNNING`, or `PAUSED`; `0` otherwise.

#### `curl_async_is_done`

```euphoria
public function curl_async_is_done(integer req_id, integer auto_poll = 1)
```

Returns `1` if `req_id` is `DONE`, `ERROR`, or `CANCELLED`; `0` otherwise.

#### `curl_async_progress`

```euphoria
public function curl_async_progress(integer req_id, integer auto_poll = 1)
```

Refreshes live transfer speeds/elapsed time and returns a 9-element `PROG_*` sequence (or `{}`).

#### `curl_async_info`

```euphoria
public function curl_async_info(integer req_id, integer auto_poll = 1)
```

Refreshes live metadata and returns a 21-element `INFO_*` sequence (or `{}`).

#### `curl_async_active_count`

```euphoria
public function curl_async_active_count(integer auto_poll = 1)
```

Returns total unfinished requests (`PENDING + RUNNING + PAUSED`).

#### `curl_async_pending_count`

```euphoria
public function curl_async_pending_count(integer auto_poll = 1)
```

Returns the number of requests waiting in the FIFO queue (ASYNC_STATUS_PENDING).

#### `curl_async_running_count`

```euphoria
public function curl_async_running_count(integer auto_poll = 1)
```

Returns the number of requests currently running or paused in curl_multi
(occupying max_concurrent execution slots).

#### `curl_async_list`

```euphoria
public function curl_async_list(integer active_only = 0)
```

Returns a sequence of all registered `req_id`s (or only active ones when `active_only != 0`). Does not trigger `auto_poll`.

#### `curl_async_wait`

```euphoria
public function curl_async_wait(integer req_id, integer timeout_ms = -1, integer poll_interval_ms = 20)
```

Waits until `req_id` finishes or `timeout_ms` expires (`-1` = no limit), yielding cooperatively. Returns final `ASYNC_STATUS_*`.

#### `curl_async_wait_all`

```euphoria
public function curl_async_wait_all(integer timeout_ms = -1, integer poll_interval_ms = 20)
```

Waits until all active requests finish or `timeout_ms` expires. Returns remaining active count (`0` when all done).

#### `curl_async_response`

```euphoria
public function curl_async_response(integer req_id)
```

Returns `{RESP_STATUS, RESP_CURL_CODE, RESP_HTTP_CODE, RESP_BODY, RESP_HEADERS, RESP_ERROR}` (or `{}`).

#### `curl_async_body`

```euphoria
public function curl_async_body(integer req_id)
```

Returns the in-memory response body (`""` when `output_file` was used or `req_id` is missing).

#### `curl_async_headers`

```euphoria
public function curl_async_headers(integer req_id)
```

Returns the final response header lines (`{}` if unavailable).

#### `curl_async_error`

```euphoria
public function curl_async_error(integer req_id)
```

Returns `{curl_code, error_msg}` for `req_id`.

#### `curl_async_get_userdata`

```euphoria
public function curl_async_get_userdata(integer req_id)
```

Returns the arbitrary `"user_data"` value attached to `req_id` (or `0`).

#### `curl_async_pause`

```euphoria
public function curl_async_pause(integer req_id)
```

Pauses an in-flight transfer (`CURLPAUSE_ALL`, keeping its concurrency slot). Returns `CURLcode`.

#### `curl_async_resume`

```euphoria
public function curl_async_resume(integer req_id)
```

Resumes a paused transfer (`CURLPAUSE_CONT`). Returns `CURLcode`.

#### `curl_async_cancel`

```euphoria
public function curl_async_cancel(integer req_id)
```

Cancels a `PENDING`, `RUNNING`, or `PAUSED` request and immediately promotes the next queued item. Returns `1` if cancelled.

#### `curl_async_release`

```euphoria
public procedure curl_async_release(integer req_id)
```

Frees the request record from memory after reading its results.
If still active, safely cancels it first.

#### `curl_async_start_task`

```euphoria
public function curl_async_start_task(atom min_interval = 0.01, atom max_interval = 0.05)
```

Starts a cooperative background task (std/task.e) that automatically pumps
curl_multi whenever other tasks call task_yield().

#### `curl_async_stop_task`

```euphoria
public procedure curl_async_stop_task()
```

Suspends and stops the cooperative `std/task.e` background pumping task.

#### `curl_async_task_running`

```euphoria
public function curl_async_task_running()
```

Returns `1` if the cooperative background pumping task is active and scheduled, `0` otherwise.

## `euLibCurl.ew`

**Layer 2 — Complete Low-Level libcurl Wrapper** (`namespace curl`).
Covers 100% of all 96 exported C functions in `libcurl` (Global, Easy,
Options/Headers, Slist, Multi, Share, MIME, URL API, WebSockets, HTTP/2 Push,
legacy Form/Escape, and `curl_m*printf`), plus synchronous helpers
(`curl_easy_perform_ex`, `curl_easy_get_file`) and thread-safe
`curl_global_init()` / `curl_global_cleanup()` guards.
Re-exports all constants from `curl_constants.e` (`curl_const`).

Thread-safety: individual `CURL*` and `CURLM*` handles must NOT be shared
concurrently across OS threads.

### Constants

| Name | Value | Description |
| :--- | :--- | :--- |
| `VI_AGE` | `1` | Struct age (`CURLVERSION_*`, e.g., `11` in 8.15.0). |
| `VI_VERSION` | — | libcurl version string (e.g., `"8.15.0"`). |
| `VI_VERSION_NUM` | — | Hexadecimal version number (e.g., `#080F00`). |
| `VI_HOST` | — | Host build triple (e.g., `"x86_64-pc-linux-gnu"`). |
| `VI_FEATURES` | — | Compiled feature bitmask (`CURL_VERSION_*`). |
| `VI_SSL_VERSION` | — | TLS backend string (e.g., `"OpenSSL/3.5.0"`). |
| `VI_SSL_VERSION_NUM` | — | Legacy SSL version number (`0` on modern builds). |
| `VI_LIBZ_VERSION` | — | zlib version string. |
| `VI_PROTOCOLS` | — | List of supported protocol strings (e.g., `{"http", "https", ...}`). |
| `VI_ARES` | — | c-ares version (or `""` with threaded resolver). |
| `VI_ARES_NUM` | — | Numeric c-ares version. |
| `VI_LIBIDN` | — | IDN library version (if built in). |
| `VI_ICONV_VER_NUM` | — | iconv version number (if built in). |
| `VI_LIBSSH_VERSION` | — | libssh2 version (if built in). |
| `VI_BROTLI_VER_NUM` | — | Numeric Brotli version (if built in). |
| `VI_BROTLI_VERSION` | — | Brotli version string (if built in). |
| `VI_NGHTTP2_VER_NUM` | — | Numeric nghttp2 version (HTTP/2 support). |
| `VI_NGHTTP2_VERSION` | — | nghttp2 version string. |
| `VI_QUIC_VERSION` | — | QUIC/HTTP/3 library version (if built in). |
| `VI_CAINFO` | — | Compiled-in default CA bundle file path. |
| `VI_CAPATH` | — | Compiled-in default CA certificates directory path. |
| `VI_ZSTD_VER_NUM` | — | Numeric zstd version (if built in). |
| `VI_ZSTD_VERSION` | — | zstd version string (if built in). |
| `VI_HYPER_VERSION` | — | hyper HTTP backend version (if built in). |
| `VI_GSASL_VERSION` | — | gsasl version (if built in). |
| `VI_FEATURE_NAMES` | — | List of enabled feature name strings (e.g., `"HTTP2"`, `"SSL"`). |
| `VI_RTMP_VERSION` | — | librtmp version string (if built in). |
| `EOPT_NAME` | `1` | Option name without `CURLOPT_` prefix (e.g., `"URL"`). |
| `EOPT_ID` | — | Numeric `CURLOPT_*` ID (e.g., `10002`). |
| `EOPT_TYPE` | — | Value type (`CURLOT_LONG` .. `CURLOT_FUNCTION`). |
| `EOPT_FLAGS` | — | Option flags (e.g., `CURLOT_FLAG_ALIAS = 1`). |
| `EOPT_RAW_PTR` | — | Raw C struct pointer (passed as `prev` to `curl_easy_option_next()`). |
| `HDR_NAME` | `1` | HTTP header name. |
| `HDR_VALUE` | — | HTTP header value without trailing CRLF. |
| `HDR_AMOUNT` | — | Total occurrences of this header name in the response. |
| `HDR_INDEX` | — | 0-based index of this specific occurrence. |
| `HDR_ORIGIN` | — | Origin bitmask (`CURLH_HEADER`, `CURLH_TRAILER`, etc.). |
| `HDR_ANCHOR` | — | Opaque internal libcurl pointer. |
| `HDR_RAW_PTR` | — | Raw C struct pointer (passed as `prev` to `curl_easy_nextheader()`). |
| `MMSG_MSG` | `1` | Message type (`CURLMSG_DONE = 1`). |
| `MMSG_EASY_HANDLE` | — | `CURL*` easy handle associated with the message. |
| `MMSG_RESULT` | — | Final transfer `CURLcode` (`CURLE_OK = 0` or error). |
| `MMSG_QUEUED` | — | Remaining messages still queued in the multi handle. |
| `WS_AGE` | `1` | Struct version (`0`). |
| `WS_FLAGS` | — | Frame flag bitmask (`CURLWS_TEXT`, `CURLWS_BINARY`, `CURLWS_CLOSE`, etc.). |
| `WS_OFFSET` | — | Byte offset of the current fragment within the frame (64-bit). |
| `WS_BYTESLEFT` | — | Remaining bytes in the frame payload (64-bit). |
| `WS_LEN` | — | Size of the current delivered chunk (`size_t`). |

### Routines

#### `curl_dll_handle`

```euphoria
public function curl_dll_handle()
```

Returns the native handle (atom) returned by open_dll() for the loaded libcurl library.

#### `curl_linked_count`

```euphoria
public function curl_linked_count()
```

Returns the number of DLL functions/procedures linked by this wrapper.

#### `curl_linked_names`

```euphoria
public function curl_linked_names()
```

Returns a sequence containing the exact names of all linked C symbols.

#### `curl_callback`

```euphoria
public function curl_callback(integer rid)
```

Creates a C callback pointer compatible with libcurl's cdecl calling convention.
Uses {'+', rid} on Windows and rid directly on Unix platforms.

#### `curl_global_init`

```euphoria
public function curl_global_init(atom flags = CURL_GLOBAL_ALL)
```

Thread-safe, idempotent wrapper around `curl_global_init()`.
Safe to call from multiple threads; the underlying C initialization runs
exactly once while protected by a process-global mutex.

Parameters:
- `flags`: initialization bitmask (default `CURL_GLOBAL_ALL`).

Returns:
`CURLE_OK` (`0`) on success (or if already initialized), otherwise a `CURLcode`.

#### `curl_global_init_mem`

```euphoria
public function curl_global_init_mem(atom flags, atom malloc_cb, atom free_cb, atom realloc_cb, atom strdup_cb, atom calloc_cb)
```

Thread-safe, idempotent wrapper around `curl_global_init_mem()`.
Must be called on the main thread before any worker uses libcurl.

#### `curl_is_global_initialized`

```euphoria
public function curl_is_global_initialized()
```

Returns `1` if `curl_global_init()` has succeeded in this process, `0` otherwise.

#### `curl_global_cleanup`

```euphoria
public procedure curl_global_cleanup()
```

Cleans up global libcurl state **only** when called from the owning main
thread after initialization. Calls from worker threads are safely ignored
so workers can never tear down global TLS/libcurl state out from under peers.

#### `curl_global_sslset`

```euphoria
public function curl_global_sslset(integer backend_id = -1, sequence backend_name = "")
```

Selects the SSL backend before curl_global_init() or queries available backends.
Returns {CURLsslset_code, backend_list} where each item is {id, name}.

#### `curl_global_trace`

```euphoria
public function curl_global_trace(sequence config)
```

Configures global libcurl trace logging (e.g., `"all"`, `"tcp,http/2"`). Returns `CURLE_OK` or an error code.

#### `curl_version`

```euphoria
public function curl_version()
```

Returns a human-readable string describing the libcurl version and linked libraries.

#### `curl_version_info_raw`

```euphoria
public function curl_version_info_raw(integer age = CURLVERSION_NOW)
```

Returns the raw C pointer (`atom`) to `curl_version_info_data`.

#### `curl_version_info`

```euphoria
public function curl_version_info(integer age = CURLVERSION_NOW)
```

Queries detailed libcurl build information as a structured sequence (indexed by VI_*).

#### `curl_free`

```euphoria
public procedure curl_free(atom ptr)
```

Frees memory allocated by libcurl itself (safely ignores `0`). Never pass static strings such as `curl_*_strerror()` results.

#### `curl_getdate`

```euphoria
public function curl_getdate(sequence datestr, atom unused_now = 0)
```

Parses an HTTP/RFC date string into a 64-bit Unix timestamp (`atom`), or `-1` if invalid.

#### `curl_getenv`

```euphoria
public function curl_getenv(sequence name)
```

Reads an environment variable via `curl_getenv()`, freeing the returned C pointer. Returns `""` if unset.

#### `curl_strequal`

```euphoria
public function curl_strequal(sequence s1, sequence s2)
```

Case-insensitive string equality (`1` if equal, `0` otherwise).

#### `curl_strnequal`

```euphoria
public function curl_strnequal(sequence s1, sequence s2, atom max_len)
```

Case-insensitive prefix equality up to `max_len` bytes (`1` if equal, `0` otherwise).

#### `curl_slist_append`

```euphoria
public function curl_slist_append(atom slist, sequence item)
```

Appends `item` to `slist` (pass `0` to start a new list). Returns the new head pointer or `0` on out-of-memory.

#### `curl_slist_free_all`

```euphoria
public procedure curl_slist_free_all(atom slist)
```

Frees an entire `curl_slist` linked list (safely ignores `0`).

#### `curl_slist_from_sequence`

```euphoria
public function curl_slist_from_sequence(sequence items)
```

Creates a `curl_slist` from a Euphoria sequence of strings. Cleans up and returns `0` if any allocation fails.

#### `curl_slist_to_sequence`

```euphoria
public function curl_slist_to_sequence(atom slist)
```

Converts a `curl_slist*` into a Euphoria sequence of strings without freeing the original list.

#### `curl_easy_init`

```euphoria
public function curl_easy_init()
```

Creates and returns a new `CURL*` easy handle (`atom`), or `0` on failure.

#### `curl_easy_cleanup`

```euphoria
public procedure curl_easy_cleanup(atom curl)
```

Closes the easy handle and frees all buffers tracked for it. Safely ignores `0`.

#### `curl_easy_reset`

```euphoria
public procedure curl_easy_reset(atom curl)
```

Resets all handle options to defaults (preserving connection cache) and frees tracked buffers.

#### `curl_easy_duphandle`

```euphoria
public function curl_easy_duphandle(atom curl)
```

Duplicates an easy handle along with its configured options. Returns the new handle (or `0` on failure).

#### `curl_easy_setopt`

```euphoria
public function curl_easy_setopt(atom curl, integer opt, object param)
```

Sets options on an Easy Handle, dispatching according to the option type:
LONG (<10000), OBJECT/STRING/CB/SLIST (10000..29999), 64-bit OFF_T (30000..39999),
and BLOB (>=40000, automatically packing a sequence into struct curl_blob).

#### `curl_easy_perform`

```euphoria
public function curl_easy_perform(atom curl)
```

Executes a transfer **synchronously (blocking)** until completion. Returns `CURLcode`.

#### `curl_easy_getinfo_raw`

```euphoria
public function curl_easy_getinfo_raw(atom curl, integer info, atom out_ptr)
```

Raw version of curl_easy_getinfo: writes the result into a caller-provided C buffer.

#### `curl_easy_getinfo`

```euphoria
public function curl_easy_getinfo(atom curl, integer info)
```

Queries transfer information, automatically decoding according to the CURLINFO_* type.
Returns {CURLcode, value}. For CURLINFO_SLIST (e.g., COOKIELIST, SSL_ENGINES) converts to
a sequence of strings and frees the C list automatically.

#### `curl_easy_pause`

```euphoria
public function curl_easy_pause(atom curl, integer bitmask)
```

Pauses or resumes receive/send (`CURLPAUSE_ALL`, `CURLPAUSE_RECV`, `CURLPAUSE_SEND`, `CURLPAUSE_CONT`). Returns `CURLcode`.

#### `curl_easy_escape`

```euphoria
public function curl_easy_escape(atom curl, sequence text)
```

Binary-safe URL-encoding preserving embedded NUL bytes. Frees the internal libcurl buffer automatically.

#### `curl_easy_unescape`

```euphoria
public function curl_easy_unescape(atom curl, sequence text)
```

Binary-safe URL-decoding preserving embedded NUL bytes. Frees the internal libcurl buffer automatically.

#### `curl_easy_recv`

```euphoria
public function curl_easy_recv(atom curl, integer max_len = 16384)
```

Receives raw bytes from a socket connected with CURLOPT_CONNECT_ONLY.
Returns {CURLcode, received_bytes_sequence}.

#### `curl_easy_send`

```euphoria
public function curl_easy_send(atom curl, sequence data)
```

Sends raw bytes over a socket connected with CURLOPT_CONNECT_ONLY.
Returns {CURLcode, bytes_sent}.

#### `curl_easy_strerror`

```euphoria
public function curl_easy_strerror(integer err_code)
```

Converts a `CURLcode` (`CURLE_*`) into a human-readable error message string.

#### `curl_easy_upkeep`

```euphoria
public function curl_easy_upkeep(atom curl)
```

Sends connection upkeep frames (e.g., HTTP/2 PING) on idle connections. Returns `CURLcode`.

#### `curl_easy_ssls_export`

```euphoria
public function curl_easy_ssls_export(atom curl, atom export_cb, atom userptr = 0)
```

Iterates over cached TLS sessions/tickets via `export_cb` (created with `curl_callback()`). Returns `CURLcode`.

#### `curl_easy_ssls_import`

```euphoria
public function curl_easy_ssls_import(atom curl, sequence session_key, sequence shmac, sequence sdata)
```

Imports a previously exported TLS session/ticket into the handle (or associated `share`). Returns `CURLcode`.

#### `curl_easy_option_by_id`

```euphoria
public function curl_easy_option_by_id(integer id)
```

Looks up `CURLOPT_*` metadata by numeric ID. Returns a sequence indexed by `EOPT_*` or `{}`.

#### `curl_easy_option_by_name`

```euphoria
public function curl_easy_option_by_name(sequence name)
```

Looks up option metadata by name without the `CURLOPT_` prefix (e.g., `"URL"`). Returns `EOPT_*` sequence or `{}`.

#### `curl_easy_option_next`

```euphoria
public function curl_easy_option_next(object prev = 0)
```

Iterates over libcurl options. Pass 0 (or the previous sequence) to start/continue.
Returns {} at the end of iteration.

#### `curl_easy_header`

```euphoria
public function curl_easy_header(atom curl, sequence name, atom index = 0, atom origin = CURLH_HEADER, integer request = -1)
```

Queries a specific HTTP header received by the handle.
Returns {CURLHcode, {name, value, amount, index, origin, anchor, raw_ptr}} or {CURLHcode, {}}.

#### `curl_easy_nextheader`

```euphoria
public function curl_easy_nextheader(atom curl, atom origin = CURLH_HEADER, integer request = -1, object prev = 0)
```

Iterates over headers received by the handle. Pass 0 (or the previous return value) as prev.

#### `curl_multi_init`

```euphoria
public function curl_multi_init()
```

Creates a `CURLM*` multi handle (`atom`), or `0` on failure.

#### `curl_multi_cleanup`

```euphoria
public function curl_multi_cleanup(atom multi)
```

Cleans up the multi handle and returns `CURLMcode`.

#### `curl_multi_add_handle`

```euphoria
public function curl_multi_add_handle(atom multi, atom easy)
```

Attaches an easy handle to `multi`. Returns `CURLMcode`.

#### `curl_multi_remove_handle`

```euphoria
public function curl_multi_remove_handle(atom multi, atom easy)
```

Detaches an easy handle from `multi`. Returns `CURLMcode`.

#### `curl_multi_perform`

```euphoria
public function curl_multi_perform(atom multi)
```

Performs pending transfer steps on handles in the multi-handle without blocking.
Returns {CURLMcode, running_handles}.

#### `curl_multi_wait`

```euphoria
public function curl_multi_wait(atom multi, integer timeout_ms = 50, atom extra_fds = 0, integer extra_nfds = 0)
```

Waits for activity on multi-managed sockets (returns immediately if extra_fds and sockets
are not ready after timeout_ms). Returns {CURLMcode, numfds}.

#### `curl_multi_poll`

```euphoria
public function curl_multi_poll(atom multi, integer timeout_ms = 50, atom extra_fds = 0, integer extra_nfds = 0)
```

Waits for socket activity or curl_multi_wakeup() for up to timeout_ms.
Returns {CURLMcode, numfds}.

#### `curl_multi_waitfds`

```euphoria
public function curl_multi_waitfds(atom multi, atom ufds_ptr = 0, integer ufds_size = 0)
```

Queries the socket descriptors of the multi handle.
Returns {CURLMcode, fd_count} where ufds points to a caller-allocated buffer (or 0).

#### `curl_multi_wakeup`

```euphoria
public function curl_multi_wakeup(atom multi)
```

Wakes a blocked `curl_multi_poll()` call immediately. Returns `CURLMcode`.

#### `curl_multi_info_read`

```euphoria
public function curl_multi_info_read(atom multi)
```

Reads the next CURLMsg message from the multi handle queue.
Returns {} if no messages are available, or {msg, easy_handle, result, msgs_in_queue}.

#### `curl_multi_setopt`

```euphoria
public function curl_multi_setopt(atom multi, integer opt, object param)
```

Configures `CURLMOPT_*` options (`C_LONGLONG`, `C_LONG`, or `C_POINTER`/string). Returns `CURLMcode`.

#### `curl_multi_timeout`

```euphoria
public function curl_multi_timeout(atom multi)
```

Queries recommended maximum wait time in milliseconds (`-1` if no timer pending). Returns `{CURLMcode, timeout_ms}`.

#### `curl_multi_fdset`

```euphoria
public function curl_multi_fdset(atom multi, atom read_fd_set, atom write_fd_set, atom exc_fd_set)
```

Populates native `fd_set` structures for `select()`. Returns `{CURLMcode, max_fd}`.

#### `curl_multi_socket`

```euphoria
public function curl_multi_socket(atom multi, atom sock)
```

Legacy socket-event API. Returns `{CURLMcode, running_handles}`.

#### `curl_multi_socket_action`

```euphoria
public function curl_multi_socket_action(atom multi, atom sock, integer ev_bitmask)
```

Event-driven socket notification (`CURL_CSELECT_*` or `CURL_SOCKET_TIMEOUT`). Returns `{CURLMcode, running_handles}`.

#### `curl_multi_socket_all`

```euphoria
public function curl_multi_socket_all(atom multi)
```

Legacy API triggering action on all multi sockets. Returns `{CURLMcode, running_handles}`.

#### `curl_multi_assign`

```euphoria
public function curl_multi_assign(atom multi, atom sock, atom sockptr)
```

Associates a user pointer with a socket in the `socket_action` model. Returns `CURLMcode`.

#### `curl_multi_strerror`

```euphoria
public function curl_multi_strerror(integer err_code)
```

Converts a `CURLM_*` code to a descriptive error string.

#### `curl_multi_get_handles`

```euphoria
public function curl_multi_get_handles(atom multi)
```

Returns all easy handles currently attached to the multi handle (and frees the internal C array).

#### `curl_share_init`

```euphoria
public function curl_share_init()
```

Creates a `CURLSH*` share handle (`atom`) for sharing DNS, cookies, or TLS sessions across handles.

#### `curl_share_cleanup`

```euphoria
public function curl_share_cleanup(atom share)
```

Frees the share handle and returns `CURLSHcode`.

#### `curl_share_setopt`

```euphoria
public function curl_share_setopt(atom share, integer opt, atom param)
```

Configures `CURLSHOPT_*` options (`SHARE`, `UNSHARE`, `LOCKFUNC`, `UNLOCKFUNC`, `USERDATA`). Returns `CURLSHcode`.

#### `curl_share_strerror`

```euphoria
public function curl_share_strerror(integer err_code)
```

Converts a `CURLSHE_*` code to a descriptive error string.

#### `curl_mime_init`

```euphoria
public function curl_mime_init(atom curl)
```

Creates a `curl_mime` multipart structure associated with `curl`. Returns `atom` (or `0`).

#### `curl_mime_free`

```euphoria
public procedure curl_mime_free(atom mime)
```

Frees a `curl_mime` object and all its parts/subparts (safely ignores `0`).

#### `curl_mime_addpart`

```euphoria
public function curl_mime_addpart(atom mime)
```

Adds a new empty part to `mime` and returns its handle (`atom`).

#### `curl_mime_name`

```euphoria
public function curl_mime_name(atom part, sequence name)
```

Sets the field name of a MIME part. Returns `CURLcode`.

#### `curl_mime_data`

```euphoria
public function curl_mime_data(atom part, sequence data)
```

Sets MIME part data while preserving binary bytes (including embedded NUL bytes).

#### `curl_mime_data_cb`

```euphoria
public function curl_mime_data_cb(atom part, atom datasize, atom readfunc, atom seekfunc = 0, atom freefunc = 0, atom arg = 0)
```

Streams MIME part data via C callbacks (`datasize` is `C_LONGLONG`; pass `-1` if unknown). Returns `CURLcode`.

#### `curl_mime_filedata`

```euphoria
public function curl_mime_filedata(atom part, sequence filename)
```

Attaches a file on disk as MIME part content. Returns `CURLcode`.

#### `curl_mime_filename`

```euphoria
public function curl_mime_filename(atom part, object filename)
```

Sets the remote `filename="..."` attribute (pass `0` to clear). Returns `CURLcode`.

#### `curl_mime_type`

```euphoria
public function curl_mime_type(atom part, object mimetype)
```

Sets the MIME part `Content-Type` header (or `0` to clear). Returns `CURLcode`.

#### `curl_mime_encoder`

```euphoria
public function curl_mime_encoder(atom part, object encoding)
```

Sets `Content-Transfer-Encoding` (`"base64"`, `"quoted-printable"`, `"binary"`, or `0`). Returns `CURLcode`.

#### `curl_mime_headers`

```euphoria
public function curl_mime_headers(atom part, atom headers_slist, integer take_ownership = 0)
```

Attaches custom headers (`curl_slist`) to a MIME part. If `take_ownership = 1`, `curl_mime_free()` frees the list.

#### `curl_mime_subparts`

```euphoria
public function curl_mime_subparts(atom part, atom subparts_mime)
```

Nests another `curl_mime` object as multipart subparts. Returns `CURLcode`.

#### `curl_url`

```euphoria
public function curl_url()
```

Creates a `CURLU*` URL parser/builder handle (`atom`), or `0`.

#### `curl_url_cleanup`

```euphoria
public procedure curl_url_cleanup(atom url_handle)
```

Frees a `CURLU*` handle (safely ignores `0`).

#### `curl_url_dup`

```euphoria
public function curl_url_dup(atom url_handle)
```

Duplicates a `CURLU*` handle with all parsed URL parts.

#### `curl_url_get`

```euphoria
public function curl_url_get(atom url_handle, integer what, atom flags = 0)
```

Extracts a URL component (CURLUPART_*). Returns {CURLUcode, string_value}.

#### `curl_url_set`

```euphoria
public function curl_url_set(atom url_handle, integer what, object part, atom flags = 0)
```

Sets a URL component (CURLUPART_*). Pass 0 to clear the part or a string to set it.

#### `curl_url_strerror`

```euphoria
public function curl_url_strerror(integer err_code)
```

Converts a `CURLUE_*` code to a descriptive error string.

#### `curl_ws_recv`

```euphoria
public function curl_ws_recv(atom curl, integer max_len = 65536)
```

Receives a WebSocket frame on a connection opened with CURLOPT_CONNECT_ONLY = 2.
Returns {CURLcode, received_bytes, ws_meta}.

#### `curl_ws_send`

```euphoria
public function curl_ws_send(atom curl, sequence data, atom flags = CURLWS_TEXT, atom fragsize = 0)
```

Sends WebSocket data. Returns {CURLcode, bytes_sent}.

#### `curl_ws_meta`

```euphoria
public function curl_ws_meta(atom curl)
```

Returns `WS_*` metadata (or `{}`) for the current WebSocket frame.

#### `curl_pushheader_bynum`

```euphoria
public function curl_pushheader_bynum(atom push_headers, atom num)
```

Returns HTTP/2 Server Push header `num` (0-based) as a string (`""` if invalid).

#### `curl_pushheader_byname`

```euphoria
public function curl_pushheader_byname(atom push_headers, sequence name)
```

Returns the value of HTTP/2 Server Push header `name` (`""` if absent).

#### `curl_formadd`

```euphoria
public function curl_formadd(atom first_pp, atom last_pp, sequence pairs)
```

Legacy wrapper for curl_formadd() (prefer curl_mime_* for new code).
Accepts {httppost_pp, lastpost_pp} pointers and a list of {{CURLFORM_*, value}, ...} pairs (1..6 pairs).

#### `curl_formfree`

```euphoria
public procedure curl_formfree(atom form)
```

Legacy API: frees a list built by `curl_formadd()`. Prefer `curl_mime_*`.

#### `curl_formget`

```euphoria
public function curl_formget(atom form, atom arg, atom append_cb)
```

Legacy API: serializes a `curl_formadd` form via `append_cb`. Returns `0` on success.

#### `curl_escape`

```euphoria
public function curl_escape(sequence text)
```

Legacy URL-encoding (prefer `curl_easy_escape()` for binary safety). Calls `curl_free()` automatically.

#### `curl_unescape`

```euphoria
public function curl_unescape(sequence text)
```

Legacy URL-decoding up to the first NUL byte (prefer `curl_easy_unescape()` for binary safety).

#### `curl_mprintf`

```euphoria
public function curl_mprintf(sequence text)
```

Prints `text` to `stdout` via libcurl's `mprintf`. In Euphoria, prefer native `printf()`.

#### `curl_mfprintf`

```euphoria
public function curl_mfprintf(atom c_file_ptr, sequence text)
```

Prints `text` to a C `FILE*` via libcurl's `mfprintf`.

#### `curl_msprintf`

```euphoria
public function curl_msprintf(atom out_buf, sequence text)
```

Writes `text` into C buffer `out_buf` via libcurl's `msprintf`.

#### `curl_msnprintf`

```euphoria
public function curl_msnprintf(atom out_buf, atom max_len, sequence text)
```

Writes up to `max_len` bytes into C buffer `out_buf` via libcurl's `msnprintf`.

#### `curl_maprintf`

```euphoria
public function curl_maprintf(sequence text)
```

Formats `text` via libcurl and returns a Euphoria string (calls `curl_free()` automatically).

#### `curl_mvprintf`

```euphoria
public function curl_mvprintf(sequence fmt, atom va_args_ptr = 0)
```

Raw `va_list` variant of `curl_mprintf()` writing to `stdout`.

#### `curl_mvfprintf`

```euphoria
public function curl_mvfprintf(atom c_file_ptr, sequence fmt, atom va_args_ptr = 0)
```

Raw `va_list` variant of `curl_mfprintf()` writing to a C `FILE*`.

#### `curl_mvsprintf`

```euphoria
public function curl_mvsprintf(atom out_buf, sequence fmt, atom va_args_ptr = 0)
```

Raw `va_list` variant of `curl_msprintf()` writing to `out_buf`.

#### `curl_mvsnprintf`

```euphoria
public function curl_mvsnprintf(atom out_buf, atom max_len, sequence fmt, atom va_args_ptr = 0)
```

Raw `va_list` bounded variant of `curl_msnprintf()`.

#### `curl_mvaprintf`

```euphoria
public function curl_mvaprintf(sequence fmt, atom va_args_ptr = 0)
```

Raw `va_list` allocating variant returning a Euphoria string (calls `curl_free()` automatically).

#### `curl_easy_perform_ex`

```euphoria
public function curl_easy_perform_ex(atom curl)
```

Performs a synchronous transfer, capturing the response body per handle.
Returns {CURLcode, response_body}.

#### `curl_easy_get_file`

```euphoria
public function curl_easy_get_file(sequence url, sequence proxy = "", sequence filename = "")
```

Synchronously downloads a URL into memory or directly to a file on disk.
Thread-safe: ensures `curl_global_init()` has run and enables `CURLOPT_NOSIGNAL`
on Unix platforms (and `CURLSSLOPT_NATIVE_CA` on Windows).
If filename != "", writes to the file and returns CURLcode.
If filename = "", returns {CURLcode, body}.

#### `atoms_to_double`

```euphoria
public function atoms_to_double(atom lo, atom hi)
```

Converts two 32-bit integers/atoms (little-endian: lo, hi) into an IEEE-754 double.

## `curl_constants.e`

**Layer 2 — libcurl Constants Catalog** (`namespace curl_const`).
Contains all 1,139 constants extracted from libcurl 8.15.0 headers
(`CURLE_*`, `CURLOPT_*`, `CURLINFO_*`, `CURLM_*`, `CURLMOPT_*`, `CURLSH_*`,
`CURLU_*`, `CURLUPART_*`, `CURLH_*`, `CURLWS_*`, `CURL_GLOBAL_*`, etc.).
Automatically re-exported by `euLibCurl.ew` (`curl:*`).

### Constants

| Name | Value | Description |
| :--- | :--- | :--- |
| `CURLOPTTYPE_LONG` | `0` | Option type offset for `long`/integer options (`CURLOPT_* < 10000`). |
| `CURLOPTTYPE_OBJECTPOINT` | `10000` | Option type offset for pointer/object/string/slist options. |
| `CURLOPTTYPE_FUNCTIONPOINT` | `20000` | Option type offset for C callback function pointers. |
| `CURLOPTTYPE_OFF_T` | `30000` | Option type offset for 64-bit `curl_off_t` (`*_LARGE`) options. |
| `CURLOPTTYPE_BLOB` | `40000` | Option type offset for `struct curl_blob` options. |
| `CURLOPTTYPE_STRINGPOINT` | `10000` | Alias of `CURLOPTTYPE_OBJECTPOINT` for C string options. |
| `CURLOPTTYPE_SLISTPOINT` | `10000` | Alias of `CURLOPTTYPE_OBJECTPOINT` for `curl_slist*` options. |
| `CURLOPTTYPE_CBPOINT` | `10000` | Alias of `CURLOPTTYPE_OBJECTPOINT` for callback user data pointers. |
| `CURLOPTTYPE_VALUES` | `0` | Alias of `CURLOPTTYPE_LONG` for enum/flag value options. |
| `CURL_SOCKET_BAD` | `-1` | Sentinel value representing an invalid socket descriptor. |
| `CURL_ZERO_TERMINATED` | `-1` | Sentinel length indicating a NUL-terminated C string. |
| `CURL_ERROR_SIZE` | `256` | Minimum buffer size (bytes) for `CURLOPT_ERRORBUFFER`. |
| `CURLE_CANT_OPEN_FILE` | `500` | Euphoria wrapper-specific error code when opening an output file fails. |
| `CURLFOLLOW_ALL` | `1` | Redirect-follow, HTTPPOST, progress/write/read/seek/trailer callback flags. |
| `CURLFOLLOW_OBEYCODE` | `2` | Redirect-follow, HTTPPOST, progress/write/read/seek/trailer callback flags. |
| `CURLFOLLOW_FIRSTONLY` | `3` | Redirect-follow, HTTPPOST, progress/write/read/seek/trailer callback flags. |
| `CURL_HTTPPOST_FILENAME` | `1` | Redirect-follow, HTTPPOST, progress/write/read/seek/trailer callback flags. |
| `CURL_HTTPPOST_READFILE` | `2` | Redirect-follow, HTTPPOST, progress/write/read/seek/trailer callback flags. |
| `CURL_HTTPPOST_PTRNAME` | `4` | Redirect-follow, HTTPPOST, progress/write/read/seek/trailer callback flags. |
| `CURL_HTTPPOST_PTRCONTENTS` | `8` | Redirect-follow, HTTPPOST, progress/write/read/seek/trailer callback flags. |
| `CURL_HTTPPOST_BUFFER` | `16` | Redirect-follow, HTTPPOST, progress/write/read/seek/trailer callback flags. |
| `CURL_HTTPPOST_PTRBUFFER` | `32` | Redirect-follow, HTTPPOST, progress/write/read/seek/trailer callback flags. |
| `CURL_HTTPPOST_CALLBACK` | `64` | Redirect-follow, HTTPPOST, progress/write/read/seek/trailer callback flags. |
| `CURL_HTTPPOST_LARGE` | `128` | Redirect-follow, HTTPPOST, progress/write/read/seek/trailer callback flags. |
| `CURL_PROGRESSFUNC_CONTINUE` | `#10000001` | Redirect-follow, HTTPPOST, progress/write/read/seek/trailer callback flags. |
| `CURL_MAX_READ_SIZE` | `#A00000` | Redirect-follow, HTTPPOST, progress/write/read/seek/trailer callback flags. |
| `CURL_MAX_WRITE_SIZE` | `16384` | Redirect-follow, HTTPPOST, progress/write/read/seek/trailer callback flags. |
| `CURL_MAX_HTTP_HEADER` | `102400` | Redirect-follow, HTTPPOST, progress/write/read/seek/trailer callback flags. |
| `CURL_WRITEFUNC_PAUSE` | `#10000001` | Redirect-follow, HTTPPOST, progress/write/read/seek/trailer callback flags. |
| `CURL_WRITEFUNC_ERROR` | `#FFFFFFFF` | Redirect-follow, HTTPPOST, progress/write/read/seek/trailer callback flags. |
| `CURLFILETYPE_FILE` | `0` | Directory-entry file type constant (`curlfiletype`). |
| `CURLFILETYPE_DIRECTORY` | `1` | Directory-entry file type constant (`curlfiletype`). |
| `CURLFILETYPE_SYMLINK` | `2` | Directory-entry file type constant (`curlfiletype`). |
| `CURLFILETYPE_DEVICE_BLOCK` | `3` | Directory-entry file type constant (`curlfiletype`). |
| `CURLFILETYPE_DEVICE_CHAR` | `4` | Directory-entry file type constant (`curlfiletype`). |
| `CURLFILETYPE_NAMEDPIPE` | `5` | Directory-entry file type constant (`curlfiletype`). |
| `CURLFILETYPE_SOCKET` | `6` | Directory-entry file type constant (`curlfiletype`). |
| `CURLFILETYPE_DOOR` | `7` | Directory-entry file type constant (`curlfiletype`). |
| `CURLFILETYPE_UNKNOWN` | `8` | Directory-entry file type constant (`curlfiletype`). |
| `CURLFINFOFLAG_KNOWN_FILENAME` | `1` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURLFINFOFLAG_KNOWN_FILETYPE` | `2` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURLFINFOFLAG_KNOWN_TIME` | `4` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURLFINFOFLAG_KNOWN_PERM` | `8` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURLFINFOFLAG_KNOWN_UID` | `16` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURLFINFOFLAG_KNOWN_GID` | `32` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURLFINFOFLAG_KNOWN_SIZE` | `64` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURLFINFOFLAG_KNOWN_HLINKCOUNT` | `128` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURL_CHUNK_BGN_FUNC_OK` | `0` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURL_CHUNK_BGN_FUNC_FAIL` | `1` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURL_CHUNK_BGN_FUNC_SKIP` | `2` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURL_CHUNK_END_FUNC_OK` | `0` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURL_CHUNK_END_FUNC_FAIL` | `1` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURL_FNMATCHFUNC_MATCH` | `0` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURL_FNMATCHFUNC_NOMATCH` | `1` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURL_FNMATCHFUNC_FAIL` | `2` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURL_SEEKFUNC_OK` | `0` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURL_SEEKFUNC_FAIL` | `1` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURL_SEEKFUNC_CANTSEEK` | `2` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURL_READFUNC_ABORT` | `#10000000` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURL_READFUNC_PAUSE` | `#10000001` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURL_TRAILERFUNC_OK` | `0` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURL_TRAILERFUNC_ABORT` | `1` | File info bitmask / chunk / fnmatch / seek / read / trailer callback flag. |
| `CURLSOCKTYPE_IPCXN` | `0` | Socket type passed to socket callbacks (`curlsocktype`). |
| `CURLSOCKTYPE_ACCEPT` | `1` | Socket type passed to socket callbacks (`curlsocktype`). |
| `CURLSOCKTYPE_LAST` | `2` | Socket type passed to socket callbacks (`curlsocktype`). |
| `CURL_SOCKOPT_OK` | `0` | Socket option callback return code (`CURL_SOCKOPT_*`). |
| `CURL_SOCKOPT_ERROR` | `1` | Socket option callback return code (`CURL_SOCKOPT_*`). |
| `CURL_SOCKOPT_ALREADY_CONNECTED` | `2` | Socket option callback return code (`CURL_SOCKOPT_*`). |
| `CURLIOE_OK` | `0` | I/O callback error code (`curlioerr`). |
| `CURLIOE_UNKNOWNCMD` | `1` | I/O callback error code (`curlioerr`). |
| `CURLIOE_FAILRESTART` | `2` | I/O callback error code (`curlioerr`). |
| `CURLIOE_LAST` | `3` | I/O callback error code (`curlioerr`). |
| `CURLIOCMD_NOP` | `0` | I/O callback command (`curliocmd`). |
| `CURLIOCMD_RESTARTREAD` | `1` | I/O callback command (`curliocmd`). |
| `CURLIOCMD_LAST` | `2` | I/O callback command (`curliocmd`). |
| `CURL_PREREQFUNC_OK` | `0` | Pre-request callback return code (`CURL_PREREQFUNC_*`). |
| `CURL_PREREQFUNC_ABORT` | `1` | Pre-request callback return code (`CURL_PREREQFUNC_*`). |
| `CURLE_OK` | `0` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_UNSUPPORTED_PROTOCOL` | `1` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_FAILED_INIT` | `2` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_URL_MALFORMAT` | `3` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_NOT_BUILT_IN` | `4` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_COULDNT_RESOLVE_PROXY` | `5` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_COULDNT_RESOLVE_HOST` | `6` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_COULDNT_CONNECT` | `7` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_WEIRD_SERVER_REPLY` | `8` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_REMOTE_ACCESS_DENIED` | `9` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_FTP_ACCEPT_FAILED` | `10` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_FTP_WEIRD_PASS_REPLY` | `11` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_FTP_ACCEPT_TIMEOUT` | `12` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_FTP_WEIRD_PASV_REPLY` | `13` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_FTP_WEIRD_227_FORMAT` | `14` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_FTP_CANT_GET_HOST` | `15` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_HTTP2` | `16` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_FTP_COULDNT_SET_TYPE` | `17` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_PARTIAL_FILE` | `18` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_FTP_COULDNT_RETR_FILE` | `19` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_OBSOLETE20` | `20` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_QUOTE_ERROR` | `21` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_HTTP_RETURNED_ERROR` | `22` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_WRITE_ERROR` | `23` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_OBSOLETE24` | `24` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_UPLOAD_FAILED` | `25` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_READ_ERROR` | `26` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_OUT_OF_MEMORY` | `27` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_OPERATION_TIMEDOUT` | `28` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_OBSOLETE29` | `29` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_FTP_PORT_FAILED` | `30` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_FTP_COULDNT_USE_REST` | `31` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_OBSOLETE32` | `32` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_RANGE_ERROR` | `33` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_OBSOLETE34` | `34` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_SSL_CONNECT_ERROR` | `35` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_BAD_DOWNLOAD_RESUME` | `36` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_FILE_COULDNT_READ_FILE` | `37` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_LDAP_CANNOT_BIND` | `38` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_LDAP_SEARCH_FAILED` | `39` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_OBSOLETE40` | `40` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_OBSOLETE41` | `41` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_ABORTED_BY_CALLBACK` | `42` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_BAD_FUNCTION_ARGUMENT` | `43` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_OBSOLETE44` | `44` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_INTERFACE_FAILED` | `45` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_OBSOLETE46` | `46` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_TOO_MANY_REDIRECTS` | `47` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_UNKNOWN_OPTION` | `48` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_SETOPT_OPTION_SYNTAX` | `49` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_OBSOLETE50` | `50` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_OBSOLETE51` | `51` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_GOT_NOTHING` | `52` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_SSL_ENGINE_NOTFOUND` | `53` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_SSL_ENGINE_SETFAILED` | `54` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_SEND_ERROR` | `55` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_RECV_ERROR` | `56` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_OBSOLETE57` | `57` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_SSL_CERTPROBLEM` | `58` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_SSL_CIPHER` | `59` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_PEER_FAILED_VERIFICATION` | `60` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_BAD_CONTENT_ENCODING` | `61` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_OBSOLETE62` | `62` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_FILESIZE_EXCEEDED` | `63` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_USE_SSL_FAILED` | `64` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_SEND_FAIL_REWIND` | `65` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_SSL_ENGINE_INITFAILED` | `66` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_LOGIN_DENIED` | `67` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_TFTP_NOTFOUND` | `68` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_TFTP_PERM` | `69` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_REMOTE_DISK_FULL` | `70` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_TFTP_ILLEGAL` | `71` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_TFTP_UNKNOWNID` | `72` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_REMOTE_FILE_EXISTS` | `73` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_TFTP_NOSUCHUSER` | `74` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_OBSOLETE75` | `75` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_OBSOLETE76` | `76` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_SSL_CACERT_BADFILE` | `77` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_REMOTE_FILE_NOT_FOUND` | `78` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_SSH` | `79` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_SSL_SHUTDOWN_FAILED` | `80` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_AGAIN` | `81` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_SSL_CRL_BADFILE` | `82` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_SSL_ISSUER_ERROR` | `83` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_FTP_PRET_FAILED` | `84` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_RTSP_CSEQ_ERROR` | `85` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_RTSP_SESSION_ERROR` | `86` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_FTP_BAD_FILE_LIST` | `87` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_CHUNK_FAILED` | `88` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_NO_CONNECTION_AVAILABLE` | `89` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_SSL_PINNEDPUBKEYNOTMATCH` | `90` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_SSL_INVALIDCERTSTATUS` | `91` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_HTTP2_STREAM` | `92` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_RECURSIVE_API_CALL` | `93` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_AUTH_ERROR` | `94` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_HTTP3` | `95` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_QUIC_CONNECT_ERROR` | `96` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_PROXY` | `97` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_SSL_CLIENTCERT` | `98` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_UNRECOVERABLE_POLL` | `99` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_TOO_LARGE` | `100` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_ECH_REQUIRED` | `101` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURL_LAST` | `102` | Easy interface error code (`CURLcode`, `CURLE_OK = 0`). |
| `CURLE_FUNCTION_NOT_FOUND` | `41` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_HTTP_POST_ERROR` | `34` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_OBSOLETE16` | `16` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_OBSOLETE10` | `10` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_OBSOLETE12` | `12` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_FTP_WEIRD_SERVER_REPLY` | `8` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_SSL_CACERT` | `60` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_UNKNOWN_TELNET_OPTION` | `48` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_TELNET_OPTION_SYNTAX` | `49` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_SSL_PEER_CERTIFICATE` | `60` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_OBSOLETE` | `50` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_BAD_PASSWORD_ENTERED` | `46` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_BAD_CALLING_ORDER` | `44` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_FTP_USER_PASSWORD_INCORRECT` | `10` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_FTP_CANT_RECONNECT` | `16` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_FTP_COULDNT_GET_SIZE` | `32` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_FTP_COULDNT_SET_ASCII` | `29` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_FTP_WEIRD_USER_REPLY` | `12` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_FTP_WRITE_ERROR` | `20` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_LIBRARY_NOT_FOUND` | `40` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_MALFORMAT_USER` | `24` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_SHARE_IN_USE` | `57` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_URL_MALFORMAT_USER` | `4` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_FTP_ACCESS_DENIED` | `9` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_FTP_COULDNT_SET_BINARY` | `17` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_FTP_QUOTE_ERROR` | `21` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_TFTP_DISKFULL` | `70` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_TFTP_EXISTS` | `73` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_HTTP_RANGE_ERROR` | `33` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_FTP_SSL_FAILED` | `64` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_OPERATION_TIMEOUTED` | `28` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_HTTP_NOT_FOUND` | `22` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_HTTP_PORT_FAILED` | `45` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_FTP_COULDNT_STOR_FILE` | `25` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_FTP_PARTIAL_FILE` | `18` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_FTP_BAD_DOWNLOAD_RESUME` | `36` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_LDAP_INVALID_URL` | `62` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_CONV_REQD` | `76` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_CONV_FAILED` | `75` | Legacy/alias easy error code (`CURLcode`). |
| `CURLE_ALREADY_COMPLETE` | `99999` | Legacy/alias easy error code (`CURLcode`). |
| `CURLOPT_OBSOLETE72` | `9999` | Legacy/alias easy error code (`CURLcode`). |
| `CURLOPT_OBSOLETE40` | `9999` | Legacy/alias easy error code (`CURLcode`). |
| `CURLPX_OK` | `0` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_BAD_ADDRESS_TYPE` | `1` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_BAD_VERSION` | `2` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_CLOSED` | `3` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_GSSAPI` | `4` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_GSSAPI_PERMSG` | `5` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_GSSAPI_PROTECTION` | `6` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_IDENTD` | `7` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_IDENTD_DIFFER` | `8` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_LONG_HOSTNAME` | `9` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_LONG_PASSWD` | `10` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_LONG_USER` | `11` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_NO_AUTH` | `12` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_RECV_ADDRESS` | `13` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_RECV_AUTH` | `14` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_RECV_CONNECT` | `15` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_RECV_REQACK` | `16` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_REPLY_ADDRESS_TYPE_NOT_SUPPORTED` | `17` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_REPLY_COMMAND_NOT_SUPPORTED` | `18` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_REPLY_CONNECTION_REFUSED` | `19` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_REPLY_GENERAL_SERVER_FAILURE` | `20` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_REPLY_HOST_UNREACHABLE` | `21` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_REPLY_NETWORK_UNREACHABLE` | `22` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_REPLY_NOT_ALLOWED` | `23` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_REPLY_TTL_EXPIRED` | `24` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_REPLY_UNASSIGNED` | `25` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_REQUEST_FAILED` | `26` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_RESOLVE_HOST` | `27` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_SEND_AUTH` | `28` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_SEND_CONNECT` | `29` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_SEND_REQUEST` | `30` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_UNKNOWN_FAIL` | `31` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_UNKNOWN_MODE` | `32` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_USER_REJECTED` | `33` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPX_LAST` | `34` | Proxy handshake error code (`CURLproxycode`). |
| `CURLPROXY_HTTP` | `0` | Proxy protocol type (`CURLOPT_PROXYTYPE`). |
| `CURLPROXY_HTTP_1_0` | `1` | Proxy protocol type (`CURLOPT_PROXYTYPE`). |
| `CURLPROXY_HTTPS` | `2` | Proxy protocol type (`CURLOPT_PROXYTYPE`). |
| `CURLPROXY_HTTPS2` | `3` | Proxy protocol type (`CURLOPT_PROXYTYPE`). |
| `CURLPROXY_SOCKS4` | `4` | Proxy protocol type (`CURLOPT_PROXYTYPE`). |
| `CURLPROXY_SOCKS5` | `5` | Proxy protocol type (`CURLOPT_PROXYTYPE`). |
| `CURLPROXY_SOCKS4A` | `6` | Proxy protocol type (`CURLOPT_PROXYTYPE`). |
| `CURLPROXY_SOCKS5_HOSTNAME` | `7` | Proxy protocol type (`CURLOPT_PROXYTYPE`). |
| `CURLAUTH_NONE` | `0` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLAUTH_BASIC` | `1` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLAUTH_DIGEST` | `2` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLAUTH_NEGOTIATE` | `4` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLAUTH_GSSNEGOTIATE` | `4` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLAUTH_GSSAPI` | `4` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLAUTH_NTLM` | `8` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLAUTH_DIGEST_IE` | `16` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLAUTH_NTLM_WB` | `32` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLAUTH_BEARER` | `64` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLAUTH_AWS_SIGV4` | `128` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLAUTH_ONLY` | `#80000000` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLAUTH_ANY` | `#FFFFFFEF` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLAUTH_ANYSAFE` | `#FFFFFFEE` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLSSH_AUTH_ANY` | `#FFFFFFFF` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLSSH_AUTH_NONE` | `0` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLSSH_AUTH_PUBLICKEY` | `1` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLSSH_AUTH_PASSWORD` | `2` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLSSH_AUTH_HOST` | `4` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLSSH_AUTH_KEYBOARD` | `8` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLSSH_AUTH_AGENT` | `16` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLSSH_AUTH_GSSAPI` | `32` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLSSH_AUTH_DEFAULT` | `-1` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLGSSAPI_DELEGATION_NONE` | `0` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLGSSAPI_DELEGATION_POLICY_FLAG` | `1` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLGSSAPI_DELEGATION_FLAG` | `2` | HTTP/proxy authentication scheme bitmask or general transfer flag. |
| `CURLKHTYPE_UNKNOWN` | `0` | SSH known-hosts key type (`curl_khtype`). |
| `CURLKHTYPE_RSA1` | `1` | SSH known-hosts key type (`curl_khtype`). |
| `CURLKHTYPE_RSA` | `2` | SSH known-hosts key type (`curl_khtype`). |
| `CURLKHTYPE_DSS` | `3` | SSH known-hosts key type (`curl_khtype`). |
| `CURLKHTYPE_ECDSA` | `4` | SSH known-hosts key type (`curl_khtype`). |
| `CURLKHTYPE_ED25519` | `5` | SSH known-hosts key type (`curl_khtype`). |
| `CURLKHSTAT_FINE_ADD_TO_FILE` | `0` | SSH known-hosts callback action (`curl_khstat`). |
| `CURLKHSTAT_FINE` | `1` | SSH known-hosts callback action (`curl_khstat`). |
| `CURLKHSTAT_REJECT` | `2` | SSH known-hosts callback action (`curl_khstat`). |
| `CURLKHSTAT_DEFER` | `3` | SSH known-hosts callback action (`curl_khstat`). |
| `CURLKHSTAT_FINE_REPLACE` | `4` | SSH known-hosts callback action (`curl_khstat`). |
| `CURLKHSTAT_LAST` | `5` | SSH known-hosts callback action (`curl_khstat`). |
| `CURLKHMATCH_OK` | `0` | SSH known-hosts match result (`curl_khmatch`). |
| `CURLKHMATCH_MISMATCH` | `1` | SSH known-hosts match result (`curl_khmatch`). |
| `CURLKHMATCH_MISSING` | `2` | SSH known-hosts match result (`curl_khmatch`). |
| `CURLKHMATCH_LAST` | `3` | SSH known-hosts match result (`curl_khmatch`). |
| `CURLUSESSL_NONE` | `0` | TLS/SSL requirement level (`CURLOPT_USE_SSL`). |
| `CURLUSESSL_TRY` | `1` | TLS/SSL requirement level (`CURLOPT_USE_SSL`). |
| `CURLUSESSL_CONTROL` | `2` | TLS/SSL requirement level (`CURLOPT_USE_SSL`). |
| `CURLUSESSL_ALL` | `3` | TLS/SSL requirement level (`CURLOPT_USE_SSL`). |
| `CURLUSESSL_LAST` | `4` | Sentinel end value for `curl_usessl`. |
| `CURLSSLOPT_ALLOW_BEAST` | `1` | TLS/SSL behavior option bitmask (`CURLOPT_SSL_OPTIONS`, e.g., `CURLSSLOPT_NATIVE_CA`). |
| `CURLSSLOPT_NO_REVOKE` | `2` | TLS/SSL behavior option bitmask (`CURLOPT_SSL_OPTIONS`, e.g., `CURLSSLOPT_NATIVE_CA`). |
| `CURLSSLOPT_NO_PARTIALCHAIN` | `4` | TLS/SSL behavior option bitmask (`CURLOPT_SSL_OPTIONS`, e.g., `CURLSSLOPT_NATIVE_CA`). |
| `CURLSSLOPT_REVOKE_BEST_EFFORT` | `8` | TLS/SSL behavior option bitmask (`CURLOPT_SSL_OPTIONS`, e.g., `CURLSSLOPT_NATIVE_CA`). |
| `CURLSSLOPT_NATIVE_CA` | `16` | TLS/SSL behavior option bitmask (`CURLOPT_SSL_OPTIONS`, e.g., `CURLSSLOPT_NATIVE_CA`). |
| `CURLSSLOPT_AUTO_CLIENT_CERT` | `32` | TLS/SSL behavior option bitmask (`CURLOPT_SSL_OPTIONS`, e.g., `CURLSSLOPT_NATIVE_CA`). |
| `CURLSSLOPT_EARLYDATA` | `64` | TLS/SSL behavior option bitmask (`CURLOPT_SSL_OPTIONS`, e.g., `CURLSSLOPT_NATIVE_CA`). |
| `CURL_HET_DEFAULT` | `200` | TLS/SSL behavior option bitmask (`CURLOPT_SSL_OPTIONS`, e.g., `CURLSSLOPT_NATIVE_CA`). |
| `CURL_UPKEEP_INTERVAL_DEFAULT` | `60000` | TLS/SSL behavior option bitmask (`CURLOPT_SSL_OPTIONS`, e.g., `CURLSSLOPT_NATIVE_CA`). |
| `CURLFTPSSL_NONE` | `0` | TLS/SSL behavior option bitmask (`CURLOPT_SSL_OPTIONS`, e.g., `CURLSSLOPT_NATIVE_CA`). |
| `CURLFTPSSL_TRY` | `1` | TLS/SSL behavior option bitmask (`CURLOPT_SSL_OPTIONS`, e.g., `CURLSSLOPT_NATIVE_CA`). |
| `CURLFTPSSL_CONTROL` | `2` | TLS/SSL behavior option bitmask (`CURLOPT_SSL_OPTIONS`, e.g., `CURLSSLOPT_NATIVE_CA`). |
| `CURLFTPSSL_ALL` | `3` | TLS/SSL behavior option bitmask (`CURLOPT_SSL_OPTIONS`, e.g., `CURLSSLOPT_NATIVE_CA`). |
| `CURLFTPSSL_LAST` | `4` | TLS/SSL behavior option bitmask (`CURLOPT_SSL_OPTIONS`, e.g., `CURLSSLOPT_NATIVE_CA`). |
| `CURLFTPSSL_CCC_NONE` | `0` | FTP Clear Command Channel mode (`CURLOPT_FTP_SSL_CCC`). |
| `CURLFTPSSL_CCC_PASSIVE` | `1` | FTP Clear Command Channel mode (`CURLOPT_FTP_SSL_CCC`). |
| `CURLFTPSSL_CCC_ACTIVE` | `2` | FTP Clear Command Channel mode (`CURLOPT_FTP_SSL_CCC`). |
| `CURLFTPSSL_CCC_LAST` | `3` | FTP Clear Command Channel mode (`CURLOPT_FTP_SSL_CCC`). |
| `CURLFTPAUTH_DEFAULT` | `0` | FTP TLS authentication method (`CURLOPT_FTPSSLAUTH`). |
| `CURLFTPAUTH_SSL` | `1` | FTP TLS authentication method (`CURLOPT_FTPSSLAUTH`). |
| `CURLFTPAUTH_TLS` | `2` | FTP TLS authentication method (`CURLOPT_FTPSSLAUTH`). |
| `CURLFTPAUTH_LAST` | `3` | FTP TLS authentication method (`CURLOPT_FTPSSLAUTH`). |
| `CURLFTP_CREATE_DIR_NONE` | `0` | FTP directory creation mode (`CURLOPT_FTP_CREATE_MISSING_DIRS`). |
| `CURLFTP_CREATE_DIR` | `1` | FTP directory creation mode (`CURLOPT_FTP_CREATE_MISSING_DIRS`). |
| `CURLFTP_CREATE_DIR_RETRY` | `2` | FTP directory creation mode (`CURLOPT_FTP_CREATE_MISSING_DIRS`). |
| `CURLFTP_CREATE_DIR_LAST` | `3` | FTP directory creation mode (`CURLOPT_FTP_CREATE_MISSING_DIRS`). |
| `CURLFTPMETHOD_DEFAULT` | `0` | FTP file-fetching traversal method (`CURLOPT_FTP_FILEMETHOD`). |
| `CURLFTPMETHOD_MULTICWD` | `1` | FTP file-fetching traversal method (`CURLOPT_FTP_FILEMETHOD`). |
| `CURLFTPMETHOD_NOCWD` | `2` | FTP file-fetching traversal method (`CURLOPT_FTP_FILEMETHOD`). |
| `CURLFTPMETHOD_SINGLECWD` | `3` | FTP file-fetching traversal method (`CURLOPT_FTP_FILEMETHOD`). |
| `CURLFTPMETHOD_LAST` | `4` | FTP file-fetching traversal method (`CURLOPT_FTP_FILEMETHOD`). |
| `CURLHEADER_UNIFIED` | `0` | Header visibility/flags (`CURLOPT_HEADEROPT` / `CURLH_*`). |
| `CURLHEADER_SEPARATE` | `1` | Header visibility/flags (`CURLOPT_HEADEROPT` / `CURLH_*`). |
| `CURLALTSVC_READONLYFILE` | `4` | Header visibility/flags (`CURLOPT_HEADEROPT` / `CURLH_*`). |
| `CURLALTSVC_H1` | `8` | Header visibility/flags (`CURLOPT_HEADEROPT` / `CURLH_*`). |
| `CURLALTSVC_H2` | `16` | Header visibility/flags (`CURLOPT_HEADEROPT` / `CURLH_*`). |
| `CURLALTSVC_H3` | `32` | Header visibility/flags (`CURLOPT_HEADEROPT` / `CURLH_*`). |
| `CURLULFLAG_ANSWERED` | `1` | Header visibility/flags (`CURLOPT_HEADEROPT` / `CURLH_*`). |
| `CURLULFLAG_DELETED` | `2` | Header visibility/flags (`CURLOPT_HEADEROPT` / `CURLH_*`). |
| `CURLULFLAG_DRAFT` | `4` | Header visibility/flags (`CURLOPT_HEADEROPT` / `CURLH_*`). |
| `CURLULFLAG_FLAGGED` | `8` | Header visibility/flags (`CURLOPT_HEADEROPT` / `CURLH_*`). |
| `CURLULFLAG_SEEN` | `16` | Header visibility/flags (`CURLOPT_HEADEROPT` / `CURLH_*`). |
| `CURLSTS_OK` | `0` | HSTS callback return code (`CURLSTScode`). |
| `CURLSTS_DONE` | `1` | HSTS callback return code (`CURLSTScode`). |
| `CURLSTS_FAIL` | `2` | HSTS callback return code (`CURLSTScode`). |
| `CURLHSTS_ENABLE` | `1` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLHSTS_READONLYFILE` | `2` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_HTTP` | `1` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_HTTPS` | `2` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_FTP` | `4` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_FTPS` | `8` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_SCP` | `16` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_SFTP` | `32` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_TELNET` | `64` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_LDAP` | `128` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_LDAPS` | `256` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_DICT` | `512` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_FILE` | `1024` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_TFTP` | `2048` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_IMAP` | `4096` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_IMAPS` | `8192` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_POP3` | `16384` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_POP3S` | `32768` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_SMTP` | `65536` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_SMTPS` | `131072` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_RTSP` | `262144` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_RTMP` | `524288` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_RTMPT` | `#100000` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_RTMPE` | `#200000` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_RTMPTE` | `#400000` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_RTMPS` | `#800000` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_RTMPTS` | `#1000000` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_GOPHER` | `#2000000` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_SMB` | `#4000000` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_SMBS` | `#8000000` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_MQTT` | `#10000000` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_GOPHERS` | `#20000000` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLPROTO_ALL` | `#FFFFFFFF` | HSTS / HTTP / protocol / pause / IP-resolve / ALTSVC / MIME flag. |
| `CURLOPT_WRITEDATA` | `10001` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_URL` | `10002` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PORT` | `3` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY` | `10004` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_USERPWD` | `10005` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXYUSERPWD` | `10006` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_RANGE` | `10007` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_READDATA` | `10009` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_ERRORBUFFER` | `10010` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_WRITEFUNCTION` | `20011` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_READFUNCTION` | `20012` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TIMEOUT` | `13` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_INFILESIZE` | `14` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_POSTFIELDS` | `10015` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_REFERER` | `10016` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FTPPORT` | `10017` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_USERAGENT` | `10018` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_LOW_SPEED_LIMIT` | `19` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_LOW_SPEED_TIME` | `20` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_RESUME_FROM` | `21` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_COOKIE` | `10022` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HTTPHEADER` | `10023` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HTTPPOST` | `10024` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSLCERT` | `10025` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_KEYPASSWD` | `10026` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CRLF` | `27` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_QUOTE` | `10028` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HEADERDATA` | `10029` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_COOKIEFILE` | `10031` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSLVERSION` | `32` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TIMECONDITION` | `33` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TIMEVALUE` | `34` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CUSTOMREQUEST` | `10036` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_STDERR` | `10037` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_POSTQUOTE` | `10039` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_VERBOSE` | `41` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HEADER` | `42` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_NOPROGRESS` | `43` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_NOBODY` | `44` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FAILONERROR` | `45` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_UPLOAD` | `46` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_POST` | `47` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_DIRLISTONLY` | `48` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_APPEND` | `50` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_NETRC` | `51` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FOLLOWLOCATION` | `52` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TRANSFERTEXT` | `53` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PUT` | `54` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROGRESSFUNCTION` | `20056` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_XFERINFODATA` | `10057` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_AUTOREFERER` | `58` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXYPORT` | `59` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_POSTFIELDSIZE` | `60` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HTTPPROXYTUNNEL` | `61` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_INTERFACE` | `10062` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_KRBLEVEL` | `10063` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSL_VERIFYPEER` | `64` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CAINFO` | `10065` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_MAXREDIRS` | `68` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FILETIME` | `69` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TELNETOPTIONS` | `10070` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_MAXCONNECTS` | `71` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FRESH_CONNECT` | `74` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FORBID_REUSE` | `75` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_RANDOM_FILE` | `10076` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_EGDSOCKET` | `10077` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CONNECTTIMEOUT` | `78` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HEADERFUNCTION` | `20079` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HTTPGET` | `80` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSL_VERIFYHOST` | `81` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_COOKIEJAR` | `10082` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSL_CIPHER_LIST` | `10083` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HTTP_VERSION` | `84` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FTP_USE_EPSV` | `85` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSLCERTTYPE` | `10086` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSLKEY` | `10087` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSLKEYTYPE` | `10088` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSLENGINE` | `10089` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSLENGINE_DEFAULT` | `90` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_DNS_USE_GLOBAL_CACHE` | `91` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_DNS_CACHE_TIMEOUT` | `92` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PREQUOTE` | `10093` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_DEBUGFUNCTION` | `20094` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_DEBUGDATA` | `10095` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_COOKIESESSION` | `96` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CAPATH` | `10097` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_BUFFERSIZE` | `98` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_NOSIGNAL` | `99` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SHARE` | `10100` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXYTYPE` | `101` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_ACCEPT_ENCODING` | `10102` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PRIVATE` | `10103` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HTTP200ALIASES` | `10104` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_UNRESTRICTED_AUTH` | `105` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FTP_USE_EPRT` | `106` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HTTPAUTH` | `107` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSL_CTX_FUNCTION` | `20108` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSL_CTX_DATA` | `10109` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FTP_CREATE_MISSING_DIRS` | `110` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXYAUTH` | `111` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SERVER_RESPONSE_TIMEOUT` | `112` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_IPRESOLVE` | `113` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_MAXFILESIZE` | `114` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_INFILESIZE_LARGE` | `30115` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_RESUME_FROM_LARGE` | `30116` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_MAXFILESIZE_LARGE` | `30117` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_NETRC_FILE` | `10118` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_USE_SSL` | `119` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_POSTFIELDSIZE_LARGE` | `30120` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TCP_NODELAY` | `121` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FTPSSLAUTH` | `129` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_IOCTLFUNCTION` | `20130` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_IOCTLDATA` | `10131` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FTP_ACCOUNT` | `10134` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_COOKIELIST` | `10135` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_IGNORE_CONTENT_LENGTH` | `136` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FTP_SKIP_PASV_IP` | `137` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FTP_FILEMETHOD` | `138` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_LOCALPORT` | `139` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_LOCALPORTRANGE` | `140` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CONNECT_ONLY` | `141` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CONV_FROM_NETWORK_FUNCTION` | `20142` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CONV_TO_NETWORK_FUNCTION` | `20143` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CONV_FROM_UTF8_FUNCTION` | `20144` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_MAX_SEND_SPEED_LARGE` | `30145` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_MAX_RECV_SPEED_LARGE` | `30146` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FTP_ALTERNATIVE_TO_USER` | `10147` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SOCKOPTFUNCTION` | `20148` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SOCKOPTDATA` | `10149` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSL_SESSIONID_CACHE` | `150` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSH_AUTH_TYPES` | `151` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSH_PUBLIC_KEYFILE` | `10152` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSH_PRIVATE_KEYFILE` | `10153` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FTP_SSL_CCC` | `154` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TIMEOUT_MS` | `155` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CONNECTTIMEOUT_MS` | `156` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HTTP_TRANSFER_DECODING` | `157` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HTTP_CONTENT_DECODING` | `158` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_NEW_FILE_PERMS` | `159` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_NEW_DIRECTORY_PERMS` | `160` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_POSTREDIR` | `161` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSH_HOST_PUBLIC_KEY_MD5` | `10162` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_OPENSOCKETFUNCTION` | `20163` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_OPENSOCKETDATA` | `10164` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_COPYPOSTFIELDS` | `10165` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_TRANSFER_MODE` | `166` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SEEKFUNCTION` | `20167` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SEEKDATA` | `10168` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CRLFILE` | `10169` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_ISSUERCERT` | `10170` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_ADDRESS_SCOPE` | `171` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CERTINFO` | `172` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_USERNAME` | `10173` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PASSWORD` | `10174` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXYUSERNAME` | `10175` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXYPASSWORD` | `10176` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_NOPROXY` | `10177` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TFTP_BLKSIZE` | `178` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SOCKS5_GSSAPI_SERVICE` | `10179` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SOCKS5_GSSAPI_NEC` | `180` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROTOCOLS` | `181` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_REDIR_PROTOCOLS` | `182` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSH_KNOWNHOSTS` | `10183` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSH_KEYFUNCTION` | `20184` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSH_KEYDATA` | `10185` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_MAIL_FROM` | `10186` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_MAIL_RCPT` | `10187` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FTP_USE_PRET` | `188` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_RTSP_REQUEST` | `189` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_RTSP_SESSION_ID` | `10190` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_RTSP_STREAM_URI` | `10191` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_RTSP_TRANSPORT` | `10192` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_RTSP_CLIENT_CSEQ` | `193` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_RTSP_SERVER_CSEQ` | `194` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_INTERLEAVEDATA` | `10195` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_INTERLEAVEFUNCTION` | `20196` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_WILDCARDMATCH` | `197` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CHUNK_BGN_FUNCTION` | `20198` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CHUNK_END_FUNCTION` | `20199` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FNMATCH_FUNCTION` | `20200` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CHUNK_DATA` | `10201` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_FNMATCH_DATA` | `10202` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_RESOLVE` | `10203` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TLSAUTH_USERNAME` | `10204` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TLSAUTH_PASSWORD` | `10205` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TLSAUTH_TYPE` | `10206` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TRANSFER_ENCODING` | `207` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CLOSESOCKETFUNCTION` | `20208` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CLOSESOCKETDATA` | `10209` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_GSSAPI_DELEGATION` | `210` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_DNS_SERVERS` | `10211` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_ACCEPTTIMEOUT_MS` | `212` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TCP_KEEPALIVE` | `213` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TCP_KEEPIDLE` | `214` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TCP_KEEPINTVL` | `215` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSL_OPTIONS` | `216` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_MAIL_AUTH` | `10217` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SASL_IR` | `218` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_XFERINFOFUNCTION` | `20219` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_XOAUTH2_BEARER` | `10220` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_DNS_INTERFACE` | `10221` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_DNS_LOCAL_IP4` | `10222` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_DNS_LOCAL_IP6` | `10223` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_LOGIN_OPTIONS` | `10224` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSL_ENABLE_NPN` | `225` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSL_ENABLE_ALPN` | `226` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_EXPECT_100_TIMEOUT_MS` | `227` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXYHEADER` | `10228` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HEADEROPT` | `229` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PINNEDPUBLICKEY` | `10230` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_UNIX_SOCKET_PATH` | `10231` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSL_VERIFYSTATUS` | `232` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSL_FALSESTART` | `233` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PATH_AS_IS` | `234` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_SERVICE_NAME` | `10235` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SERVICE_NAME` | `10236` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PIPEWAIT` | `237` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_DEFAULT_PROTOCOL` | `10238` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_STREAM_WEIGHT` | `239` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_STREAM_DEPENDS` | `10240` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_STREAM_DEPENDS_E` | `10241` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TFTP_NO_OPTIONS` | `242` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CONNECT_TO` | `10243` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TCP_FASTOPEN` | `244` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_KEEP_SENDING_ON_ERROR` | `245` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_CAINFO` | `10246` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_CAPATH` | `10247` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_SSL_VERIFYPEER` | `248` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_SSL_VERIFYHOST` | `249` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_SSLVERSION` | `250` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_TLSAUTH_USERNAME` | `10251` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_TLSAUTH_PASSWORD` | `10252` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_TLSAUTH_TYPE` | `10253` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_SSLCERT` | `10254` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_SSLCERTTYPE` | `10255` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_SSLKEY` | `10256` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_SSLKEYTYPE` | `10257` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_KEYPASSWD` | `10258` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_SSL_CIPHER_LIST` | `10259` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_CRLFILE` | `10260` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_SSL_OPTIONS` | `261` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PRE_PROXY` | `10262` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_PINNEDPUBLICKEY` | `10263` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_ABSTRACT_UNIX_SOCKET` | `10264` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SUPPRESS_CONNECT_HEADERS` | `265` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_REQUEST_TARGET` | `10266` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SOCKS5_AUTH` | `267` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSH_COMPRESSION` | `268` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_MIMEPOST` | `10269` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TIMEVALUE_LARGE` | `30270` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HAPPY_EYEBALLS_TIMEOUT_MS` | `271` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_RESOLVER_START_FUNCTION` | `20272` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_RESOLVER_START_DATA` | `10273` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HAPROXYPROTOCOL` | `274` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_DNS_SHUFFLE_ADDRESSES` | `275` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TLS13_CIPHERS` | `10276` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_TLS13_CIPHERS` | `10277` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_DISALLOW_USERNAME_IN_URL` | `278` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_DOH_URL` | `10279` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_UPLOAD_BUFFERSIZE` | `280` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_UPKEEP_INTERVAL_MS` | `281` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CURLU` | `10282` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TRAILERFUNCTION` | `20283` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TRAILERDATA` | `10284` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HTTP09_ALLOWED` | `285` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_ALTSVC_CTRL` | `286` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_ALTSVC` | `10287` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_MAXAGE_CONN` | `288` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SASL_AUTHZID` | `10289` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_MAIL_RCPT_ALLOWFAILS` | `290` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSLCERT_BLOB` | `40291` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSLKEY_BLOB` | `40292` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_SSLCERT_BLOB` | `40293` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_SSLKEY_BLOB` | `40294` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_ISSUERCERT_BLOB` | `40295` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_ISSUERCERT` | `10296` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_ISSUERCERT_BLOB` | `40297` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSL_EC_CURVES` | `10298` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HSTS_CTRL` | `299` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HSTS` | `10300` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HSTSREADFUNCTION` | `20301` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HSTSREADDATA` | `10302` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HSTSWRITEFUNCTION` | `20303` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HSTSWRITEDATA` | `10304` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_AWS_SIGV4` | `10305` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_DOH_SSL_VERIFYPEER` | `306` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_DOH_SSL_VERIFYHOST` | `307` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_DOH_SSL_VERIFYSTATUS` | `308` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CAINFO_BLOB` | `40309` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROXY_CAINFO_BLOB` | `40310` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSH_HOST_PUBLIC_KEY_SHA256` | `10311` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PREREQFUNCTION` | `20312` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PREREQDATA` | `10313` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_MAXLIFETIME_CONN` | `314` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_MIME_OPTIONS` | `315` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSH_HOSTKEYFUNCTION` | `20316` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSH_HOSTKEYDATA` | `10317` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_PROTOCOLS_STR` | `10318` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_REDIR_PROTOCOLS_STR` | `10319` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_WS_OPTIONS` | `320` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_CA_CACHE_TIMEOUT` | `321` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_QUICK_EXIT` | `322` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_HAPROXY_CLIENT_IP` | `10323` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SERVER_RESPONSE_TIMEOUT_MS` | `324` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_ECH` | `10325` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_TCP_KEEPCNT` | `326` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_UPLOAD_FLAGS` | `327` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_SSL_SIGNATURE_ALGORITHMS` | `10328` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_LASTENTRY` | `10329` | Easy handle option ID passed to `curl_easy_setopt()` (`CURLoption`). |
| `CURLOPT_POST301` | `161` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURLOPT_SSLKEYPASSWD` | `10026` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURLOPT_FTPAPPEND` | `50` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURLOPT_FTPLISTONLY` | `48` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURLOPT_FTP_SSL` | `119` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURLOPT_SSLCERTPASSWD` | `10026` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURLOPT_KRB4LEVEL` | `10063` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURLOPT_FTP_RESPONSE_TIMEOUT` | `112` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURLOPT_MAIL_RCPT_ALLLOWFAILS` | `290` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_IPRESOLVE_WHATEVER` | `0` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_IPRESOLVE_V4` | `1` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_IPRESOLVE_V6` | `2` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURLOPT_RTSPHEADER` | `10023` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_HTTP_VERSION_NONE` | `0` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_HTTP_VERSION_1_0` | `1` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_HTTP_VERSION_1_1` | `2` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_HTTP_VERSION_2_0` | `3` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_HTTP_VERSION_2TLS` | `4` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_HTTP_VERSION_2_PRIOR_KNOWLEDGE` | `5` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_HTTP_VERSION_3` | `30` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_HTTP_VERSION_3ONLY` | `31` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_HTTP_VERSION_LAST` | `32` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_HTTP_VERSION_2` | `3` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_RTSPREQ_NONE` | `0` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_RTSPREQ_OPTIONS` | `1` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_RTSPREQ_DESCRIBE` | `2` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_RTSPREQ_ANNOUNCE` | `3` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_RTSPREQ_SETUP` | `4` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_RTSPREQ_PLAY` | `5` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_RTSPREQ_PAUSE` | `6` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_RTSPREQ_TEARDOWN` | `7` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_RTSPREQ_GET_PARAMETER` | `8` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_RTSPREQ_SET_PARAMETER` | `9` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_RTSPREQ_RECORD` | `10` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_RTSPREQ_RECEIVE` | `11` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_RTSPREQ_LAST` | `12` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_NETRC_IGNORED` | `0` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_NETRC_OPTIONAL` | `1` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_NETRC_REQUIRED` | `2` | Protocol / version / IP-resolve / HTTP-version / DNS / alias option constant. |
| `CURL_NETRC_LAST` | `3` | Sentinel end value for `CURL_NETRC_*`. |
| `CURL_SSLVERSION_DEFAULT` | `0` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_SSLVERSION_TLSv1` | `1` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_SSLVERSION_SSLv2` | `2` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_SSLVERSION_SSLv3` | `3` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_SSLVERSION_TLSv1_0` | `4` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_SSLVERSION_TLSv1_1` | `5` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_SSLVERSION_TLSv1_2` | `6` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_SSLVERSION_TLSv1_3` | `7` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_SSLVERSION_LAST` | `8` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_SSLVERSION_MAX_NONE` | `0` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_SSLVERSION_MAX_DEFAULT` | `65536` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_SSLVERSION_MAX_TLSv1_0` | `262144` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_SSLVERSION_MAX_TLSv1_1` | `327680` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_SSLVERSION_MAX_TLSv1_2` | `393216` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_SSLVERSION_MAX_TLSv1_3` | `458752` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_SSLVERSION_MAX_LAST` | `524288` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_TLSAUTH_NONE` | `0` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_TLSAUTH_SRP` | `1` | TLS version (`CURLOPT_SSLVERSION`) or TLS auth type constant. |
| `CURL_TLSAUTH_LAST` | `2` | Sentinel end value for `CURL_TLSAUTH_*`. |
| `CURL_REDIR_GET_ALL` | `0` | Redirect POST behavior flag (`CURLOPT_POSTREDIR`) or time condition constant. |
| `CURL_REDIR_POST_301` | `1` | Redirect POST behavior flag (`CURLOPT_POSTREDIR`) or time condition constant. |
| `CURL_REDIR_POST_302` | `2` | Redirect POST behavior flag (`CURLOPT_POSTREDIR`) or time condition constant. |
| `CURL_REDIR_POST_303` | `4` | Redirect POST behavior flag (`CURLOPT_POSTREDIR`) or time condition constant. |
| `CURL_REDIR_POST_ALL` | `7` | Redirect POST behavior flag (`CURLOPT_POSTREDIR`) or time condition constant. |
| `CURL_TIMECOND_NONE` | `0` | Redirect POST behavior flag (`CURLOPT_POSTREDIR`) or time condition constant. |
| `CURL_TIMECOND_IFMODSINCE` | `1` | Redirect POST behavior flag (`CURLOPT_POSTREDIR`) or time condition constant. |
| `CURL_TIMECOND_IFUNMODSINCE` | `2` | Redirect POST behavior flag (`CURLOPT_POSTREDIR`) or time condition constant. |
| `CURL_TIMECOND_LASTMOD` | `3` | Redirect POST behavior flag (`CURLOPT_POSTREDIR`) or time condition constant. |
| `CURL_TIMECOND_LAST` | `4` | Sentinel end value for `curl_TimeCond`. |
| `CURLMIMEOPT_FORMESCAPE` | `1` | MIME option bitmask (`CURLOPT_MIME_OPTIONS`). |
| `CURLFORM_NOTHING` | `0` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_COPYNAME` | `1` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_PTRNAME` | `2` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_NAMELENGTH` | `3` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_COPYCONTENTS` | `4` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_PTRCONTENTS` | `5` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_CONTENTSLENGTH` | `6` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_FILECONTENT` | `7` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_ARRAY` | `8` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_OBSOLETE` | `9` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_FILE` | `10` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_BUFFER` | `11` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_BUFFERPTR` | `12` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_BUFFERLENGTH` | `13` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_CONTENTTYPE` | `14` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_CONTENTHEADER` | `15` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_FILENAME` | `16` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_END` | `17` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_OBSOLETE2` | `18` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_STREAM` | `19` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_CONTENTLEN` | `20` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURLFORM_LASTENTRY` | `21` | Legacy `curl_formadd()` option selector (prefer `curl_mime_*`). |
| `CURL_FORMADD_OK` | `0` | Legacy `curl_formadd()` return code. |
| `CURL_FORMADD_MEMORY` | `1` | Legacy `curl_formadd()` return code. |
| `CURL_FORMADD_OPTION_TWICE` | `2` | Legacy `curl_formadd()` return code. |
| `CURL_FORMADD_NULL` | `3` | Legacy `curl_formadd()` return code. |
| `CURL_FORMADD_UNKNOWN_OPTION` | `4` | Legacy `curl_formadd()` return code. |
| `CURL_FORMADD_INCOMPLETE` | `5` | Legacy `curl_formadd()` return code. |
| `CURL_FORMADD_ILLEGAL_ARRAY` | `6` | Legacy `curl_formadd()` return code. |
| `CURL_FORMADD_DISABLED` | `7` | Legacy `curl_formadd()` return code. |
| `CURL_FORMADD_LAST` | `8` | Legacy `curl_formadd()` return code. |
| `CURLSSLSET_OK` | `0` | TLS backend selection result code (`curl_global_sslset()`). |
| `CURLSSLSET_UNKNOWN_BACKEND` | `1` | TLS backend selection result code (`curl_global_sslset()`). |
| `CURLSSLSET_TOO_LATE` | `2` | TLS backend selection result code (`curl_global_sslset()`). |
| `CURLSSLSET_NO_BACKENDS` | `3` | TLS backend selection result code (`curl_global_sslset()`). |
| `CURLINFO_STRING` | `#100000` | `CURLINFO` type mask bit (`CURLINFO_TYPEMASK` decoding). |
| `CURLINFO_LONG` | `#200000` | `CURLINFO` type mask bit (`CURLINFO_TYPEMASK` decoding). |
| `CURLINFO_DOUBLE` | `#300000` | `CURLINFO` type mask bit (`CURLINFO_TYPEMASK` decoding). |
| `CURLINFO_SLIST` | `#400000` | `CURLINFO` type mask bit (`CURLINFO_TYPEMASK` decoding). |
| `CURLINFO_PTR` | `#400000` | `CURLINFO` type mask bit (`CURLINFO_TYPEMASK` decoding). |
| `CURLINFO_SOCKET` | `#500000` | `CURLINFO` type mask bit (`CURLINFO_TYPEMASK` decoding). |
| `CURLINFO_OFF_T` | `#600000` | `CURLINFO` type mask bit (`CURLINFO_TYPEMASK` decoding). |
| `CURLINFO_MASK` | `1048575` | `CURLINFO` type mask bit (`CURLINFO_TYPEMASK` decoding). |
| `CURLINFO_TYPEMASK` | `#F00000` | `CURLINFO` type mask bit (`CURLINFO_TYPEMASK` decoding). |
| `CURLINFO_NONE` | `0` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_EFFECTIVE_URL` | `#100001` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_RESPONSE_CODE` | `#200002` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_TOTAL_TIME` | `#300003` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_NAMELOOKUP_TIME` | `#300004` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_CONNECT_TIME` | `#300005` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_PRETRANSFER_TIME` | `#300006` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_SIZE_UPLOAD` | `#300007` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_SIZE_UPLOAD_T` | `#600007` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_SIZE_DOWNLOAD` | `#300008` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_SIZE_DOWNLOAD_T` | `#600008` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_SPEED_DOWNLOAD` | `#300009` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_SPEED_DOWNLOAD_T` | `#600009` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_SPEED_UPLOAD` | `#30000A` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_SPEED_UPLOAD_T` | `#60000A` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_HEADER_SIZE` | `#20000B` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_REQUEST_SIZE` | `#20000C` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_SSL_VERIFYRESULT` | `#20000D` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_FILETIME` | `#20000E` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_FILETIME_T` | `#60000E` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_CONTENT_LENGTH_DOWNLOAD` | `#30000F` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_CONTENT_LENGTH_DOWNLOAD_T` | `#60000F` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_CONTENT_LENGTH_UPLOAD` | `#300010` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_CONTENT_LENGTH_UPLOAD_T` | `#600010` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_STARTTRANSFER_TIME` | `#300011` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_CONTENT_TYPE` | `#100012` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_REDIRECT_TIME` | `#300013` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_REDIRECT_COUNT` | `#200014` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_PRIVATE` | `#100015` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_HTTP_CONNECTCODE` | `#200016` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_HTTPAUTH_AVAIL` | `#200017` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_PROXYAUTH_AVAIL` | `#200018` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_OS_ERRNO` | `#200019` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_NUM_CONNECTS` | `#20001A` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_SSL_ENGINES` | `#40001B` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_COOKIELIST` | `#40001C` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_LASTSOCKET` | `#20001D` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_FTP_ENTRY_PATH` | `#10001E` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_REDIRECT_URL` | `#10001F` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_PRIMARY_IP` | `#100020` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_APPCONNECT_TIME` | `#300021` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_CERTINFO` | `#400022` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_CONDITION_UNMET` | `#200023` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_RTSP_SESSION_ID` | `#100024` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_RTSP_CLIENT_CSEQ` | `#200025` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_RTSP_SERVER_CSEQ` | `#200026` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_RTSP_CSEQ_RECV` | `#200027` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_PRIMARY_PORT` | `#200028` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_LOCAL_IP` | `#100029` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_LOCAL_PORT` | `#20002A` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_TLS_SESSION` | `#40002B` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_ACTIVESOCKET` | `#50002C` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_TLS_SSL_PTR` | `#40002D` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_HTTP_VERSION` | `#20002E` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_PROXY_SSL_VERIFYRESULT` | `#20002F` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_PROTOCOL` | `#200030` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_SCHEME` | `#100031` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_TOTAL_TIME_T` | `#600032` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_NAMELOOKUP_TIME_T` | `#600033` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_CONNECT_TIME_T` | `#600034` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_PRETRANSFER_TIME_T` | `#600035` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_STARTTRANSFER_TIME_T` | `#600036` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_REDIRECT_TIME_T` | `#600037` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_APPCONNECT_TIME_T` | `#600038` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_RETRY_AFTER` | `#600039` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_EFFECTIVE_METHOD` | `#10003A` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_PROXY_ERROR` | `#20003B` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_REFERER` | `#10003C` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_CAINFO` | `#10003D` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_CAPATH` | `#10003E` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_XFER_ID` | `#60003F` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_CONN_ID` | `#600040` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_QUEUE_TIME_T` | `#600041` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_USED_PROXY` | `#200042` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_POSTTRANSFER_TIME_T` | `#600043` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_EARLYDATA_SENT_T` | `#600044` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_HTTPAUTH_USED` | `#200045` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_PROXYAUTH_USED` | `#200046` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_LASTONE` | `70` | Transfer metadata selector for `curl_easy_getinfo()`. |
| `CURLINFO_HTTP_CODE` | `#200002` | Alias for `CURLINFO_RESPONSE_CODE`. |
| `CURLCLOSEPOLICY_NONE` | `0` | Legacy connection close policy enum. |
| `CURLCLOSEPOLICY_OLDEST` | `1` | Legacy connection close policy enum. |
| `CURLCLOSEPOLICY_LEAST_RECENTLY_USED` | `2` | Legacy connection close policy enum. |
| `CURLCLOSEPOLICY_LEAST_TRAFFIC` | `3` | Legacy connection close policy enum. |
| `CURLCLOSEPOLICY_SLOWEST` | `4` | Legacy connection close policy enum. |
| `CURLCLOSEPOLICY_CALLBACK` | `5` | Legacy connection close policy enum. |
| `CURLCLOSEPOLICY_LAST` | `6` | Legacy connection close policy enum. |
| `CURL_GLOBAL_SSL` | `1` | Global initialization bitmask for `curl_global_init()` (`CURL_GLOBAL_ALL = 3`). |
| `CURL_GLOBAL_WIN32` | `2` | Global initialization bitmask for `curl_global_init()` (`CURL_GLOBAL_ALL = 3`). |
| `CURL_GLOBAL_ALL` | `3` | Global initialization bitmask for `curl_global_init()` (`CURL_GLOBAL_ALL = 3`). |
| `CURL_GLOBAL_NOTHING` | `0` | Global initialization bitmask for `curl_global_init()` (`CURL_GLOBAL_ALL = 3`). |
| `CURL_GLOBAL_DEFAULT` | `3` | Global initialization bitmask for `curl_global_init()` (`CURL_GLOBAL_ALL = 3`). |
| `CURL_GLOBAL_ACK_EINTR` | `4` | Global initialization bitmask for `curl_global_init()` (`CURL_GLOBAL_ALL = 3`). |
| `CURL_LOCK_DATA_NONE` | `0` | Shared data category for `curl_share_setopt()`. |
| `CURL_LOCK_DATA_SHARE` | `1` | Shared data category for `curl_share_setopt()`. |
| `CURL_LOCK_DATA_COOKIE` | `2` | Shared data category for `curl_share_setopt()`. |
| `CURL_LOCK_DATA_DNS` | `3` | Shared data category for `curl_share_setopt()`. |
| `CURL_LOCK_DATA_SSL_SESSION` | `4` | Shared data category for `curl_share_setopt()`. |
| `CURL_LOCK_DATA_CONNECT` | `5` | Shared data category for `curl_share_setopt()`. |
| `CURL_LOCK_DATA_PSL` | `6` | Shared data category for `curl_share_setopt()`. |
| `CURL_LOCK_DATA_HSTS` | `7` | Shared data category for `curl_share_setopt()`. |
| `CURL_LOCK_DATA_LAST` | `8` | Shared data category for `curl_share_setopt()`. |
| `CURL_LOCK_ACCESS_NONE` | `0` | Share lock access mode passed to lock callback. |
| `CURL_LOCK_ACCESS_SHARED` | `1` | Share lock access mode passed to lock callback. |
| `CURL_LOCK_ACCESS_SINGLE` | `2` | Share lock access mode passed to lock callback. |
| `CURL_LOCK_ACCESS_LAST` | `3` | Share lock access mode passed to lock callback. |
| `CURLSHE_OK` | `0` | Share interface error code (`CURLSHcode`). |
| `CURLSHE_BAD_OPTION` | `1` | Share interface error code (`CURLSHcode`). |
| `CURLSHE_IN_USE` | `2` | Share interface error code (`CURLSHcode`). |
| `CURLSHE_INVALID` | `3` | Share interface error code (`CURLSHcode`). |
| `CURLSHE_NOMEM` | `4` | Share interface error code (`CURLSHcode`). |
| `CURLSHE_NOT_BUILT_IN` | `5` | Share interface error code (`CURLSHcode`). |
| `CURLSHE_LAST` | `6` | Share interface error code (`CURLSHcode`). |
| `CURLSHOPT_NONE` | `0` | Share handle option for `curl_share_setopt()`. |
| `CURLSHOPT_SHARE` | `1` | Share handle option for `curl_share_setopt()`. |
| `CURLSHOPT_UNSHARE` | `2` | Share handle option for `curl_share_setopt()`. |
| `CURLSHOPT_LOCKFUNC` | `3` | Share handle option for `curl_share_setopt()`. |
| `CURLSHOPT_UNLOCKFUNC` | `4` | Share handle option for `curl_share_setopt()`. |
| `CURLSHOPT_USERDATA` | `5` | Share handle option for `curl_share_setopt()`. |
| `CURLSHOPT_LAST` | `6` | Share handle option for `curl_share_setopt()`. |
| `CURLVERSION_FIRST` | `0` | `curl_version_info()` struct age enum. |
| `CURLVERSION_SECOND` | `1` | `curl_version_info()` struct age enum. |
| `CURLVERSION_THIRD` | `2` | `curl_version_info()` struct age enum. |
| `CURLVERSION_FOURTH` | `3` | `curl_version_info()` struct age enum. |
| `CURLVERSION_FIFTH` | `4` | `curl_version_info()` struct age enum. |
| `CURLVERSION_SIXTH` | `5` | `curl_version_info()` struct age enum. |
| `CURLVERSION_SEVENTH` | `6` | `curl_version_info()` struct age enum. |
| `CURLVERSION_EIGHTH` | `7` | `curl_version_info()` struct age enum. |
| `CURLVERSION_NINTH` | `8` | `curl_version_info()` struct age enum. |
| `CURLVERSION_TENTH` | `9` | `curl_version_info()` struct age enum. |
| `CURLVERSION_ELEVENTH` | `10` | `curl_version_info()` struct age enum. |
| `CURLVERSION_TWELFTH` | `11` | `curl_version_info()` struct age enum. |
| `CURLVERSION_LAST` | `12` | `curl_version_info()` struct age enum. |
| `CURLVERSION_NOW` | `11` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_IPV6` | `1` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_KERBEROS4` | `2` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_SSL` | `4` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_LIBZ` | `8` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_NTLM` | `16` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_GSSNEGOTIATE` | `32` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_DEBUG` | `64` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_ASYNCHDNS` | `128` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_SPNEGO` | `256` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_LARGEFILE` | `512` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_IDN` | `1024` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_SSPI` | `2048` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_CONV` | `4096` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_CURLDEBUG` | `8192` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_TLSAUTH_SRP` | `16384` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_NTLM_WB` | `32768` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_HTTP2` | `65536` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_GSSAPI` | `131072` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_KERBEROS5` | `262144` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_UNIX_SOCKETS` | `524288` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_PSL` | `#100000` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_HTTPS_PROXY` | `#200000` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_MULTI_SSL` | `#400000` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_BROTLI` | `#800000` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_ALTSVC` | `#1000000` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_HTTP3` | `#2000000` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_ZSTD` | `#4000000` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_UNICODE` | `#8000000` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_HSTS` | `#10000000` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_GSASL` | `#20000000` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_VERSION_THREADSAFE` | `#40000000` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURLPAUSE_RECV` | `1` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURLPAUSE_RECV_CONT` | `0` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURLPAUSE_SEND` | `4` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURLPAUSE_SEND_CONT` | `0` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURLPAUSE_ALL` | `5` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURLPAUSE_CONT` | `0` | `CURLVERSION_NOW` and `CURL_VERSION_*` feature bitmask flags. |
| `CURL_BLOB_NOCOPY` | `0` | `struct curl_blob` memory ownership flag (`CURLOPT_*_BLOB`). |
| `CURL_BLOB_COPY` | `1` | `struct curl_blob` memory ownership flag (`CURLOPT_*_BLOB`). |
| `CURLM_CALL_MULTI_PERFORM` | `-1` | Multi interface error code (`CURLMcode`, `CURLM_OK = 0`). |
| `CURLM_OK` | `0` | Multi interface error code (`CURLMcode`, `CURLM_OK = 0`). |
| `CURLM_BAD_HANDLE` | `1` | Multi interface error code (`CURLMcode`, `CURLM_OK = 0`). |
| `CURLM_BAD_EASY_HANDLE` | `2` | Multi interface error code (`CURLMcode`, `CURLM_OK = 0`). |
| `CURLM_OUT_OF_MEMORY` | `3` | Multi interface error code (`CURLMcode`, `CURLM_OK = 0`). |
| `CURLM_INTERNAL_ERROR` | `4` | Multi interface error code (`CURLMcode`, `CURLM_OK = 0`). |
| `CURLM_BAD_SOCKET` | `5` | Multi interface error code (`CURLMcode`, `CURLM_OK = 0`). |
| `CURLM_UNKNOWN_OPTION` | `6` | Multi interface error code (`CURLMcode`, `CURLM_OK = 0`). |
| `CURLM_ADDED_ALREADY` | `7` | Multi interface error code (`CURLMcode`, `CURLM_OK = 0`). |
| `CURLM_RECURSIVE_API_CALL` | `8` | Multi interface error code (`CURLMcode`, `CURLM_OK = 0`). |
| `CURLM_WAKEUP_FAILURE` | `9` | Multi interface error code (`CURLMcode`, `CURLM_OK = 0`). |
| `CURLM_BAD_FUNCTION_ARGUMENT` | `10` | Multi interface error code (`CURLMcode`, `CURLM_OK = 0`). |
| `CURLM_ABORTED_BY_CALLBACK` | `11` | Multi interface error code (`CURLMcode`, `CURLM_OK = 0`). |
| `CURLM_UNRECOVERABLE_POLL` | `12` | Multi interface error code (`CURLMcode`, `CURLM_OK = 0`). |
| `CURLM_LAST` | `13` | Multi interface error code (`CURLMcode`, `CURLM_OK = 0`). |
| `CURLM_CALL_MULTI_SOCKET` | `-1` | Legacy `CURLM_*` alias. |
| `CURLPIPE_NOTHING` | `0` | Legacy `CURLM_*` alias. |
| `CURLPIPE_HTTP1` | `1` | Legacy `CURLM_*` alias. |
| `CURLPIPE_MULTIPLEX` | `2` | Legacy `CURLM_*` alias. |
| `CURLMSG_NONE` | `0` | Multi message queue entry type (`CURLMSG_DONE = 1`). |
| `CURLMSG_DONE` | `1` | Multi message queue entry type (`CURLMSG_DONE = 1`). |
| `CURLMSG_LAST` | `2` | Multi message queue entry type (`CURLMSG_DONE = 1`). |
| `CURL_WAIT_POLLIN` | `1` | Multi poll/socket/pipe wait bitmask (`CURL_WAIT_*`, `CURL_POLL_*`, `CURL_CSELECT_*`, `CURLPIPE_*`). |
| `CURL_WAIT_POLLPRI` | `2` | Multi poll/socket/pipe wait bitmask (`CURL_WAIT_*`, `CURL_POLL_*`, `CURL_CSELECT_*`, `CURLPIPE_*`). |
| `CURL_WAIT_POLLOUT` | `4` | Multi poll/socket/pipe wait bitmask (`CURL_WAIT_*`, `CURL_POLL_*`, `CURL_CSELECT_*`, `CURLPIPE_*`). |
| `CURL_POLL_NONE` | `0` | Multi poll/socket/pipe wait bitmask (`CURL_WAIT_*`, `CURL_POLL_*`, `CURL_CSELECT_*`, `CURLPIPE_*`). |
| `CURL_POLL_IN` | `1` | Multi poll/socket/pipe wait bitmask (`CURL_WAIT_*`, `CURL_POLL_*`, `CURL_CSELECT_*`, `CURLPIPE_*`). |
| `CURL_POLL_OUT` | `2` | Multi poll/socket/pipe wait bitmask (`CURL_WAIT_*`, `CURL_POLL_*`, `CURL_CSELECT_*`, `CURLPIPE_*`). |
| `CURL_POLL_INOUT` | `3` | Multi poll/socket/pipe wait bitmask (`CURL_WAIT_*`, `CURL_POLL_*`, `CURL_CSELECT_*`, `CURLPIPE_*`). |
| `CURL_POLL_REMOVE` | `4` | Multi poll/socket/pipe wait bitmask (`CURL_WAIT_*`, `CURL_POLL_*`, `CURL_CSELECT_*`, `CURLPIPE_*`). |
| `CURL_SOCKET_TIMEOUT` | `-1` | Multi poll/socket/pipe wait bitmask (`CURL_WAIT_*`, `CURL_POLL_*`, `CURL_CSELECT_*`, `CURLPIPE_*`). |
| `CURL_CSELECT_IN` | `1` | Multi poll/socket/pipe wait bitmask (`CURL_WAIT_*`, `CURL_POLL_*`, `CURL_CSELECT_*`, `CURLPIPE_*`). |
| `CURL_CSELECT_OUT` | `2` | Multi poll/socket/pipe wait bitmask (`CURL_WAIT_*`, `CURL_POLL_*`, `CURL_CSELECT_*`, `CURLPIPE_*`). |
| `CURL_CSELECT_ERR` | `4` | Multi poll/socket/pipe wait bitmask (`CURL_WAIT_*`, `CURL_POLL_*`, `CURL_CSELECT_*`, `CURLPIPE_*`). |
| `CURLMOPT_SOCKETFUNCTION` | `20001` | Multi handle option ID for `curl_multi_setopt()`. |
| `CURLMOPT_SOCKETDATA` | `10002` | Multi handle option ID for `curl_multi_setopt()`. |
| `CURLMOPT_PIPELINING` | `3` | Multi handle option ID for `curl_multi_setopt()`. |
| `CURLMOPT_TIMERFUNCTION` | `20004` | Multi handle option ID for `curl_multi_setopt()`. |
| `CURLMOPT_TIMERDATA` | `10005` | Multi handle option ID for `curl_multi_setopt()`. |
| `CURLMOPT_MAXCONNECTS` | `6` | Multi handle option ID for `curl_multi_setopt()`. |
| `CURLMOPT_MAX_HOST_CONNECTIONS` | `7` | Multi handle option ID for `curl_multi_setopt()`. |
| `CURLMOPT_MAX_PIPELINE_LENGTH` | `8` | Multi handle option ID for `curl_multi_setopt()`. |
| `CURLMOPT_CONTENT_LENGTH_PENALTY_SIZE` | `30009` | Multi handle option ID for `curl_multi_setopt()`. |
| `CURLMOPT_CHUNK_LENGTH_PENALTY_SIZE` | `30010` | Multi handle option ID for `curl_multi_setopt()`. |
| `CURLMOPT_PIPELINING_SITE_BL` | `10011` | Multi handle option ID for `curl_multi_setopt()`. |
| `CURLMOPT_PIPELINING_SERVER_BL` | `10012` | Multi handle option ID for `curl_multi_setopt()`. |
| `CURLMOPT_MAX_TOTAL_CONNECTIONS` | `13` | Multi handle option ID for `curl_multi_setopt()`. |
| `CURLMOPT_PUSHFUNCTION` | `20014` | Multi handle option ID for `curl_multi_setopt()`. |
| `CURLMOPT_PUSHDATA` | `10015` | Multi handle option ID for `curl_multi_setopt()`. |
| `CURLMOPT_MAX_CONCURRENT_STREAMS` | `16` | Multi handle option ID for `curl_multi_setopt()`. |
| `CURLMOPT_LASTENTRY` | `17` | Multi handle option ID for `curl_multi_setopt()`. |
| `CURL_PUSH_OK` | `0` | HTTP/2 server push callback return code (`CURL_PUSH_*`). |
| `CURL_PUSH_DENY` | `1` | HTTP/2 server push callback return code (`CURL_PUSH_*`). |
| `CURL_PUSH_ERROROUT` | `2` | HTTP/2 server push callback return code (`CURL_PUSH_*`). |
| `CURLUE_OK` | `0` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_BAD_HANDLE` | `1` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_BAD_PARTPOINTER` | `2` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_MALFORMED_INPUT` | `3` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_BAD_PORT_NUMBER` | `4` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_UNSUPPORTED_SCHEME` | `5` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_URLDECODE` | `6` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_OUT_OF_MEMORY` | `7` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_USER_NOT_ALLOWED` | `8` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_UNKNOWN_PART` | `9` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_NO_SCHEME` | `10` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_NO_USER` | `11` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_NO_PASSWORD` | `12` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_NO_OPTIONS` | `13` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_NO_HOST` | `14` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_NO_PORT` | `15` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_NO_QUERY` | `16` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_NO_FRAGMENT` | `17` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_NO_ZONEID` | `18` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_BAD_FILE_URL` | `19` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_BAD_FRAGMENT` | `20` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_BAD_HOSTNAME` | `21` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_BAD_IPV6` | `22` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_BAD_LOGIN` | `23` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_BAD_PASSWORD` | `24` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_BAD_PATH` | `25` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_BAD_QUERY` | `26` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_BAD_SCHEME` | `27` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_BAD_SLASHES` | `28` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_BAD_USER` | `29` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_LACKS_IDN` | `30` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_TOO_LARGE` | `31` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUE_LAST` | `32` | URL API error code (`CURLUcode`, `CURLUE_OK = 0`). |
| `CURLUPART_URL` | `0` | URL component selector for `curl_url_get()` / `curl_url_set()`. |
| `CURLUPART_SCHEME` | `1` | URL component selector for `curl_url_get()` / `curl_url_set()`. |
| `CURLUPART_USER` | `2` | URL component selector for `curl_url_get()` / `curl_url_set()`. |
| `CURLUPART_PASSWORD` | `3` | URL component selector for `curl_url_get()` / `curl_url_set()`. |
| `CURLUPART_OPTIONS` | `4` | URL component selector for `curl_url_get()` / `curl_url_set()`. |
| `CURLUPART_HOST` | `5` | URL component selector for `curl_url_get()` / `curl_url_set()`. |
| `CURLUPART_PORT` | `6` | URL component selector for `curl_url_get()` / `curl_url_set()`. |
| `CURLUPART_PATH` | `7` | URL component selector for `curl_url_get()` / `curl_url_set()`. |
| `CURLUPART_QUERY` | `8` | URL component selector for `curl_url_get()` / `curl_url_set()`. |
| `CURLUPART_FRAGMENT` | `9` | URL component selector for `curl_url_get()` / `curl_url_set()`. |
| `CURLUPART_ZONEID` | `10` | URL component selector for `curl_url_get()` / `curl_url_set()`. |
| `CURLU_DEFAULT_PORT` | `1` | URL API behavior flag bitmask (`curl_url_get()` / `curl_url_set()`). |
| `CURLU_NO_DEFAULT_PORT` | `2` | URL API behavior flag bitmask (`curl_url_get()` / `curl_url_set()`). |
| `CURLU_DEFAULT_SCHEME` | `4` | URL API behavior flag bitmask (`curl_url_get()` / `curl_url_set()`). |
| `CURLU_NON_SUPPORT_SCHEME` | `8` | URL API behavior flag bitmask (`curl_url_get()` / `curl_url_set()`). |
| `CURLU_PATH_AS_IS` | `16` | URL API behavior flag bitmask (`curl_url_get()` / `curl_url_set()`). |
| `CURLU_DISALLOW_USER` | `32` | URL API behavior flag bitmask (`curl_url_get()` / `curl_url_set()`). |
| `CURLU_URLDECODE` | `64` | URL API behavior flag bitmask (`curl_url_get()` / `curl_url_set()`). |
| `CURLU_URLENCODE` | `128` | URL API behavior flag bitmask (`curl_url_get()` / `curl_url_set()`). |
| `CURLU_APPENDQUERY` | `256` | URL API behavior flag bitmask (`curl_url_get()` / `curl_url_set()`). |
| `CURLU_GUESS_SCHEME` | `512` | URL API behavior flag bitmask (`curl_url_get()` / `curl_url_set()`). |
| `CURLU_NO_AUTHORITY` | `1024` | URL API behavior flag bitmask (`curl_url_get()` / `curl_url_set()`). |
| `CURLU_ALLOW_SPACE` | `2048` | URL API behavior flag bitmask (`curl_url_get()` / `curl_url_set()`). |
| `CURLU_PUNYCODE` | `4096` | URL API behavior flag bitmask (`curl_url_get()` / `curl_url_set()`). |
| `CURLU_PUNY2IDN` | `8192` | URL API behavior flag bitmask (`curl_url_get()` / `curl_url_set()`). |
| `CURLU_GET_EMPTY` | `16384` | URL API behavior flag bitmask (`curl_url_get()` / `curl_url_set()`). |
| `CURLU_NO_GUESS_SCHEME` | `32768` | URL API behavior flag bitmask (`curl_url_get()` / `curl_url_set()`). |
| `CURLOT_LONG` | `0` | Option value type returned by `curl_easy_option_*()`. |
| `CURLOT_VALUES` | `1` | Option value type returned by `curl_easy_option_*()`. |
| `CURLOT_OFF_T` | `2` | Option value type returned by `curl_easy_option_*()`. |
| `CURLOT_OBJECT` | `3` | Option value type returned by `curl_easy_option_*()`. |
| `CURLOT_STRING` | `4` | Option value type returned by `curl_easy_option_*()`. |
| `CURLOT_SLIST` | `5` | Option value type returned by `curl_easy_option_*()`. |
| `CURLOT_CBPTR` | `6` | Option value type returned by `curl_easy_option_*()`. |
| `CURLOT_BLOB` | `7` | Option value type returned by `curl_easy_option_*()`. |
| `CURLOT_FUNCTION` | `8` | Option value type returned by `curl_easy_option_*()`. |
| `CURLOT_FLAG_ALIAS` | `1` | Flag indicating the option is an alias of another option. |
| `CURLH_HEADER` | `1` | HTTP header origin bitmask for `curl_easy_header()` / `curl_easy_nextheader()`. |
| `CURLH_TRAILER` | `2` | HTTP header origin bitmask for `curl_easy_header()` / `curl_easy_nextheader()`. |
| `CURLH_CONNECT` | `4` | HTTP header origin bitmask for `curl_easy_header()` / `curl_easy_nextheader()`. |
| `CURLH_1XX` | `8` | HTTP header origin bitmask for `curl_easy_header()` / `curl_easy_nextheader()`. |
| `CURLH_PSEUDO` | `16` | HTTP header origin bitmask for `curl_easy_header()` / `curl_easy_nextheader()`. |
| `CURLHE_OK` | `0` | Header API error code (`CURLHcode`, `CURLHE_OK = 0`). |
| `CURLHE_BADINDEX` | `1` | Header API error code (`CURLHcode`, `CURLHE_OK = 0`). |
| `CURLHE_MISSING` | `2` | Header API error code (`CURLHcode`, `CURLHE_OK = 0`). |
| `CURLHE_NOHEADERS` | `3` | Header API error code (`CURLHcode`, `CURLHE_OK = 0`). |
| `CURLHE_NOREQUEST` | `4` | Header API error code (`CURLHcode`, `CURLHE_OK = 0`). |
| `CURLHE_OUT_OF_MEMORY` | `5` | Header API error code (`CURLHcode`, `CURLHE_OK = 0`). |
| `CURLHE_BAD_ARGUMENT` | `6` | Header API error code (`CURLHcode`, `CURLHE_OK = 0`). |
| `CURLHE_NOT_BUILT_IN` | `7` | Header API error code (`CURLHcode`, `CURLHE_OK = 0`). |
| `CURLWS_TEXT` | `1` | WebSocket frame type/mode flag (`curl_ws_send()` / `curl_ws_recv()`). |
| `CURLWS_BINARY` | `2` | WebSocket frame type/mode flag (`curl_ws_send()` / `curl_ws_recv()`). |
| `CURLWS_CONT` | `4` | WebSocket frame type/mode flag (`curl_ws_send()` / `curl_ws_recv()`). |
| `CURLWS_CLOSE` | `8` | WebSocket frame type/mode flag (`curl_ws_send()` / `curl_ws_recv()`). |
| `CURLWS_PING` | `16` | WebSocket frame type/mode flag (`curl_ws_send()` / `curl_ws_recv()`). |
| `CURLWS_OFFSET` | `32` | WebSocket frame type/mode flag (`curl_ws_send()` / `curl_ws_recv()`). |
| `CURLWS_PONG` | `64` | WebSocket frame type/mode flag (`curl_ws_send()` / `curl_ws_recv()`). |
| `CURLWS_RAW_MODE` | `1` | WebSocket frame type/mode flag (`curl_ws_send()` / `curl_ws_recv()`). |
| `CURLWS_NOAUTOPONG` | `2` | WebSocket frame type/mode flag (`curl_ws_send()` / `curl_ws_recv()`). |
| `CURLOPT_ENCODING` | `10102` | Backward-compatibility alias for another `CURLOPT_*` constant. |
| `CURLOPT_FILE` | `10001` | Backward-compatibility alias for another `CURLOPT_*` constant. |
| `CURLOPT_INFILE` | `10009` | Backward-compatibility alias for another `CURLOPT_*` constant. |
| `CURLOPT_WRITEHEADER` | `10029` | Backward-compatibility alias for another `CURLOPT_*` constant. |
| `CURLOPT_WRITEINFO` | `9999` | Backward-compatibility alias for another `CURLOPT_*` constant. |
| `CURLOPT_CLOSEPOLICY` | `9999` | Backward-compatibility alias for another `CURLOPT_*` constant. |
| `CURLOPT_PROGRESSDATA` | `10057` | Backward-compatibility alias for another `CURLOPT_*` constant. |

## `loader.e`

**Portable shared-library and CA bundle loader** (`namespace eulibcurl_loader`).
Resolves `libcurl.so.4` / `libcurl.dll` and `cacert.pem` without mutating
process-global DLL search state (`SetDllDirectoryW` is never called).

### Routines

#### `load_ext_library`

```euphoria
public function load_ext_library(sequence candidates, sequence display_name)
```

Locate and load a shared library from `<eu_root>/lib/`, `$EUDIR/lib/`,
`./lib/`, or the OS standard loader search path.

Parameters:
- `candidates`: sequence of candidate library filenames in priority order.
- `display_name`: human-readable name for caller diagnostics.

Returns:
Shared library handle (`atom`), or `0` if not found.

#### `find_ext_cacert`

```euphoria
public function find_ext_cacert()
```

Locate a bundled `cacert.pem` CA bundle under `<eu_root>/lib/`,
`$EUDIR/lib/`, or `./lib/`.

Returns:
Path string to `cacert.pem`, or `""` if not present.
