// RPi4Deck - manette Teensy 2.0 (coque de manette Wii U, PCB de façade Helder)
//
// La Teensy se présente au Pi comme une seule manette USB : 14 boutons, la croix en 4 boutons et deux sticks
// analogiques. Pas de mode clavier ni de combinaisons cachées : ES-NE et RetroArch règlent tout (raccourcis avec
// le bouton HOME choisi comme « hotkey » dans la configuration des manettes d'ES-NE).
//
// Arduino IDE + Teensyduino : Outils > Board « Teensy 2.0 », USB Type « Keyboard + Mouse + Joystick ».
// Brochage relevé sur la console avec le mode debug (les broches de l'ancien sketch de Zark Wizard ne correspondaient pas).

// ---------------------------------------------------------------------------------------------------------------
// Réglages

// décommenter pour suivre boutons et sticks dans le moniteur série de l'IDE (Outils > Port > Emulated Serial)
//#define DEBUG_MANETTE

// broches numériques des boutons (fil vers GND, résistance de tirage interne), relevées sur la console en debug
const uint8_t PIN_A = 6;
const uint8_t PIN_B = 3;
const uint8_t PIN_X = 7;
const uint8_t PIN_Y = 0;
// Broche 11 : c'est aussi la LED orange soudée sur la Teensy. Si L reste enfoncé en permanence,
// la LED tire l'entrée vers le bas : retirer la LED ou déplacer le fil sur la broche 24 et mettre 24 ici.
const uint8_t PIN_L = 11;
const uint8_t PIN_R = 4;
const uint8_t PIN_ZL = 22;
const uint8_t PIN_ZR = 5;
const uint8_t PIN_MOINS = 2;   // Select
const uint8_t PIN_PLUS = 1;    // Start
const uint8_t PIN_L3 = 18;     // clic du stick gauche
const uint8_t PIN_R3 = 19;     // clic du stick droit
// HOME et TV : PCB violet de façade. Son bouton POWER n'arrive pas à la Teensy, le PCB gère l'alimentation seul.
const uint8_t PIN_TV = 8;
const uint8_t PIN_HOME = 9;
const uint8_t PIN_HAUT = 15;
const uint8_t PIN_BAS = 14;
const uint8_t PIN_GAUCHE = 12;
const uint8_t PIN_DROITE = 13;

// LED du bouton HOME (HOME LED 1 du PCB de façade), broche à intensité variable (PWM). Par ordre de priorité :
//   HOME enfoncé : allumée ; extinction en cours : clignote vite ; batterie faible : clignote ;
//   en charge : allumée ; ES-NE prêt : veilleuse ; Pi en train de démarrer : « respire ».
// 3 clignotements à la mise sous tension.
const uint8_t PIN_LED_HOME = 10;
const uint8_t LUMIERE_VEILLEUSE = 40;   // 0 à 255

// Charge de la batterie, en option : un fil depuis la pastille « C − » du PCB violet (LED CHRG, à la masse pendant la
// charge). Sans ce fil, la broche reste à l'état haut et la LED n'affiche jamais la charge.
const uint8_t PIN_CHARGE = 23;

// entrées analogiques des sticks (A0 = broche 21, A1 = 20, A4 = 17, A5 = 16)
const uint8_t ANA_GAUCHE_X = 5;
const uint8_t ANA_GAUCHE_Y = 4;
const uint8_t ANA_DROIT_X = 0;
const uint8_t ANA_DROIT_Y = 1;

// sens des axes, comme dans l'ancien sketch (les deux axes verticaux inversés)
const bool INVERSE_GAUCHE_X = false;
const bool INVERSE_GAUCHE_Y = true;
const bool INVERSE_DROIT_X = false;
const bool INVERSE_DROIT_Y = true;

// Zone morte autour du centre, en pas du convertisseur (0 à 1023). Monter si un stick dérive au repos.
const int ZONE_MORTE = 40;
// Course supposée d'un stick avant qu'il ait été poussé à fond. Elle s'élargit dès que le stick va plus loin :
// la pleine course est atteinte sans réglage, ce que faisaient les modes N64 / PSX de l'ancien sketch.
const int COURSE_INITIALE = 300;

// temps de stabilisation d'un bouton (anti-rebond)
const uint8_t ANTI_REBOND_MS = 5;

// ---------------------------------------------------------------------------------------------------------------
// Boutons : l'ordre donne le numéro du bouton vu par le Pi (1 à 18)

struct Bouton {
  uint8_t broche;
  bool enfonce;          // état envoyé au Pi
  uint8_t depuis;        // millis() (8 bits) du dernier changement lu sur la broche
  bool lu;               // dernier état lu
};

Bouton boutons[] = {
  {PIN_A}, {PIN_B}, {PIN_X}, {PIN_Y},                  // 1 à 4
  {PIN_L}, {PIN_R}, {PIN_ZL}, {PIN_ZR},                // 5 à 8
  {PIN_MOINS}, {PIN_PLUS}, {PIN_L3}, {PIN_R3},         // 9 à 12
  {PIN_HOME}, {PIN_TV},                                // 13 et 14
  {PIN_HAUT}, {PIN_BAS}, {PIN_GAUCHE}, {PIN_DROITE},   // 15 à 18
};
const uint8_t NB_BOUTONS = sizeof(boutons) / sizeof(boutons[0]);
const uint8_t NUMERO_HOME = 13;

// ---------------------------------------------------------------------------------------------------------------
// Sticks

struct Axe {
  uint8_t entree;
  bool inverse;
  int centre;    // mesuré au démarrage, stick au repos
  int bas;       // plus petite valeur vue
  int haut;      // plus grande valeur vue
  int envoye;    // dernière valeur envoyée (0 à 1023)
};

Axe axes[] = {
  {ANA_GAUCHE_X, INVERSE_GAUCHE_X},
  {ANA_GAUCHE_Y, INVERSE_GAUCHE_Y},
  {ANA_DROIT_X, INVERSE_DROIT_X},
  {ANA_DROIT_Y, INVERSE_DROIT_Y},
};
const uint8_t NB_AXES = sizeof(axes) / sizeof(axes[0]);

void calibrer(Axe &axe) {
  long somme = 0;
  for (uint8_t i = 0; i < 16; i++) {
    somme += analogRead(axe.entree);
    delay(2);
  }
  axe.centre = somme / 16;
  axe.bas = max(axe.centre - COURSE_INITIALE, 0);
  axe.haut = min(axe.centre + COURSE_INITIALE, 1023);
  axe.envoye = 512;
}

// valeur brute (0 à 1023) -> valeur envoyée (0 à 1023, 512 au centre)
int convertir(Axe &axe, int brut) {
  if (brut < axe.bas) axe.bas = brut;
  if (brut > axe.haut) axe.haut = brut;

  int ecart = brut - axe.centre;
  int coursePlus = axe.haut - axe.centre - ZONE_MORTE;
  int courseMoins = axe.centre - axe.bas - ZONE_MORTE;
  // un axe inversé se lit en miroir, pour que ses deux bouts donnent aussi 0 et 1023
  if (axe.inverse) {
    ecart = -ecart;
    int c = coursePlus;
    coursePlus = courseMoins;
    courseMoins = c;
  }
  long sortie = 0;
  if (ecart > ZONE_MORTE) {
    sortie = coursePlus > 0 ? (long)(ecart - ZONE_MORTE) * 511 / coursePlus : 511;
  } else if (ecart < -ZONE_MORTE) {
    sortie = courseMoins > 0 ? (long)(ecart + ZONE_MORTE) * 512 / courseMoins : -512;
  }
  return constrain(512 + sortie, 0, 1023);
}

// ---------------------------------------------------------------------------------------------------------------
// État du Pi pour la LED HOME : rpi4deck-powerd l'écrit dans deux voyants du clavier USB de la Teensy (Compose et Kana),
// que la console Linux ne touche pas. Le cœur Teensy 2.0 les reçoit dans keyboard_leds.

extern "C" volatile uint8_t keyboard_leds;

enum EtatPi { PI_DEMARRE = 0, PI_PRET = 1, PI_BATTERIE_FAIBLE = 2, PI_EXTINCTION = 3 };

uint8_t etatPi() {
  return (keyboard_leds >> 3) & 3;
}

// intensité de la LED HOME (0 à 255) à l'instant t (millis)
uint8_t lumiereHome(uint8_t etat, bool home, bool enCharge, unsigned long t) {
  if (home) return 255;
  if (etat == PI_EXTINCTION) return (t / 125) % 2 ? 255 : 0;
  if (etat == PI_BATTERIE_FAIBLE) return (t / 500) % 2 ? 255 : 0;
  if (enCharge) return 255;
  if (etat == PI_PRET) return LUMIERE_VEILLEUSE;
  // respiration : monte puis descend en 2 s, au carré pour que l'œil la voie régulière
  unsigned long phase = t % 2000;
  unsigned long v = phase < 1000 ? phase : 2000 - phase;
  return v * v * 255 / 1000000;
}

// ---------------------------------------------------------------------------------------------------------------

void envoyerAxes() {
  Joystick.X(axes[0].envoye);
  Joystick.Y(axes[1].envoye);
  Joystick.Z(axes[2].envoye);
  Joystick.Zrotate(axes[3].envoye);
}

void setup() {
  for (uint8_t i = 0; i < NB_BOUTONS; i++) {
    pinMode(boutons[i].broche, INPUT_PULLUP);
  }
  pinMode(PIN_LED_HOME, OUTPUT);
  pinMode(PIN_CHARGE, INPUT_PULLUP);

  // les rapports USB partent d'un coup, une fois par tour de boucle et seulement si quelque chose a changé
  Joystick.useManualSend(true);
  Joystick.hat(-1);
  Joystick.sliderLeft(512);
  Joystick.sliderRight(512);

  // laisser les tensions se stabiliser avant de mesurer les centres
  delay(50);
  for (uint8_t i = 0; i < NB_AXES; i++) {
    calibrer(axes[i]);
  }
  for (uint8_t i = 0; i < NB_BOUTONS; i++) {
    boutons[i].lu = boutons[i].enfonce = false;
    boutons[i].depuis = millis();
    Joystick.button(i + 1, 0);
  }
  envoyerAxes();
  Joystick.send_now();

  for (uint8_t i = 0; i < 3; i++) {
    analogWrite(PIN_LED_HOME, 255);
    delay(120);
    analogWrite(PIN_LED_HOME, 0);
    delay(120);
  }
}

void loop() {
  bool change = false;
  uint8_t maintenant = millis();

  for (uint8_t i = 0; i < NB_BOUTONS; i++) {
    Bouton &b = boutons[i];
    bool lu = digitalRead(b.broche) == LOW;
    if (lu != b.lu) {
      b.lu = lu;
      b.depuis = maintenant;
    } else if (lu != b.enfonce && (uint8_t)(maintenant - b.depuis) >= ANTI_REBOND_MS) {
      b.enfonce = lu;
      Joystick.button(i + 1, lu);
      change = true;
#ifdef DEBUG_MANETTE
      Serial.print("bouton ");
      Serial.print(i + 1);
      Serial.print(" (broche ");
      Serial.print(b.broche);
      Serial.println(lu ? ") enfonce" : ") relache");
#endif
    }
  }

  static uint8_t lumiere = 0;
  uint8_t l = lumiereHome(etatPi(), boutons[NUMERO_HOME - 1].enfonce, digitalRead(PIN_CHARGE) == LOW, millis());
  if (l != lumiere) {
    lumiere = l;
    analogWrite(PIN_LED_HOME, l);
  }

  for (uint8_t i = 0; i < NB_AXES; i++) {
    int valeur = convertir(axes[i], analogRead(axes[i].entree));
    // ignorer le bruit d'un pas pour ne pas inonder le Pi de rapports
    if (abs(valeur - axes[i].envoye) > 1 || ((valeur == 0 || valeur == 1023 || valeur == 512) && valeur != axes[i].envoye)) {
      axes[i].envoye = valeur;
      change = true;
    }
  }

  if (change) {
    envoyerAxes();
    Joystick.send_now();
  }

#ifdef DEBUG_MANETTE
  static unsigned long dernierAffichage = 0;
  if (millis() - dernierAffichage > 500) {
    dernierAffichage = millis();
    for (uint8_t i = 0; i < NB_AXES; i++) {
      Serial.print(i < 2 ? "gauche " : "droit ");
      Serial.print(i % 2 ? "Y=" : "X=");
      Serial.print(axes[i].envoye);
      Serial.print(i == NB_AXES - 1 ? "\n" : "  ");
    }
  }
#endif

  delay(1);
}
