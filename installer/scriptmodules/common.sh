#!/usr/bin/env bash
# Shared helpers for rpi4deck-install.

RPI4DECK_REPO="${RPI4DECK_REPO:-JyuHo/RPi4Deck}"
RPI4DECK_ES_REPO="${RPI4DECK_ES_REPO:-JyuHo/emulationstation-re}"
RPI4DECK_SHARE="${RPI4DECK_SHARE:-/usr/local/share/rpi4deck}"
RPI4DECK_STATE="${RPI4DECK_STATE:-$RPI4DECK_SHARE/components}"
RPI4DECK_BIN="${RPI4DECK_BIN:-/usr/local/bin/rpi4deck-install}"

log() {
    printf '\n==> %s\n' "$*"
}

info() {
    printf '    %s\n' "$*"
}

warn() {
    printf 'warning: %s\n' "$*" >&2
}

die() {
    printf 'error: %s\n' "$*" >&2
    exit 1
}

require_root() {
    if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
        die "cette commande doit être lancée avec sudo"
    fi
}

require_command() {
    command -v "$1" >/dev/null 2>&1 || die "commande introuvable : $1"
}

# Run a command, or only print it in dry-run mode.
run() {
    if [[ ${DRY_RUN:-0} -eq 1 ]]; then
        printf '    [dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

confirm() {
    if [[ ${ASSUME_YES:-0} -eq 1 ]]; then
        return 0
    fi
    local answer
    read -r -p "$1 [o/N] " answer
    [[ "$answer" =~ ^[oOyY]$ ]]
}

apt_update_once() {
    if [[ ${APT_UPDATED:-0} -eq 0 ]]; then
        run apt-get update
        APT_UPDATED=1
    fi
}

apt_install() {
    apt_update_once
    run env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "$@"
}

download() {
    local url="$1"
    local dest="$2"
    run curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 15 -o "$dest" "$url"
}

# Latest release tag of a GitHub repository. Uses GITHUB_TOKEN when set.
github_latest_tag() {
    local repo="$1"
    local -a auth=()
    if [[ -n ${GITHUB_TOKEN:-} ]]; then
        auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
    fi
    curl -fsSL "${auth[@]}" "https://api.github.com/repos/$repo/releases/latest" |
        jq -r '.tag_name // empty'
}

# Verify FILE against the entry for its basename in SUMS.
verify_sha256() {
    local file="$1"
    local sums="$2"
    local name expected
    name="$(basename "$file")"
    expected="$(awk -v f="$name" '{ n = $2; sub(/^\.\//, "", n); if (n == f) { print $1; exit } }' "$sums")"
    [[ -n "$expected" ]] || die "aucune empreinte pour $name dans $sums"
    printf '%s  %s\n' "$expected" "$file" | sha256sum -c - >/dev/null ||
        die "empreinte SHA256 invalide pour $name"
}

record_component() {
    local name="$1"
    local version="$2"
    install -d "$RPI4DECK_STATE"
    printf '%s\n' "$version" >"$RPI4DECK_STATE/$name"
}

read_component() {
    [[ -f "$RPI4DECK_STATE/$1" ]] || return 1
    cat "$RPI4DECK_STATE/$1"
}

render_template() {
    local src="$1"
    local dest="$2"
    sed -e "s|__HOME__|$RPI4DECK_HOME|g" \
        -e "s|__USER__|$RPI4DECK_USER|g" \
        "$src" >"$dest"
}

install_owned_file() {
    local mode="$1"
    local src="$2"
    local dest="$3"
    install -D -m "$mode" -o "$RPI4DECK_USER" -g "$RPI4DECK_USER" "$src" "$dest"
}

install_owned_dir() {
    local dir="$1"
    install -d -o "$RPI4DECK_USER" -g "$RPI4DECK_USER" "$dir"
}
