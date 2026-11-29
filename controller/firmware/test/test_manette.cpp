// Essai du sketch sur un PC : les fonctions Arduino et Teensy sont simulées, le sketch est inclus tel quel.
// g++ -std=gnu++11 -Wall -o test_manette controller/firmware/test/test_manette.cpp && ./test_manette
#include <cassert>
#include <cstdio>
#include <cstdint>
#include <cstdlib>
#include <algorithm>

using std::max;
using std::min;

// --- Arduino simulé
#define INPUT_PULLUP 2
#define OUTPUT 1
#define HIGH 1
#define LOW 0
#define constrain(x, a, b) ((x) < (a) ? (a) : ((x) > (b) ? (b) : (x)))

static unsigned long horloge = 0;
static int niveau[32];        // niveau lu sur les broches numériques (1 = relâché, tirage interne)
static int mode[32];
static int analogique[12];
static int led[32];

unsigned long millis() { return horloge; }
void delay(unsigned long ms) { horloge += ms; }
void pinMode(uint8_t p, int m) { mode[p] = m; }
int digitalRead(uint8_t p) { return niveau[p]; }
void digitalWrite(uint8_t p, int v) { led[p] = v; }
void analogWrite(uint8_t p, int v) { assert(v >= 0 && v <= 255); led[p] = v; }
extern "C" volatile uint8_t keyboard_leds;
volatile uint8_t keyboard_leds = 0;
int analogRead(uint8_t a) { return analogique[a]; }

struct SerialSim {
  template <class T> void print(T) {}
  template <class T> void println(T) {}
} Serial;

struct JoystickSim {
  int boutons[33] = {0};
  int x = -1, y = -1, z = -1, rz = -1, hatv = 99;
  int envois = 0;
  bool manuel = false;
  void button(int n, int v) { assert(n >= 1 && n <= 32); boutons[n] = v; }
  void X(int v) { x = v; }
  void Y(int v) { y = v; }
  void Z(int v) { z = v; }
  void Zrotate(int v) { rz = v; }
  void sliderLeft(int) {}
  void sliderRight(int) {}
  void hat(int v) { hatv = v; }
  void useManualSend(bool m) { manuel = m; }
  void send_now() { envois++; }
} Joystick;

#include "../rpi4deck-manette/rpi4deck-manette.ino"

static void tours(int n) { for (int i = 0; i < n; i++) loop(); }

int main() {
  for (int i = 0; i < 32; i++) niveau[i] = HIGH;
  for (int i = 0; i < 12; i++) analogique[i] = 520;   // centres un peu décalés, comme un vrai stick
  analogique[ANA_DROIT_Y] = 480;

  // chaque broche ne sert qu'une fois, LED comprise
  assert(NB_BOUTONS == 18);
  for (uint8_t i = 0; i < NB_BOUTONS; i++) {
    assert(boutons[i].broche != PIN_LED_HOME);
    for (uint8_t j = i + 1; j < NB_BOUTONS; j++) assert(boutons[i].broche != boutons[j].broche);
  }

  setup();
  assert(Joystick.manuel);
  for (uint8_t i = 0; i < NB_BOUTONS; i++) assert(mode[boutons[i].broche] == INPUT_PULLUP);
  assert(mode[PIN_LED_HOME] == OUTPUT && led[PIN_LED_HOME] == 0);
  assert(mode[PIN_CHARGE] == INPUT_PULLUP);
  for (uint8_t i = 0; i < NB_BOUTONS; i++) assert(boutons[i].broche != PIN_CHARGE);

  // LED HOME : le Pi démarre, elle respire (éteinte, puis pleine à 1 s, puis de nouveau éteinte)
  assert(lumiereHome(PI_DEMARRE, false, false, 0) == 0);
  assert(lumiereHome(PI_DEMARRE, false, false, 500) > 50 && lumiereHome(PI_DEMARRE, false, false, 500) < 100);
  assert(lumiereHome(PI_DEMARRE, false, false, 1000) == 255);
  assert(lumiereHome(PI_DEMARRE, false, false, 1999) == 0);
  // veilleuse, charge, batterie faible (1 Hz), extinction (4 Hz), et HOME qui passe avant tout
  assert(lumiereHome(PI_PRET, false, false, 1234) == LUMIERE_VEILLEUSE);
  assert(lumiereHome(PI_PRET, false, true, 1234) == 255);
  assert(lumiereHome(PI_BATTERIE_FAIBLE, false, true, 100) == 0 && lumiereHome(PI_BATTERIE_FAIBLE, false, true, 600) == 255);
  assert(lumiereHome(PI_EXTINCTION, false, false, 100) == 0 && lumiereHome(PI_EXTINCTION, false, false, 130) == 255);
  for (uint8_t e = 0; e < 4; e++) assert(lumiereHome(e, true, false, 100) == 255);

  // l'état du Pi arrive par les voyants Compose (bit 3) et Kana (bit 4) du clavier, les autres voyants n'y changent rien
  keyboard_leds = 0x08 | 0x07;
  assert(etatPi() == PI_PRET);
  keyboard_leds = 0x10;
  assert(etatPi() == PI_BATTERIE_FAIBLE);
  keyboard_leds = 0x18;
  assert(etatPi() == PI_EXTINCTION);
  // Interface prête : la boucle met la veilleuse, la charge allume la LED
  keyboard_leds = 0x08;
  tours(2);
  assert(led[PIN_LED_HOME] == LUMIERE_VEILLEUSE);
  niveau[PIN_CHARGE] = LOW;
  tours(2);
  assert(led[PIN_LED_HOME] == 255);
  niveau[PIN_CHARGE] = HIGH;
  tours(2);
  assert(led[PIN_LED_HOME] == LUMIERE_VEILLEUSE);
  assert(Joystick.x == 512 && Joystick.y == 512 && Joystick.z == 512 && Joystick.rz == 512);

  // au repos : rien n'est envoyé
  int envois = Joystick.envois;
  tours(50);
  assert(Joystick.envois == envois);

  // chaque broche donne son bouton, après l'anti-rebond seulement
  const uint8_t attendu[][2] = {
    {PIN_A, 1}, {PIN_B, 2}, {PIN_X, 3}, {PIN_Y, 4}, {PIN_L, 5}, {PIN_R, 6}, {PIN_ZL, 7}, {PIN_ZR, 8},
    {PIN_MOINS, 9}, {PIN_PLUS, 10}, {PIN_L3, 11}, {PIN_R3, 12}, {PIN_HOME, 13}, {PIN_TV, 14},
    {PIN_HAUT, 15}, {PIN_BAS, 16}, {PIN_GAUCHE, 17}, {PIN_DROITE, 18},
  };
  for (auto &a : attendu) {
    niveau[a[0]] = LOW;
    loop();
    assert(Joystick.boutons[a[1]] == 0);
    tours(ANTI_REBOND_MS + 1);
    assert(Joystick.boutons[a[1]] == 1);
    for (int n = 1; n <= 32; n++) assert(Joystick.boutons[n] == (n == a[1]));
    assert(led[PIN_LED_HOME] == (a[1] == NUMERO_HOME ? 255 : LUMIERE_VEILLEUSE));
    niveau[a[0]] = HIGH;
    tours(ANTI_REBOND_MS + 2);
    assert(Joystick.boutons[a[1]] == 0);
  }
  assert(led[PIN_LED_HOME] == LUMIERE_VEILLEUSE);

  // un rebond plus court que l'anti-rebond est ignoré
  for (int i = 0; i < 3; i++) {
    niveau[PIN_A] = LOW; loop();
    niveau[PIN_A] = HIGH; loop();
  }
  tours(10);
  assert(Joystick.boutons[1] == 0);

  // la zone morte garde le centre
  analogique[ANA_GAUCHE_X] = 520 + ZONE_MORTE - 2;
  tours(3);
  assert(Joystick.x == 512);

  // stick gauche à fond à droite : la course initiale suffit à atteindre le bout
  analogique[ANA_GAUCHE_X] = 520 + COURSE_INITIALE;
  tours(3);
  assert(Joystick.x == 1023);
  // un stick qui va plus loin élargit sa course : le bout reste 1023, la mi-course redescend
  analogique[ANA_GAUCHE_X] = 1000;
  tours(3);
  assert(Joystick.x == 1023);
  analogique[ANA_GAUCHE_X] = 520 + ZONE_MORTE + (1000 - 520 - ZONE_MORTE) / 2;
  tours(3);
  assert(abs(Joystick.x - (512 + 255)) <= 2);
  analogique[ANA_GAUCHE_X] = 520;
  tours(3);
  assert(Joystick.x == 512);

  // axes verticaux inversés : pousser vers le haut (valeur brute qui monte) donne une valeur qui baisse
  analogique[ANA_GAUCHE_Y] = 1023;
  tours(3);
  assert(Joystick.y == 0);
  analogique[ANA_GAUCHE_Y] = 0;
  tours(3);
  assert(Joystick.y == 1023);

  // stick droit : X sur Z, Y sur Zrotate, centre mesuré au démarrage
  analogique[ANA_DROIT_X] = 0;
  analogique[ANA_DROIT_Y] = 480;
  tours(3);
  assert(Joystick.z == 0 && Joystick.rz == 512);

  // jamais hors de 0..1023, même aux extrêmes
  for (int v = 0; v <= 1023; v += 7) {
    for (int i = 0; i < 12; i++) analogique[i] = v;
    loop();
    for (int w : {Joystick.x, Joystick.y, Joystick.z, Joystick.rz}) assert(w >= 0 && w <= 1023);
  }

  puts("manette: tous les essais passent");
  return 0;
}
