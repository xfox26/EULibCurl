-- =============================================================================
-- eulibcurl.e - Official entry point for the EULibCurl Threaded Euphoria extension
-- =============================================================================

--**
-- **Official entrypoint** (`namespace eulibcurl`) for the **EULibCurl** extension.
-- Including `ext/eulibcurl/eulibcurl.e` exposes all API layers in one line:
--
-- | Layer | Module | Namespace / Prefix | Best For |
-- | :--- | :--- | :--- | :--- |
-- | **1. Simple** | `http.e` | unprefixed (`http_*`, `HTTP_*`) | Quick GET/POST/JSON/download in 2–5 lines with safe defaults. |
-- | **2. Threaded (Parallel)** | `euLibCurlThreaded.ew` | unprefixed (`curl_pool_*`) | Parallel batches across real 1:1 OS threads with throttled progress & cancellation. |
-- | **2. Cooperative Async** | `euLibCurlAsync.ew` | `curl_async:*` | Single-thread non-blocking `curl_multi`, FIFO queue, pause/resume, `std/task.e`. |
-- | **2. Complete Low-Level** | `euLibCurl.ew` + `curl_constants.e` | `curl:*` | Full access to all 96 `libcurl` C exports (WebSockets, MIME, Share, URL API, SSL, etc.). |
namespace eulibcurl

public include ext/eulibcurl/http.e
public include ext/eulibcurl/euLibCurlThreaded.ew
public include ext/eulibcurl/euLibCurl.ew as curl
public include ext/eulibcurl/euLibCurlAsync.ew as curl_async
