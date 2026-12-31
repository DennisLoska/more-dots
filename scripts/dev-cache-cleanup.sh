#!/usr/bin/env bash
# Daily cleanup of stale files in RAM-backed /tmp, plus a weekly dev cache cleanup
# (mise, uv, pip, inactive Rust cargo targets).
#
#   dev-cache-cleanup.sh             clean /tmp; clean the dev caches if a week has passed
#   dev-cache-cleanup.sh --tmp-only  clean only the temp folders
#   dev-cache-cleanup.sh --dry-run   list what would go from the temp folders; change nothing
set -euo pipefail

mode=${1:-}
case $mode in
  "" | --tmp-only | --dry-run) ;;
  *) echo "usage: dev-cache-cleanup.sh [--tmp-only|--dry-run]" >&2; exit 2 ;;
esac

export PATH="$HOME/.local/share/mise/shims:$HOME/.cargo/bin:/usr/local/bin:/usr/bin:/bin"

# 1. Files in /tmp that nobody created or changed for 24 hours. /tmp is a tmpfs: its
# files fill RAM and zram, and systemd stops each user at 80% of its size (EDQUOT)
# while df still shows free space.
# - cmM: age by change and modification time only. systemd's own 10-day rule also
#   counts reads, so one search through /tmp keeps everything.
# - The x lines protect what a running program can need without changing it.
#   systemd-tmpfiles itself skips live sockets, locked folders and other mounts.
# Agents put large or longer-lived scratch in ~/.cache/agent-tmp on disk (see
# ~/.config/agents/GLOBAL.md). That folder keeps files for 7 days.
tmp_dir=${DEV_CACHE_TMP_DIR:-/tmp}
disk_tmp_dir=$HOME/.cache/agent-tmp

# Large caches that tools put in the temp folder and can always rebuild. They live on
# disk, with a link in /tmp. Links work for every agent and tool without a setting.
uid=$(id -u)
uid36='' n=$uid
while ((n > 0)); do
  digits=0123456789abcdefghijklmnopqrstuvwxyz
  uid36=${digits:n % 36:1}$uid36
  n=$((n / 36))
done
# Jest names its folder after the user ID in base 36.
disk_caches=(node-compile-cache "jest_$uid36" "playwright-transform-cache-$uid" metro-cache
  "hyperframes-extract-cache-$uid")

link_caches() {
  local name link target
  for name in "${disk_caches[@]}"; do
    link=$tmp_dir/$name target=$disk_tmp_dir/cache/$name
    mkdir -p "$target"
    [[ $(readlink "$link" 2>/dev/null) != "$target" ]] || continue
    # A tool made a real folder first, for example after a restart. Move it aside. The next
    # cleanup deletes it.
    if [[ -e $link || -L $link ]]; then
      mv -T "$link" "$link.old-$(date +%s)" || continue
    fi
    ln -sT "$target" "$link" || true
  done
}
tmp_rules() {
  local name
  for name in '.mount_*' .X11-unix .ICE-unix .XIM-unix .font-unix '.X*-lock' \
    'tmux-*' 'ssh-*' 'codex-daemon-*' 'systemd-private-*'; do
    echo "x $tmp_dir/$name"
  done
  for name in "${disk_caches[@]}"; do
    [[ ! -L $tmp_dir/$name ]] || echo "x $tmp_dir/$name"
  done
  echo "e $tmp_dir - - - cmM:1d"
  echo "e $disk_tmp_dir - - - cmM:7d"
}

if [[ $mode == --dry-run ]]; then
  tmp_rules | systemd-tmpfiles --clean --dry-run - 2>&1 | grep '^Would remove' || true
  exit 0
fi

echo "[dev-cache-cleanup] Starting at $(date -Is)"
mkdir -p -m 700 "$disk_tmp_dir"
echo "[dev-cache-cleanup] pruning files older than 24h in $tmp_dir and 7 days in $disk_tmp_dir"
df -h "$tmp_dir" | tail -n 1
tmp_status=0
tmp_log=$(tmp_rules | systemd-tmpfiles --clean - 2>&1) || tmp_status=$?
# 73: some folders belong to other users, such as the GitHub runners. That is normal.
if [[ $tmp_status -ne 0 && $tmp_status -ne 73 ]]; then
  echo "[dev-cache-cleanup] systemd-tmpfiles failed with $tmp_status" >&2
  tail -n 5 <<<"$tmp_log" >&2
  exit "$tmp_status"
fi
link_caches
df -h "$tmp_dir" | tail -n 1
[[ $mode != --tmp-only ]] || exit 0

# The dev caches are only worth a cleanup once a week. A stamp, not a weekday, so that
# a week with the PC off on that day is not skipped.
state_dir=${XDG_STATE_HOME:-$HOME/.local/state}/dev-cache-cleanup
stamp=$state_dir/last-weekly
mkdir -p "$state_dir"
last=$(cat "$stamp" 2>/dev/null || echo 0)
if (($(date +%s) - last < 6 * 86400 + 43200)); then
  echo "[dev-cache-cleanup] dev caches: cleaned less than a week ago, skipping"
  exit 0
fi
df -h / | tail -n 1

# 2. Mise download cache + unused older tool versions (mise skips running PIDs automatically)
if command -v mise >/dev/null 2>&1; then
  echo "[dev-cache-cleanup] mise cache clear"
  mise cache clear || true
  echo "[dev-cache-cleanup] mise prune --yes"
  mise prune --yes || true
fi

# 3. uv unreferenced package/wheel cache (preserves hardlinked active venv wheels;
# cap lock wait so long-running `uv run` services do not stall the timer for 5m)
if command -v uv >/dev/null 2>&1; then
  echo "[dev-cache-cleanup] uv cache prune"
  UV_LOCK_TIMEOUT=15 uv cache prune || true
fi

# 4. pip download cache
if command -v pip >/dev/null 2>&1; then
  echo "[dev-cache-cleanup] pip cache purge"
  pip cache purge || true
elif command -v python3 >/dev/null 2>&1 && python3 -m pip --version >/dev/null 2>&1; then
  echo "[dev-cache-cleanup] python3 -m pip cache purge"
  python3 -m pip cache purge || true
fi

# 5. Rust Cargo targets under ~/work and ~/.t3/worktrees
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

date +%s >"$stamp"

echo "[dev-cache-cleanup] Done at $(date -Is)"
df -h / | tail -n 1
