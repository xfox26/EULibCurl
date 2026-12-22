> 🌐 **English** | [Português (BR)](README.pt-BR.md)

# EULibCurl — libcurl for Threaded Euphoria

Official **libcurl** networking extension for **[Threaded Euphoria](https://github.com/xfox26/threaded_euphoria)** (32-bit and 64-bit, Linux and Windows), built for native 1:1 OS multithreading with zero-config bundle loading.

- **Targets:** `linux-x64`, `linux-x86`, `linux-arm64`, `linux-arm`, `windows-x64`, `windows-x86`
- **v1 Bundle Scope:** HTTP/1.1, HTTP/2, TLS (OpenSSL 3.x), zlib, and `cacert.pem` (HTTP/3 deferred to v1.1+)
- **Coverage:** 100% of all 96 `libcurl` C exports (107+ public routines + `curl_constants.e` + non-blocking `curl_multi` async sub-library)

---

## API Layers

| Layer | Module | Namespace / Access | Description |
| :--- | :--- | :--- | :--- |
| **Layer 1 — Simple** | `http.e` | `http_*`, `HTTP_*` (via `eulibcurl.e`) | Zero-boilerplate GET/POST/JSON/download with safe defaults and pure-sequence responses. |
| **Layer 2 — Threaded** | `euLibCurlThreaded.ew` | `curl_pool_*` (via `eulibcurl.e`) | Parallel OS-thread worker pools with throttled `progress_chan`, cancellation, and fault isolation. |
| **Layer 2 — Cooperative Async** | `euLibCurlAsync.ew` | `curl_async:*` | Single-thread non-blocking `curl_multi`, FIFO queue, pause/resume/cancel, `std/task.e`. |
| **Layer 2 — Complete Low-Level** | `euLibCurl.ew` + `curl_constants.e` | `curl:*` | Full access to all 96 `libcurl` C exports and 1,139 constants. |

---

## Documentation

| Document | Contents |
|---|---|
| **[Bundle Docs (`docs/ext/eulibcurl/README.md`)](docs/ext/eulibcurl/README.md)** | Unified Bundle overview, auto-generated [`API.md`](docs/ext/eulibcurl/API.md) (166 routines, 1,240 constants), and [`THREADING.md`](docs/ext/eulibcurl/THREADING.md). |
| **[Core Library Reference (`docs/API_EULIBCURL.md`)](docs/API_EULIBCURL.md)** | Core wrapper (`euLibCurl.ew`, `namespace curl`), all 96 exports, 5 structured enums (`VI_*`, `EOPT_*`, `HDR_*`, `MMSG_*`, `WS_*`), thread-safe global init/cleanup, and `curl_constants.e` (`namespace curl_const`). |
| **[Async Sub-Library Reference (`docs/API_ASYNC.md`)](docs/API_ASYNC.md)** | Non-blocking `curl_multi` sub-library (`euLibCurlAsync.ew`, `namespace curl_async`), FIFO concurrency queue (`max_concurrent`), lazy `output_file` creation, callbacks, and cooperative `std/task.e` integration. |
| **[Demos (`demo/ext/eulibcurl/README.md`)](demo/ext/eulibcurl/README.md)** | Progressive runnable examples. |

---

## Repository Layout

Follows the official Threaded Euphoria Bundle layout (`SPEC_BUNDLE.md`):

```text
EULibCurl/
├── eu.cfg                          # -i include (runs directly from a fresh clone)
├── LICENSE                         # MIT License
├── THIRD_PARTY_NOTICES.txt         # Licenses & SHA-256 checksums
├── CHANGELOG.md
├── README.md                       # English guide (default)
├── README.pt-BR.md                 # Portuguese (BR) guide
├── lib/
│   ├── libcurl-x32.dll             # Prebuilt Win32 DLL (temporary until Phase 5 releases)
│   └── libcurl-x64.dll             # Prebuilt Win64 DLL (temporary until Phase 5 releases)
├── include/
│   └── ext/
│       └── eulibcurl/
│           ├── loader.e            # Canonical zero-config loader + find_ext_cacert()
│           ├── curl_constants.e    # namespace curl_const — 1,127 libcurl constants
│           ├── euLibCurl.ew        # namespace curl       — 96/96 exports, thread-safe init
│           └── euLibCurlAsync.ew   # namespace curl_async — non-blocking curl_multi
├── demo/
│   └── ext/
│       └── eulibcurl/
│           ├── README.md           # Demo index (EN)
│           ├── eulibcurl_basic_demo.ex
│           ├── eulibcurl_async_demo.ex
│           ├── eulibcurl_queue_demo.ex
│           └── eulibcurl_task_demo.ex
├── docs/
│   ├── API_EULIBCURL.md            # Core API reference (EN)
│   ├── API_ASYNC.md                # Async API reference (EN)
│   ├── ext/eulibcurl/              # Unified Bundle documentation (Phase 2–5)
│   └── pt-BR/
│       ├── API_EULIBCURL.md        # Core API reference (PT-BR)
│       └── API_ASYNC.md            # Async API reference (PT-BR)
└── tests/
    ├── run_tests.py                # Self-contained local HTTP test server & runner (eui/euc)
    ├── t_eulibcurl.e
    └── t_eulibcurl_async.e
```

---

## Requirements & Quick Start

1. **Threaded Euphoria** (`v4.2.0+`, 32-bit or 64-bit).
2. **Run directly from a clone:**
   ```bash
   git clone https://github.com/xfox26/EULibCurl.git
   cd EULibCurl
   eui demo/ext/eulibcurl/eulibcurl_basic_demo.ex
   ```
   The root `eu.cfg` (`-i include`) and `include/ext/eulibcurl/loader.e` resolve libraries in canonical order: `<eu_root>/lib/` → `$EUDIR/lib/` → `./lib/` → OS standard loader path (without `SetDllDirectoryW`).

### Simple Layer 1 GET (`eulibcurl.e` / `http.e`)

```euphoria
include ext/eulibcurl/eulibcurl.e

sequence resp = http_get("https://httpbin.org/get")
if resp[HTTP_OK] then
    printf(1, "HTTP %d (%d bytes)\n%s\n", {resp[HTTP_STATUS], length(resp[HTTP_BODY]), resp[HTTP_BODY]})
else
    printf(1, "Error (%d): %s\n", {resp[HTTP_CURL_CODE], resp[HTTP_ERROR]})
end if
```

### Synchronous GET (`euLibCurl.ew`)

```euphoria
include ext/eulibcurl/euLibCurl.ew as curl

sequence res = curl:curl_easy_get_file("https://httpbin.org/get")
if res[1] = curl:CURLE_OK then
    printf(1, "Received %d bytes:\n%s\n", {length(res[2]), res[2]})
else
    printf(1, "Error (%d): %s\n", {res[1], curl:curl_easy_strerror(res[1])})
end if
```

### Non-Blocking Async Requests (`euLibCurlAsync.ew`)

```euphoria
include std/os.e
include ext/eulibcurl/euLibCurlAsync.ew as async

integer id1 = async:curl_async_get("https://httpbin.org/delay/2")
integer id2 = async:curl_async_download("https://httpbin.org/bytes/65536", "output.bin")

while async:curl_async_is_running(id1) or async:curl_async_is_running(id2) do
    sleep(0.02)
end while

async:curl_async_release(id1)
async:curl_async_release(id2)
async:curl_async_shutdown()
```

---

## Thread-Safety Contract

- `curl_global_init()` is **thread-safe and idempotent** (protected by a process-global mutex via `std/thread.e`).
- `curl_global_cleanup()` executes **only** on the owning main thread; calls from worker threads are safely ignored.
- `curl_async_shutdown()` cleans up its `curl_multi` handle and requests without calling `curl_global_cleanup()`.
- `CURLOPT_NOSIGNAL = 1` is enabled by default on Linux/Unix in high-level and async routines (`curl_easy_get_file()` and `euLibCurlAsync.ew`).
- Individual `CURL*` easy handles and `CURLM*` multi handles **must not** be shared concurrently across OS threads.
- Always create C callbacks using **`curl:curl_callback(routine_id(...))`** so Windows x86/x64 `cdecl` uses `{'+', rid}`.

---

## Automated Tests

```bash
python3 tests/run_tests.py --mode both --eui /path/to/eui --euc /path/to/euc
```

---

## License

MIT License — see [LICENSE](LICENSE) and [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt).
