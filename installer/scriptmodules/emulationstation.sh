#!/usr/bin/env bash
# EmulationStation-RE from its Debian package.

install_emulationstation() {
    local tag="${ES_TAG:-}"
    if [[ -z "$tag" ]]; then
        log "Recherche de la dernière release d'EmulationStation-RE"
        tag="$(github_latest_tag "$RPI4DECK_ES_REPO")" ||
            die "impossible de trouver la dernière release d'EmulationStation-RE"
        [[ -n "$tag" ]] || die "aucune release EmulationStation-RE disponible"
    fi

    local version="${tag#v}"
    local arch
    arch="$(dpkg --print-architecture 2>/dev/null || true)"
    [[ -n "$arch" ]] || arch="$(uname -m)"
    case "$arch" in
        aarch64) arch=arm64 ;;
        x86_64) arch=amd64 ;;
    esac

    local deb="emulationstation-re_${version}_${arch}.deb"
    local work="$WORKDIR/es"
    local sums="$work/SHA256SUMS"
    mkdir -p "$work"
    log "EmulationStation-RE ($tag)"
    download "https://github.com/$RPI4DECK_ES_REPO/releases/download/$tag/SHA256SUMS" "$sums"
    download "https://github.com/$RPI4DECK_ES_REPO/releases/download/$tag/$deb" "$work/$deb"
    verify_sha256 "$work/$deb" "$sums"

    apt_update_once
    run env DEBIAN_FRONTEND=noninteractive apt-get install -y "$work/$deb"

    local installed
    installed="$(dpkg-query -W -f='${Version}' emulationstation-re 2>/dev/null || echo inconnu)"
    record_component es "$tag"
    info "EmulationStation-RE $installed"

    install_es_config
}

install_es_config() {
    local dir="$RPI4DECK_HOME/.emulationstation"
    local file
    for file in es_systems.cfg es_settings.cfg; do
        local dest="$dir/$file"
        if [[ -f "$dest" && ${RESET_CONFIG:-0} -ne 1 ]]; then
            info "configuration conservée : $dest"
            continue
        fi
        if [[ -f "$dest" ]]; then
            cp -a "$dest" "$dest.bak.$(date +%Y%m%d%H%M%S)"
        fi
        render_template "$INSTALLER_DIR/config/$file" "$dest"
        chown "$RPI4DECK_USER:$RPI4DECK_USER" "$dest"
        chmod 644 "$dest"
    done

    local path
    while IFS= read -r path; do
        [[ -n "$path" ]] && install_owned_dir "$path"
    done < <(sed -n 's:.*<path>\(.*\)</path>.*:\1:p' "$dir/es_systems.cfg")
}
