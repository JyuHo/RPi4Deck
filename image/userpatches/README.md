# Userpatches Armbian

Configuration Armbian du RPi4Deck :

- `config-rpi4deck.conf` : carte Raspberry Pi 4, Debian trixie, image minimale ;
- `extensions/rpi4deck.sh` : options du noyau (BORE, préemption, schedutil,
  MGLRU, zram, BBR) et réglages de `config.txt`/`cmdline.txt` ;
- `customize-image.sh` : paquets, réseau, audio, performances et nettoyage de
  l'image ;
- `kernel/archive/bcm2711-6.18/` : patch BORE du noyau 6.18 ;
- `overlay/` : fichiers ajoutés à l'image (Wi-Fi, économie d'énergie).
