# Runtime support

Model Switchboard treats every local model server as one of three launch modes:

- `adapter`: Model Switchboard knows how to build the server command.
- `command`: the profile owns `START_COMMAND`, optional `STOP_COMMAND`, and readiness.
- `external`: another app owns the server; Model Switchboard probes and routes to it.

This keeps the controller open-ended. If a runtime exposes an OpenAI-compatible endpoint, it can be represented without code changes. If a runtime has no native adapter yet, use `SERVER_BIN` plus `SERVER_ARGS_JSON`, or use `START_COMMAND`.

Profile files may be JSON or declarative `.env` files. `.env` profiles support `KEY=value`, `export KEY=value`, quoted values, blank lines, and comments; they are not sourced as shell scripts. Shell snippets belong only inside explicit `START_COMMAND` and `STOP_COMMAND` values, and run only when those actions are invoked. Prefer JSON profiles for structured values such as `SERVER_ARGS_JSON`.

## Runtime metadata

Every status payload includes:

- `runtime`: canonical runtime id.
- `runtime_label`: display name. `RUNTIME_LABEL` overrides the default. Command profiles can use the launcher program name.
- `runtime_tags`: capabilities and backend traits.
- `launch_mode`: `adapter`, `command`, or `external`.

| Local launch path | Runtime IDs |
| --- | --- |
| Built-in launcher | `llama.cpp`, `mlx`, `rvllm-mlx`, `vllm-mlx`, `ollama`, `vllm`, `sglang`, `tgi`, `llama-cpp-python` |
| Bring a command, binary, or external endpoint | `ddtree-mlx`, `turboquant`, `mlx-vlm`, `mlx-omni-server`, `mlx-openai-server`, `mlx-llm-server`, `mlx-serve`, `mlxengine`, `omlx`, `llamafile`, `koboldcpp`, `tabbyapi`, `exllamav2`, `aphrodite`, `lmdeploy`, `mistral.rs`, `mlc-llm`, `lightllm`, `fastchat`, `openllm`, `nexa`, `transformers`, `tensorrt-llm`, `onnxruntime-genai`, `text-generation-webui` |
| External by default | `ollmlx`, `litellm`, `llama-swap`, `triton`, `lm-studio`, `localai`, `jan`, `external` |
| Custom command | `command` |

See the [runtime catalog](../Sources/ModelSwitchboardControllerCore/RuntimeCatalog+Specs.swift) for exact default `runtime_tags` and the [alias table](../Sources/ModelSwitchboardControllerCore/RuntimeCatalog+Aliases.swift) for accepted alternate IDs. An `adapter` launch mode in status does not guarantee a built-in launcher; named runtimes without one need a command or binary.

For any named runtime above, you can still set `LAUNCH_MODE=external` with a `BASE_URL` when the server is started outside Model Switchboard. Without `LAUNCH_MODE=external`, use `START_COMMAND` or `SERVER_BIN` plus `SERVER_ARGS_JSON` for runtimes that do not have a native command builder yet.

Profiles can add their own tags:

```env
RUNTIME_TAGS="coding long-context q8"
```

## Profile examples

### External endpoint

Use this for LM Studio, Jan, LocalAI, llama-swap, LiteLLM, manually started llama.cpp, or any already-running OpenAI-compatible server.

```env
DISPLAY_NAME="LM Studio Qwen"
RUNTIME=lm-studio
BASE_URL=http://127.0.0.1:1234/v1
REQUEST_MODEL=qwen-local
SERVER_MODEL_ID=qwen-local
HEALTHCHECK_MODE=openai-models
```

For [llama-swap](https://github.com/mostlygeek/llama-swap), point `BASE_URL` at the proxy listen address (often `http://127.0.0.1:8080/v1`). Clients keep one stable endpoint; llama-swap hot-swaps upstream servers from the requested `model` field. Model Switchboard still owns Activate/Stop for *other* managed profiles - treat llama-swap as the external front door when you want request-driven swapping instead of menu-bar exclusive activation.

```env
DISPLAY_NAME="llama-swap"
RUNTIME=llama-swap
BASE_URL=http://127.0.0.1:8080/v1
REQUEST_MODEL=coding
SERVER_MODEL_ID=coding
HEALTHCHECK_MODE=openai-models
LAUNCH_MODE=external
```

### Managed command

Use this for any launcher that needs a shell command.

```env
DISPLAY_NAME="My Runtime"
RUNTIME=command
START_COMMAND='cd /opt/my-runtime && ./serve --host 127.0.0.1 --port 8123'
STOP_COMMAND='curl -fsS -X POST http://127.0.0.1:8123/shutdown || true'
WORKING_DIRECTORY=/opt/my-runtime
BASE_URL=http://127.0.0.1:8123/v1
REQUEST_MODEL=my-local-model
SERVER_MODEL_ID=my-local-model
```

`STOP_COMMAND_ONLY=1` tells the controller not to signal the stored PID after `STOP_COMMAND`.

### Generic binary

Use this when a runtime has an executable but no first-class adapter yet. Arguments are a JSON array so profiles do not need unsafe shell splitting.

```json
{
  "DISPLAY_NAME": "TabbyAPI GPTQ",
  "RUNTIME": "tabbyapi",
  "SERVER_BIN": "/opt/tabbyAPI/start-server",
  "SERVER_ARGS_JSON": ["--host", "127.0.0.1", "--port", "5000", "--model", "/models/model-gptq"],
  "HOST": "127.0.0.1",
  "PORT": "5000",
  "REQUEST_MODEL": "tabby-local",
  "SERVER_MODEL_ID": "tabby-local"
}
```

### vLLM

```json
{
  "DISPLAY_NAME": "Qwen vLLM",
  "RUNTIME": "vllm",
  "MODEL_REPO": "Qwen/Qwen3.5-32B-Instruct",
  "HOST": "127.0.0.1",
  "PORT": "8000",
  "REQUEST_MODEL": "Qwen/Qwen3.5-32B-Instruct",
  "SERVER_MODEL_ID": "Qwen/Qwen3.5-32B-Instruct",
  "SERVER_ARGS_JSON": ["--dtype", "auto", "--max-model-len", "32768"]
}
```

### Ollama

```env
DISPLAY_NAME="Ollama Qwen"
RUNTIME=ollama
HOST=127.0.0.1
PORT=11434
BASE_URL=http://127.0.0.1:11434/v1
REQUEST_MODEL=qwen3.5:32b
SERVER_MODEL_ID=qwen3.5:32b
```

### llama-cpp-python

```env
DISPLAY_NAME="llama-cpp-python GGUF"
RUNTIME=llama-cpp-python
MODEL_PATH=/models/model.gguf
HOST=127.0.0.1
PORT=8080
REQUEST_MODEL=local-gguf
SERVER_MODEL_ID=local-gguf
SERVER_ARGS_JSON='["--n_gpu_layers", "99", "--n_ctx", "32768"]'
```

## Local adapter fields

| Runtime | Binary override | Model fields |
| --- | --- | --- |
| `llama.cpp` | `SERVER_BIN` or `LLAMA_SERVER_BIN` | `MODEL_PATH`, or `MODEL_FILE` with `MODEL_ROOT` |
| `mlx` | `SERVER_BIN` or `MLX_SERVER_BIN` | `MODEL_DIR` or `MODEL_REPO` |
| `rvllm-mlx` | `SERVER_BIN` or `RVLLM_MLX_SERVER_BIN` | `MODEL_DIR` |
| `vllm-mlx` | `SERVER_BIN` or `VLLM_MLX_BIN` | `MODEL_DIR` or `MODEL_REPO` |

The `vllm-mlx` adapter accepts `MAX_TOKENS`, `MAX_REQUEST_TOKENS`, `GPU_MEMORY_UTILIZATION`, `CACHE_MEMORY_PERCENT`, `PREFILL_STEP_SIZE`, `ENABLE_TOOL_CALLS`, and `TOOL_CALL_PARSER`. These fields configure the launcher, not the runtime’s readiness probe.

## Health checks

Default readiness is `openai-models`. It probes `HEALTHCHECK_URL` or `MODEL_LIST_URL` when set, otherwise `<BASE_URL>/models`, and checks for `SERVER_MODEL_ID` or `REQUEST_MODEL`.

Other modes:

- `http-200`: checks the HTTP response without comparing model IDs. Set `HEALTHCHECK_URL` to your runtime’s readiness endpoint.
- `disabled`: skips the readiness probe. Process state can still appear, but does not establish readiness.

## Lifecycle rules

- Managed launches are detached into their own process group.
- Stop first runs `STOP_COMMAND`, when present.
- Unless `STOP_COMMAND_ONLY=1`, Stop signals processes it can attribute to the profile. A listening port alone is not permission to stop a process.
- `stop-all` stops the benchmark worker and managed profiles, then cleans up tracked PIDs. Broad orphan cleanup is not enabled by default.
- Port fallback only claims a listener when the health check matches or the process command contains profile markers.
