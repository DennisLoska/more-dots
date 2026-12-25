#!/usr/bin/env bash
# Idempotent setup and verification for NVMe + LUKS2 I/O tuning on flux
# (Minisforum MS-S1 MAX, Kingston OM8TAP42048K1-A00 NVMe + LUKS2 root).
#
# Applies three persistent fixes (intentionally leaves /etc/fstab and /boot untouched):
#   1. LUKS2 persistent flags: allow-discards, no-read-workqueue, no-write-workqueue
#   2. Weekly TRIM via systemd fstrim.timer
#   3. NVMe I/O scheduler set to "none" via /etc/udev/rules.d/60-nvme-scheduler.rules
#
# Usage:
#   ./scripts/nvme-luks-io-tuning.sh [--check | --apply] [crypt_name]
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
UDEV_SRC="$REPO_ROOT/udev/rules.d/60-nvme-scheduler.rules"
UDEV_DST="/etc/udev/rules.d/60-nvme-scheduler.rules"

MODE="check"
CRYPT_NAME="root"

while [ $# -gt 0 ]; do
  case "$1" in
    --check)
      MODE="check"
      shift
      ;;
    --apply)
      MODE="apply"
      shift
      ;;
    -h|--help)
      echo "Usage: $0 [--check | --apply] [crypt_name]"
      echo "  --check   Verify live tuning state against backed-up config (default, no root required)"
      echo "  --apply   Apply udev rule, LUKS2 persistent flags, and fstrim.timer (requires root)"
      exit 0
      ;;
    *)
      CRYPT_NAME="$1"
      shift
      ;;
  esac
done

check_state() {
  local failures=0

  echo "[nvme-luks-io-tuning] Checking udev rule ($UDEV_DST)"
  if [ -f "$UDEV_DST" ] && cmp -s "$UDEV_SRC" "$UDEV_DST"; then
    echo "  OK: $UDEV_DST matches repo backup"
  else
    echo "  FAIL: $UDEV_DST missing or differs from $UDEV_SRC"
    failures=$((failures + 1))
  fi

  echo "[nvme-luks-io-tuning] Checking NVMe queue scheduler"
  local found_nvme=0
  for sched_file in /sys/block/nvme[0-9]*n[0-9]*/queue/scheduler; do
    [ -r "$sched_file" ] || continue
    found_nvme=1
    local val
    val="$(cat "$sched_file")"
    if [[ "$val" == *"[none]"* ]]; then
      echo "  OK: $sched_file -> $val"
    else
      echo "  FAIL: $sched_file -> $val (expected [none])"
      failures=$((failures + 1))
    fi
  done
  if [ "$found_nvme" -eq 0 ]; then
    echo "  WARN: no NVMe block devices found under /sys/block"
  fi

  echo "[nvme-luks-io-tuning] Checking fstrim.timer"
  local enabled active
  enabled="$(systemctl is-enabled fstrim.timer 2>/dev/null || true)"
  active="$(systemctl is-active fstrim.timer 2>/dev/null || true)"
  if [ "$enabled" = "enabled" ] && [ "$active" = "active" ]; then
    echo "  OK: fstrim.timer is enabled and active"
  else
    echo "  FAIL: fstrim.timer enabled=$enabled active=$active"
    failures=$((failures + 1))
  fi

  echo "[nvme-luks-io-tuning] Checking LUKS2 mapping ($CRYPT_NAME)"
  if [ "$EUID" -eq 0 ] && command -v cryptsetup >/dev/null 2>&1; then
    local status_out
    status_out="$(cryptsetup status "$CRYPT_NAME" 2>&1 || true)"
    for flag in discards no_read_workqueue no_write_workqueue; do
      if grep -qw "$flag" <<<"$status_out"; then
        echo "  OK: LUKS2 flag '$flag' active on $CRYPT_NAME"
      else
        echo "  FAIL: LUKS2 flag '$flag' missing on $CRYPT_NAME"
        failures=$((failures + 1))
      fi
    done
  else
    local dm_dev=""
    if [ -L "/dev/mapper/$CRYPT_NAME" ]; then
      dm_dev="$(basename "$(readlink -f "/dev/mapper/$CRYPT_NAME")")"
    fi
    if [ -n "$dm_dev" ] && [ -r "/sys/block/$dm_dev/queue/discard_max_bytes" ]; then
      local discard_bytes
      discard_bytes="$(cat "/sys/block/$dm_dev/queue/discard_max_bytes")"
      if [ "$discard_bytes" -gt 0 ]; then
        echo "  OK: /sys/block/$dm_dev/queue/discard_max_bytes=$discard_bytes (discards enabled)"
      else
        echo "  FAIL: /sys/block/$dm_dev/queue/discard_max_bytes=0 (discards disabled)"
        failures=$((failures + 1))
      fi
    fi
    echo "  NOTE: run with sudo for full cryptsetup status check (no_read_workqueue, no_write_workqueue)"
  fi

  if [ "$failures" -gt 0 ]; then
    echo "[nvme-luks-io-tuning] FAILED ($failures issue(s))"
    return 1
  fi
  echo "[nvme-luks-io-tuning] All checks passed"
}

apply_state() {
  if [ "$EUID" -ne 0 ]; then
    echo "Error: --apply requires root. Run: sudo $0 --apply $CRYPT_NAME" >&2
    exit 1
  fi

  if [ ! -f "$UDEV_SRC" ]; then
    echo "Error: missing source udev rule at $UDEV_SRC" >&2
    exit 1
  fi

  echo "[nvme-luks-io-tuning] Installing $UDEV_DST"
  if [ ! -f "$UDEV_DST" ] || ! cmp -s "$UDEV_SRC" "$UDEV_DST"; then
    install -Dm644 "$UDEV_SRC" "$UDEV_DST"
    udevadm control --reload-rules
    udevadm trigger --subsystem-match=block --action=change
  else
    echo "  Already up to date"
  fi

  echo "[nvme-luks-io-tuning] Applying persistent LUKS2 flags to $CRYPT_NAME"
  cryptsetup \
    --allow-discards \
    --perf-no_read_workqueue \
    --perf-no_write_workqueue \
    --persistent \
    refresh "$CRYPT_NAME"

  echo "[nvme-luks-io-tuning] Enabling fstrim.timer"
  systemctl enable --now fstrim.timer

  check_state
}

if [ "$MODE" = "apply" ]; then
  apply_state
else
  check_state
fi
