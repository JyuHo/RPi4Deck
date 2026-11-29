# Outils de la manette

## Schéma de câblage

`cablage.py` dessine `../hardware/cablage.svg` à partir du brochage du sketch.

Après un changement de broche dans
`../firmware/rpi4deck-manette/rpi4deck-manette.ino`, reporter la broche dans ce
script puis relancer :

```sh
python3 controller/tools/cablage.py
```
