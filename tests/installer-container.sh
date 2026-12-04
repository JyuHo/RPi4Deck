#!/usr/bin/env bash
# Run a full installer pass in an arm64 Debian trixie container.
# Used by the Validate workflow; it downloads the pinned releases.

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

command -v docker >/dev/null 2>&1 || {
    echo "docker is required" >&2
    exit 1
}

docker run --rm -v "$repo_root:/repo" -w /repo debian:trixie@sha256:3cda3ca472ce45507a5109c6a3907093e24d9ae67d55954c9a07a45665dafba2 bash -c '
    set -euo pipefail
    export DEBIAN_FRONTEND=noninteractive

    ./installer/rpi4deck-install install --user root --no-service --skip-bluetooth --yes

    expected="$(wc -l < installer/cores.list)"
    actual="$(find /root/.config/retroarch/cores -maxdepth 1 -name "*_libretro.so" | wc -l)"
    test "$actual" -eq "$expected"

    test -f /root/.config/retroarch/retroarch.cfg
    test -f /root/.emulationstation/es_systems.cfg
    test -f /root/.emulationstation/es_settings.cfg
    test -d /root/roms/snes
    test -d /root/bios

    dpkg-query -W -f="\${Status}" emulationstation-re | grep -q "install ok installed"

    echo "installer integration: $actual cores, ES-RE $(dpkg-query -W -f="\${Version}" emulationstation-re)"
'
