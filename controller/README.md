# Manette (Teensy 2.0)

La manette Wii U du RPi4Deck utilise une Teensy 2.0 pour lire les boutons, la
croix et les sticks, et se présenter au Raspberry Pi 4 comme une seule manette
USB.

## Contenu

| Dossier | Rôle |
| --- | --- |
| [hardware/](hardware/README.md) | Schéma de câblage, brochage, alimentation, LED et vérifications sur la console. |
| [firmware/](firmware/README.md) | Sketch Teensy, téléversement, réglages et test. |
| [tools/](tools/README.md) | Générateur du schéma de câblage. |

## Démarrage rapide

1. Câbler la manette en suivant [hardware/README.md](hardware/README.md).
2. Téléverser le firmware avec [firmware/README.md](firmware/README.md).
3. Tester le sketch sans Teensy :

```sh
g++ -std=gnu++11 -Wall -o /tmp/test_manette controller/firmware/test/test_manette.cpp
/tmp/test_manette
```
