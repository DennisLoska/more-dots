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
- Run agent commands in `bash`, not `zsh`. Never stop `ssh-agent` processes: Git over SSH needs the one behind the SSH `IdentityAgent` setting.
- Restart dev processes by port only (`fuser -k PORT/tcp`), never by process name (`pkill`, `killall`).
- When asked to open a URL for the user to view, use `xdg-open "<url>"` (background, disowned), not an isolated automation browser. Reserve browser automation tools for debugging and testing.

## Temporary Files (`flux`)

- `/tmp` is RAM, not disk, and all agents share it. Each user can use 50 GiB of it. At that limit writes fail with `EDQUOT` / `Disk quota exceeded` although `df` still shows free space: 80% used in `df -h /tmp` means full.
- Prefer disk for temporary files: `mkdir -p ~/.cache/agent-tmp/<task>`, and set `TMPDIR` to it for commands that write a lot. Always use it for repo checkouts, `node_modules`, build output, media, downloads, datasets and archives. If a test refuses a temp folder inside the home folder (flux does), run that test with the default `/tmp`.
- Put linked Git worktrees only in `~/.t3/worktrees/<project>/<name>` or `<repo>/.worktrees/<name>`. Flux refuses the whole nightly backup when a repo has a registered worktree anywhere else. After renaming or moving a repo, run `git worktree repair` and update its Flux manifest entry.
- Use `/tmp` only for small, short-lived files, and for test databases that commit often (default SQLite commits are about 300x slower on this disk).
- Cleanup runs daily at about 04:30 (`dev-cache-cleanup.timer`): files unchanged for 24 hours go from `/tmp`, and for 7 days from `~/.cache/agent-tmp`. Never keep the only copy of anything there. Commit and push work, and put results that must stay in the project.
- Node, Jest, Playwright and Metro caches in `/tmp` are links to `~/.cache/agent-tmp/cache`. Leave the links in place.
- When a task ends, delete its large temporary files by exact path. On `EDQUOT`, move `TMPDIR` to `~/.cache/agent-tmp/<task>` and tell the user. Do not delete files of other tasks.

## Local Workstation Hardware & LM Studio (`flux`)

- Dual GPUs on `flux` (128 GB unified RAM, AMD Ryzen AI Max+ 395):
  - `card0` (`03:00.0`, `Vulkan0`): NVIDIA RTX 5090 (32 GB VRAM), runs ComfyUI and Voicebox.
  - `card1` (`f4:00.0`, `Vulkan1`): AMD Strix Halo Radeon 8060S (~108 GB unified GTT), runs LM Studio LLMs.
- LM Studio runs LLMs 100% on the Strix Halo GPU via the Vulkan backend (`llama.cpp-linux-x86_64-vulkan-avx2@2.90.0` in `~/.lmstudio/.internal/backend-preferences-v2.json`, not ROCm/CUDA) with `disabledGpus: [1]` in `~/.lmstudio/.internal/hardware-config.json` (`--n-gpu-layers 999999 --n-cpu-moe 0`).
- Reloading via `~/.lmstudio/bin/lms load qwen4-35b-a3b --parallel <n> --context-length <ctx> --identifier qwen4-35b-a3b -y` preserves Strix Halo placement; verify with `nvidia-smi` (0 MiB `llama-server`) and `/sys/class/drm/card1/device/gpu_busy_percent`. Measured Strix Halo throughput sweet spot for `qwen4-35b-a3b` vision judging is `--parallel 3 --context-length 65536` paired with `--local-concurrency 3` and a `360s` per-request timeout (captures MoE batching speedup without tripping `180s` timeouts on long thinking traces).
- `Qwen4-35B-A3B` only supports reasoning `'on'` or `'off'` (LM Studio falls back from `'medium'` to `'on'`, generating up to ~6k reasoning tokens per image).
- LM Studio's separate `embeddingworker` tries to allocate on `Vulkan0` (RTX 5090) rather than respecting the LLM Strix Halo `disabledGpus` filter, so `text-embedding-qwen3-embedding-8b` (~10.5 GiB) fails with `unable to allocate Vulkan0 buffer` while ComfyUI + Voicebox occupy RTX 5090 VRAM (use `--gpu off` for CPU or free RTX 5090 VRAM unless LM Studio's daemon is started with `GGML_VK_VISIBLE_DEVICES=1`).
