# Modules d'installation

Chaque module est chargé par `rpi4deck-install` et expose des fonctions
préfixées par son domaine :

- `common.sh` : journalisation, téléchargements, vérification SHA256, état ;
- `system.sh` : utilisateur, répertoires, service systemd, Bluetooth, statut ;
- `retroarch.sh` : paquets RetroArch et configuration ;
- `cores.sh` : cores libretro depuis les releases RPi4Deck ;
- `emulationstation.sh` : paquet EmulationStation-RE et configuration ;
- `menu.sh` : menu interactif `dialog`.

Les modèles de configuration sont dans `../config/` et utilisent `__HOME__` et
`__USER__`, remplacés à l'installation.
