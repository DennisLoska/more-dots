#!/usr/bin/env bash
# Periodic safe dev cache cleanup for mise, uv, pip, inactive Rust cargo targets, and stale /tmp scratch.
set -euo pipefail

export PATH="$HOME/.local/share/mise/shims:$HOME/.cargo/bin:/usr/local/bin:/usr/bin:/bin"

echo "[dev-cache-cleanup] Starting at $(date -Is)"
df -h / | tail -n 1

# 1. Mise download cache + unused older tool versions (mise skips running PIDs automatically)
if command -v mise >/dev/null 2>&1; then
  echo "[dev-cache-cleanup] mise cache clear"
  mise cache clear || true
  echo "[dev-cache-cleanup] mise prune --yes"
  mise prune --yes || true
fi

# 2. uv unreferenced package/wheel cache (preserves hardlinked active venv wheels;
# cap lock wait so long-running `uv run` services do not stall the timer for 5m)
if command -v uv >/dev/null 2>&1; then
  echo "[dev-cache-cleanup] uv cache prune"
  UV_LOCK_TIMEOUT=15 uv cache prune || true
fi

# 3. pip download cache
if command -v pip >/dev/null 2>&1; then
  echo "[dev-cache-cleanup] pip cache purge"
  pip cache purge || true
elif command -v python3 >/dev/null 2>&1 && python3 -m pip --version >/dev/null 2>&1; then
  echo "[dev-cache-cleanup] python3 -m pip cache purge"
  python3 -m pip cache purge || true
fi

# 4. Rust Cargo targets under ~/work and ~/.t3/worktrees
if command -v cargo-sweep >/dev/null 2>&1; then
  echo "[dev-cache-cleanup] cargo sweep --time 14"
  for root in "$HOME/work" "$HOME/.t3/worktrees"; do
    [ -d "$root" ] || continue
    cargo sweep --time 14 -r "$root" || true
  done
elif command -v cargo >/dev/null 2>&1; then
  echo "[dev-cache-cleanup] cleaning Rust target/ dirs untouched for >14 days"
  for root in "$HOME/work" "$HOME/.t3/worktrees"; do
    [ -d "$root" ] || continue
    while IFS= read -r -d '' target_dir; do
      manifest="$(dirname "$target_dir")/Cargo.toml"
      [ -f "$manifest" ] || continue
      # Skip if any file inside target/ was modified within the last 14 days
      if [ -z "$(find "$target_dir" -type f -mtime -14 -print -quit 2>/dev/null)" ]; then
        echo "[dev-cache-cleanup] cargo clean --manifest-path $manifest"
        cargo clean --manifest-path "$manifest" || true
      fi
    done < <(find "$root" -maxdepth 4 -type d -name target -print0 2>/dev/null)
  done
fi

# 5. Stale >24h scratch files in RAM-backed /tmp
claude_tmp="/tmp/claude-$(id -u)"
if [ -d "$claude_tmp" ]; then
  echo "[dev-cache-cleanup] pruning >24h files in $claude_tmp"
  find "$claude_tmp" -type f -mmin +1440 -delete 2>/dev/null || true
  find "$claude_tmp" -mindepth 1 -type d -empty -delete 2>/dev/null || true
fi
for d in /tmp/telos-*; do
  [ -d "$d" ] || continue
  if [ -z "$(find "$d" -mmin -1440 -print -quit 2>/dev/null)" ]; then
    find "$d" -type f -delete 2>/dev/null || true
    find "$d" -type l -delete 2>/dev/null || true
    find "$d" -depth -type d -empty -delete 2>/dev/null || true
  fi
done

echo "[dev-cache-cleanup] Done at $(date -Is)"
df -h / | tail -n 1
