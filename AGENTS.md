# AGENTS.md — `EULibCurl`

## Project Overview
- **Package:** `EULibCurl` (Bundle prefix `eu-libcurl`, module path `include/ext/eulibcurl/`) — official extension for the **Threaded Euphoria Bundle**
- **Current Base Commit:** `3a6332d` (vanilla OpenEuphoria 4.1+ wrapper covering `libcurl 8.15.0_5`, 96 exports / 107 public routines, `euLibCurlAsync.ew` `curl_multi`, bundled Windows `bin/libcurl-x{32,64}.dll`, `tests/run_tests.py`)
- **Objective:** Adapt the existing wrapper to **Threaded Euphoria** native 1:1 OS threads, add a simple Layer 1 (`http_*`) API + native multithreaded `euLibCurlThreaded.ew`, migrate to the `SPEC_BUNDLE.md` layout, and add 6-arch CI/CD releases.
- **v1 Scope:** `libcurl` with **HTTP/1.1 + HTTP/2 + TLS (OpenSSL 3.x) + zlib + `cacert.pem`** (defer HTTP/3 `ngtcp2`/`nghttp3` to v1.1+, `[RISK-010]`).
- **Targets:** `linux-x64`, `linux-x86`, `linux-arm64`, `linux-arm`, `windows-x64`, `windows-x86`

## Shared Ecosystem Hub (READ FIRST)
Before starting any phase, read `/home/doug/eu-ecosystem/`:
- `SPEC_BUNDLE.md` — target package layout (`lib/`, `include/ext/eulibcurl/`, `demo/ext/eulibcurl/`, `docs/ext/eulibcurl/`), archive naming (`eu-libcurl-<tag>-<platform>.{tar.gz,zip}`), canonical `linux-arm`
- `SPEC_API_STYLE.md` — mandatory **2-layer API** ("Euphoria style": simple `http_*` top-level + full `euLibCurl.ew`/`euLibCurlAsync.ew`/`euLibCurlThreaded.ew`)
- `LOADER_TEMPLATE.e` — canonical shared-library loader + `find_ext_cacert()` (no `SetDllDirectoryW`, `object env_eudir = getenv("EUDIR")`)
- `DOCS_TEMPLATE.md` & `gen_ext_docs.py` — `--**` Markdown docstrings → `docs/ext/eulibcurl/{README,API,THREADING}.md` (keep existing `docs/` EN/PT-BR intact or cross-linked)
- `CI_MATRIX.md` & `INSIGHTS_SHARED.md` — MinGW `-static-libgcc`, TSan/ASan, WSL2 3.8 GiB RAM limit (`-j2`), and cross-repo lessons:
  - `[EINS-011]`: `std/dll.e` `C_SIZE_T` is 32-bit on Win64 and `C_ULONGLONG` may be missing — use `C_POINTER` on `BITS64` and `C_UINT`/`C_LONGLONG` on `BITS32`
  - `[EINS-012]`: under `euc v4.2.0-threaded.3` + GCC 15 runners, pass `-extra-cflags -std=gnu17` and `-eudir <eu_root> -lib <eu_root>/bin/eu.a`
  - `[EINS-013]`: if writing any C shim DLL on Windows, use native Win32 TLS (`TlsAlloc`/`DllMain`) instead of `_Thread_local` to avoid `libwinpthread-1.dll`, and `pthread_once`/`InitOnceExecuteOnce` for global init
  - `[EINS-014]`: avoid `include std/math.e` in tests/demos while CI targets `euc v4.2.0-threaded.3` (`[BUG-010]`)
- `BUGS_AND_RISKS.md` — track `[RISK-010..012]`

## Rules
- Git identity: `Douglas Pereira <xfox26@gmail.com>`.
- Remote: `https://github.com/xfox26/EULibCurl` — push to `origin` after verified phase commits.
- Execute **one phase at a time** following `/home/doug/eu-ecosystem/prompts/02_eu_libcurl.md`. Inspect existing code and present a concise plan before editing in each phase.
- Always pass `-batch </dev/null` when running Windows `.exe` binaries under WSL2 interop (and relative paths only).
- Cap parallel builds at `-j2` (WSL2 has ~3.8 GiB RAM + 1 GiB swap).
- **Thread-safety invariants (`[RISK-012]`, `[EINS-006]`):**
  - Run `curl_global_init(CURL_GLOBAL_ALL)` exactly once (main thread or protected via `shared_*` + `mutex_*` / `InitOnce`).
  - **Never** call `curl_global_cleanup()` from worker threads or `delete_routine` of cloned objects.
  - Set `CURLOPT_NOSIGNAL = 1` by default on Linux/Unix in high-level and threaded routines.
  - Use `'+'` (`cdecl`) prefix on `define_c_*` and `call_back({'+', rid})` on Windows x86.
  - Never share a `CURL*` or `CURLM*` handle concurrently across threads.
- **Progress throttle (`[RISK-011]`):** cap `progress_chan` sends to ~1 per 100 ms (always guaranteeing 0% and 100%).
- Keep `euLibCurlAsync.ew` working for single-thread/cooperative usage.
- Note: `threaded_euphoria/bundle.json` update is **deferred** until all 6 extensions are released.
- Include `docs/ext/eulibcurl/` and `THIRD_PARTY_NOTICES.txt` in all 6 release archives per `SPEC_BUNDLE.md`.
- Update `/home/doug/eu-ecosystem/STATUS.md`, `ECOSYSTEM_STATE.json`, and `BUGS_AND_RISKS.md` after each milestone.
