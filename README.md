# more-dots

Here you can find my custom dotfiles and Neovim configuration.

## System Tuning (`flux`)

Host: Minisforum MS-S1 MAX, Kingston OM8TAP42048K1-A00 NVMe + LUKS2 `root` (`limine` bootloader config backed up in `limine`).

### NVMe + LUKS2 I/O Latency Tuning

Fixes a storage I/O bottleneck where `dm-0` write latency spiked to 571-2,200 ms, bringing it down to ~9.7 ms (matching `nvme0n1` 1:1). `/etc/fstab` and `/boot` are intentionally untouched.

1. **LUKS2 persistent flags** (`allow-discards`, `no-read-workqueue`, `no-write-workqueue`) stored in the LUKS2 header:
   ```bash
   sudo cryptsetup --allow-discards --perf-no_read_workqueue --perf-no_write_workqueue --persistent refresh root
   ```
2. **Weekly TRIM** via systemd timer:
   ```bash
   sudo systemctl enable --now fstrim.timer
   ```
3. **NVMe I/O scheduler** set to `none` via `udev/rules.d/60-nvme-scheduler.rules` (installed at `/etc/udev/rules.d/60-nvme-scheduler.rules`):
   ```udev
   ACTION=="add|change", KERNEL=="nvme[0-9]*", ATTR{queue/scheduler}="none"
   ```

Verify or re-apply idempotently with `scripts/nvme-luks-io-tuning.sh`:

```bash
./scripts/nvme-luks-io-tuning.sh --check
sudo ./scripts/nvme-luks-io-tuning.sh --apply
```
