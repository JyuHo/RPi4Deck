#!/usr/bin/env bash
# Build one libretro core from cores/cores.json for arm64.
#
# Usage: cores/build/build-core.sh <core-name>
#
# The script is meant for an arm64 host (the GitHub Actions arm64 runner) and
# writes a release archive and its SHA256 to cores/dist/.

set -euo pipefail

name="${1:?usage: build-core.sh <core-name>}"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cores_dir="$(dirname "$script_dir")"
manifest="$cores_dir/cores.json"
dist="$cores_dir/dist"

if [[ ! -f "$manifest" ]]; then
    echo "error: missing $manifest" >&2
    exit 1
fi

field() {
    jq -r --arg name "$name" ".cores[] | select(.name == \$name) | $1 // empty" "$manifest"
}

repo="$(field '.repo')"
build="$(field '.build')"
[[ -n "$build" ]] || build="make"

if [[ -z "$repo" ]]; then
    echo "error: core '$name' not found in $manifest" >&2
    exit 1
fi

work_root="${RUNNER_TEMP:-/tmp}/rpi4deck-cores"
work="$work_root/$name"

rm -rf "$work"
mkdir -p "$work_root"
echo "==> $name: cloning $repo"
git clone --depth 1 --recurse-submodules --shallow-submodules "$repo" "$work"

# Keep the binaries compatible with the Cortex-A72 of the Raspberry Pi 4 even
# when the runner is a newer Armv9 machine.
export CFLAGS="${CORE_CFLAGS:--O3 -mcpu=cortex-a72 -pipe}"
export CXXFLAGS="${CORE_CXXFLAGS:-$CFLAGS}"

configure="$(field '.configure')"
makefile_override="$(field '.makefile')"
mapfile -t make_args < <(jq -r --arg name "$name" '.cores[] | select(.name == $name) | .make_args[]?' "$manifest")
mapfile -t cmake_args < <(jq -r --arg name "$name" '.cores[] | select(.name == $name) | .cmake_args[]?' "$manifest")

has_platform=0
for arg in "${make_args[@]}"; do
    [[ "$arg" == platform=* ]] && has_platform=1
done
if [[ "$has_platform" -eq 0 ]]; then
    make_args+=("platform=unix")
fi

find_makefile() {
    local candidate
    for candidate in Makefile libretro/Makefile src/frontend/libretro/Makefile; do
        if [[ -f "$work/$candidate" ]]; then
            printf '%s\n' "$work/$candidate"
            return 0
        fi
    done

    find "$work" -type f \( -name Makefile -o -name Makefile.libretro \) \
        -not -path '*/.git/*' \
        -not -path '*/libretro-common/*' \
        -not -path '*/deps/*' \
        -not -path '*/tools/*' \
        -not -path '*/test*/*' \
        -not -path '*/samples/*' \
        -print 2>/dev/null | while IFS= read -r file; do
        if grep -qE '(^|[[:space:]])platform[[:space:]]*[?:+]?=' "$file"; then
            printf '%s\n' "$file"
            break
        fi
    done | head -n 1
}

if [[ -n "$configure" ]]; then
    echo "==> $name: $configure"
    (cd "$work" && bash -c "$configure")
fi

if [[ "$build" == "cmake" ]]; then
    echo "==> $name: cmake build"
    cmake -S "$work" -B "$work/build" -G Ninja \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_C_FLAGS="$CFLAGS" \
        -DCMAKE_CXX_FLAGS="$CXXFLAGS" \
        "${cmake_args[@]}"
    cmake --build "$work/build" -j"$(nproc)"
else
    if [[ -n "$makefile_override" ]]; then
        makefile="$work/$makefile_override"
    else
        makefile="$(find_makefile)"
    fi
    if [[ -z "$makefile" || ! -f "$makefile" ]]; then
        echo "error: no libretro Makefile found for $name" >&2
        exit 1
    fi
    make_dir="$(dirname "$makefile")"
    make_file="$(basename "$makefile")"
    echo "==> $name: make -C $make_dir -f $make_file ${make_args[*]}"
    make -C "$make_dir" -f "$make_file" -j"$(nproc)" "${make_args[@]}"
fi

mapfile -t cores < <(find "$work" -type f -name '*_libretro.so' -not -path '*/.git/*' | sort)
if [[ "${#cores[@]}" -eq 0 ]]; then
    mapfile -t cores < <(find "$work" -type f -name '*.so' -not -path '*/.git/*' \
        -not -path '*/libretro-common/*' -not -path '*/deps/*' | sort)
fi
if [[ "${#cores[@]}" -eq 0 ]]; then
    echo "error: no .so produced for $name" >&2
    exit 1
fi

stage="$dist/$name"
rm -rf "$stage"
mkdir -p "$stage"
for core in "${cores[@]}"; do
    grep -q 'ARM aarch64' <<< "$(file "$core")" || {
        echo "error: $core is not an arm64 binary" >&2
        exit 1
    }
    if command -v readelf >/dev/null 2>&1; then
        grep -q 'Machine:.*AArch64' <<< "$(readelf -h "$core")" || {
            echo "error: $core is not an AArch64 ELF" >&2
            exit 1
        }
    fi
    if command -v ldd >/dev/null 2>&1; then
        ldd_output="$(ldd "$core" 2>&1 || true)"
        if grep -q 'not found' <<< "$ldd_output"; then
            echo "error: $core has missing shared libraries" >&2
            printf '%s\n' "$ldd_output" >&2
            exit 1
        fi
    fi
    cp "$core" "$stage/"
    strip --strip-unneeded "$stage/$(basename "$core")" 2>/dev/null || true
done
git -C "$work" rev-parse --short HEAD >"$stage/version.txt"

rm -f "$dist/${name}_libretro.tar.xz" "$dist/${name}_libretro.tar.xz.sha256"
tar -C "$dist" -cJf "$dist/${name}_libretro.tar.xz" "$name"
grep -q '_libretro.so$' <<< "$(tar -tJf "$dist/${name}_libretro.tar.xz")" || {
    echo "error: archive has no libretro core" >&2
    exit 1
}
grep -q '/version.txt$' <<< "$(tar -tJf "$dist/${name}_libretro.tar.xz")" || {
    echo "error: archive has no version.txt" >&2
    exit 1
}
(
    cd "$dist"
    sha256sum "${name}_libretro.tar.xz" >"${name}_libretro.tar.xz.sha256"
)

echo "==> $name: artefacts"
ls -lh "$dist/${name}_libretro.tar.xz" "$dist/${name}_libretro.tar.xz.sha256"
