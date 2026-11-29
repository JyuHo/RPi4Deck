# Image Armbian

Ce dossier construit l'image Armbian du RPi4Deck pour le Raspberry Pi 4.

## Construire l'image

Prérequis : un hôte Linux x86_64 ou arm64 (Ubuntu 24.04 recommandé), Docker ou
les dépendances d'Armbian, beaucoup d'espace disque et de RAM. Voir
[la documentation Armbian](https://docs.armbian.com/Developer-Guide_Build-Preparation/).

```sh
image/build.sh
```

`build.sh` clone Armbian dans `Armbian/` s'il n'est pas déjà présent, copie
`image/userpatches/` dans l'arbre Armbian, puis lance `compile.sh rpi4deck`.

Variables utiles :

| Variable | Défaut | Rôle |
| --- | --- | --- |
| `ARMBIAN_DIR` | `Armbian/` | Arbre Armbian existant à utiliser. |
| `ARMBIAN_REF` | branche par défaut | Branche ou tag Armbian à cloner. |
| `RPI4DECK_KERNEL_O3` | `yes` | Compiler le noyau en `-O3` (`no` pour `-O2`). |
| `RPI4DECK_INSTALL_HEADERS` | `no` | Installer les en-têtes du noyau dans l'image. |
| `RPI4DECK_USER` | `rpi4deck` | Utilisateur créé au premier démarrage. |
| `RPI4DECK_PASSWORD` | `rpi4deck` | Mot de passe de cet utilisateur. |
| `RPI4DECK_ROOT_PASSWORD` | `rpi4deck` | Mot de passe root. |
| `RPI4DECK_VERSION` | `git describe` | Version inscrite dans l'image. |

Les images sont copiées dans `image/output/`.

## Publier une image

Le workflow GitHub Actions **Image Armbian** se lance manuellement avec une
version (par exemple `2026.11.29`) et un choix de publication.

1. l'image est construite sur un runner `ubuntu-24.04-arm` ;
2. l'archive xz et son SHA256 sont vérifiés ;
3. une release **épinglée** `image-v<version>` est créée en brouillon, avec son
   tag pointant sur le commit du workflow ;
4. les fichiers sont ajoutés, puis la release est publiée.

Une release publiée n'est jamais écrasée : le tag est fixe et, quand
l'immuabilité des releases est activée sur le dépôt, les fichiers ne peuvent
plus être modifiés. Les images ne sont donc pas marquées **Latest** pour ne pas
remplacer le lien stable des cores ; elles se trouvent par leur tag
`image-v<version>`.

Fichiers publiés :

- `rpi4deck-<version>-rpi4b-trixie-<noyau>-arm64.img.xz` ;
- `SHA256SUMS` ;
- `build-info.txt` (version, commit, noyau, SHA256).

## Optimisations

### Noyau

Le noyau est celui du Raspberry Pi (branche `current`, rpi-6.18.y) avec le patch
**BORE** utilisé par CachyOS. CachyOS ne publie pas de noyau BCM2711/arm64 :
le patch de l'ordonnanceur est donc appliqué au noyau Raspberry Pi.

- ordonnanceur **BORE** ;
- compilation `-O3 -mcpu=cortex-a72 -pipe` ;
- préemption complète (`PREEMPT` + `PREEMPT_DYNAMIC`) ;
- tick à **1000 Hz**, idle tickless (`NO_HZ_IDLE`) ;
- gouverneur **schedutil** par défaut ;
- **MGLRU** et **zram** (compression LZ4) ;
- **BBR** par défaut pour le réseau ;
- `NR_CPUS=4` ;
- options de debug, tracing, kprobes et SysRq désactivées.

Le patch BORE est prévu pour la branche 6.18. Si Armbian change de version de
noyau, il faudra mettre à jour
`userpatches/kernel/archive/bcm2711-6.18/0001-bore-7.0.0.patch`.

### Image et batterie

- image **minimale sans bureau** (`BUILD_MINIMAL=yes`, `BUILD_DESKTOP=no`) ;
- locale, clavier et timezone français par défaut ;
- `schedutil` au lieu d'`ondemand` ;
- zram activé ;
- journal système en RAM (`Storage=volatile`) pour éviter les écritures SD ;
- timers `apt-daily`, `motd-news`, `man-db` et `e2scrub` désactivés ;
- pas de listes APT, de cache de paquets, de pages de manuel ni de documentation
  dans l'image ;
- Wi-Fi en économie d'énergie par défaut (voir
  `overlay/rpi4deck/70-rpi4deck-wifi-powersave.rules`) ;
- splash et messages noyau discrets pour un démarrage rapide.

Pour un transfert réseau important ou du SSH sans latence, désactiver
temporairement l'économie d'énergie :

```sh
sudo iw dev wlan0 set power_save off
```

## Contenu de l'image

- Armbian minimal Debian trixie ;
- noyau optimisé et modules ;
- PipeWire, Wi-Fi, Avahi, I2C pour la jauge de batterie ;
- assistant Wi-Fi `rpi4deck.txt` sur la partition de démarrage ;
- installateur RPi4Deck **si** `installer/rpi4deck-install` existe dans le
  dépôt ; sinon l'image de base est produite sans lui.

L'image ne contient pas encore l'interface ni les émulateurs : ils seront
ajoutés par l'installateur.
