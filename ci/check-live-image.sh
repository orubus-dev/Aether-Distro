#!/bin/bash
# Validate the filesystem embedded in the actual image before the QEMU boot.
set -euo pipefail
export LC_ALL=C
iso=${1:?provide the ISO path}
work=$(mktemp -d)
trap 'rm -f "$work/root.squashfs"; rmdir "$work"' EXIT
root="$work/root.squashfs"
xorriso -osirrox on -indev "$iso" -extract /live/filesystem.squashfs "$root"
info=$(unsquashfs -s "$root")
printf '%s\n' "$info"
grep -Eq '^Compression[[:space:]]+xz$' <<<"$info"
grep -Eq '^Block size[[:space:]]+1048576$' <<<"$info"

# Count actual bytes. Keep an oversized but valid image for size comparisons.
size=$(stat -c%s "$iso")
root_size=$(stat -c%s "$root")
target=1000000000
{
  echo "## AetherOS live image"
  echo "ISO size in bytes · $size"
  echo
  echo "SquashFS size in bytes · $root_size"
  echo
  echo "Target in bytes · $target"
  if (( size > target )); then
    echo
    echo "Above target by $((size - target)) bytes. The complete offline image is retained."
  fi
} | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
if (( size > target )); then
  echo "::warning::The full ISO exceeds 1 GB by $((size - target)) bytes."
fi
