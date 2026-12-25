# `flux` NVMe + LUKS2 I/O Latency Tuning

- **Host:** `flux` (Minisforum MS-S1 MAX)
- **Storage:** Kingston OM8TAP42048K1-A00 NVMe + LUKS2 `root` (`dm-0`)
- **Result:** Cut `dm-0` write latency from 571-2,200 ms down to ~9.7 ms (matching `nvme0n1` 1:1)
- **Untouched by design:** `/etc/fstab` and `/boot` (`limine`)

## Persistent Fixes

1. **LUKS2 persistent flags** (`allow-discards`, `no-read-workqueue`, `no-write-workqueue`) stored in the LUKS2 header:
   ```bash
   sudo cryptsetup --allow-discards --perf-no_read_workqueue --perf-no_write_workqueue --persistent refresh root
   ```

2. **Weekly TRIM** via systemd timer:
   ```bash
   sudo systemctl enable --now fstrim.timer
   ```

3. **NVMe I/O scheduler** pinned to `none` via `udev/rules.d/60-nvme-scheduler.rules` (installed at `/etc/udev/rules.d/60-nvme-scheduler.rules`):
   ```udev
   ACTION=="add|change", KERNEL=="nvme[0-9]*", ATTR{queue/scheduler}="none"
   ```

## Verify or Re-apply

Use `scripts/nvme-luks-io-tuning.sh` for idempotent verification and setup:

```bash
# Dry-run check against live host state (no root required)
./scripts/nvme-luks-io-tuning.sh --check

# Re-apply udev rule, LUKS2 persistent flags, and fstrim.timer
sudo ./scripts/nvme-luks-io-tuning.sh --apply
```
