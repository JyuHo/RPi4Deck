# Build des cores

Compilation des cores libretro pour Raspberry Pi 4 (arm64).

`build-core.sh <nom>` lit `../cores.json`, clone le dépôt upstream, compile avec
`platform=unix` (ou CMake pour mGBA), vérifie que le binaire est `ARM aarch64`,
le passe à `strip` et écrit dans `../dist/` :

- `<nom>_libretro.tar.xz` ;
- `<nom>_libretro.tar.xz.sha256`.

La CI utilise un runner `ubuntu-24.04-arm` pour compiler nativement en arm64.

```sh
./cores/build/build-core.sh snes9x
```
