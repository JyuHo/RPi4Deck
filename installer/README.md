# Installateur RPi4Deck

`rpi4deck-install` installe et met à jour l'interface et les émulateurs du
RPi4Deck sur l'image Armbian :

- **RetroArch** et ses assets depuis Debian trixie ;
- les **cores libretro arm64** depuis les releases RPi4Deck ;
- **EmulationStation-RE** depuis son paquet Debian arm64 ;
- les configurations RetroArch et EmulationStation ;
- le service qui démarre l'interface sur `tty1`.

Les releases utilisées par défaut sont épinglées dans
[`versions.env`](versions.env) et vérifiées avec leur fichier `SHA256SUMS`.
`update` suit les dernières releases : les cores sont reconstruits chaque lundi
depuis les dépôts upstream, donc `sudo rpi4deck-install update` récupère la
release de la semaine. `install` reste sur les versions épinglées.

## Utilisation

Sur l'image, une fois connecté en SSH :

```sh
sudo rpi4deck-install install
```

Depuis un clone du dépôt :

```sh
sudo ./installer/rpi4deck-install install
```

Sans commande, le menu interactif s'ouvre sur un terminal. Commandes
disponibles :

| Commande | Rôle |
| --- | --- |
| `install` | Installe ou répare avec les versions épinglées. |
| `update` | Installe les dernières releases des cores et d'EmulationStation-RE. |
| `status` | Affiche les versions, le service, le Wi-Fi et le disque. |
| `menu` | Menu interactif (installation, mise à jour, Wi-Fi, Bluetooth). |
| `start` / `stop` | Démarre ou arrête l'interface. |
| `console` | Rend `tty1` à la console et désactive l'interface au boot. |
| `version` / `help` | Version et aide. |

Options utiles :

```sh
--user NAME          # utilisateur de l'interface (défaut : rpi4deck)
--cores-tag TAG      # release de cores précise
--es-tag TAG         # release EmulationStation-RE précise
--latest             # dernières releases
--no-service         # ne pas installer le service de démarrage
--skip-retroarch     # ne pas toucher à RetroArch
--skip-cores         # ne pas toucher aux cores
--skip-es            # ne pas toucher à EmulationStation-RE
--skip-bluetooth     # ne pas installer Bluetooth
--reset-config       # remplacer les configurations (sauvegarde .bak)
--yes                # aucune confirmation
```

## Fichiers et répertoires

| Élément | Emplacement |
| --- | --- |
| Configuration RetroArch | `~/.config/retroarch/retroarch.cfg` |
| Cores | `~/.config/retroarch/cores/` |
| Profil manette Teensy | `~/.config/retroarch/autoconfig/udev/` |
| Configuration EmulationStation | `~/.emulationstation/` |
| ROMs | `~/roms/<système>/` |
| BIOS | `~/bios/` |
| Sauvegardes | `~/saves/` |
| États | `~/states/` |
| Captures | `~/screenshots/` |
| Service | `rpi4deck-es.service` |

Les configurations existantes sont conservées lors d'un `install` ou d'un
`update`. `--reset-config` les remplace après une sauvegarde `.bak`.

## Manette

La Teensy se présente comme une manette USB standard. Le profil RetroArch
fourni mappe les 18 boutons et les deux sticks. Le bouton **HOME** sert de
touche de raccourci :

| Combinaison | Action |
| --- | --- |
| HOME + X | Menu RetroArch |
| HOME + R | Sauvegarder un état |
| HOME + L | Charger un état |
| HOME + Start | Quitter RetroArch |

Au premier lancement, EmulationStation peut demander de configurer la manette ;
les boutons sont alors assignés depuis l'interface.

## BIOS et ROMs

Les ROMs se placent dans `~/roms/<système>/`. Les BIOS nécessaires à certains
cores (PlayStation, Sega CD, PC Engine CD, Saturn, Dreamcast, Neo Geo) vont dans
`~/bios/`. Les noms attendus sont ceux des cores libretro upstream.

## Dépannage

- **Pas d'image sur l'écran** : vérifier que le noyau et le KMS sont actifs,
  puis `sudo rpi4deck-install status`. En cas de problème, `sudo rpi4deck-install
  console` rend la console sur `tty1` et `sudo rpi4deck-install start` réactive
  l'interface.
- **Pas de son** : vérifier `aplay -l` et le pilote ALSA. RetroArch est configuré
  sur `alsa` par défaut.
- **Manette non reconnue** : `lsusb`, puis configurer la manette dans
  EmulationStation ou remplacer le profil dans
  `~/.config/retroarch/autoconfig/udev/`.
- **Cores absents** : `sudo rpi4deck-install install --skip-retroarch`.

## Développement

Les modules sont dans `scriptmodules/` et les modèles de configuration dans
`config/`. `tests/check.sh` vérifie la syntaxe, ShellCheck, les XML et la
cohérence de `cores.list` avec `cores/cores.json`.
