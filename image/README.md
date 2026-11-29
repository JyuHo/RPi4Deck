# Image Armbian

Ce dossier contient tout ce qui sert à construire l'image Armbian du RPi4Deck.

## Contenu prévu

- `build.sh` : lance la construction de l'image avec Armbian ;
- `userpatches/` : configuration de la carte, patches noyau et fichiers ajoutés
  à l'image ;
- `output/` : images générées, ignorées par Git et publiées dans les releases.

L'image cible un Raspberry Pi 4 en arm64, sans bureau lourd, avec le strict
nécessaire pour RetroArch, les cores et l'interface.
