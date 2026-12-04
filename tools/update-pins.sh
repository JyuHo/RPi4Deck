#!/usr/bin/env bash
# Refresh the component versions pinned in installer/versions.env from the
# latest published releases.
#
# Usage: tools/update-pins.sh [--check]
#   --check   exit 1 when a pin is stale, without modifying the file
#
# Requires gh and a token with access to the two repositories.

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

check=0
case "${1:-}" in
    --check) check=1 ;;
    "") ;;
    *)
        echo "usage: tools/update-pins.sh [--check]" >&2
        exit 2
        ;;
esac

command -v gh >/dev/null 2>&1 || {
    echo "gh is required" >&2
    exit 1
}

cores="$(gh release list --repo JyuHo/RPi4Deck --limit 100 --exclude-drafts \
    --json tagName --jq '[.[] | select(.tagName | startswith("cores-"))][0].tagName // empty')"
es="$(gh release view --repo JyuHo/emulationstation-re --json tagName --jq '.tagName // empty')"

[[ -n "$cores" && -n "$es" ]] || {
    echo "cannot resolve the latest releases" >&2
    exit 1
}

current_cores="$(sed -n 's/^RPI4DECK_CORES_TAG="\(.*\)"/\1/p' installer/versions.env)"
current_es="$(sed -n 's/^RPI4DECK_ES_TAG="\(.*\)"/\1/p' installer/versions.env)"

if [[ "$cores" == "$current_cores" && "$es" == "$current_es" ]]; then
    echo "pins are current: $cores, $es"
    exit 0
fi

if [[ "$check" -eq 1 ]]; then
    printf 'cores: %s -> %s\n' "$current_cores" "$cores"
    printf 'ES-RE: %s -> %s\n' "$current_es" "$es"
    exit 1
fi

sed -i "s|^RPI4DECK_CORES_TAG=.*|RPI4DECK_CORES_TAG=\"$cores\"|" installer/versions.env
sed -i "s|^RPI4DECK_ES_TAG=.*|RPI4DECK_ES_TAG=\"$es\"|" installer/versions.env
git diff -- installer/versions.env
