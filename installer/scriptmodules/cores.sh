#!/usr/bin/env bash
# Precompiled libretro cores from the RPi4Deck releases.

install_cores() {
    local tag="${CORES_TAG:-}"
    if [[ -z "$tag" ]]; then
        log "Recherche de la dernière release de cores"
        tag="$(github_latest_tag "$RPI4DECK_REPO")" ||
            die "impossible de trouver la dernière release de cores"
        [[ -n "$tag" ]] || die "aucune release de cores disponible"
    fi

    log "Cores RetroArch ($tag)"
    local list="$INSTALLER_DIR/cores.list"
    [[ -f "$list" ]] || die "liste des cores introuvable : $list"

    local work="$WORKDIR/cores"
    local sums="$work/SHA256SUMS"
    mkdir -p "$work"
    download "https://github.com/$RPI4DECK_REPO/releases/download/$tag/SHA256SUMS" "$sums"

    local core archive dir so version_file installed=0
    while IFS= read -r core || [[ -n "$core" ]]; do
        [[ -n "$core" ]] || continue
        info "$core"
        archive="$work/${core}_libretro.tar.xz"
        download "https://github.com/$RPI4DECK_REPO/releases/download/$tag/${core}_libretro.tar.xz" "$archive"
        verify_sha256 "$archive" "$sums"

        dir="$work/$core"
        rm -rf "$dir"
        mkdir -p "$dir"
        tar -xJf "$archive" -C "$dir"
        so="$(find "$dir" -type f -name '*_libretro.so' -print -quit)"
        [[ -n "$so" ]] || die "archive sans core : ${core}_libretro.tar.xz"
        if [[ "$(uname -m)" == "aarch64" ]]; then
            file "$so" | grep -q 'ARM aarch64' ||
                die "$core n'est pas un binaire arm64"
        fi

        install -m 755 -o "$RPI4DECK_USER" -g "$RPI4DECK_USER" \
            "$so" "$RPI4DECK_HOME/.config/retroarch/cores/$(basename "$so")"

        version_file="$(find "$dir" -type f -name version.txt -print -quit)"
        if [[ -n "$version_file" ]]; then
            install -m 644 -o "$RPI4DECK_USER" -g "$RPI4DECK_USER" \
                "$version_file" "$RPI4DECK_STATE/cores/$core"
        fi
        installed=$((installed + 1))
    done <"$list"

    record_component cores-release "$tag"
    info "$installed cores installés dans $RPI4DECK_HOME/.config/retroarch/cores"
}

install_cores_config() {
    install_owned_dir "$RPI4DECK_HOME/.config/retroarch/cores"
    install -d "$RPI4DECK_STATE/cores"
}
