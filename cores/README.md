# Cores RetroArch

Ce dossier contient les cores libretro utilisés par le RPi4Deck.

- `build/` : scripts de compilation des cores pour arm64 ;
- `arm64/` : cores précompilés (`.so`) et archives destinées aux releases.

Chaque core reste sous sa licence d'origine. Voir
[THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md).

Les archives volumineuses sont publiées dans les releases GitHub plutôt que
committées dans Git.

## Releases

À chaque push sur `main` et **chaque lundi**, la CI reconstruit les cores
depuis les dépôts upstream et crée une release `cores-AAAAMMJJ-<commit>`
contenant les 18 archives `.tar.xz` et un fichier `SHA256SUMS`. La dernière
release est disponible ici :

https://github.com/JyuHo/RPi4Deck/releases/latest

Pour installer un core :

```sh
mkdir -p ~/.config/retroarch/cores
tar -xJf snes9x_libretro.tar.xz
cp snes9x/*_libretro.so ~/.config/retroarch/cores/
```

## Cores compilés par la CI

La liste est dans [`cores.json`](cores.json). La CI GitHub Actions compile chaque
core sur un runner **arm64 natif** (`ubuntu-24.04-arm`), vérifie que le binaire
est bien `ARM aarch64`, le passe à `strip` et publie une archive
`<core>_libretro.tar.xz` avec son SHA256.

Cores actuels :

- SNES : `snes9x` ;
- Game Boy / Game Boy Advance : `gambatte`, `mgba` ;
- Mega Drive / Master System : `genesis-plus-gx`, `picodrive` ;
- NES : `nestopia`, `fceumm` ;
- PC Engine : `beetle-pce-fast`, `beetle-supergrafx` ;
- PlayStation : `pcsx-rearmed`, `beetle-psx` ;
- Nintendo DS : `desmume`, `melonds` ;
- Nintendo 64 : `mupen64plus-next`, `parallel-n64` ;
- Dreamcast : `flycast` ;
- Saturn : `beetle-saturn` ;
- arcade : `fbneo`.

Les cores sont compilés avec `-O3 -mcpu=cortex-a72` pour rester compatibles avec
le Raspberry Pi 4, même si le runner GitHub est plus récent.
