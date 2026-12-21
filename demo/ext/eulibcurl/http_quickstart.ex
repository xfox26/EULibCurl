-- =============================================================================
-- http_quickstart.ex - Simple ~10-line Layer 1 HTTP example (EULibCurl)
--
-- Usage:
--   eui demo/ext/eulibcurl/http_quickstart.ex [URL]
-- =============================================================================

include ext/eulibcurl/eulibcurl.e

sequence url = "https://httpbin.org/get"
sequence args = command_line()
if length(args) >= 3 then url = args[3] end if

sequence resp = http_get(url)
if resp[HTTP_OK] then
    printf(1, "HTTP %d (%d bytes)\n%s\n", {resp[HTTP_STATUS], length(resp[HTTP_BODY]), resp[HTTP_BODY]})
else
    printf(1, "Error (%d): %s\n", {resp[HTTP_CURL_CODE], resp[HTTP_ERROR]})
end if
