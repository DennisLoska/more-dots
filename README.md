# more-dots

Personal dotfiles, Neovim setup, AI coding agent configs, and Linux workstation automation.

## Repository Layout

| Path | Description |
| :--- | :--- |
| `.zshrc`, `.zsh_aliases`, `.profile` | Zsh environment, prompt, and shell aliases |
| `.tmux.conf`, `ghostty/` | Tmux and Ghostty terminal configuration |
| `nvim/`, `.vimrc` | Neovim and Vim configuration |
| `mise/` | Runtime and tool version management (`config.toml`) |
| `agents/`, `AGENTS.md` | Shared global rules and agent instructions |
| `antigravity/`, `claude/`, `codex/`, `opencode/` | Synced AI agent configs, skills, and hooks |
| `lmstudio/` | Sanitized LM Studio hardware, Vulkan backend, server, and app configs |
| `scripts/` | Backup scripts, dev-cache cleanup, audio/tmux helpers, and system tuning |
| `systemd/user/` | User systemd services and timers (weekly dev-cache cleanup) |
| `udev/rules.d/` | System udev rules |
| `limine` | Bootloader configuration backup (`/etc/default/limine`) |
| `docs/` | Host-specific setup and tuning notes |

## Automation & Backups

Scripts in `scripts/` are designed to be symlinked or run from `~/scripts`:

- **Agent config backups** (`*-backup.sh`): Sync local agent setups into this repo with built-in secret scanning (`antigravity`, `claude`, `codex`, `opencode`).
- **Dev cache cleanup** (`dev-cache-cleanup.sh` + `systemd/user/dev-cache-cleanup.{service,timer}`): Prunes `mise`, `uv`, `pip`, stale Rust `target/` dirs, and old `/tmp` scratch files.
- **Workstation helpers**: `tmux_fzf.sh`, `tmux_garden.sh`, `pr_viewer.sh`, `audio-jack-setup.sh`, `lm-studio-amd.sh`, `lmstudio-strix-halo.sh`, `nvme-luks-io-tuning.sh`.

## Host Notes

- [LM Studio + Qwen4 35B-A3B on AMD Strix Halo (`flux`)](docs/flux-lmstudio-qwen4-strix-halo.md)
- [NVMe + LUKS2 I/O Latency Tuning (`flux`)](docs/flux-nvme-luks-io-tuning.md)

## License

[MIT](LICENSE)
