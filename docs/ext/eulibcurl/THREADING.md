# EULibCurl — Threading & Concurrency Guide

## Thread-Safety Contract

- **Global initialization:** `curl_global_init()` and `curl_global_init_mem()` are idempotent and protected by a process-global mutex (`std/thread.e`). High-level routines (`http_*`, `curl_pool_*`, `curl_easy_get_file()`, `curl_async_init()`) call it automatically.
- **Global cleanup:** `curl_global_cleanup()` executes **only** on the owning main thread; calls from worker threads are safe no-ops. `curl_async_shutdown()` never calls `curl_global_cleanup()`.
- **Signals on Linux/Unix:** `CURLOPT_NOSIGNAL = 1` is enabled by default in `http_*`, `curl_pool_*`, `curl_easy_get_file()`, and `euLibCurlAsync.ew` to prevent `SIGALRM` crashes during concurrent DNS/timeouts.
- **Handle isolation:** Never share a `CURL*` easy handle or `CURLM*` multi handle concurrently across OS threads. Use `http_*` / `curl_pool_*` (dedicated handle per request) or create one `CURL*` per worker.
- **Pure-sequence responses:** `http_*` and `curl_pool_*` return pure sequences (`HTTP_*` constants), safe for `chan_send()`, `thread_join()`, and `shared_freeze()` with no `std/map.e` handle collisions.

## Recommended Patterns with `std/thread.e`

### Parallel Downloads with Throttled Progress & Cancellation

```euphoria
include std/thread.e
include ext/eulibcurl/eulibcurl.e

atom prog_ch = chan_create(64)
sequence ctok = cancel_create(10.0)

sequence items = {
    {"https://httpbin.org/bytes/4096", "a.bin"},
    {"https://httpbin.org/bytes/4096", "b.bin"}
}
sequence results = curl_pool_download(items, 2, {
    {"progress_chan", prog_ch},
    {"throttle_ms", 100},
    {"cancel_token", ctok}
})

cancel_destroy(ctok)
chan_destroy(prog_ch)
```

## Platform Notes

- **Linux (`linux-x64`, `linux-x86`, `linux-arm64`, `linux-arm`):** loads `libcurl.so.4` via `loader.e`, sets `CURLOPT_NOSIGNAL = 1`, and falls back to `<eu_root>/lib/cacert.pem` when no readable system CA store is configured.
- **Windows (`windows-x64`, `windows-x86`):** loads `libcurl.dll` via `loader.e` (no `SetDllDirectoryW`), enables `CURLSSLOPT_NATIVE_CA` automatically, and wraps C callbacks with `{'+', rid}` via `curl_callback()`.
