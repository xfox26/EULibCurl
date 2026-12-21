# EULibCurl Demos

Runnable examples for the **EULibCurl** extension of **Threaded Euphoria**.

Run any demo directly from the repository root (the root `eu.cfg` sets `-i include`):

```bash
eui demo/ext/eulibcurl/http_quickstart.ex
eui demo/ext/eulibcurl/eulibcurl_threads_demo.ex
eui demo/ext/eulibcurl/eulibcurl_basic_demo.ex
eui demo/ext/eulibcurl/eulibcurl_async_demo.ex
eui demo/ext/eulibcurl/eulibcurl_queue_demo.ex
eui demo/ext/eulibcurl/eulibcurl_task_demo.ex
```

| Demo | Description |
| --- | --- |
| `http_quickstart.ex` | Minimal ~10-line Layer 1 `http_get()` example. |
| `eulibcurl_threads_demo.ex` | Parallel `curl_pool_get()` and `curl_pool_download()` across native OS threads with throttled `progress_chan` and `cancel_token`. |
| `eulibcurl_basic_demo.ex` | Inspects `curl_version_info()`, `curl_url*`, synchronous GET with `curl_slist`, `curl_easy_getinfo()`, and `curl_easy_nextheader()`. |
| `eulibcurl_async_demo.ex` | Parallel GET, JSON POST, and disk download with real-time progress without blocking the calling thread (`curl_multi`). |
| `eulibcurl_queue_demo.ex` | Batch download of 100 files using the FIFO concurrency queue (`max_concurrent = 4`). |
| `eulibcurl_task_demo.ex` | Cooperative multitasking using `curl_async_start_task()` and `std/task.e`. |
