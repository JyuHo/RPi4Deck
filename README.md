# RPi4Deck

**A Raspberry Pi 4 inside a Wii U GamePad, for retro gaming.**

RPi4Deck transforme un Raspberry Pi 4 et une manette Wii U en console portable de
retrogaming. Le projet fournit une image Armbian allégée, les cores RetroArch
précompilés et les scripts d'installation et de mise à jour.

> Le projet est en cours de construction. L'image, les cores et l'installateur
> seront ajoutés progressivement.

## Contenu prévu

| Élément | Rôle |
| --- | --- |
| `image/` | Image Armbian pour Raspberry Pi 4, sans bureau lourd, à écrire sur microSD. |
| `cores/` | Cores RetroArch précompilés pour arm64. |
| `installer/` | Scripts d'installation, de mise à jour et de configuration. |
| `controller/` | Firmware et câblage du contrôleur de la manette Wii U. |
| `tools/` | Outils de construction et de publication des archives. |
| `docs/` | Documentation de montage, de build et de dépannage. |

## État du projet

- [ ] Image Armbian
- [ ] Cores RetroArch précompilés
- [ ] Installateur
- [ ] Documentation de montage et d'installation

## Installation

Les images et les archives de cores seront publiées dans les
[releases](https://github.com/JyuHo/RPi4Deck/releases). Tant que le dépôt ne
contient que la documentation, il n'y a pas encore d'image à flasher.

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
