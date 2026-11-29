#!/usr/bin/env bash
# Fast checks run on every pull request by .github/workflows/validate.yml.
# They do not build the Armbian image or the cores; those are separate workflows.

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

tmp_dir="$(mktemp -d)"
cleanup() {
    rm -rf "$tmp_dir"
}
trap cleanup EXIT

step() {
    printf '\n==> %s\n' "$*"
}

# --- Shell syntax and ShellCheck ------------------------------------------------

mapfile -t scripts < <(git ls-files '*.sh')
scripts+=(
    "image/userpatches/overlay/rpi4deck/rpi4deck-wifi"
    "installer/rpi4deck-install"
)
mapfile -t scripts < <(printf '%s\n' "${scripts[@]}" | sort -u)

step "Shell syntax (${#scripts[@]} files)"
for script in "${scripts[@]}"; do
    bash -n "$script"
done

step "ShellCheck"
if ! command -v shellcheck >/dev/null; then
    echo "shellcheck is required (apt-get install shellcheck)" >&2
    exit 1
fi
shellcheck --severity=warning "${scripts[@]}"

# --- Workflows and YAML -------------------------------------------------------

step "actionlint"
if ! command -v actionlint >/dev/null; then
    echo "actionlint is required (https://github.com/rhysd/actionlint)" >&2
    exit 1
fi
actionlint -color

step "YAML parse"
python3 - <<'PY'
from pathlib import Path
import sys
import yaml

failed = False
for path in sorted(Path(".github/workflows").glob("*.yml")):
    try:
        yaml.safe_load(path.read_text())
    except Exception as error:
        print(f"{path}: {error}", file=sys.stderr)
        failed = True
if failed:
    sys.exit(1)
PY

# --- Core manifest ------------------------------------------------------------

step "cores/cores.json"
jq -e '
    (.cores | type == "array" and length > 0) and
    all(.cores[];
        (.name | type == "string" and length > 0) and
        (.repo | type == "string" and startswith("https://github.com/libretro/")) and
        ((.make_args // []) | type == "array") and
        ((.cmake_args // []) | type == "array") and
        ((.configure // "") | type == "string") and
        ((.makefile // "") | type == "string")
    )
' cores/cores.json >/dev/null

duplicates="$(jq -r '.cores[].name' cores/cores.json | sort | uniq -d)"
if [[ -n "$duplicates" ]]; then
    echo "duplicate core names: $duplicates" >&2
    exit 1
fi

step "installer/cores.list"
diff -u <(jq -r '.cores[].name' cores/cores.json) installer/cores.list

# --- Installer ----------------------------------------------------------------

step "Installer help"
./installer/rpi4deck-install --help >/dev/null

step "Installer configuration files"
python3 - <<'PY'
from pathlib import Path
import sys
import xml.etree.ElementTree as ET

failed = False
for path in [Path("installer/config/es_systems.cfg")]:
    try:
        ET.parse(path)
    except Exception as error:
        print(f"{path}: {error}", file=sys.stderr)
        failed = True

# EmulationStation settings are a list of top-level elements, not a single
# document; wrap them before parsing.
settings = Path("installer/config/es_settings.cfg")
try:
    text = settings.read_text().replace('<?xml version="1.0"?>', "")
    ET.fromstring("<root>" + text + "</root>")
except Exception as error:
    print(f"{settings}: {error}", file=sys.stderr)
    failed = True

if failed:
    sys.exit(1)
PY

# --- Kernel patch parses ------------------------------------------------------

step "BORE patch"
git apply --stat image/userpatches/kernel/archive/bcm2711-6.18/0001-bore-7.0.0.patch >/dev/null

# --- Controller firmware host test -------------------------------------------

step "Controller host test"
g++ -std=gnu++11 -Wall -o "$tmp_dir/test_manette" controller/firmware/test/test_manette.cpp
"$tmp_dir/test_manette"

# --- Schematic generator is deterministic ------------------------------------

step "Schematic generator"
python3 controller/tools/cablage.py >/dev/null
if ! git diff --quiet -- controller/hardware/cablage.svg; then
    echo "controller/hardware/cablage.svg is stale; run controller/tools/cablage.py" >&2
    git diff -- controller/hardware/cablage.svg
    exit 1
fi

# --- image/build.sh works against a fake Armbian tree -------------------------

step "Image build script (fake Armbian)"
fake_repo="$tmp_dir/repo"
mkdir -p "$fake_repo"
cp -a image "$fake_repo/image"
mkdir -p "$fake_repo/Armbian"
cat >"$fake_repo/Armbian/compile.sh" <<'EOF'
#!/bin/sh
set -e
mkdir -p output/images
printf 'fake image\n' >output/images/rpi4deck-test.img
printf 'checksum\n' >output/images/rpi4deck-test.img.sha
EOF
chmod +x "$fake_repo/Armbian/compile.sh"
ARMBIAN_DIR="$fake_repo/Armbian" "$fake_repo/image/build.sh" --dry-run >/dev/null
test -f "$fake_repo/image/output/rpi4deck-test.img"

step "All checks passed"
