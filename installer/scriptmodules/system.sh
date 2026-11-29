#!/usr/bin/env bash
# System setup for rpi4deck-install: user, directories, services, Bluetooth.

system_check() {
    if [[ ! -f /etc/debian_version ]]; then
        warn "cet installateur est prévu pour Debian ; le système peut être incompatible"
    fi
    case "$(uname -m)" in
        aarch64 | x86_64) ;;
        *) warn "architecture $(uname -m) non testée" ;;
    esac
    if [[ ! -d /boot/firmware ]]; then
        warn "/boot/firmware absent : cette machine n'est probablement pas un Raspberry Pi"
    fi
}

ensure_user() {
    if ! id "$RPI4DECK_USER" >/dev/null 2>&1; then
        log "Création de l'utilisateur $RPI4DECK_USER"
        run useradd --create-home --shell /bin/bash "$RPI4DECK_USER"
    fi

    RPI4DECK_HOME="$(getent passwd "$RPI4DECK_USER" | cut -d: -f6)"
    [[ -n "$RPI4DECK_HOME" && -d "$RPI4DECK_HOME" ]] ||
        die "répertoire personnel introuvable pour $RPI4DECK_USER"

    local group
    for group in audio video render input bluetooth plugdev netdev; do
        if getent group "$group" >/dev/null 2>&1; then
            run usermod -aG "$group" "$RPI4DECK_USER"
        fi
    done
}

install_base_packages() {
    log "Outils de base"
    apt_install ca-certificates curl file jq xz-utils dialog
}

create_layout() {
    log "Répertoires"
    local dir
    for dir in \
        "$RPI4DECK_HOME/.config/retroarch/cores" \
        "$RPI4DECK_HOME/.config/retroarch/autoconfig/udev" \
        "$RPI4DECK_HOME/.emulationstation" \
        "$RPI4DECK_HOME/roms" \
        "$RPI4DECK_HOME/bios" \
        "$RPI4DECK_HOME/saves" \
        "$RPI4DECK_HOME/states" \
        "$RPI4DECK_HOME/screenshots"; do
        install_owned_dir "$dir"
    done
    install -d "$RPI4DECK_STATE" "$RPI4DECK_STATE/cores"
}

systemd_available() {
    [[ -d /run/systemd/system ]]
}

install_service() {
    log "Service de démarrage de l'interface"
    if ! command -v emulationstation >/dev/null 2>&1; then
        warn "EmulationStation-RE absent : service non installé"
        return 0
    fi
    if ! systemd_available; then
        warn "systemd n'est pas actif : le service ne peut pas être installé"
        return 0
    fi

    local unit=/etc/systemd/system/rpi4deck-es.service
    render_template "$INSTALLER_DIR/config/rpi4deck-es.service" "$unit"
    chmod 644 "$unit"

    run systemctl daemon-reload
    # The interface owns tty1; tty2 and SSH stay available for maintenance.
    run systemctl disable --now getty@tty1.service 2>/dev/null || true
    run systemctl mask getty@tty1.service
    run systemctl enable rpi4deck-es.service
    info "service rpi4deck-es.service activé (démarrage au prochain boot)"
}

start_interface() {
    require_root
    systemd_available || die "systemd n'est pas actif"
    systemctl stop getty@tty1.service 2>/dev/null || true
    systemctl mask getty@tty1.service
    systemctl enable rpi4deck-es.service
    systemctl start rpi4deck-es.service
    info "interface démarrée sur tty1"
}

stop_interface() {
    require_root
    systemd_available || die "systemd n'est pas actif"
    systemctl stop rpi4deck-es.service || true
    info "interface arrêtée"
}

console_mode() {
    require_root
    systemd_available || die "systemd n'est pas actif"
    systemctl stop rpi4deck-es.service 2>/dev/null || true
    systemctl disable rpi4deck-es.service
    systemctl unmask getty@tty1.service
    systemctl start getty@tty1.service
    info "console disponible sur tty1 (l'interface ne redémarrera pas au boot tant qu'elle n'est pas réactivée)"
    info "pour réactiver l'interface : sudo rpi4deck-install start"
}

setup_bluetooth() {
    log "Bluetooth"
    apt_install bluez
    if systemd_available; then
        run systemctl enable --now bluetooth.service
    else
        warn "systemd n'est pas actif : bluetooth.service non démarré"
    fi
    info "appairage : sudo bluetoothctl"
}

show_status() {
    local user="${RPI4DECK_USER:-rpi4deck}"
    local home cores_count service_state service_enabled
    home="$(getent passwd "$user" | cut -d: -f6 || true)"

    printf 'RPi4Deck\n'
    printf '  installateur : %s\n' "$RPI4DECK_INSTALLER_VERSION"
    printf '  utilisateur  : %s\n' "$user"

    printf '  RetroArch    : %s\n' "$(read_component retroarch || echo 'non installé')"

    if [[ -n "$home" ]]; then
        cores_count="$(find "$home/.config/retroarch/cores" -maxdepth 1 -name '*_libretro.so' 2>/dev/null | wc -l)"
        printf '  cores        : %s (%s fichiers .so)\n' "$(read_component cores-release || echo 'non installés')" "$cores_count"
    else
        printf '  cores        : utilisateur introuvable\n'
    fi

    printf '  EmulationStation : %s\n' "$(read_component es || echo 'non installé')"

    if systemd_available; then
        service_state="$(systemctl is-active rpi4deck-es.service 2>/dev/null || true)"
        service_enabled="$(systemctl is-enabled rpi4deck-es.service 2>/dev/null || true)"
        printf '  interface    : %s (%s)\n' "${service_state:-inconnu}" "${service_enabled:-inconnu}"
    fi

    if command -v rpi4deck-wifi >/dev/null 2>&1; then
        printf '  Wi-Fi        :\n'
        rpi4deck-wifi state 2>/dev/null | sed 's/^/    /' || true
    fi

    printf '  disque       :\n'
    df -h / | sed 's/^/    /'
}
