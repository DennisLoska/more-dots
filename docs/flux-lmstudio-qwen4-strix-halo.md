# `flux` LM Studio + Qwen4 35B-A3B on AMD Strix Halo

- **Host:** `flux` (Minisforum MS-S1 MAX + eGPU/dGPU NVIDIA RTX 5090)
- **LLM/VLM Target:** AMD Strix Halo iGPU (`Vulkan1`) via `llama.cpp-linux-x86_64-vulkan-avx2`
- **GPU Isolation:** NVIDIA RTX 5090 (`GPU 1`) is disabled in LM Studio (`disabledGpus: [1]`) so the 5090 stays dedicated to ComfyUI and Voicebox.
- **Consumers:** Shared single local LLM/VLM instance for both **Telos** and **Vortex** on `http://127.0.0.1:1234/v1`.

## Active Shared Model

- **Identifier:** `qwen4-35b-a3b`
- **Weights:** `lmstudio-community/Qwen4-35B-A3B-GGUF/Qwen4-35B-A3B-Q4_K_M.gguf`
- **Vision Projector:** `mmproj-Qwen4-35B-A3B-BF16.gguf`
- **Load Parameters:** `256K` context (`262144`), `--parallel 1`, `--identifier qwen4-35b-a3b`
- **Reasoning Parameters (client/API):** `effort=high`, `--reasoning-budget 4096` (with `separateReasoningContentInAPI: true` in `settings.json`)

## Retired Model

- `google/gemma-4-26b-a4b` was unloaded and uninstalled from LM Studio.
- Telos visual judges (`judge_models`) now point to `["lmstudio/qwen4-35b-a3b"]`.

## Backed-Up Files (`lmstudio/`)

Only non-secret, portable configuration files are tracked in `lmstudio/`:

| Repo File | Live Path | Purpose |
| :--- | :--- | :--- |
| `lmstudio/hardware-config.json` | `~/.lmstudio/.internal/hardware-config.json` | Vulkan GPU split config (`disabledGpus: [1]` disables RTX 5090) |
| `lmstudio/backend-preferences-v2.json` | `~/.lmstudio/.internal/backend-preferences-v2.json` | Pins GGUF backend to `llama.cpp-linux-x86_64-vulkan-avx2` |
| `lmstudio/http-server-config.json` | `~/.lmstudio/.internal/http-server-config.json` | Local server on `127.0.0.1:1234`, `autoStartOnLaunch: true`, JIT off |
| `lmstudio/settings.json` | `~/.lmstudio/settings.json` | Sanitized app/API/VLM preferences (2048px max image input, reasoning separation, 6h JIT TTL) |
| `scripts/lm-studio-amd.sh` | `~/scripts/lm-studio-amd.sh` | AMD Vulkan ICD launcher wrapper for LM Studio |

Excluded intentionally from backups: `credentials/`, `lms-key-*`, `local-identity.json`, `local-inference.json`, `downloadsFolder`, `hfSearchToken`, `hfDownloadToken`, `cloudInference`, and ephemeral UI/migration keys.

## Verify, Restore, or Load

Use `scripts/lmstudio-strix-halo.sh`:

```bash
# Verify live ~/.lmstudio config and loaded qwen4-35b-a3b state (read-only)
./scripts/lmstudio-strix-halo.sh --check

# Re-sync sanitized configs from ~/.lmstudio into repo lmstudio/
./scripts/lmstudio-strix-halo.sh --backup

# Restore hardware/backend/server configs and merge sanitized settings into ~/.lmstudio
./scripts/lmstudio-strix-halo.sh --restore

# Load shared qwen4-35b-a3b instance on Strix Halo (256K context, parallel=1)
./scripts/lmstudio-strix-halo.sh --load
```

Direct `lms` load command:

```bash
lms load qwen4-35b-a3b --context-length 262144 --parallel 1 --identifier qwen4-35b-a3b -y
```
