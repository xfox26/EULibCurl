# Changelog

All notable changes to **EULibCurl** will be documented in this file.

## [0.1.0] - 2026-12-20

### Added & Changed
- **Target platform updated to Threaded Euphoria (`v4.2.0+`):** backwards compatibility with vanilla OpenEuphoria 4.1 is intentionally dropped.
- **Unified Bundle documentation (`docs/ext/eulibcurl/`):**
  - Added `README.md`, `THREADING.md`, and auto-generated `API.md` (157 routines, 1,240 constants across all `.e` and `.ew` modules via `gen_ext_docs.py`).
- **Portable CA fallback (`find_ext_cacert()`):**
  - Enabled automatic fallback to `<eu_root>/lib/cacert.pem` on Linux/Unix across `http.e`, `euLibCurl.ew` (`curl_easy_get_file`), and `euLibCurlAsync.ew` when no readable system CA store is configured.
- **New demos (`demo/ext/eulibcurl/`):**
  - Added `http_quickstart.ex` (~10-line Layer 1 example) and `eulibcurl_threads_demo.ex` (native OS-thread pool + throttled progress + `cancel_token`).
- **CI/CD & 6-architecture release automation (`.github/workflows/`):**
  - Added `ci.yml` running `eui`, `euc`, demos (Linux x64), and `eui.exe` (Windows x64).
  - Added `release.yml` + `scripts/build_libcurl.sh` building self-contained `libcurl 8.15.0` (HTTP/1.1 + HTTP/2 `nghttp2 1.66.0` + `OpenSSL 3.5.0` + `zlib 1.3.1` + WebSockets) + `cacert.pem` for `linux-x64`, `linux-x86`, `linux-arm64`, `linux-arm`, `windows-x64`, and `windows-x86` with `SHA256SUMS.txt`.
  - Updated `THIRD_PARTY_NOTICES.txt`.
- **Reorganized repository layout to `SPEC_BUNDLE.md`:**
  - `include/eulibcurl/` → `include/ext/eulibcurl/`
  - `demo/` → `demo/ext/eulibcurl/` (added English `README.md`)
  - `bin/` → `lib/` (moved `THIRD_PARTY_NOTICES.txt` to repository root)
  - Added canonical `include/ext/eulibcurl/loader.e` (`LOADER_TEMPLATE.e`, no `SetDllDirectoryW`, includes `find_ext_cacert()`).
  - Updated `README.md`, `README.pt-BR.md`, demos, docs, and tests to reference `ext/eulibcurl/*` and Threaded Euphoria.
- **Layer 1 simple API & native multithreaded pools (Phase 2):**
  - Added `include/ext/eulibcurl/http.e` (`namespace curl_http`): `http_request`, `http_get`, `http_post`, `http_post_json`, `http_download`, response accessors (`http_is_ok`, `http_status`, `http_body`, `http_headers`, `http_error`, `http_header`), pure-sequence `HTTP_*` records safe across threads, lazy `output_file` creation, Unix `find_ext_cacert()` fallback, throttled `progress_chan` (`[RISK-011]`), and cooperative cancellation (`cancel_flag`, `cancel_token`, `cancel_chan`).
  - Added `include/ext/eulibcurl/euLibCurlThreaded.ew` (`namespace curl_threaded`): `curl_pool_get`, `curl_pool_request`, `curl_pool_download` using `std/thread.e` worker pools with dedicated `CURL*` handles and per-request fault isolation.
  - Added canonical entry point `include/ext/eulibcurl/eulibcurl.e`.
  - Added `tests/t_eulibcurl_threads.e` integrated into `tests/run_tests.py` (430/430 assertions passed across `eui` and `euc`).
- **Thread-safety hardening (`[RISK-012]`):**
  - Made `curl_global_init()` and `curl_global_init_mem()` thread-safe and idempotent via `std/thread.e` mutex/shared guards.
  - Added `curl_is_global_initialized()`.
  - Restricted `curl_global_cleanup()` to the owning main thread (safe no-op on worker threads).
  - Removed `curl_global_cleanup()` from `curl_async_shutdown()`.
  - Enabled `CURLOPT_NOSIGNAL = 1` by default on non-Windows platforms in `curl_easy_get_file()` and `euLibCurlAsync.ew`.
- **Cross-platform test suite:**
  - Replaced hardcoded Windows `\\` separators with `SLASH` in `tests/t_eulibcurl_async.e` and `demo/ext/eulibcurl/eulibcurl_queue_demo.ex`.
  - Extended `tests/run_tests.py` with `--mode eui|euc|both` and explicit `--eui`/`--euc` flags.
  - Added worker-thread init/cleanup/POST regression test to `tests/t_eulibcurl.e`.

## [1.0.0] - 2026-11-24

### Added
- **Complete OpenEuphoria 4.1+ wrapper (`euLibCurl.ew`, `namespace curl`):**
  - 100% coverage of all **96** exported functions from official **libcurl 8.15.0_5** (`libcurl-x32.dll` / `libcurl-x64.dll`) across Global, Easy, Options/Headers, Slist, Multi, Share, MIME, URL API, WebSockets, HTTP/2 Push, legacy Form/Escape, and `curl_m*printf` families.
  - Typed option dispatch for `C_LONG`, `C_POINTER`, `C_LONGLONG` (`*_LARGE`), and automatic `struct curl_blob` marshaling.
  - Safe `cdecl` callback helper (`curl_callback`) on Windows and isolated per-handle memory tracking (no global leaks/double-frees).
  - Complete `curl_constants.e` (`namespace curl_const`) with **1,127** constants verified 1:1 against `curl_easy_option_next()` (323/323 options).
- **Non-blocking async sub-library (`euLibCurlAsync.ew`, `namespace curl_async`):**
  - Built on `curl_multi_*` with native `ASYNCHDNS` (non-blocking DNS resolution).
  - Real **FIFO concurrency queue (`max_concurrent`)** with `curl_async_set_max_concurrent`, `curl_async_get_max_concurrent`, `curl_async_pending_count`, and `curl_async_running_count`.
  - **On-demand `output_file` creation:** files are opened only when the first data chunk arrives (or created empty on `CURLE_OK` with 0-byte body, excluding `HEAD`), preventing 0-byte ghost files on pre-data errors.
  - Support for streaming to disk, `resume_from`, `multipart/form-data` (`"form"`), pause/resume/cancel, `on_progress`/`on_chunk`/`on_complete` callbacks, automatic Windows native CA store (`CURLSSLOPT_NATIVE_CA`), and cooperative `std/task.e` integration.
- **Demos, Automated Tests, and Bilingual Documentation:**
  - 4 runnable demos (`basic`, `async`, `queue`, `task`).
  - Self-contained local test runner (`tests/run_tests.py`) executing 164 assertions (`66` unit + `98` async integration).
  - Full API reference documentation in **English** (default) and **Portuguese (BR)**.
