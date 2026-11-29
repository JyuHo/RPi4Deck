# Licences des composants tiers

RPi4Deck distribue une image système et des binaires qui proviennent de projets
tiers. Chacun reste sous sa licence d'origine ; la licence GPL-3.0-or-later du
dépôt ne les remplace pas.

## Armbian

- Projet : <https://github.com/armbian/build>
- Licence : GPL-2.0.
- Les scripts, noyaux, paquets et fichiers provenant d'Armbian restent sous
  GPL-2.0.
- Les sources correspondantes sont disponibles dans le dépôt Armbian et, lorsque
  le dépôt les inclut, dans le dossier `Armbian/` avec son fichier `LICENSE`.

## RetroArch

- Projet : <https://github.com/libretro/RetroArch>
- Licence : GPL-3.0.
- Les binaires RetroArch précompilés conservent leur licence et leurs mentions
  de copyright.

## Cores libretro

Chaque core est un projet séparé, avec sa propre licence (GPL-2.0, GPL-3.0,
licences permissives, etc.). Lorsque des cores précompilés sont ajoutés au
dépôt ou aux releases, leur nom, leur version, leur dépôt source et leur licence
seront indiqués ici.

## Image système

L'image RPi4Deck est un agrégat de logiciels indépendants : noyau, système
Debian/Armbian, RetroArch, cores, scripts et fichiers de configuration. Chaque
composant reste régi par sa licence. Les sources des composants GPL utilisés
pour construire l'image sont disponibles auprès des projets upstream et, pour
les parties propres à RPi4Deck, dans ce dépôt.

## Manette Wii U

Le projet n'inclut pas de code propriétaire Nintendo. Les noms « Wii U » et
« Wii U GamePad » sont utilisés pour décrire le matériel compatible.
