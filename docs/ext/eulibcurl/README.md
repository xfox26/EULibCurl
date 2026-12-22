# EULibCurl

Official **libcurl** networking extension for **Threaded Euphoria**, providing HTTP/1.1, HTTP/2, TLS (OpenSSL 3.5.0), zlib compression, WebSockets, MIME, URL API, and native OS-thread worker pools.

## API Layers (Progressive Disclosure)

Including `ext/eulibcurl/eulibcurl.e` gives you all layers from one import, or you can include a specific submodule directly:

| Layer | Module | Namespace / Access | When to Use |
| :--- | :--- | :--- | :--- |
| **Layer 1 — Simple** ("Euphoria style") | `http.e` | `http_*`, `HTTP_*` (unprefixed via `eulibcurl.e`) | Quick GET/POST/JSON/downloads in 2–5 lines. Returns pure sequences safe across threads. Safe defaults (`NOSIGNAL=1`, TLS verify, redirects, lazy disk writes). |
| **Layer 2 — Threaded (Parallel)** | `euLibCurlThreaded.ew` | `curl_pool_*` (unprefixed via `eulibcurl.e`) | Parallel batches across real 1:1 OS threads (`std/thread.e`) with throttled `progress_chan`, cooperative cancellation, and fault isolation. |
| **Layer 2 — Cooperative Async** | `euLibCurlAsync.ew` | `curl_async:*` | Single-thread non-blocking `curl_multi` with FIFO queue (`max_concurrent`), pause/resume/cancel, callbacks, and `std/task.e` integration. |
| **Layer 2 — Complete Low-Level** | `euLibCurl.ew` + `curl_constants.e` | `curl:*` | 100% of all 96 `libcurl` C exports (easy, multi, share, MIME, URL API, WebSockets, HTTP/2 Push, SSL options) and 1,139 constants. |
| **Internal Loader** | `loader.e` | `eulibcurl_loader:*` | Zero-config resolution of `libcurl.so.4` / `libcurl.dll` and `cacert.pem` (never calls `SetDllDirectoryW`). |

## Quick Examples by Layer

### 1. Simple (`http.e` via `eulibcurl.e`)

```euphoria
include ext/eulibcurl/eulibcurl.e

sequence resp = http_get("https://httpbin.org/get")
if resp[HTTP_OK] then
    printf(1, "HTTP %d (%d bytes)\n%s\n", {resp[HTTP_STATUS], length(resp[HTTP_BODY]), resp[HTTP_BODY]})
else
    printf(1, "Error (%d): %s\n", {resp[HTTP_CURL_CODE], resp[HTTP_ERROR]})
end if
```

### 2. Native Multithreaded Pool (`euLibCurlThreaded.ew` via `eulibcurl.e`)

```euphoria
include ext/eulibcurl/eulibcurl.e

sequence results = curl_pool_get({
    "https://example.com/a",
    "https://example.com/b",
    "https://example.com/c"
}, 3, {{"timeout", 10}})
```

### 3. Cooperative Single-Thread Async (`euLibCurlAsync.ew`)

```euphoria
include ext/eulibcurl/euLibCurlAsync.ew as async

integer id = async:curl_async_download("https://httpbin.org/bytes/65536", "out.bin")
while async:curl_async_is_running(id) do
    sleep(0.02)
end while
async:curl_async_release(id)
async:curl_async_shutdown()
```

### 4. Complete Low-Level C Wrapper (`euLibCurl.ew`)

```euphoria
include ext/eulibcurl/euLibCurl.ew as curl

atom eh = curl:curl_easy_init()
curl:curl_easy_setopt(eh, curl:CURLOPT_URL, "https://httpbin.org/get")
sequence res = curl:curl_easy_perform_ex(eh)
curl:curl_easy_cleanup(eh)
```

## Highlights

- **Zero-config portable binaries:** self-contained `libcurl.so.4` (Linux) and `libcurl.dll` (Windows) with static OpenSSL 3.5.0, nghttp2 1.66.0, zlib 1.3.1, and bundled `cacert.pem`.
- **Throttled progress & cooperative cancellation:** `progress_chan` caps intermediate updates (~100 ms, guaranteeing start and finish) and supports `cancel_flag`, `cancel_token`, and `cancel_chan`.
- **Pure-sequence responses:** `http_*` and `curl_pool_*` return sequences safe for `chan_send()`, `thread_join()`, and `shared_freeze()`.

## Documentation

- [API Reference](./API.md) — Complete auto-generated reference (all 7 modules, 166 routines, 1,240 constants)
- [Threading & Concurrency Guide](./THREADING.md) — Safe usage with `std/thread.e`
- [Demos](../../../demo/ext/eulibcurl/README.md) — Progressive runnable examples
