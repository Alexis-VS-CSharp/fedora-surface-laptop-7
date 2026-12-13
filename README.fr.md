# Fedora sur le Surface Laptop 7

[English](README.md)

Fedora Workstation 45 (GNOME) pour le **Microsoft Surface Laptop 7** (Snapdragon X Elite / Plus,
X1E80100). Ce projet fournit :

- un noyau (`kernel-sl7`) avec les correctifs Surface Laptop 7, compilé depuis des sources
  publiques ;
- les paquets système qui rendent le matériel utilisable (clavier à la saisie de la phrase de
  passe du disque, pavé tactile et écran tactile, capteur de luminosité, rétroéclairage du
  clavier, caméra infrarouge et déverrouillage par le visage) ;
- quelques améliorations de GNOME (reconnaissance faciale dans Réglages, icône de batterie
  par paliers de 5 %, écran de verrouillage qui reste visible) ;
- un mode EL2 **facultatif et expérimental** pour la virtualisation KVM (GNOME Boxes) ;
- une image ISO live et d'installation.

> **État : bêta.** Développé et utilisé au quotidien sur un Surface Laptop 7 **13,8"**
> (X1E80100). Le modèle 15" reçoit le même noyau et le même device tree, mais n'a pas été testé.

## Matériel (13,8")

| Matériel | État | Remarques |
|---|---|---|
| Écran, luminosité | ✅ | HDR de l'écran interne expérimental et désactivé |
| Clavier, y compris au déverrouillage d'un disque chiffré | ✅ | `sl7-base` ajoute l'agrégateur Surface à l'initramfs |
| Pavé tactile (multipoint, gestes) | ✅ | nécessite `iptsd` |
| Écran tactile | ✅ | en I2C sur le 13,8" |
| Wi-Fi, Bluetooth | ✅ | |
| Son, batterie, charge | ✅ | nécessite le firmware des DSP, voir plus bas |
| Accélération graphique | ✅ | nécessite le firmware du GPU, voir plus bas |
| USB-C (deux sens, DisplayPort, PD) | ✅ | correctif ps883x inclus |
| USB-A | ✅ | ne recharge pas les téléphones (sous Windows non plus) |
| Veille (s2idle) | ✅ | environ 3 %/h |
| Caméra frontale (OV02C10) | ✅ | |
| Caméra IR + déverrouillage facial (Howdy) | ✅ | `howdy-sl7` + patch firmware tiré de Windows |
| Capteur de luminosité, luminosité automatique | ✅ | `sl7-sensors` |
| Rétroéclairage du clavier (automatique + touche Fn) | ✅ | `surface-kbd-autolight` |
| Virtualisation (KVM) | ⚠️ | seulement avec le mode EL2 expérimental |
| Empreinte digitale, stylet | ❌ | pas de lecteur d'empreintes sur ce modèle ; stylet non testé |

## Firmware tiré de Windows

Plusieurs composants ont besoin de firmwares Microsoft/Qualcomm **non redistribuables** :
GPU, DSP audio et batterie (ADSP), DSP de calcul (CDSP), décodage vidéo, patch du capteur
IR et configuration du capteur de luminosité. Gardez votre partition Windows (même petite) :
au premier démarrage, `sl7-firmware.service` la trouve et copie les fichiers. Vous pouvez le
relancer à tout moment :

```sh
sudo sl7-firmware                      # trouve et monte Windows en lecture seule tout seul
sudo sl7-firmware --windows /mnt/win   # ou indiquez le point de montage
```

Sans ces firmwares, Fedora fonctionne, mais sans accélération graphique, sans son et sans
niveau de batterie.

**Windows chiffré par BitLocker ?** Linux ne peut pas le lire. Sous Windows, lancez
[`copy-sl7-firmware.ps1`](packages/sl7-base/copy-sl7-firmware.ps1) (aussi installé dans
`/usr/share/sl7-base/`) pour copier les ~60 Mo de fichiers nécessaires sur une clé USB :

```powershell
powershell -ExecutionPolicy Bypass -File copy-sl7-firmware.ps1 E:\
```

puis sous Fedora : `sudo sl7-firmware --windows /run/media/$USER/<clé>`.

## Installation

### Depuis l'ISO

1. Sous Windows : si le disque est chiffré (BitLocker / « Chiffrement de l'appareil »),
   désactivez-le, ou notez votre clé de récupération et copiez d'abord le firmware sur une
   clé USB (voir [Firmware tiré de Windows](#firmware-tiré-de-windows)). Désactiver le
   Secure Boot fait demander la clé de récupération par BitLocker.
2. Sous Windows, réduisez la partition Windows (Gestion des disques) pour faire de la place.
3. Désactivez le **Secure Boot** : éteignez, maintenez **Volume +** et appuyez sur
   **Marche** → *Security*. `kernel-sl7` n'est pas signé par Fedora.
4. Écrivez l'ISO sur une clé USB (Fedora Media Writer, `dd`).
5. Éteignez, maintenez **Volume −** et appuyez sur **Marche** pour démarrer sur la clé
   (ou Volume + et Marche → *Boot configuration*).
6. Installez. Le chiffrement de la partition Fedora est pris en charge : le clavier
   fonctionne à la saisie de la phrase de passe.

### Sur une Fedora 45 (aarch64) existante

Téléchargez les RPM de la dernière version publiée, puis :

```sh
sudo dnf install ./kernel-sl7-*.rpm ./sl7-base-*.rpm ./iptsd-*.rpm ./sl7-sensors-*.rpm \
                 ./surface-kbd-autolight-*.rpm ./sl7-keeper-*.rpm
sudo sl7-firmware
```

Déverrouillage facial (facultatif) : `howdy`, ses dépendances (`dlib`…), `howdy-sl7` et
`face-unlock-settings` ; Réglages affiche alors une ligne « Reconnaissance faciale » dans
Utilisateurs.

Les paquets `kernel` de Fedora sont exclus par `sl7-base` : ils ne prennent pas encore en
charge ce portable.

## Rester fonctionnel après les mises à jour Fedora

Réglages (GNOME Settings) et GNOME Boxes portent de petits correctifs. Quand Fedora met l'un
d'eux à jour, **sl7-keeper** recompile en arrière-plan la nouvelle version Fedora avec les
correctifs et l'installe (notification à la fin, ou si un correctif ne s'applique plus).

## Mode EL2 (KVM) — expérimental, à vos risques et périls

Sur les portables Windows-on-ARM, Linux démarre normalement en EL1 : KVM n'est donc pas
disponible. Le mode EL2 utilise [slbounce](https://github.com/TravMurav/slbounce) et le
`tcblaunch.exe` de Windows pour démarrer Linux en EL2 :

```sh
sudo dnf install ./sl7-el2-*.rpm
sudo sl7-el2 enable      # ajoute une entrée de démarrage UEFI séparée « Fedora EL2 (SL7) »
sl7-el2 status
sudo sl7-el2 disable     # retire tout ce qu'il a ajouté
```

- Votre entrée de démarrage normale n'est jamais modifiée. Pour démarrer en EL2 : éteignez,
  maintenez **Volume +** et appuyez sur **Marche**, puis *Boot configuration* →
  *Fedora EL2 (SL7)*.
- En EL2, les variables UEFI sont inaccessibles : n'y lancez pas `efibootmgr`.
- Une mise à jour de Windows peut changer `tcblaunch.exe` ; si l'entrée EL2 se fige,
  maintenez Marche pour éteindre, démarrez normalement et relancez `sudo sl7-el2 enable`.

## Compilation

```sh
kernel/build-kernel.sh            # clone Ubuntu-7.3.0-5.5, applique kernel/patches, produit kernel-sl7
el2/build-el2-efi.sh DOSSIER      # slbounce + qebspil
rpmbuild -bb packages/<nom>/<nom>.spec   # autres paquets (voir chaque spec)
```

## Organisation du dépôt

| Chemin | Contenu |
|---|---|
| `kernel/` | correctifs sur Ubuntu `Ubuntu-7.3.0-5.5`, configuration, overlays device tree, empaquetage |
| `packages/` | `sl7-base`, `iptsd`, `sl7-sensors`, `surface-kbd-autolight`, `howdy-sl7`, `face-unlock-settings`, `sl7-keeper` |
| `desktop/` | correctifs de Réglages et Boxes, extensions GNOME Shell |
| `el2/` | mode EL2 facultatif (`sl7-el2`) |
| `iso/` | kickstart de l'image ISO |

## Licence et remerciements

MIT pour les fichiers originaux de ce dépôt ; les correctifs gardent la licence du projet
qu'ils modifient. Voir [LICENSE](LICENSE) et [CREDITS.md](CREDITS.md). Ce projet n'est
affilié ni à Microsoft, ni à Qualcomm, ni au projet Fedora.
