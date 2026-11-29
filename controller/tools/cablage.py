#!/usr/bin/env python3
"""Dessine controller/hardware/cablage.svg, le schéma de câblage de la manette.

Le brochage vient de rpi4deck-manette.ino : changer une broche là-bas, puis la changer ici et relancer
python3 controller/tools/cablage.py
"""
from pathlib import Path
from xml.sax.saxutils import escape

# broche Teensy 2.0 -> nom imprimé sur la carte (port de l'ATmega32U4)
PORT = {0: "B0", 1: "B1", 2: "B2", 3: "B3", 4: "B7", 5: "D0", 6: "D1", 7: "D2", 8: "D3", 9: "C6", 10: "C7",
        11: "D6", 12: "D7", 13: "B4", 14: "B5", 15: "B6", 16: "F7", 17: "F6", 18: "F5", 19: "F4", 20: "F1",
        21: "F0", 22: "D4", 23: "D5", 24: "E6"}

# (signal, broche, groupe) ; côté gauche de la Teensy
GAUCHE = [
    ("Y", 0, "droite"), ("+ (Start)", 1, "droite"), ("− (Select)", 2, "droite"), ("B", 3, "droite"),
    ("R", 4, "droite"), ("ZR", 5, "droite"), ("A", 6, "droite"), ("X", 7, "droite"),
    ("L", 11, "gauche"), ("Gauche", 12, "gauche"), ("Droite", 13, "gauche"), ("Bas", 14, "gauche"),
    ("Haut", 15, "gauche"), ("ZL", 22, "gauche"),
]
# côté droit de la Teensy
DROITE = [
    ("X", 16, "stickg", "A5"), ("Y", 17, "stickg", "A4"), ("clic (L3)", 18, "stickg", None),
    ("X", 21, "stickd", "A0"), ("Y", 20, "stickd", "A1"), ("clic (R3)", 19, "stickd", None),
    ("TV", 8, "facade", None), ("HOME", 9, "facade", None), ("HOME LED1", 10, "facade", None),
    ("C − (LED CHRG), en option", 23, "facade", None),
]

COULEUR = {
    "droite": "#2563eb", "gauche": "#0d9488", "stickg": "#d97706", "stickd": "#c2410c",
    "facade": "#7c3aed", "alim": "#dc2626", "masse": "#111827", "i2c": "#0891b2",
    "usb": "#4b5563", "tx": "#16a34a",
}

W, H = 1400, 1180
ROW = 32
TOP = 150
svg = []


def t(x, y, s, size=15, anchor="start", weight="normal", fill="#111827", italic=False):
    style = ' font-style="italic"' if italic else ""
    svg.append(f'<text x="{x}" y="{y}" font-size="{size}" text-anchor="{anchor}" font-weight="{weight}" '
               f'fill="{fill}"{style}>{escape(s)}</text>')


def rect(x, y, w, h, stroke="#111827", fill="#ffffff", rx=10, dash=False, sw=2):
    d = ' stroke-dasharray="8 6"' if dash else ""
    svg.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}" stroke="{stroke}" '
               f'stroke-width="{sw}"{d}/>')


def line(points, color, dash=False, sw=2.5):
    d = ' stroke-dasharray="8 6"' if dash else ""
    pts = " ".join(f"{x},{y}" for x, y in points)
    svg.append(f'<polyline points="{pts}" fill="none" stroke="{color}" stroke-width="{sw}"{d} '
               f'stroke-linejoin="round"/>')


def dot(x, y, color):
    svg.append(f'<circle cx="{x}" cy="{y}" r="4.5" fill="{color}"/>')


# --- titre
t(40, 50, "RPi4Deck : câblage de la manette", 28, weight="bold")
t(40, 80, "Teensy 2.0, boutons et sticks de la coque Wii U, PCB violet de façade, RetroPSU, batterie et Raspberry Pi 4.", 16,
  fill="#374151")
t(40, 104, "Trait plein : confirmé par le code de la manette ou par toi.  Pointillés : à vérifier sur la console.", 16,
  fill="#374151")

# --- Teensy
TX0, TW = 520, 360
ECART = 26  # espace entre deux groupes de fils


def positions(liste):
    """hauteur de chaque fil, avec un espace à chaque changement de groupe"""
    ys, y, avant = [], TOP + 95, None
    for item in liste:
        if avant is not None and item[2] != avant:
            y += ECART + 22
        ys.append(y)
        y += ROW
        avant = item[2]
    return ys


YG, YD = positions(GAUCHE), positions(DROITE)
y_vcc = YD[-1] + ROW + ECART
y_gnd = y_vcc + ROW
TH = max(YG[-1], y_gnd) - TOP + 70
rect(TX0, TOP, TW, TH, fill="#f3f4f6", sw=3)
t(TX0 + TW / 2, TOP + 32, "Teensy 2.0", 22, "middle", "bold")
t(TX0 + TW / 2, TOP + 54, "broche (nom imprimé)", 13, "middle", fill="#4b5563", italic=True)

pin_g = {}
for i, (nom, broche, groupe) in enumerate(GAUCHE):
    y = YG[i]
    t(TX0 + 14, y + 5, f"{broche} ({PORT[broche]})", 15, weight="bold", fill=COULEUR[groupe])
    dot(TX0, y, COULEUR[groupe])
    pin_g[(nom, broche)] = y

pin_d = {}
for i, (nom, broche, groupe, ana) in enumerate(DROITE):
    y = YD[i]
    lab = f"{broche} ({PORT[broche]}{', ' + ana if ana else ''})"
    t(TX0 + TW - 14, y + 5, lab, 15, "end", "bold", COULEUR[groupe])
    dot(TX0 + TW, y, COULEUR[groupe])
    pin_d[(nom, broche)] = y

# VCC et GND de la Teensy, côté droit sous les signaux
t(TX0 + TW - 14, y_vcc + 5, "VCC (5 V)", 15, "end", "bold", COULEUR["alim"])
dot(TX0 + TW, y_vcc, COULEUR["alim"])
t(TX0 + TW - 14, y_gnd + 5, "GND", 15, "end", "bold", COULEUR["masse"])
dot(TX0 + TW, y_gnd, COULEUR["masse"])
t(TX0 + TW / 2, TOP + TH - 16, "USB : vers un port USB du Pi", 14, "middle", fill=COULEUR["usb"])

# --- boutons, à gauche
BX, BW = 40, 300
groupes_g = [("droite", "Boutons côté droit"), ("gauche", "Croix et gâchettes gauches")]
for groupe, titre in groupes_g:
    ys = [pin_g[(n, b)] for n, b, g in GAUCHE if g == groupe]
    y0, y1 = min(ys) - 42, max(ys) + 18
    rect(BX, y0, BW, y1 - y0, COULEUR[groupe], "#ffffff")
    t(BX + 14, y0 + 22, titre, 16, weight="bold", fill=COULEUR[groupe])
    for n, b, g in GAUCHE:
        if g != groupe:
            continue
        y = pin_g[(n, b)]
        t(BX + 40, y + 5, n, 15)
        # bouton : un contact entre la broche et GND
        svg.append(f'<circle cx="{BX + 24}" cy="{y}" r="6" fill="none" stroke="{COULEUR[groupe]}" '
                   f'stroke-width="2"/>')
        line([(BX + BW, y), (TX0, y)], COULEUR[groupe])
t(BX, TOP + TH + 24, "Chaque bouton relie sa broche à GND (pas de résistance :", 14, fill="#374151")
t(BX, TOP + TH + 44, "la Teensy active son tirage interne).", 14, fill="#374151")

# --- sticks et façade, à droite
SX, SW = 1010, 350
for groupe, titre in [("stickg", "Stick gauche"), ("stickd", "Stick droit")]:
    ys = [pin_d[(n, b)] for n, b, g, a in DROITE if g == groupe]
    y0, y1 = min(ys) - 42, max(ys) + 18
    rect(SX, y0, SW, y1 - y0, COULEUR[groupe])
    t(SX + 14, y0 + 22, titre, 16, weight="bold", fill=COULEUR[groupe])
    for n, b, g, a in DROITE:
        if g == groupe:
            y = pin_d[(n, b)]
            t(SX + 14, y + 5, n + (" (potentiomètre)" if a else " (contact vers GND)"), 15)
            line([(TX0 + TW, y), (SX, y)], COULEUR[groupe])

# PCB Helder (façade)
ys = [pin_d[(n, b)] for n, b, g, a in DROITE if g == "facade"]
HY0 = min(ys) - 42
HY1 = max(ys) + 18
rect(SX, HY0, SW, HY1 - HY0, COULEUR["facade"], "#f5f3ff")
t(SX + 14, HY0 + 22, "PCB violet de façade (Helder)", 16, weight="bold", fill=COULEUR["facade"])
for n, b, g, a in DROITE:
    if g == "facade":
        y = pin_d[(n, b)]
        t(SX + 14, y + 5, n + ("  ← sortie Teensy" if n.startswith("HOME LED") else ""), 15)
        # le fil de charge est à ajouter : en pointillés
        line([(TX0 + TW, y), (SX, y)], COULEUR["facade"], dash=b == 23)

# alimentation des sticks
line([(TX0 + TW, y_vcc), (TX0 + TW + 60, y_vcc)], COULEUR["alim"], dash=True)
line([(TX0 + TW, y_gnd), (TX0 + TW + 60, y_gnd)], COULEUR["masse"], dash=True)
t(TX0 + TW + 68, y_vcc + 5, "5 V des deux sticks", 14, fill=COULEUR["alim"])
t(TX0 + TW + 68, y_gnd + 5, "GND des sticks et des boutons", 14)

# --- partie alimentation : batterie, RetroPSU, PCB violet de façade, Pi
PY = TOP + TH + 90
t(40, PY, "Alimentation et liaison au Pi", 22, weight="bold")
BOX_Y, BOX_H = PY + 30, 290

# batterie
BX2, BW2 = 40, 230
rect(BX2, BOX_Y + 60, BW2, 110, "#111827", "#f9fafb")
t(BX2 + 14, BOX_Y + 88, "Batterie Megabat 4.5", 17, weight="bold")
dot(BX2 + BW2, BOX_Y + 130, "#111827")
t(BX2 + BW2 - 14, BOX_Y + 135, "+ / −", 15, "end")

# RetroPSU (carte noire)
RX, RW = 470, 400
rect(RX, BOX_Y, RW, BOX_H, "#111827", "#f9fafb", sw=3)
t(RX + 14, BOX_Y + 26, "RetroPSU", 17, weight="bold")
t(RX + 14, BOX_Y + 46, "charge par micro-USB, jauge ADS1015 (I2C 0x48)", 12, fill="#4b5563", italic=True)
gauche = {"BAT+ / BAT−": BOX_Y + 130, "EN": BOX_Y + 200}
for nom, y in gauche.items():
    t(RX + 14, y + 5, nom, 15)
    dot(RX, y, "#111827")
t(RX + 14, BOX_Y + 222, "allume / éteint la carte", 12, fill="#4b5563", italic=True)
droite = [("OUTPUT 5V", "broche 2 ou 4 : 5 V", COULEUR["alim"]),
          ("OUTPUT GND", "broche 6 : GND", COULEUR["masse"]),
          ("SDA", "broche 3 : SDA", COULEUR["i2c"]),
          ("SCL", "broche 5 : SCL", COULEUR["i2c"])]

# Raspberry Pi 4
PX, PW = 1010, 350
rect(PX, BOX_Y, PW, BOX_H, "#15803d", "#f0fdf4", sw=3)
t(PX + 14, BOX_Y + 26, "Raspberry Pi 4 (connecteur GPIO)", 17, weight="bold", fill="#15803d")

# une ligne droite par fil, de la même hauteur sur les deux cartes
for i, (nom, broche, couleur) in enumerate(droite):
    y = BOX_Y + 100 + i * 42
    t(RX + RW - 14, y + 5, nom, 15, "end")
    dot(RX + RW, y, couleur)
    if i == 0:
        # le 5 V du RetroPSU ne va pas au Pi : il passe par le PCB violet (VCC-IN -> VCC-OUT), plus bas
        continue
    t(PX + 14, y + 5, broche, 15)
    dot(PX, y, "#15803d")
    line([(RX + RW, y), (PX, y)], couleur)
Y_PI_5V = BOX_Y + 66
t(PX + 14, Y_PI_5V + 5, "broche 2 ou 4 : 5 V", 15)
dot(PX, Y_PI_5V, "#15803d")

line([(BX2 + BW2, BOX_Y + 130), (RX, gauche["BAT+ / BAT−"])], "#111827")

# PCB violet de façade, partie alimentation
VY, VH = BOX_Y + BOX_H + 50, 200
rect(RX, VY, RW, VH, COULEUR["facade"], "#f5f3ff", sw=3)
t(RX + 14, VY + 26, "PCB violet de façade (Helder)", 17, weight="bold", fill=COULEUR["facade"])
t(RX + 14, VY + 46, "SI4562CDY, SI2301CDS, MBR0520, LED CHRG / FULL", 12, fill="#4b5563", italic=True)
t(RX + 14, VY + 64, "HOME, TV, LED1, C − : vers la Teensy. POWER : PCB seul", 13,
  fill=COULEUR["facade"], italic=True)
violet = {"TX": VY + 100, "VCC-IN": VY + 130, "GND": VY + 160, "VCC-OUT": VY + 190 - 4}
for nom, y in violet.items():
    t(RX + 14, y + 5, nom, 15)
    if nom == "TX":
        dot(RX, y, COULEUR["facade"])
# TX du PCB violet : sur le GPIO14 (TX) du Pi, par-dessous le PCB
Y_PI_TX = BOX_Y + 100 + 4 * 42
t(PX + 14, Y_PI_TX + 5, "broche 8 : GPIO14 TX", 15)
dot(PX, Y_PI_TX, "#15803d")
y_bas = VY + VH + 22
xt = PX - 30
line([(RX, violet["TX"]), (RX - 60, violet["TX"]), (RX - 60, y_bas), (xt, y_bas), (xt, Y_PI_TX), (PX, Y_PI_TX)],
     COULEUR["tx"])
# EN du RetroPSU : pas branchée
t(RX - 12, gauche["EN"] + 5, "non branchée", 13, "end", fill="#4b5563", italic=True)

# GND du PCB violet : commun avec le RetroPSU et le Pi, rejoint le fil de masse
y_masse = BOX_Y + 100 + 42
xj = RX + RW + 45
t(RX + RW - 14, violet["GND"] + 5, "masse commune", 13, "end", fill="#4b5563", italic=True)
dot(RX + RW, violet["GND"], COULEUR["masse"])
line([(RX + RW, violet["GND"]), (xj, violet["GND"]), (xj, y_masse)], COULEUR["masse"])
dot(xj, y_masse, COULEUR["masse"])
# VCC-IN du PCB violet : sur le 5 V du RetroPSU
xv = RX + RW + 25
t(RX + RW - 14, violet["VCC-IN"] + 5, "5 V du RetroPSU", 13, "end", fill="#4b5563", italic=True)
dot(RX + RW, violet["VCC-IN"], COULEUR["alim"])
line([(RX + RW, BOX_Y + 100), (xv, BOX_Y + 100), (xv, violet["VCC-IN"]), (RX + RW, violet["VCC-IN"])], COULEUR["alim"])
# VCC-OUT du PCB violet : alimente le Pi
xo = RX + RW + 70
t(RX + RW - 14, violet["VCC-OUT"] + 5, "5 V vers le Pi", 13, "end", fill="#4b5563", italic=True)
dot(RX + RW, violet["VCC-OUT"], COULEUR["alim"])
line([(RX + RW, violet["VCC-OUT"]), (xo, violet["VCC-OUT"]), (xo, Y_PI_5V), (PX, Y_PI_5V)], COULEUR["alim"])

# notes
NY = VY + VH + 60
notes = [
    "• PCB violet : interrupteur d'alimentation du Pi (VCC-IN depuis le 5 V du RetroPSU, VCC-OUT vers le Pi). Son TX suit le",
    "  GPIO14 du Pi : haut tant que le Pi tourne, il retombe à l'extinction et le 5 V est coupé. Activer enable_uart=1 dans config.txt.",
    "• Broche 11 de la Teensy (L) : la LED soudée sur la Teensy est aussi sur cette broche ; si L reste enfoncé,",
    "  retirer la LED ou passer le fil sur la broche 24 (E6) et changer PIN_L dans le code.",
    "• Tout changement de broche se fait en haut de rpi4deck-manette.ino, puis ici (controller/tools/cablage.py).",
]
for i, n in enumerate(notes):
    t(40, NY + i * 22, n, 14, fill="#374151")

out = Path(__file__).resolve().parent.parent / "hardware" / "cablage.svg"
H = NY + len(notes) * 22 + 20
out.write_text(
    f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" '
    f'font-family="DejaVu Sans, Arial, Helvetica, sans-serif">\n'
    f'<rect width="{W}" height="{H}" fill="#ffffff"/>\n' + "\n".join(svg) + "\n</svg>\n",
    encoding="utf-8")
print(out)
