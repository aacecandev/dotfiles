# Local LLM with the llama.cpp MoE cache

Run Qwen4-35B-A3B on a GPU that cannot hold it. The MoE experts stay in RAM,
and llama.cpp caches the most used ones in VRAM. The functions live in
`.config/zsh/functions_gpu.zsh`.

## Quick path

```sh
# Once: download the model (30 GB) into the Hugging Face cache
uvx --from huggingface_hub hf download unsloth/Qwen4-35B-A3B-GGUF --include 'UD-IQ4_XS/*'

# Serve it: web UI and OpenAI-compatible API on http://127.0.0.1:8080
qwen4
```

The first run also downloads the pinned llama.cpp build (223 MB) through mise.

## Requirements

- NVIDIA GPU and the CUDA 13 runtime: `ldconfig -p | grep libcudart.so.13`
- About 21 GB of available RAM for `qwen4`, which pins 17 GB of experts. With
  less, llama.cpp picks a slower load mode
- 30 GB of disk, on an SSD: part of the model is read on demand

## Functions

| Function | What it does | Time |
| --- | --- | --- |
| `qwen4 [-m FILE] [llama-server args]` | Serves the model; extra arguments override the defaults | about 20 s to load |
| `llama-moe-tune [-m FILE] [--max-mib N] [--markdown] [--out DIR]` | Measures this machine and recommends a cache size and CPU share | about 6 min |
| `llama-moe-bench [-m FILE] [<cache-mib> [<cpu-share>]]` | Compares real chat speed: no cache, `--moe-cache-fit`, and optionally fixed values | about 30 s per configuration |

Close games and other GPU programs before you measure.

| Variable | Default | Effect |
| --- | --- | --- |
| `LLAMA_THREADS` | `8` | CPU threads; use the number of physical performance cores |
| `LLAMA_ARG_PORT` | `8080` | Port for `qwen4`; `qwen4 --port <n>` takes precedence |
| `LLAMA_MODEL` | newest `UD-IQ4_XS` in the Hugging Face cache | Same as `-m FILE`, for every call |

## Another model

Pass `-m` as the first argument of any of the three functions:

```sh
llama-moe-tune -m ~/models/other-moe-00001-of-00002.gguf
llama-moe-bench -m ~/models/other-moe-00001-of-00002.gguf 4096 0.5
```

It must be a MoE model: a dense model has no experts to cache. Its experts
should fit in the available RAM. Otherwise they are read from disk and
generation is much slower.

## Parameters

| Parameter | Meaning |
| --- | --- |
| `-m FILE` | Model file; must be the first argument. llama.cpp finds the other parts |
| `-c 32768` | Context size in tokens; a larger one takes VRAM from the cache |
| `-t 8` | CPU threads |
| `--port 8080` | Port of the server; without it this llama.cpp build uses 9931 |
| `--lazy-mode on` | Reads the 11 GB embedding table from disk row by row instead of keeping it in RAM |
| `--moe-cache-fit` | Sizes the cache from the free VRAM at startup and picks the load mode and batch sizes |
| `-cmoe` | Keeps all MoE experts in RAM |
| `-ngl 99` | Puts every layer, except those experts, on the GPU |
| `--fit off` | Stops llama.cpp from changing these arguments to fit VRAM |
| `--moe-cache-mib N` | Fixed cache size in MiB |
| `--moe-cache-cpu-share F` | Share (0 to 1) of the cache misses that the CPU computes instead of uploading |

## Reference results

RTX 5080 (16 GB, 10.5 GB free), 32K context, generation speed of three answers:

| Configuration | Tokens/s |
| --- | --- |
| No MoE cache | 49 / 49 / 49 |
| `--moe-cache-mib 6080 --moe-cache-cpu-share 0` | 44 / 82 / 90 |
| `--moe-cache-fit` | 139 / 144 / 138 |

`qwen4` uses `--moe-cache-fit` because it was the fastest and adapts to the
VRAM that is free. A fixed cache loads faster (2 s instead of 18 s) and does
not pin RAM.

The tuner recommends the largest cache that leaves 512 MiB of VRAM free. That
was too tight here: with 6592 MiB the server started and then stopped with
`CUDA error: out of memory` during generation. Use about 500 MiB less than
the recommended value, and check it with `llama-moe-bench`.

## Updating llama.cpp

Renovate does not track this version. Change both in the same commit:

1. `_LLAMA_CPP_VERSION` in `.config/zsh/functions_gpu.zsh`.
2. `.local/lib/moe-cache-tune.py`, from `scripts/moe-cache-tune.py` at the same
   tag. Keep the header and licence, and update its version.

Then run `llama-moe-tune` and `llama-moe-bench`.

Reference:
[MoE cache](https://github.com/ggml-org/llama.cpp/blob/b13866/docs/moe-cache.md).
