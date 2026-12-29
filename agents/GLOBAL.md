---
trigger: always_on
---

# Global Rules

- Never output the emdash character (U+2014) anywhere (chat, code, comments, docs, commit messages). Use a hyphen (-), comma, colon, or period instead.
- After finishing a task, report the result and stop. Never offer explanations, visuals, HTML mockups, or browser previews unless asked.
- Run and verify changed behavior before claiming it works, inspect output for errors, and state anything unverified.
- Never commit or push directly to `main` or `master` unless explicitly instructed in the current session. Work on a feature branch, commit and push there when a task is ready (or open a PR), and only merge to `main` or `master` when asked.
- Never read `.env`, `.env.*` (except `.env.example`), `.zsh_history`, `.ssh/*`, `~/.config/environment.d/*`, or `*secrets.conf`, and never run `printenv`, `env`, secret readers, or `gh secret` / `gh repo delete` / `gh org` destructive commands.
- Never run `sudo` unless explicitly requested in the current session.
- Never run recursive or wildcard `rm` (`rm -rf`, `rm -fr`, `rm -r`, or wildcards in `~/content_library` or media dirs). Delete exact file paths one by one only after listing them.
- Always ask before installing new packages (`npm`, `bun`, `pip`, etc.). Prefer `bun` over `npm`/`yarn`, `rg` over `grep`, and `fd` over `find`.
- Restart dev processes by port only (`fuser -k PORT/tcp`), never by process name (`pkill`, `killall`).
- When asked to open a URL for the user to view, use `xdg-open "<url>"` (background, disowned), not an isolated automation browser. Reserve browser automation tools for debugging and testing.

## Local Workstation Hardware & LM Studio (`flux`)

- Dual GPUs on `flux` (128 GB unified RAM, AMD Ryzen AI Max+ 395):
  - `card0` (`03:00.0`, `Vulkan0`): NVIDIA RTX 5090 (32 GB VRAM), runs ComfyUI and Voicebox.
  - `card1` (`f4:00.0`, `Vulkan1`): AMD Strix Halo Radeon 8060S (~108 GB unified GTT), runs LM Studio LLMs.
- LM Studio runs LLMs 100% on the Strix Halo GPU via the Vulkan backend (`llama.cpp-linux-x86_64-vulkan-avx2@2.90.0` in `~/.lmstudio/.internal/backend-preferences-v2.json`, not ROCm/CUDA) with `disabledGpus: [1]` in `~/.lmstudio/.internal/hardware-config.json` (`--n-gpu-layers 999999 --n-cpu-moe 0`).
- Reloading via `~/.lmstudio/bin/lms load qwen4-35b-a3b --parallel <n> --context-length <ctx> --identifier qwen4-35b-a3b -y` preserves Strix Halo placement; verify with `nvidia-smi` (0 MiB `llama-server`) and `/sys/class/drm/card1/device/gpu_busy_percent`. Measured Strix Halo throughput sweet spot for `qwen4-35b-a3b` vision judging is `--parallel 3 --context-length 65536` paired with `--local-concurrency 3` and a `360s` per-request timeout (captures MoE batching speedup without tripping `180s` timeouts on long thinking traces).
- `Qwen4-35B-A3B` only supports reasoning `'on'` or `'off'` (LM Studio falls back from `'medium'` to `'on'`, generating up to ~6k reasoning tokens per image).
- LM Studio's separate `embeddingworker` tries to allocate on `Vulkan0` (RTX 5090) rather than respecting the LLM Strix Halo `disabledGpus` filter, so `text-embedding-qwen3-embedding-8b` (~10.5 GiB) fails with `unable to allocate Vulkan0 buffer` while ComfyUI + Voicebox occupy RTX 5090 VRAM (use `--gpu off` for CPU or free RTX 5090 VRAM unless LM Studio's daemon is started with `GGML_VK_VISIBLE_DEVICES=1`).
