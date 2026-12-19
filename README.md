# Fedora on the Surface Laptop 7

[Français](README.fr.md)

Fedora Workstation 45 (GNOME) for the **Microsoft Surface Laptop 7** (Snapdragon X Elite / Plus,
X1E80100). This project provides:

- a kernel (`kernel-sl7`) with the Surface Laptop 7 patches, built from public sources;
- the system packages that make the hardware usable (keyboard at the disk-unlock prompt,
  touchpad and touchscreen, ambient light sensor, keyboard backlight, IR camera and face
  unlock);
- a few GNOME improvements (face recognition in Settings, a 5 % battery icon, a lock
  screen that stays visible);
- an **optional and experimental** EL2 mode for KVM virtualization (GNOME Boxes);
- the scripts to build a live/installer ISO image.

> [!WARNING]
> **This project is still experimental.** Expect bugs, including crashes: back up your data
> first, keep Windows installed, and do not rely on it for important work. No warranty, use
> it at your own risk.
>
> - Developed and tested on a single Surface Laptop 7 **13.8"** (X1E80100). The 15" model
>   gets the same kernel but has **not been tested**.
> - **Known crash:** with an external monitor connected, the laptop can restart when waking
>   from sleep, and unsaved work is lost. Unplug the monitor before sleep.
> - **No ISO image or RPM packages are published yet**, only the sources: for now you have to
>   [build them](#building).

## Hardware status (13.8")

| Hardware | Status | Notes |
|---|---|---|
| Display, brightness | ✅ | eDP HDR is experimental and off |
| Keyboard, also when unlocking an encrypted disk | ✅ | `sl7-base` adds the Surface aggregator to the initramfs |
| Touchpad (multi-touch, gestures) | ✅ | needs `iptsd` |
| Touchscreen | ✅ | I2C on the 13.8" |
| Wi-Fi, Bluetooth | ✅ | AirDrop (experimental): [fedora-surface-laptop-7-airdrop](https://github.com/Alexis-VS-CSharp/fedora-surface-laptop-7-airdrop) |
| Audio, battery, charging | ✅ | needs the DSP firmware, see below |
| GPU acceleration | ✅ | needs the GPU firmware, see below |
| Hardware video decoding/encoding (Iris) | ✅ | H.264 and VP9 decoding, H.264 encoding verified (GStreamer); needs the firmware copied from Windows, see below; DRM-protected video (Netflix…) is still decoded by the CPU; Fedora's ffmpeg only does VP9 in hardware |
| USB-C (both orientations, DisplayPort, PD) | ✅ | ps883x fix included |
| USB-A | ✅ | does not charge phones (also on Windows) |
| Suspend (s2idle) | ⚠️ | uses about 3 %/h; **can crash on wake-up with an external monitor connected** (being investigated) |
| Front camera (OV02C10) | ✅ | |
| IR camera + face unlock (Howdy) | ✅ | `howdy-sl7` + firmware patch from Windows |
| Ambient light sensor, automatic brightness | ✅ | `sl7-sensors` |
| Keyboard backlight (automatic + Fn key) | ✅ | `surface-kbd-autolight` |
| Virtualization (KVM) | ⚠️ | only with the experimental EL2 mode |
| Fingerprint, pen | ❌ | no fingerprint reader on this model; pen not tested |

## Firmware from Windows

Several parts of the laptop need Microsoft/Qualcomm firmware that **cannot be
redistributed**: GPU, audio and battery DSP (ADSP), compute DSP (CDSP), video decoding, the IR
sensor patch and the light sensor configuration. Keep your Windows partition (even a small
one): at first boot, `sl7-firmware.service` finds it and copies the files. You can run it
again at any time:

```sh
sudo sl7-firmware                      # finds and mounts Windows read-only by itself
sudo sl7-firmware --windows /mnt/win   # or give the mount point
```

Without this firmware Fedora works, but without GPU acceleration, sound or battery level.

**Windows encrypted with BitLocker?** (Windows 11 turns on "Device encryption" by default.)
Linux cannot read it, so copy the ~60 MB of needed files to a USB stick from Windows:
double-click [`copy-sl7-firmware.cmd`](packages/sl7-base/copy-sl7-firmware.cmd) (keep
[`copy-sl7-firmware.ps1`](packages/sl7-base/copy-sl7-firmware.ps1) next to it), pick the stick
in the list and confirm. The files go to `<stick>\sl7-firmware\`.

Then boot Fedora with the stick plugged in: `sl7-firmware.service` finds the files by itself,
in the live session and at the first boot of the installed system (keep the stick plugged in,
then reboot once more). A **Ventoy** stick can hold both the ISO and the firmware; a stick
written with Fedora Media Writer or `dd` cannot, use a second stick. By hand:
`sudo sl7-firmware` (searches the sticks too) or
`sudo sl7-firmware --windows /run/media/$USER/<stick>/sl7-firmware`.

In the live session, GPU acceleration and the IR camera work right away; sound needs the
installed system (the audio DSP is already running without its firmware when the stick is read).

## Installation

### From the ISO

Not published yet: build it first (`./build-all.sh`, then `sudo iso/build-iso.sh`).

1. In Windows: if the disk is encrypted (BitLocker / "Device encryption"), either turn it
   off, or keep your recovery key and copy the firmware to a USB stick first (see
   [Firmware from Windows](#firmware-from-windows)). Turning off Secure Boot makes BitLocker
   ask for the recovery key.
2. In Windows, shrink the Windows partition (Disk Management) to make room for Fedora.
3. Turn off **Secure Boot**: shut down, hold **Volume Up** and press **Power** → *Security*.
   `kernel-sl7` is not signed by Fedora.
4. Write the ISO to a USB stick (Fedora Media Writer, `dd`).
   With **Ventoy**, copy the ISO to the stick and choose **Boot in normal mode**. GRUB2 mode
   does not work yet: the screen goes black and the laptop restarts by itself.
5. Shut down, hold **Volume Down** and press **Power** to boot from USB
   (or Volume Up + Power → *Boot configuration*).
6. Install. Encrypting the Fedora partition is supported: the keyboard works at the
   passphrase prompt.

### On an existing Fedora 45 (aarch64)

No RPMs are published yet: build them with `./build-all.sh`, then, in `out/rpms`:

```sh
sudo dnf install ./kernel-sl7-*.rpm ./sl7-base-*.rpm ./iptsd-*.rpm ./sl7-sensors-*.rpm \
                 ./surface-kbd-autolight-*.rpm ./sl7-keeper-*.rpm
sudo sl7-firmware
```

Face unlock (optional): `howdy`, its dependencies (`dlib`…), `howdy-sl7` and
`face-unlock-settings`; GNOME Settings shows a "Face Recognition" row under Users.

Fedora's own `kernel` packages are excluded by `sl7-base`: they do not support this laptop yet.

## Keeping it working across Fedora updates

GNOME Settings and GNOME Boxes carry small patches. When Fedora updates one of them,
**sl7-keeper** rebuilds the new Fedora version with the patches in the background and
installs it (notification when done or if a patch no longer applies).

## EL2 mode (KVM) — experimental, at your own risk

Linux normally starts at EL1 on Windows-on-ARM laptops, so KVM is not available. The EL2
mode uses [slbounce](https://github.com/TravMurav/slbounce) and Windows' `tcblaunch.exe`
to start Linux at EL2:

```sh
sudo dnf install ./sl7-el2-*.rpm
sudo sl7-el2 enable      # adds a separate "Fedora EL2 (SL7)" UEFI boot entry
sl7-el2 status
sudo sl7-el2 disable     # removes everything it added
```

- Your normal boot entry is never changed. To start in EL2: shut down, hold **Volume Up**
  and press **Power**, then *Boot configuration* → *Fedora EL2 (SL7)*.
- In EL2, UEFI variables are not accessible: do not run `efibootmgr` there.
- A Windows update can change `tcblaunch.exe`; if the EL2 entry hangs, hold Power to turn
  off, boot normally and run `sudo sl7-el2 enable` again.

## Building

```sh
kernel/build-kernel.sh            # clones Ubuntu-7.3.0-5.5, applies kernel/patches, builds kernel-sl7
el2/build-el2-efi.sh OUTDIR       # slbounce + qebspil
rpmbuild -bb packages/<name>/<name>.spec   # other packages (see each spec)
```

## Repository layout

| Path | Contents |
|---|---|
| `kernel/` | patches on top of Ubuntu `Ubuntu-7.3.0-5.5`, config, device tree overlays, packaging |
| `packages/` | `sl7-base`, `iptsd`, `sl7-sensors`, `surface-kbd-autolight`, `howdy-sl7`, `face-unlock-settings`, `sl7-keeper` |
| `desktop/` | GNOME Settings and Boxes patches, GNOME Shell extensions |
| `el2/` | optional EL2 mode (`sl7-el2`) |
| `iso/` | kickstart for the ISO image |

## License and credits

MIT for the original files of this repository; patches keep the license of the project they
change. See [LICENSE](LICENSE) and [CREDITS.md](CREDITS.md). This project is not affiliated
with Microsoft, Qualcomm or the Fedora Project.
