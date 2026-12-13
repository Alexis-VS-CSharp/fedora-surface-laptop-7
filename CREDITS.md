# Credits

This project mostly puts together the work of other people. Thank you to them all.

| Work | Authors | Used for | License |
|---|---|---|---|
| [surface-laptop-7-ubuntu-kernel](https://github.com/ItsLucas/surface-laptop-7-ubuntu-kernel) (r15.1) | ItsLucas and the contributors listed in its PROVENANCE.md | QSPI touchpad, touchscreen, panel power, Wi-Fi fixes (`kernel/patches/0001`), iptsd touchpad preset | GPL-2.0 |
| Ubuntu `stonking` kernel, tag `Ubuntu-7.3.0-5.5` | Canonical kernel team, Linux contributors | kernel base | GPL-2.0 |
| SMP2P series | Stephan Gerhold (Linaro) | DSPs started before Linux (EL2) (`kernel/patches/0005-0010`) | GPL-2.0 |
| x1e80100 ADSP attach | François Roux | battery and audio in EL2 (`kernel/patches/0004`) | GPL-2.0 |
| Interconnect QoS revert, q6v5_pas handover IRQ | Marc Zyngier, Shawn Guo | `kernel/patches/0002-0003` | GPL-2.0 |
| [surface-pro-12-linux](https://github.com/franzelverbier/surface-pro-12-linux) | franzelverbier | EL2/KVM method, slbounce fix, IR camera MCLK pin | GPL-2.0 / docs |
| [slbounce](https://github.com/TravMurav/slbounce) | Nikita Travkin | switching to EL2 with tcblaunch.exe | BSD-3-Clause |
| [qebspil](https://github.com/stephan-gh/qebspil) | Stephan Gerhold | starting the DSPs before EL2 | GPL-2.0 |
| [iptsd](https://github.com/alex-lentz/iptsd) (fork of linux-surface/iptsd) | linux-surface, Dorian Stoll, alex-lentz | touchpad / touchscreen heatmap processing | GPL-2.0-or-later |
| [sl7-sensors](https://github.com/valeronm/sl7-sensors) | valeronm | ambient light sensor | MIT |
| [Howdy](https://github.com/boltgolt/howdy) | boltgolt and contributors | face recognition | MIT |
| Fedora packaging of dlib / Howdy (howdy-beta) | starfish, principis | Howdy on Fedora 45 | various |
| [stubble](https://github.com/ubuntu/stubble) / systemd-ukify | Ubuntu, systemd | one boot image for 13.8" and 15" | LGPL-2.1+ |
| Surface Laptop 7 device tree (`x1e80100-microsoft-romulus*`) | Linux / Linaro / Qualcomm contributors | upstream DT | BSD-3-Clause |
| OV02C10 camera wiring | Oliver White / ELLX (sl7-ubuntu-kernel) | RGB camera overlay | BSD-3-Clause |

Original work of this repository (VD55G0 IR sensor driver, pmic_glink / RTC / ps883x /
eDP HDR patches, sl7-firmware, sl7-el2, sl7-keeper, Face Recognition settings, GNOME
extensions, packaging): MIT for userspace files, GPL-2.0 for kernel patches.

The Microsoft and Qualcomm firmware the laptop needs (GPU, audio DSP, compute DSP, IR
sensor patch, sensor configuration) and Windows' `tcblaunch.exe` are **not** distributed
here. `sl7-firmware` and `sl7-el2` copy them from your own Windows installation.
