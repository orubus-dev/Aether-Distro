#!/bin/bash
# Verify the same live kernel, initrd and root filesystem used by the ISO boot menu.
set -euo pipefail
iso=${1:?ISO path required}
accel=${2:?QEMU accelerator required}
: > serial.log
qemu-system-x86_64 -machine pc -m 3072 -smp 2 \
  -accel "$accel" -kernel isopeek/vmlinuz -initrd isopeek/initrd.img \
  -append "boot=live components splash live-config.hostname=aetheros live-config.username=aether live-config.user-default-passwd=aether live-config.locale=en_US.UTF-8 live-config.timezone=Etc/UTC console=ttyS0,115200" \
  -cdrom "$iso" -display none -no-reboot -serial file:serial.log &
vm=$!
finish() {
  kill "$vm" 2>/dev/null || true
  wait "$vm" 2>/dev/null || true
  echo '--- serial head ---'
  head -5 serial.log
  echo '--- serial tail ---'
  tail -30 serial.log
}
trap finish EXIT
trap 'exit 1' INT TERM

# Stop only after both the graphical display manager and the serial login start.
# A kernel banner or early systemd output alone cannot prove a successful live boot.
deadline=$((SECONDS + 900))
ready_since=-1
while (( SECONDS < deadline )); do
  if grep -aiE 'Kernel panic|SQUASHFS error:|Unable to find a medium containing a live file system' serial.log; then
    echo 'Kernel or live filesystem error detected' >&2
    exit 1
  fi
  if grep -aiE 'Failed to start .*lxc-net\.service|algorithm "zstd" not recognised' serial.log; then
    echo 'Container networking or compressed swap failed during live boot' >&2
    exit 1
  fi
  if ! kill -0 "$vm" 2>/dev/null; then
    echo 'QEMU exited before the desktop and login were ready' >&2
    exit 1
  fi
  if grep -aqE 'Linux version 6\.12\.' serial.log &&
     grep -aqE '(Finished|Started) .*lxc-net\.service' serial.log &&
     grep -aqE 'Activated swap .*dev-zram0\.swap' serial.log &&
     grep -aqE 'Started .*sddm\.service|Reached target .*graphical\.target' serial.log &&
     grep -aq 'aetheros login:' serial.log; then
    if (( ready_since < 0 )); then ready_since=$SECONDS; fi
    if (( SECONDS - ready_since >= 5 )); then
      echo 'KERNEL BOOTED: AetherOS 6.12 kernel, live userspace, LXC bridge, zram and display manager ready'
      exit 0
    fi
  fi
  sleep 2
done
echo 'Timed out waiting for the display manager, LXC network, zram and login' >&2
exit 1
