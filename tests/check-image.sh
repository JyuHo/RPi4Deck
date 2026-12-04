#!/usr/bin/env bash
# Check the contents of a built Armbian image without booting it.
# Usage: sudo tests/check-image.sh image.img.xz

set -euo pipefail

if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
    echo "run this script with sudo" >&2
    exit 1
fi

image="${1:?usage: check-image.sh image.img.xz}"
[[ -f "$image" ]] || {
    echo "error: $image not found" >&2
    exit 1
}

tmp="$(mktemp -d)"
loop=""
cleanup() {
    if [[ -n "$loop" ]]; then
        losetup -d "$loop" 2>/dev/null || true
    fi
    rm -rf "$tmp"
}
trap cleanup EXIT

xz -dc "$image" >"$tmp/disk.img"

mapfile -t starts < <(sfdisk -d "$tmp/disk.img" | sed -n 's/.*start=[[:space:]]*\([0-9]*\).*/\1/p')
if [[ "${#starts[@]}" -lt 2 ]]; then
    echo "error: expected a boot and a root partition" >&2
    exit 1
fi
offset=$(( starts[1] * 512 ))
loop="$(losetup --find --show --offset "$offset" "$tmp/disk.img")"

check_file() {
    local path="$1"
    if ! debugfs -R "stat $path" "$loop" >/dev/null 2>&1; then
        echo "error: $path is missing from the image" >&2
        exit 1
    fi
}

check_file /usr/local/bin/rpi4deck-install
check_file /usr/local/share/rpi4deck/VERSION
check_file /usr/local/share/rpi4deck/installer/versions.env
check_file /etc/udev/rules.d/70-rpi4deck-wifi-powersave.rules
check_file /etc/systemd/system/rpi4deck-wifi.service

versions="$(debugfs -R 'cat /usr/local/share/rpi4deck/installer/versions.env' "$loop" 2>/dev/null)"
grep -q '^RPI4DECK_CORES_TAG="cores-' <<<"$versions" || {
    echo "error: cores pin missing from the image" >&2
    exit 1
}
grep -q '^RPI4DECK_ES_TAG="v' <<<"$versions" || {
    echo "error: ES-RE pin missing from the image" >&2
    exit 1
}

boot_list="$(debugfs -R 'ls /boot' "$loop" 2>/dev/null)"
config="$(awk '/config-/{print $NF}' <<<"$boot_list" | head -n 1)"
if [[ -z "$config" ]]; then
    echo "error: kernel config not found in /boot" >&2
    exit 1
fi
kernel_config="$(debugfs -R "cat /boot/$config" "$loop" 2>/dev/null)"
for option in CONFIG_SCHED_BORE=y CONFIG_HZ_1000=y CONFIG_LRU_GEN=y CONFIG_TCP_CONG_BBR=y; do
    grep -q "^$option" <<<"$kernel_config" || {
        echo "error: $option missing from $config" >&2
        exit 1
    }
done

echo "image content: ok ($config)"
