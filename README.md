# RPi4Deck

**A Raspberry Pi 4 inside a Wii U GamePad, for retro gaming.**

RPi4Deck transforme un Raspberry Pi 4 et une manette Wii U en console portable de
retrogaming. Le projet fournit une image Armbian allégée, les cores RetroArch
précompilés et les scripts d'installation et de mise à jour.

> Le projet est en cours de construction. L'image, les cores et l'installateur
> sont disponibles ; la documentation de montage reste à compléter.

## Contenu

| Élément | Rôle |
| --- | --- |
| `image/` | Image Armbian pour Raspberry Pi 4, sans bureau lourd, à écrire sur microSD. |
| `cores/` | Cores RetroArch précompilés pour arm64. |
| `installer/` | Scripts d'installation, de mise à jour et de configuration. |
| `controller/` | Firmware et câblage du contrôleur de la manette Wii U. |
| `tools/` | Outils de construction et de publication des archives. |
| `docs/` | Documentation de montage, de build et de dépannage. |

## État du projet

- [x] Image Armbian
- [x] Cores RetroArch précompilés
- [x] Installateur
- [ ] Documentation de montage et d'installation

## Installation

### Image Armbian

Les images sont publiées dans des releases **épinglées** `image-v<version>` :
le tag pointe sur le commit qui a produit l'image et la release n'est plus
modifiée après publication.

Toutes les images :
[releases contenant `image-`](https://github.com/JyuHo/RPi4Deck/releases?q=image-&expanded=true).
Choisir la plus récente, puis adapter le nom du fichier :

```sh
xz -dk rpi4deck-<version>-rpi4b-trixie-<noyau>-arm64.img.xz
sudo dd if=rpi4deck-<version>-rpi4b-trixie-<noyau>-arm64.img of=/dev/sdX \
    bs=4M status=progress conv=fsync
```

Vérifier l'archive avec le `SHA256SUMS` de la release, puis changer le mot de
passe par défaut après le premier démarrage.

### Installateur

L'image contient `rpi4deck-install`. Une fois connecté en SSH :

```sh
sudo rpi4deck-install install
```

L'installateur récupère RetroArch, les cores et EmulationStation-RE, vérifie
leurs empreintes SHA256, écrit les configurations et active le démarrage de
l'interface sur `tty1`. Voir [installer/README.md](installer/README.md) pour les
commandes, les options et le dépannage.

### Cores RetroArch

Les archives de cores sont publiées dans les
[releases](https://github.com/JyuHo/RPi4Deck/releases). La dernière version est
téléchargeable depuis la page
[latest](https://github.com/JyuHo/RPi4Deck/releases/latest).

Chaque release contient les archives `<core>_libretro.tar.xz` et un fichier
`SHA256SUMS` pour les vérifier. Les cores sont reconstruits depuis les dépôts
upstream **chaque lundi**. Pour installer un core :

```sh
mkdir -p ~/.config/retroarch/cores
tar -xJf snes9x_libretro.tar.xz
cp snes9x/*_libretro.so ~/.config/retroarch/cores/
```

## Matériel

- Raspberry Pi 4 (2, 4 ou 8 Go de RAM) ;
- manette Wii U et son adaptation pour le Pi 4 ;
- carte microSD de qualité, ou stockage USB 3 pour les ROMs et les sauvegardes ;
- alimentation officielle ou équivalent stable ;
- refroidissement adapté au Pi 4.

## Licence

Le code et la documentation propres à RPi4Deck sont distribués sous
**GPL-3.0-or-later**. Voir [LICENSE](LICENSE).

Les composants tiers conservent leur propre licence :

- **Armbian** : GPL-2.0 ;
- **RetroArch** : GPL-3.0 ;
- **cores libretro** : licence de chaque projet upstream.

Les images et les binaires distribués ici sont des agrégats : chaque composant
reste sous sa licence d'origine. Voir [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Remerciements

- [Armbian](https://github.com/armbian/build) pour la base système ;
- [RetroArch](https://github.com/libretro/RetroArch) et les auteurs des cores
  libretro ;
- les projets open source utilisés pour l'installation et l'interface.
