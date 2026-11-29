#!/usr/bin/env bash
# RetroArch installation and configuration.

RETROARCH_PACKAGES=(retroarch retroarch-assets libretro-core-info)

install_retroarch() {
    log "RetroArch"
    apt_install "${RETROARCH_PACKAGES[@]}"

    local version
    version="$(dpkg-query -W -f='${Version}' retroarch 2>/dev/null || echo inconnu)"
    record_component retroarch "$version"
    info "RetroArch $version"

    install_retroarch_config
}

install_retroarch_config() {
    local config="$RPI4DECK_HOME/.config/retroarch/retroarch.cfg"
    local autoconfig="$RPI4DECK_HOME/.config/retroarch/autoconfig/udev/RPi4Deck Teensy.cfg"

    if [[ -f "$config" && ${RESET_CONFIG:-0} -ne 1 ]]; then
        info "configuration RetroArch conservée : $config"
    else
        if [[ -f "$config" ]]; then
            cp -a "$config" "$config.bak.$(date +%Y%m%d%H%M%S)"
        fi
        render_template "$INSTALLER_DIR/config/retroarch.cfg" "$config"
        chown "$RPI4DECK_USER:$RPI4DECK_USER" "$config"
        chmod 644 "$config"
        info "configuration écrite : $config"
    fi

    install_owned_file 644 "$INSTALLER_DIR/config/RPi4Deck Teensy.cfg" "$autoconfig"
}
