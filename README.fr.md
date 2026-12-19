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
- les scripts pour construire une image ISO live et d'installation.

> [!WARNING]
> **Ce projet est encore expérimental.** Attendez-vous à des bugs, y compris des plantages :
> sauvegardez d'abord vos données, gardez Windows installé et ne comptez pas dessus pour un
> travail important. Aucune garantie, à utiliser à vos risques et périls.
>
> - Développé et testé sur un seul Surface Laptop 7 **13,8"** (X1E80100). Le modèle 15"
>   reçoit le même noyau, mais n'a **pas été testé**.
> - **Plantage connu :** avec un écran externe branché, le PC peut redémarrer à la sortie de
>   veille, et le travail non enregistré est perdu. Débranchez l'écran avant la veille.
> - **Aucune image ISO ni aucun paquet RPM n'est encore publié**, seulement les sources : il
>   faut pour l'instant [les compiler](#compilation).

## Matériel (13,8")

| Matériel | État | Remarques |
|---|---|---|
| Écran, luminosité | ✅ | HDR de l'écran interne expérimental et désactivé |
| Clavier, y compris au déverrouillage d'un disque chiffré | ✅ | `sl7-base` ajoute l'agrégateur Surface à l'initramfs |
| Pavé tactile (multipoint, gestes) | ✅ | nécessite `iptsd` |
| Écran tactile | ✅ | en I2C sur le 13,8" |
| Wi-Fi, Bluetooth | ✅ | AirDrop (expérimental) : [fedora-surface-laptop-7-airdrop](https://github.com/Alexis-VS-CSharp/fedora-surface-laptop-7-airdrop) |
| Son, batterie, charge | ✅ | nécessite le firmware des DSP, voir plus bas |
| Accélération graphique | ✅ | nécessite le firmware du GPU, voir plus bas |
| Décodage/encodage vidéo matériel (Iris) | ✅ | décodage H.264 et VP9, encodage H.264 vérifiés (GStreamer) ; nécessite le firmware copié depuis Windows, voir plus bas ; les vidéos protégées par DRM (Netflix…) restent décodées par le processeur ; le ffmpeg de Fedora ne gère que le VP9 en matériel |
| USB-C (deux sens, DisplayPort, PD) | ✅ | correctif ps883x inclus |
| USB-A | ✅ | ne recharge pas les téléphones (sous Windows non plus) |
| Veille (s2idle) | ⚠️ | consomme environ 3 %/h ; **peut planter au réveil avec un écran externe branché** (en cours d'analyse) |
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

**Windows chiffré par BitLocker ?** (Windows 11 active le « Chiffrement de l'appareil » par
défaut.) Linux ne peut pas le lire : copiez donc les ~60 Mo de fichiers nécessaires sur une clé
USB depuis Windows. Double-cliquez sur
[`copy-sl7-firmware.cmd`](packages/sl7-base/copy-sl7-firmware.cmd) (gardez
[`copy-sl7-firmware.ps1`](packages/sl7-base/copy-sl7-firmware.ps1) à côté), choisissez la clé
dans la liste et confirmez. Les fichiers vont dans `<clé>\sl7-firmware\`.

Démarrez ensuite Fedora avec la clé branchée : `sl7-firmware.service` trouve les fichiers tout
seul, dans la session live et au premier démarrage du système installé (laissez la clé branchée,
puis redémarrez une fois de plus). Une clé **Ventoy** peut contenir à la fois l'ISO et le
firmware ; une clé écrite avec Fedora Media Writer ou `dd` non : utilisez une deuxième clé.
À la main : `sudo sl7-firmware` (cherche aussi sur les clés) ou
`sudo sl7-firmware --windows /run/media/$USER/<clé>/sl7-firmware`.

Dans la session live, l'accélération GPU et la caméra IR marchent tout de suite ; le son
demande le système installé (le DSP audio tourne déjà sans son firmware quand la clé est lue).

## Installation

### Depuis l'ISO

Pas encore publiée : construisez-la d'abord (`./build-all.sh`, puis `sudo iso/build-iso.sh`).

1. Sous Windows : si le disque est chiffré (BitLocker / « Chiffrement de l'appareil »),
   désactivez-le, ou notez votre clé de récupération et copiez d'abord le firmware sur une
   clé USB (voir [Firmware tiré de Windows](#firmware-tiré-de-windows)). Désactiver le
   Secure Boot fait demander la clé de récupération par BitLocker.
2. Sous Windows, réduisez la partition Windows (Gestion des disques) pour faire de la place.
3. Désactivez le **Secure Boot** : éteignez, maintenez **Volume +** et appuyez sur
   **Marche** → *Security*. `kernel-sl7` n'est pas signé par Fedora.
4. Écrivez l'ISO sur une clé USB (Fedora Media Writer, `dd`).
   Avec **Ventoy**, copiez l'ISO sur la clé et choisissez le **mode normal** (*Boot in normal
   mode*). Le mode GRUB2 ne marche pas encore : l'écran devient noir et le PC redémarre tout seul.
5. Éteignez, maintenez **Volume −** et appuyez sur **Marche** pour démarrer sur la clé
   (ou Volume + et Marche → *Boot configuration*).
6. Installez. Le chiffrement de la partition Fedora est pris en charge : le clavier
   fonctionne à la saisie de la phrase de passe.

### Sur une Fedora 45 (aarch64) existante

Aucun RPM n'est encore publié : compilez-les avec `./build-all.sh`, puis, dans `out/rpms` :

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
