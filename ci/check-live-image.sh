#!/bin/bash
# Inspect the actual ISO, after all live-build and cleanup hooks have run.
set -euo pipefail
export LC_ALL=C
iso=${1:?provide the full ISO path}
work=$(mktemp -d)
root="$work/root.squashfs"
trap 'rm -f "$root" "$work/paths"; rmdir "$work"' EXIT
xorriso -osirrox on -indev "$iso" -extract /live/filesystem.squashfs "$root"
unsquashfs -s "$root"
unsquashfs -cat "$root" var/lib/dpkg/status | python3 ci/check-packages.py > "$(dirname "$iso")/packages.tsv"
unsquashfs -ls "$root" > "$work/paths"
for file in usr/bin/calamares-install-debian etc/calamares/modules/unpackfs.conf \
            usr/share/calamares/branding/aether/show.qml usr/bin/startplasma-wayland \
            usr/bin/waydroid usr/bin/aether-welcome usr/bin/qdbus6 \
            usr/local/bin/aetherfetch usr/share/flatpak/remotes.d/flathub.flatpakrepo \
            usr/lib/aether/scripts/firstlogin.sh usr/lib/aether/scripts/aether-actions.sh; do
  grep -Fxq "squashfs-root/$file" "$work/paths" || { echo "Missing in live root: $file" >&2; exit 1; }
done
echo "Verified AetherOS desktop, installer, runtime packages and startup files."
