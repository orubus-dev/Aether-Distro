"""Check installed packages in the final live root and emit a reproducible inventory."""
import sys

REQUIRED = {
    'linux-image-aether', 'live-boot', 'live-config', 'calamares', 'calamares-settings-debian',
    'plasma-desktop', 'plasma-workspace', 'kwin-wayland', 'sddm', 'network-manager',
    'firmware-linux', 'power-profiles-daemon', 'thermald', 'systemd-zram-generator',
    'gamemode', 'mangohud', 'steam-launcher', 'winetricks', 'wine', 'wine64',
    'flatpak', 'plasma-discover', 'plasma-discover-backend-flatpak', 'python3-pyqt6',
    'qdbus-qt6', 'waydroid', 'lxc', 'python3-gbinder', 'libgbinder',
    'nftables', 'iptables', 'dnsmasq-base', 'iproute2',
}


def check(status):
    packages = {}
    for paragraph in status.split('\n\n'):
        fields = dict(line.split(': ', 1) for line in paragraph.splitlines()
                      if not line.startswith((' ', '\t')) and ': ' in line)
        if fields.get('Status') not in ('install ok installed', 'hold ok installed'):
            continue
        key = fields['Package'], fields['Architecture']
        packages[key] = fields['Version']
    missing = REQUIRED - {name for name, _ in packages}
    if ('wine32', 'i386') not in packages:
        missing.add('wine32:i386')
    if missing:
        raise SystemExit('Missing installed packages in final image: ' + ', '.join(sorted(missing)))
    return packages


if __name__ == '__main__':
    installed = check(sys.stdin.read())
    print('package\tarchitecture\tversion')
    for (name, arch), version in sorted(installed.items()):
        print(name, arch, version, sep='\t')
