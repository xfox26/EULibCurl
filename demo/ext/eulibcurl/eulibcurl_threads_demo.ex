-- =============================================================================
-- eulibcurl_threads_demo.ex - Native OS-thread HTTP pool demo (EULibCurl)
--
-- Usage:
--   eui demo/ext/eulibcurl/eulibcurl_threads_demo.ex [BASE_URL]
-- =============================================================================

include std/filesys.e
include std/os.e
include std/thread.e
include ext/eulibcurl/eulibcurl.e

sequence args = command_line()
sequence base_url = "https://httpbin.org"
if length(args) >= 3 then
    base_url = args[3]
    if length(base_url) > 0 and base_url[$] = '/' then
        base_url = base_url[1..$-1]
    end if
end if

-- 1. Parallel GET batch across 4 OS threads
sequence urls = {}
for i = 1 to 8 do
    urls = append(urls, sprintf("%s/echo?item=%d", {base_url, i}))
end for

printf(1, "Dispatching %d parallel GET requests via curl_pool_get() ...\n", {length(urls)})
atom t0 = time()
sequence results = curl_pool_get(urls, 4, {{"timeout", 10}})
atom elapsed = time() - t0

integer ok_count = 0
for i = 1 to length(results) do
    if results[i][HTTP_OK] then
        ok_count += 1
    end if
end for
printf(1, "Completed: %d/%d OK in %.2fs\n", {ok_count, length(results), elapsed})

-- 2. Parallel downloads with throttled progress channel and cancel_token
atom prog_ch = chan_create(64)
sequence ctok = cancel_create(15.0)
sequence items = {}
sequence paths = {}
for i = 1 to 3 do
    sequence dst = sprintf("%s%seulibcurl_demo_pool_%d.bin", {current_dir(), SLASH, i})
    paths = append(paths, dst)
    items = append(items, {base_url & "/file", dst})
end for

printf(1, "Downloading %d files with throttled progress_chan ...\n", {length(items)})
sequence dl_res = curl_pool_download(items, 3, {
    {"timeout", 10},
    {"progress_chan", prog_ch},
    {"throttle_ms", 100},
    {"cancel_token", ctok}
})

integer ticks = 0
sequence tr = chan_try_recv(prog_ch)
while tr[1] = CHAN_OK do
    ticks += 1
    tr = chan_try_recv(prog_ch)
end while

for i = 1 to length(dl_res) do
    printf(1, "  File #%d: ok=%d status=%d bytes=%d\n", {
        i, dl_res[i][HTTP_OK], dl_res[i][HTTP_STATUS], dl_res[i][HTTP_BYTES]
    })
    if file_exists(paths[i]) then
        delete_file(paths[i])
    end if
end for
printf(1, "Drained %d throttled progress events.\n", {ticks})

cancel_destroy(ctok)
chan_destroy(prog_ch)
curl:curl_global_cleanup()
