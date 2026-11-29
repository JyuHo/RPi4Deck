# Firmware Teensy 2.0

Le sketch est dans
[`rpi4deck-manette/rpi4deck-manette.ino`](rpi4deck-manette/rpi4deck-manette.ino).

## Téléverser

1. Installer l'Arduino IDE et [Teensyduino](https://www.pjrc.com/teensy/td_download.html).
2. Ouvrir `rpi4deck-manette/rpi4deck-manette.ino`.
3. Outils > Board : « Teensy 2.0 », USB Type : « Keyboard + Mouse + Joystick ».
4. Brancher la Teensy sur l'ordinateur, cliquer sur Téléverser, puis appuyer sur
   le bouton de la Teensy si l'IDE le demande.

Au démarrage, la LED HOME clignote trois fois : le programme tourne. Ne pas
toucher les sticks pendant ce temps, leur position de repos est mesurée à ce
moment-là.

## Comportement

- Pas de mode clavier, de mode MAME ni de combinaisons avec POWER ou HOME :
  l'interface et RetroArch gèrent la manette directement, et les raccourcis
  passent par la hotkey.
- Les sticks atteignent la pleine course sans modes N64 / PSX : la course de
  chaque stick s'apprend dès qu'il est poussé à fond, sans inverser le sens en
  bout de course.
- Anti-rebond de 5 ms et rapport USB envoyé seulement quand quelque chose
  change, pour ne pas bloquer la lecture des autres boutons.
- Zone morte au centre (`ZONE_MORTE`) pour qu'un stick au repos ne dérive pas.

## Réglages

En haut du fichier : broches, sens des axes et zone morte.
`#define DEBUG_MANETTE` affiche les appuis et la position des sticks dans le
moniteur série de l'IDE.

La broche 11 (L) porte aussi la LED soudée sur la Teensy. Si L reste enfoncé en
permanence, retirer cette LED ou déplacer le fil sur la broche 24 et changer
`PIN_L`.

## Test sans Teensy

```sh
g++ -std=gnu++11 -Wall -o /tmp/test_manette controller/firmware/test/test_manette.cpp
/tmp/test_manette
```
