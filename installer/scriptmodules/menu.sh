#!/usr/bin/env bash
# shellcheck disable=SC2034
# Interactive dialog menu.

menu_main() {
    require_command dialog
    while true; do
        local choice
        choice="$(dialog --stdout --title "RPi4Deck" --menu "Que faire ?" 20 74 10 \
            1 "Installer ou réparer" \
            2 "Mettre à jour les cores et l'interface" \
            3 "Afficher l'état" \
            4 "Configurer le Wi-Fi" \
            5 "Appairer un appareil Bluetooth" \
            6 "Démarrer l'interface" \
            7 "Revenir à la console" \
            8 "Redémarrer" \
            9 "Quitter")" || return 0

        case "$choice" in
            1)
                if dialog --yesno "Installer les composants aux versions épinglées ?" 8 60; then
                    install_all
                    dialog --msgbox "Installation terminée." 7 50
                fi
                ;;
            2)
                if dialog --yesno "Installer les dernières releases des cores et d'EmulationStation-RE ?" 8 70; then
                    CORES_TAG=""
                    ES_TAG=""
                    install_all
                    dialog --msgbox "Mise à jour terminée." 7 50
                fi
                ;;
            3)
                local status_file
                status_file="$(mktemp)"
                show_status >"$status_file"
                dialog --textbox "$status_file" 24 78
                rm -f "$status_file"
                ;;
            4) menu_wifi ;;
            5) menu_bluetooth ;;
            6) start_interface || true; dialog --msgbox "Interface démarrée." 7 50 ;;
            7) console_mode || true; dialog --msgbox "Console disponible sur tty1." 7 50 ;;
            8)
                if dialog --yesno "Redémarrer maintenant ?" 8 40; then
                    systemctl reboot
                fi
                ;;
            9) return 0 ;;
        esac
    done
}

menu_wifi() {
    if ! command -v rpi4deck-wifi >/dev/null 2>&1; then
        dialog --msgbox "L'assistant Wi-Fi n'est pas installé sur cette image." 8 60
        return 0
    fi

    dialog --infobox "Recherche des réseaux Wi-Fi..." 6 50
    local -a ssids=()
    mapfile -t ssids < <(rpi4deck-wifi scanlist 2>/dev/null | awk 'NF && !seen[$0]++')

    local choice ssid password
    if [[ "${#ssids[@]}" -eq 0 ]]; then
        ssid="$(dialog --stdout --inputbox "SSID du réseau :" 8 60)" || return 0
    else
        local -a items=()
        local i
        for i in "${!ssids[@]}"; do
            items+=("$((i + 1))" "${ssids[i]}")
        done
        items+=("0" "Saisir un autre SSID")
        choice="$(dialog --stdout --title "Wi-Fi" --menu "Réseau :" 22 70 14 "${items[@]}")" || return 0
        if [[ "$choice" == "0" ]]; then
            ssid="$(dialog --stdout --inputbox "SSID du réseau :" 8 60)" || return 0
        else
            ssid="${ssids[choice - 1]}"
        fi
    fi
    [[ -n "$ssid" ]] || return 0

    password="$(dialog --stdout --passwordbox "Mot de passe de $ssid :" 8 60)" || return 0

    local country state_line key value slot max_slot=0
    local -a old_ssids=() old_keys=()
    country=""
    while IFS= read -r state_line; do
        case "$state_line" in
            wifi.country=*) country="${state_line#*=}" ;;
            wifi.ssid=*) old_ssids[1]="${state_line#*=}" ;;
            wifi.key=*) old_keys[1]="${state_line#*=}" ;;
            wifi[0-9]*.ssid=*)
                key="${state_line%%=*}"
                slot="${key#wifi}"
                slot="${slot%.ssid}"
                old_ssids[$((10#$slot))]="${state_line#*=}"
                ((10#$slot > max_slot)) && max_slot=$((10#$slot))
                ;;
            wifi[0-9]*.key=*)
                key="${state_line%%=*}"
                slot="${key#wifi}"
                slot="${slot%.key}"
                old_keys[$((10#$slot))]="${state_line#*=}"
                ((10#$slot > max_slot)) && max_slot=$((10#$slot))
                ;;
        esac
    done < <(rpi4deck-wifi state 2>/dev/null)
    country="${country:-FR}"

    # Replace the entry with the same SSID, or append the network.
    local found=0 i
    for ((i = 1; i <= max_slot; i++)); do
        if [[ "${old_ssids[i]:-}" == "$ssid" ]]; then
            old_keys[i]="$password"
            found=1
            break
        fi
    done
    if [[ "$found" -eq 0 ]]; then
        max_slot=$((max_slot + 1))
        old_ssids[max_slot]="$ssid"
        old_keys[max_slot]="$password"
    fi

    if {
        printf 'wifi.enabled=1\n'
        printf 'wifi.country=%s\n' "$country"
        for ((i = 1; i <= max_slot; i++)); do
            [[ -n "${old_ssids[i]:-}" ]] || continue
            if [[ "$i" -eq 1 ]]; then
                printf 'wifi.ssid=%s\n' "${old_ssids[i]}"
                printf 'wifi.key=%s\n' "${old_keys[i]:-}"
            else
                printf 'wifi%s.ssid=%s\n' "$i" "${old_ssids[i]}"
                printf 'wifi%s.key=%s\n' "$i" "${old_keys[i]:-}"
            fi
        done
    } | rpi4deck-wifi apply; then
        dialog --msgbox "Wi-Fi enregistré pour $ssid." 7 55
    else
        dialog --msgbox "Échec de l'enregistrement du Wi-Fi." 7 55
    fi
}

menu_bluetooth() {
    if ! command -v bluetoothctl >/dev/null 2>&1; then
        setup_bluetooth
    fi
    if ! systemd_available; then
        dialog --msgbox "systemd n'est pas actif : Bluetooth ne peut pas être démarré." 8 65
        return 0
    fi
    systemctl enable --now bluetooth.service

    dialog --infobox "Recherche des appareils Bluetooth (10 s)..." 6 60
    local -a devices=()
    mapfile -t devices < <(
        bluetoothctl --timeout 10 scan on 2>/dev/null |
            sed -n 's/.*Device \([0-9A-Fa-f:]\{17\}\) \(.*\)$/\1|\2/p' |
            awk -F'|' 'NF && !seen[$1]++'
    )

    if [[ "${#devices[@]}" -eq 0 ]]; then
        dialog --msgbox "Aucun appareil trouvé." 7 40
        return 0
    fi

    local -a items=()
    local entry
    for entry in "${devices[@]}"; do
        items+=("${entry%%|*}" "${entry#*|}")
    done

    local mac
    mac="$(dialog --stdout --title "Bluetooth" --menu "Appareil :" 22 70 14 "${items[@]}")" || return 0
    if bluetoothctl pair "$mac" && bluetoothctl trust "$mac" && bluetoothctl connect "$mac"; then
        dialog --msgbox "Appareil connecté : $mac" 7 50
    else
        dialog --msgbox "Échec de la connexion : $mac" 7 50
    fi
}
