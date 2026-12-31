<p align="center">
  <img src="favicon.svg" alt="more-dots icon" width="76" height="76" />
</p>

<h1 align="center">more-dots</h1>

<p align="center">
  <em>Personal dotfiles, AI coding agent configs, and Linux workstation automation.</em><br/>
  Zsh, Neovim, Tmux, Ghostty, shared agent rules, and sanitized system backups in one repo.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Shell-Zsh-1F2937?style=flat-square&logo=gnubash&logoColor=white" alt="Zsh" />
  <img src="https://img.shields.io/badge/Editor-Neovim-57A143?style=flat-square&logo=neovim&logoColor=white" alt="Neovim" />
  <img src="https://img.shields.io/badge/Terminal-Ghostty%20%2B%20Tmux-1BB91F?style=flat-square&logo=tmux&logoColor=white" alt="Ghostty and Tmux" />
  <img src="https://img.shields.io/badge/Agents-Antigravity%20%7C%20Claude%20%7C%20Codex%20%7C%20OpenCode-6366F1?style=flat-square" alt="AI Coding Agents" />
  <img src="https://img.shields.io/badge/License-MIT-0EA5E9?style=flat-square" alt="MIT License" />
</p>

<p align="center">
  <a href="#layout">Layout</a> ·
  <a href="#backups--automation">Backups &amp; Automation</a> ·
  <a href="#host-notes">Host Notes</a> ·
  <a href="#license">License</a>
</p>

---

## Layout

| Path | Purpose |
| --- | --- |
| `.zshrc`, `.zshenv`, `.zsh_aliases`, `.profile` | Zsh environment, prompt, and shell aliases |
| `.tmux.conf`, `ghostty/` | Tmux and Ghostty terminal configuration |
| `nvim/`, `.vimrc` | Neovim (LazyVim) and Vim setup |
| `mise/` | Runtime and tool version management (`config.toml`) |
| `agents/`, `AGENTS.md` | Shared global rules (`GLOBAL.md`) and repo instructions |
| `antigravity/`, `claude/`, `codex/`, `opencode/` | Synced AI coding agent configs, skills, and hooks |
| `lmstudio/` | Sanitized LM Studio hardware, Vulkan backend, server, and app configs |
| `scripts/` | Agent backup scripts, cache cleanup, audio/tmux helpers, and system tuning |
| `systemd/user/`, `udev/rules.d/`, `limine` | User timers, T3 Code agent memory caps, NVMe udev rules, and bootloader backup |
| `docs/` | Host-specific workstation setup and tuning notes |

## Backups & Automation

Scripts in [`scripts/`](scripts/) are meant to be run directly or symlinked into `~/scripts`:

- **Agent backups (`*-backup.sh`)**: Sync local `antigravity`, `claude`, `codex`, and `opencode` configs plus shared `agents/GLOBAL.md`, rewriting shared-rule symlinks to portable repo-relative paths and scanning/redacting secrets before committing.
- **Dev cache cleanup**: [`dev-cache-cleanup.sh`](scripts/dev-cache-cleanup.sh) paired with [`systemd/user/dev-cache-cleanup.{service,timer}`](systemd/user/) cleans old `/tmp` files daily, keeps large rebuildable caches on disk behind links in `/tmp`, and prunes `mise`, `uv`, `pip` and stale Rust `target/` dirs weekly.
- **T3 Code agent memory cap**: [`systemd/user/t3code-.scope.d/`](systemd/user/t3code-.scope.d/) limits each agent to 32 GB of RAM and 8 GB of swap. Terminals have no cap.
- **Workstation helpers**: [`tmux_fzf.sh`](scripts/tmux_fzf.sh), [`tmux_garden.sh`](scripts/tmux_garden.sh), [`pr_viewer.sh`](scripts/pr_viewer.sh), [`audio-jack-setup.sh`](scripts/audio-jack-setup.sh), [`lmstudio-strix-halo.sh`](scripts/lmstudio-strix-halo.sh), and [`nvme-luks-io-tuning.sh`](scripts/nvme-luks-io-tuning.sh).

```bash
# Preview an agent backup without copying or committing
./scripts/antigravity-backup.sh --dry-run

# Sync locally without committing or pushing
./scripts/claude-backup.sh --no-commit
```

## Host Notes

- [LM Studio + Qwen4 35B-A3B on AMD Strix Halo (`flux`)](docs/flux-lmstudio-qwen4-strix-halo.md)
- [NVMe + LUKS2 I/O Latency Tuning (`flux`)](docs/flux-nvme-luks-io-tuning.md)

## License

[MIT](LICENSE)
