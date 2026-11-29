#!/bin/bash
# shellcheck disable=SC2034

# RPi4Deck image customisation
# arguments: $RELEASE $LINUXFAMILY $BOARD $BUILD_DESKTOP
# Runs inside the image chroot. userpatches/overlay is bind-mounted to /tmp/overlay.

RELEASE=$1
LINUXFAMILY=$2
BOARD=$3
BUILD_DESKTOP=$4

set -e
export DEBIAN_FRONTEND=noninteractive

Main() {
    # The rootfs comes without package lists: fetch them before installing.
    apt-get update
    setup_locale_fr
    setup_system
    setup_network
    setup_audio
    setup_performance
    install_rpi4deck
    cleanup
}

# French locale, keyboard and timezone by default.
setup_locale_fr() {
    apt-get install -y --no-install-recommends locales console-setup keyboard-configuration
    sed -i 's/^# *\(fr_FR.UTF-8 UTF-8\)/\1/' /etc/locale.gen
    locale-gen
    update-locale LANG=fr_FR.UTF-8 LANGUAGE=fr_FR:fr
    cat >/etc/default/keyboard <<_EOF_
XKBMODEL="pc105"
XKBLAYOUT="fr"
XKBVARIANT=""
XKBOPTIONS=""
BACKSPACE="guess"
_EOF_
    ln -sf /usr/share/zoneinfo/Europe/Paris /etc/localtime
    echo "Europe/Paris" >/etc/timezone
}

setup_system() {
    # I2C for the battery gauge.
    apt-get install -y --no-install-recommends i2c-tools
    echo "i2c-dev" >/etc/modules-load.d/rpi4deck.conf

    # schedutil instead of the Armbian default, when cpufrequtils is present.
    if [[ -f /etc/default/cpufrequtils ]]; then
        sed -i 's/^GOVERNOR=.*/GOVERNOR=schedutil/' /etc/default/cpufrequtils
    else
        printf 'GOVERNOR=schedutil\n' >/etc/default/cpufrequtils
    fi
}

# Wi-Fi from /boot/firmware/rpi4deck.txt, the boot partition that any computer
# can edit. The console is also reachable as rpi4deck.local.
setup_network() {
    apt-get install -y --no-install-recommends wpasupplicant avahi-daemon iw sudo wireless-regdb netplan.io
    install -m644 /tmp/overlay/rpi4deck/70-rpi4deck-wifi-powersave.rules \
        /etc/udev/rules.d/70-rpi4deck-wifi-powersave.rules
    install -m755 /tmp/overlay/rpi4deck/rpi4deck-wifi /usr/local/sbin/rpi4deck-wifi
    install -m644 /tmp/overlay/rpi4deck/rpi4deck-wifi.service \
        /etc/systemd/system/rpi4deck-wifi.service
    install -Dm440 /tmp/overlay/rpi4deck/rpi4deck-wifi.sudoers \
        /etc/sudoers.d/rpi4deck-wifi
    visudo -cqf /etc/sudoers.d/rpi4deck-wifi
    systemctl enable rpi4deck-wifi.service avahi-daemon.service
}

# PipeWire for the autologin user: Bluetooth headsets, audio menu of the
# interface, ALSA applications through pipewire-alsa.
setup_audio() {
    apt-get install -y --no-install-recommends pipewire pipewire-pulse pipewire-alsa wireplumber \
        libspa-0.2-bluetooth pulseaudio-utils rtkit alsa-utils
}

# Lower background activity and SD-card writes; keep zram and schedutil.
setup_performance() {
    cat >/etc/sysctl.d/99-rpi4deck.conf <<_EOF_
# RPi4Deck: favour zram and reduce SD-card writeback.
vm.swappiness=100
vm.page-cluster=0
vm.dirty_writeback_centisecs=6000
vm.dirty_expire_centisecs=12000
vm.vfs_cache_pressure=50
_EOF_

    # Journal in RAM: no permanent log writes on the SD card.
    install -d /etc/systemd/journald.conf.d
    cat >/etc/systemd/journald.conf.d/99-rpi4deck.conf <<_EOF_
[Journal]
Storage=volatile
RuntimeMaxUse=32M
_EOF_

    # Background package and man-db jobs are useless on the console.
    for unit in apt-daily.timer apt-daily-upgrade.timer motd-news.timer man-db.timer e2scrub_all.timer; do
        systemctl disable "$unit" 2>/dev/null || true
    done

    # Armbian's zram setup, when the image includes it.
    systemctl enable armbian-zram-config.service 2>/dev/null || true
}

# Ship the installer and its version marker only when the repository contains
# them. The Wi-Fi helper above is always installed so the image is usable
# before the installer exists.
install_rpi4deck() {
    install -d /usr/local/share/rpi4deck
    if [[ -f /tmp/overlay/VERSION ]]; then
        install -m644 /tmp/overlay/VERSION /usr/local/share/rpi4deck/VERSION
    fi

    if [[ -f /tmp/overlay/installer/rpi4deck-install ]]; then
        apt-get install -y --no-install-recommends git dialog sudo python3 python3-pil
        rm -rf /usr/local/share/rpi4deck/installer
        cp -a /tmp/overlay/installer /usr/local/share/rpi4deck/installer
        install -m755 /usr/local/share/rpi4deck/installer/rpi4deck-install /usr/local/bin/rpi4deck-install
    else
        echo "RPi4Deck installer not present, building a base image without it."
    fi

    if [[ -f /tmp/overlay/rpi4deck/default-password ]]; then
        install -d -m700 /var/lib/rpi4deck
        install -m600 /tmp/overlay/rpi4deck/default-password /var/lib/rpi4deck/default-password
    fi

    cat >/etc/update-motd.d/99-rpi4deck <<'_EOF_'
#!/bin/sh
[ -d /opt/rpi4deck ] && exit 0
echo ""
echo " RPi4Deck : l'installation n'est pas encore faite."
echo " Consultez la documentation du projet pour installer l'interface et les émulateurs."
echo ""
_EOF_
    chmod +x /etc/update-motd.d/99-rpi4deck
}

# Keep the image small: no package lists, cached debs, documentation or man
# pages. Licences stay in /usr/share/common-licenses.
cleanup() {
    apt-get autoremove --purge -y
    apt-get clean
    rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*.deb
    # Keep the copyright/licence files: they are required by the packages.
    find /usr/share/doc -type f ! -name copyright ! -name '*.copyright' -delete
    rm -rf /usr/share/man/* /usr/share/info/*
    find /var/log -type f -exec truncate -s 0 {} \; 2>/dev/null || true
    sync
}

Main "$@"
