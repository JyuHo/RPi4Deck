#!/usr/bin/env bash
# Build the RPi4Deck Armbian image.
#
# Usage: image/build.sh [extra compile.sh options]
#
# Armbian is cloned into Armbian/ when it is not already there. Set ARMBIAN_DIR
# to use another checkout, or ARMBIAN_REF to pick a branch or tag. The default
# is pinned so that an image build is reproducible.
#
# Optional environment variables:
#   RPI4DECK_USER, RPI4DECK_PASSWORD   user created at first boot (default: rpi4deck / rpi4deck)
#   RPI4DECK_ROOT_PASSWORD             root password (default: rpi4deck)
#   RPI4DECK_KERNEL_O3=no              build the kernel with -O2 instead of -O3
#   RPI4DECK_INSTALL_HEADERS=yes       install kernel headers in the image
#   RPI4DECK_VERSION                   version written to the image (default: git describe)
#
# Host requirements: see https://docs.armbian.com/Developer-Guide_Build-Preparation/
# (x86_64 or arm64, Ubuntu 24.04 recommended, or Docker).

set -euo pipefail

image_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_dir="$(dirname "$image_dir")"
armbian_dir="${ARMBIAN_DIR:-$repo_dir/Armbian}"
armbian_ref="${ARMBIAN_REF:-v26.11.0-trunk.151}"
userpatches="$image_dir/userpatches"
output_dir="$image_dir/output"

if [[ ! -x "$armbian_dir/compile.sh" ]]; then
    if [[ -e "$armbian_dir" ]]; then
        echo "error: $armbian_dir exists but does not contain Armbian's compile.sh" >&2
        echo "       remove it, set ARMBIAN_DIR, or clone Armbian there." >&2
        exit 1
    fi
    echo "Armbian not found, cloning into $armbian_dir"
    if [[ -n "$armbian_ref" ]]; then
        git clone --depth 1 --branch "$armbian_ref" https://github.com/armbian/build.git "$armbian_dir"
    else
        git clone --depth 1 https://github.com/armbian/build.git "$armbian_dir"
    fi
fi

# Optional project payloads: the installer and the interface are copied into the
# image only when they are present in this repository.
rm -rf "$userpatches/overlay/installer"
if [[ -f "$repo_dir/installer/rpi4deck-install" ]]; then
    cp -a "$repo_dir/installer" "$userpatches/overlay/installer"
fi

# Version used by the installer and the update menu.
version="${RPI4DECK_VERSION:-$(git -C "$repo_dir" describe --tags --always 2>/dev/null || echo dev)}"
printf '%s\n' "${version#v}" >"$userpatches/overlay/VERSION"

# First login presets: with every answer preset, the first boot asks nothing
# (the console has no keyboard).
cp "$userpatches/firstboot.conf.template" "$userpatches/firstboot.conf"
cat >>"$userpatches/firstboot.conf" <<EOF
PRESET_ROOT_PASSWORD=${RPI4DECK_ROOT_PASSWORD:-rpi4deck}
PRESET_USER_NAME=${RPI4DECK_USER:-rpi4deck}
PRESET_USER_PASSWORD=${RPI4DECK_PASSWORD:-rpi4deck}
EOF

# Optional password marker for the first-login flow.
( umask 077; printf '%s\n' "${RPI4DECK_PASSWORD:-rpi4deck}" >"$userpatches/overlay/rpi4deck/default-password" )

# Armbian reads its userpatches from Armbian/userpatches. Copy them instead of
# using a symlink: a link pointing outside the build tree is not visible when
# Armbian builds inside Docker.
rm -rf "$armbian_dir/userpatches"
cp -a "$userpatches" "$armbian_dir/userpatches"

mkdir -p "$output_dir"

export RPI4DECK_KERNEL_O3="${RPI4DECK_KERNEL_O3:-yes}"
export RPI4DECK_INSTALL_HEADERS="${RPI4DECK_INSTALL_HEADERS:-no}"

cd "$armbian_dir"
./compile.sh rpi4deck "$@"

# Keep the release artefacts next to the image scripts.
if [[ -d "$armbian_dir/output/images" ]]; then
    find "$armbian_dir/output/images" -maxdepth 1 -type f \
        \( -name '*.img' -o -name '*.img.xz' -o -name '*.sha' \) \
        -exec cp -t "$output_dir" {} +
fi

echo "Image artefacts copied to $output_dir"
