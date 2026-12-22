> 🌐 [English](README.md) | **Português (BR)**

# EULibCurl — libcurl para Threaded Euphoria

Extensão oficial de rede **libcurl** para o **[Threaded Euphoria](https://github.com/xfox26/threaded_euphoria)** (32-bit e 64-bit, Linux e Windows), projetada para multithreading nativo 1:1 com carregamento zero-config no padrão do Bundle.

- **Plataformas-alvo:** `linux-x64`, `linux-x86`, `linux-arm64`, `linux-arm`, `windows-x64`, `windows-x86`
- **Escopo v1 do Bundle:** HTTP/1.1, HTTP/2, TLS (OpenSSL 3.x), zlib e `cacert.pem` (HTTP/3 adiado para v1.1+)
- **Cobertura:** 100% dos 96 exports C da `libcurl` (107+ rotinas públicas, `curl_constants.e` e sub-biblioteca assíncrona `curl_multi`)

---

## Camadas da API

| Camada | Módulo | Namespace / Acesso | Descrição |
| :--- | :--- | :--- | :--- |
| **Camada 1 — Simples** | `http.e` | `http_*`, `HTTP_*` (via `eulibcurl.e`) | GET/POST/JSON/download sem boilerplate, defaults seguros e retorno em sequence pura. |
| **Camada 2 — Threaded (Paralela)** | `euLibCurlThreaded.ew` | `curl_pool_*` (via `eulibcurl.e`) | Pools em threads OS reais com `progress_chan` (throttle), cancelamento e isolamento de falhas. |
| **Camada 2 — Async Cooperativo** | `euLibCurlAsync.ew` | `curl_async:*` | `curl_multi` não-bloqueante em thread única, fila FIFO, pause/resume/cancel e `std/task.e`. |
| **Camada 2 — Completa (Baixo Nível)** | `euLibCurl.ew` + `curl_constants.e` | `curl:*` | 100% dos 96 exports C da `libcurl` e 1.139 constantes. |

---

## Documentação

| Documento | Conteúdo |
|---|---|
| **[Documentação do Bundle (`docs/ext/eulibcurl/README.md`)](docs/ext/eulibcurl/README.md)** | Visão geral unificada do Bundle, [`API.md`](docs/ext/eulibcurl/API.md) (166 rotinas, 1.240 constantes) e [`THREADING.md`](docs/ext/eulibcurl/THREADING.md). |
| **[Referência da Biblioteca Principal (`docs/pt-BR/API_EULIBCURL.md`)](docs/pt-BR/API_EULIBCURL.md)** | Wrapper principal (`euLibCurl.ew`, `namespace curl`), 96/96 exports, 5 enums estruturados (`VI_*`, `EOPT_*`, `HDR_*`, `MMSG_*`, `WS_*`), init/cleanup global thread-safe e `curl_constants.e` (`namespace curl_const`). |
| **[Referência da Biblioteca Assíncrona (`docs/pt-BR/API_ASYNC.md`)](docs/pt-BR/API_ASYNC.md)** | Sub-biblioteca `curl_multi` não-bloqueante (`euLibCurlAsync.ew`, `namespace curl_async`), fila FIFO (`max_concurrent`), criação lazy de `output_file`, callbacks e integração cooperativa com `std/task.e`. |
| **[Demos (`demo/ext/eulibcurl/README.md`)](demo/ext/eulibcurl/README.md)** | Exemplos executáveis progressivos. |

---

## Estrutura do Repositório

Segue o layout oficial do ecossistema Threaded Euphoria (`SPEC_BUNDLE.md`):

```text
EULibCurl/
├── eu.cfg                          # -i include (executa direto do clone)
├── LICENSE                         # Licença MIT
├── THIRD_PARTY_NOTICES.txt         # Licenças e checksums SHA-256
├── CHANGELOG.md
├── README.md                       # Guia em inglês (padrão)
├── README.pt-BR.md                 # Guia em português (BR)
├── lib/
│   ├── libcurl-x32.dll             # DLL Win32 pré-compilada (temporária até Fase 5)
│   └── libcurl-x64.dll             # DLL Win64 pré-compilada (temporária até Fase 5)
├── include/
│   └── ext/
│       └── eulibcurl/
│           ├── loader.e            # Loader canônico zero-config + find_ext_cacert()
│           ├── curl_constants.e    # namespace curl_const — 1.127 constantes da libcurl
│           ├── euLibCurl.ew        # namespace curl       — 96/96 exports, init thread-safe
│           └── euLibCurlAsync.ew   # namespace curl_async — curl_multi não-bloqueante
├── demo/
│   └── ext/
│       └── eulibcurl/
│           ├── README.md           # Índice de demos (EN)
│           ├── eulibcurl_basic_demo.ex
│           ├── eulibcurl_async_demo.ex
│           ├── eulibcurl_queue_demo.ex
│           └── eulibcurl_task_demo.ex
├── docs/
│   ├── API_EULIBCURL.md            # Referência core (EN)
│   ├── API_ASYNC.md                # Referência async (EN)
│   ├── ext/eulibcurl/              # Documentação unificada do Bundle (Fases 2–5)
│   └── pt-BR/
│       ├── API_EULIBCURL.md        # Referência core (PT-BR)
│       └── API_ASYNC.md            # Referência async (PT-BR)
└── tests/
    ├── run_tests.py                # Servidor HTTP local e runner (eui/euc)
    ├── t_eulibcurl.e
    └── t_eulibcurl_async.e
```

---

## Requisitos e Uso Rápido

1. **Threaded Euphoria** (`v4.2.0+`, 32-bit ou 64-bit).
2. **Executar direto do clone:**
   ```bash
   git clone https://github.com/xfox26/EULibCurl.git
   cd EULibCurl
   eui demo/ext/eulibcurl/eulibcurl_basic_demo.ex
   ```
   O `eu.cfg` na raiz (`-i include`) e o `include/ext/eulibcurl/loader.e` resolvem bibliotecas na ordem canônica: `<eu_root>/lib/` → `$EUDIR/lib/` → `./lib/` → fallback padrão do SO (sem `SetDllDirectoryW`).

### Camada 1 Simples (`eulibcurl.e` / `http.e`)

```euphoria
include ext/eulibcurl/eulibcurl.e

sequence resp = http_get("https://httpbin.org/get")
if resp[HTTP_OK] then
    printf(1, "HTTP %d (%d bytes)\n%s\n", {resp[HTTP_STATUS], length(resp[HTTP_BODY]), resp[HTTP_BODY]})
else
    printf(1, "Erro (%d): %s\n", {resp[HTTP_CURL_CODE], resp[HTTP_ERROR]})
end if
```

### GET Síncrono (`euLibCurl.ew`)

```euphoria
include ext/eulibcurl/euLibCurl.ew as curl

sequence res = curl:curl_easy_get_file("https://httpbin.org/get")
if res[1] = curl:CURLE_OK then
    printf(1, "Recebidos %d bytes:\n%s\n", {length(res[2]), res[2]})
else
    printf(1, "Erro (%d): %s\n", {res[1], curl:curl_easy_strerror(res[1])})
end if
```

### Requisições Assíncronas (`euLibCurlAsync.ew`)

```euphoria
include std/os.e
include ext/eulibcurl/euLibCurlAsync.ew as async

integer id1 = async:curl_async_get("https://httpbin.org/delay/2")
integer id2 = async:curl_async_download("https://httpbin.org/bytes/65536", "arquivo.bin")

while async:curl_async_is_running(id1) or async:curl_async_is_running(id2) do
    sleep(0.02)
end while

async:curl_async_release(id1)
async:curl_async_release(id2)
async:curl_async_shutdown()
```

---

## Contrato de Thread-Safety

- `curl_global_init()` é **thread-safe e idempotente** (protegido por mutex global via `std/thread.e`).
- `curl_global_cleanup()` executa **somente** na thread principal dona da inicialização; chamadas de worker threads são ignoradas com segurança.
- `curl_async_shutdown()` libera o `curl_multi` e requisições sem chamar `curl_global_cleanup()`.
- `CURLOPT_NOSIGNAL = 1` é ativado por padrão no Linux/Unix nas rotinas de alto nível e assíncronas (`curl_easy_get_file()` e `euLibCurlAsync.ew`).
- Handles `CURL*` e `CURLM*` **não devem** ser compartilhados simultaneamente entre threads OS.
- Sempre crie callbacks C usando **`curl:curl_callback(routine_id(...))`** para manter `{'+', rid}` (`cdecl`) no Windows.

---

## Testes Automatizados

```bash
python3 tests/run_tests.py --mode both --eui /path/to/eui --euc /path/to/euc
```

---

## Licença

Licença MIT — veja [LICENSE](LICENSE) e [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt).
