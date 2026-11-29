# Build des cores

Scripts de compilation des cores libretro pour Raspberry Pi 4 (arm64).

Chaque script devra :

1. récupérer la version upstream du core ;
2. le compiler pour arm64 avec les options adaptées au Pi 4 ;
3. copier le `.so` et ses fichiers de licence dans `../arm64/` ;
4. produire une archive `.tar.xz` pour la release.
