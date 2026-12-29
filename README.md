# LocalLLM

A local AI chat with web search, packaged as a Nix flake. It runs only when you start it.

- [llama.cpp](https://github.com/ggml-org/llama.cpp) runs the models and serves the web UI (Vulkan build)
- [SearXNG](https://github.com/searxng/searxng) searches the web
- [mcp-searxng](https://github.com/ihor-sokoliuk/mcp-searxng) lets the model use SearXNG

## Requirements

- x86_64 Linux with Nix and flakes enabled
- A GPU with working Vulkan drivers (tested on an RTX 3080 with 16 GB of system RAM)
- About 15 GB of free disk space for the default models
- Ports 8080 and 8888 free

## Usage

```bash
# from the repo root
nix run .
```

Open <http://localhost:8080> and pick a model. Each model downloads to `~/.cache/huggingface` the first time you use it. Press Ctrl+C to stop everything and free the RAM and VRAM.

Extra arguments go to `llama-server`:

```bash
nix run . -- -lv 4   # more detailed logs
```

## Models

| Name | Good for | Context |
| --- | --- | --- |
| `qwen3.5-9b` | Web search and general use | 64K |
| `gemma4-12b` | Writing and chat | 16K |

Models are listed in [`models.ini`](models.ini). Each section is one model, and the keys are `llama-server` options without the leading `--`. Restart after editing.

To use a different file without changing the repo:

```bash
AI_MODELS=~/my-models.ini nix run .
```

If you run out of VRAM, lower `ctx-size` first.

## Web search

Search engines and page size limits are set in [`flake.nix`](flake.nix). Some engines block SearXNG with CAPTCHAs or rate limits. To turn one off, set `disabled = true` instead of removing it, because other engines may depend on it.

If a request exceeds the context size, start a new chat or lower `URL_READ_MAX_CHARS`.

## Updating

```bash
nix flake update
```

If an update breaks something, go back to the last committed version:

```bash
git restore flake.lock
```

## Privacy and security

- The models run locally, but search queries go to external search engines, and the sites the model reads see your IP address.
- Both servers listen on `127.0.0.1` only and have no login. Don't expose them to a network as they are.
- Web pages can contain instructions aimed at the model. Be careful about adding tools that can access files or run commands.

## License

The files in this repo are under the [MIT License](LICENSE). The programs and models it downloads have their own licenses.
