-- =============================================================================
-- eulibcurl.e - Official entry point for the EULibCurl Threaded Euphoria extension
--
-- Progressive disclosure (2-layer API):
--   - Layer 1 (simple): `http_get`, `http_post`, `http_post_json`,
--     `http_download`, `http_request`, and `HTTP_*` constants.
--   - Layer 2 (full/advanced):
--       * `curl_pool_*` (`euLibCurlThreaded.ew` — native OS-thread pools)
--       * `curl:*` (`euLibCurl.ew` — all 96 libcurl C exports + constants)
--       * `curl_async:*` (`euLibCurlAsync.ew` — cooperative single-thread `curl_multi`)
-- =============================================================================

namespace eulibcurl

public include ext/eulibcurl/http.e
public include ext/eulibcurl/euLibCurlThreaded.ew
public include ext/eulibcurl/euLibCurl.ew as curl
public include ext/eulibcurl/euLibCurlAsync.ew as curl_async
