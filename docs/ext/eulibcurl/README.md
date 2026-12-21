# EULibCurl

Official **libcurl** networking extension for **Threaded Euphoria**, providing HTTP/1.1, HTTP/2, TLS (OpenSSL 3.x), zlib compression, WebSockets, MIME, URL API, and native OS-thread worker pools.

## Highlights

- **2-layer "Euphoria style" API:** simple `http_*` helpers (`http_get`, `http_post`, `http_post_json`, `http_download`) plus full Layer 2 (`euLibCurl.ew` covering all 96 C exports, `euLibCurlAsync.ew`, and `euLibCurlThreaded.ew`).
- **True native multithreading:** `curl_pool_get`, `curl_pool_request`, and `curl_pool_download` run dedicated `CURL*` handles across real 1:1 OS threads via `std/thread.e`.
- **Throttled progress & cooperative cancellation:** `progress_chan` throttles intermediate updates (~100 ms, guaranteeing start and completion) and supports `cancel_token`, `cancel_flag`, and `cancel_chan`.
- **Zero-config portable binaries:** self-contained `libcurl.so.4` (Linux) and `libcurl.dll` (Windows) with static OpenSSL 3.x, nghttp2, zlib, and bundled `cacert.pem`.

## Quick Start

```euphoria
include ext/eulibcurl/eulibcurl.e

sequence resp = http_get("https://httpbin.org/get")
if resp[HTTP_OK] then
    printf(1, "HTTP %d (%d bytes)\n%s\n", {resp[HTTP_STATUS], length(resp[HTTP_BODY]), resp[HTTP_BODY]})
else
    printf(1, "Error: %s\n", {resp[HTTP_ERROR]})
end if
```

## Documentation

- [API Reference](./API.md) — Layer 1 (`http_*`) + Layer 2 (`curl_pool_*`, `curl:*`, `curl_async:*`)
- [Threading & Concurrency Guide](./THREADING.md) — Safe usage with `std/thread.e`
- [Demos](../../../demo/ext/eulibcurl/README.md) — Progressive runnable examples
