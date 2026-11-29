# Manette (Teensy 2.0)

> Documentation reprise de l'ancien dépôt. Les mentions d'ES-NE et de
> `rpi4deck-powerd` décrivent l'installation d'origine ; elles seront adaptées
> à la nouvelle image.

`rpi4deck-manette/rpi4deck-manette.ino` est le programme de la Teensy 2.0 qui lit les boutons et les sticks de la coque
Wii U et les boutons HOME et TV du PCB violet de Helder (son bouton POWER gère l'alimentation seul, sans la Teensy). Le brochage a été relevé sur la console avec le mode debug.

## Câblage

![Schéma de câblage](cablage.svg)

Le schéma est produit par `python3 controller/tools/cablage.py` : après un changement de broche dans le sketch,
reporter la broche dans ce script et le relancer.

## Vérifications sur la console

Le câblage du schéma est cohérent avec le code et l'image. Ces points ne se vérifient que sur la console :

1. **I2C en 3,3 V.** RetroPSU alimenté, mesurer SDA et SCL par rapport à GND : 3,3 V au plus. Du 5 V sur ces fils
   abîmerait le Pi.
2. **Allumage.** Le PCB violet ne garde le courant que lorsque le TX du Pi passe à l'état haut, quand le firmware
   démarre (1 à 3 s). Si la console s'éteint dès qu'on relâche le bouton, c'est qu'il faut le tenir plus longtemps.
3. **Extinction.** Après « Éteindre » dans ES-NE, le courant doit être coupé une fois la LED verte du Pi éteinte.
   Si le Pi reste alimenté (LED rouge allumée), lancer `sudo rpi-eeprom-config --edit`, ajouter
   `POWER_OFF_ON_HALT=1` et redémarrer : à l'arrêt, le Pi coupe alors son 3,3 V et TX retombe.
4. **Tension du Pi.** Le 5 V passe par le PCB violet. Après un long moment de jeu lourd (N64, Dreamcast),
   `dmesg | grep -i voltage` ne doit rien afficher. Un « Undervoltage detected » vient de fils 5 V ou GND trop fins,
   ou d'une chute de tension dans le PCB.
5. **Batterie.** `sudo rpi4deck-powerd --once` affiche la tension lue par la jauge ; elle doit être proche de celle
   mesurée au multimètre sur la batterie.
6. **Manette.** Au démarrage, la LED HOME clignote trois fois. Si L reste enfoncé, voir la broche 11 plus bas.

## Téléverser

1. Installer l'Arduino IDE et [Teensyduino](https://www.pjrc.com/teensy/td_download.html).
2. Ouvrir `firmware/rpi4deck-manette/rpi4deck-manette.ino`.
3. Outils > Board : « Teensy 2.0 », USB Type : « Keyboard + Mouse + Joystick ».
4. Brancher la Teensy sur l'ordinateur, cliquer sur Téléverser, puis appuyer sur le bouton de la Teensy si l'IDE le demande.

Au démarrage, la LED HOME clignote trois fois : le programme tourne. Ne pas toucher les sticks pendant ce temps, leur
position de repos est mesurée à ce moment-là.

## Ce que voit le Pi

Une seule manette USB, toujours dans le même mode :

| Bouton | N° | Bouton | N° | Bouton | N° |
|---|---|---|---|---|---|
| A | 1 | ZL | 7 | HOME | 13 |
| B | 2 | ZR | 8 | TV | 14 |
| X | 3 | − | 9 | Haut | 15 |
| Y | 4 | + | 10 | Bas | 16 |
| L | 5 | clic stick gauche | 11 | Gauche | 17 |
| R | 6 | clic stick droit | 12 | Droite | 18 |

Stick gauche sur les axes X et Y, stick droit sur Z et Rz. Au premier démarrage, ES-NE demande de configurer la
manette : choisir HOME pour « hotkey ». Les raccourcis en jeu (HOME + + pour quitter, etc.) viennent de là.

## Volume et luminosité : HOME + croix

Partout (ES-NE, RetroArch, émulateurs autonomes), le service `rpi4deck-powerd` lit la manette (section
`[pad_shortcuts]` de `/etc/rpi4deck/power.conf`) :

| Combinaison | Effet |
|---|---|
| HOME + Haut / Bas | volume ± 5 % (tenu : répété) |
| HOME + Gauche / Droite | luminosité ± 10 %, si l'écran se règle |

HOME n'est utilisé ni par ES-NE ni par les raccourcis de RetroArch écrits par ES-NE (Select + Start, Select + R3,
Select + R1), et aucun raccourci RetroArch n'est sur la croix : pas de conflit. La direction reste vue par ES-NE ou par
le jeu (la sélection bouge d'une ligne dans ES-NE). Le volume passe par PipeWire ou PulseAudio (`wpctl` / `pactl`) s'ils
tournent, sinon par le mixeur ALSA par défaut, celui qu'ES-NE affiche. En jeu, RetroArch affiche le niveau.

**Luminosité.** L'écran arrive par HDMI sur sa carte de commande : le Pi ne touche pas au rétroéclairage. Deux voies
seulement, prises dans cet ordre si elles existent :

- un rétroéclairage déclaré au noyau (`/sys/class/backlight`) : il faut relier l'entrée PWM du rétroéclairage de la
  carte de l'écran (pastille « PWM », « BL_ADJ » ou « ADJ » du convertisseur des LED, selon la carte) à une broche PWM
  du Pi, par exemple GPIO18 (broche 12), masse commune, et décrire ce rétroéclairage dans `config.txt` (overlay
  `pwm` et un nœud `pwm-backlight`). Vérifier d'abord la tension de cette entrée : 3,3 V au plus ;
- DDC/CI par le câble HDMI, si la carte de l'écran le propose (rare sur ces cartes) : `sudo apt install ddcutil`, puis
  `sudo ddcutil getvcp 10` doit afficher la luminosité.

Sans l'un ou l'autre, HOME + gauche / droite affiche « Luminosité non réglable sur cet écran ».

## LED HOME

Par ordre de priorité :

| Situation | LED HOME |
|---|---|
| HOME enfoncé | allumée |
| Extinction en cours | clignote vite |
| Batterie faible | clignote (une fois par seconde) |
| En charge | allumée |
| ES-NE prêt | veilleuse |
| Le Pi démarre | respire doucement |

Le Pi (service `rpi4deck-powerd`, section `[home_led]` de `/etc/rpi4deck/power.conf`) passe son état à la Teensy
par deux voyants du clavier USB de la Teensy, Compose et Kana, sans fil en plus.

La charge, en option, demande un fil : de la pastille « C − » du PCB violet (LED CHRG) vers la broche 23 de la Teensy.
Pendant la charge, le chargeur met cette pastille à la masse. Sans ce fil, la LED n'affiche jamais la charge. La
Teensy n'est alimentée que console allumée : console éteinte, ce sont les LED CHRG et FULL du PCB violet qui
renseignent.

## Différences avec l'ancien sketch

- Plus de mode clavier, de mode MAME ni de combinaisons avec POWER ou HOME : ES-NE et RetroArch gèrent la manette
  directement, et les raccourcis passent par la hotkey.
- Les sticks atteignent la pleine course sans les modes N64 / PSX : la course de chaque stick s'apprend dès qu'il est
  poussé à fond. L'ancien calcul (`abs()` après multiplication) renvoyait le stick dans l'autre sens en bout de course.
- Plus de `delay(150)` à chaque appui, qui bloquait la lecture des autres boutons : anti-rebond de 5 ms, rapport USB
  envoyé seulement quand quelque chose change.
- Zone morte au centre (`ZONE_MORTE`) pour qu'un stick au repos ne dérive pas.

## Réglages

En haut du fichier : broches, sens des axes, zone morte. `#define DEBUG_MANETTE` affiche les appuis et la position
des sticks dans le moniteur série de l'IDE.

La broche 11 (L) porte aussi la LED soudée sur la Teensy. Si L reste enfoncé en permanence,
retirer cette LED ou déplacer le fil sur la broche 24 et changer `PIN_L`.

## Essai sans la Teensy

```sh
g++ -std=gnu++11 -Wall -o /tmp/test_manette controller/test/test_manette.cpp && /tmp/test_manette
```
