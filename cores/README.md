# Cores RetroArch

Ce dossier contient les cores libretro utilisés par le RPi4Deck.

- `build/` : scripts de compilation des cores pour arm64 ;
- `arm64/` : cores précompilés (`.so`) et archives destinées aux releases.

Chaque core reste sous sa licence d'origine. Voir
[THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md).

Les archives volumineuses doivent être publiées dans les releases GitHub plutôt
que committées dans Git.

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
