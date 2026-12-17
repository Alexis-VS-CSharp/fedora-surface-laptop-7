#!/bin/bash
# SPDX-License-Identifier: MIT
# Builds the Fedora SL7 live/install ISO from the repository made by build-all.sh.
# Must run as root on Fedora 45 aarch64 (livemedia-creator --no-virt), with SELinux
# permissive or disabled.
#
#   sudo iso/build-iso.sh [--with-local-firmware] [REPO_DIR] [OUT_DIR]
#                                                    (defaults: out/rpms, out/iso)
#
# --with-local-firmware: PRIVATE test image for your own machine. Copies this host's
# Microsoft/Qualcomm firmware (/usr/lib/firmware/updates/qcom/x1e80100/microsoft, IR
# camera patch) into the image, which then has sound, battery and GPU in the live
# session. That firmware cannot be redistributed: NEVER publish such an ISO. Default
# output out/iso-PRIVATE, ISO name ending in -PRIVATE-firmware.iso.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
LOCAL_FW=0
if [ "${1:-}" = --with-local-firmware ]; then LOCAL_FW=1; shift; fi
FWDIR=/usr/lib/firmware/updates/qcom/x1e80100/microsoft
IRFW=/usr/lib/firmware/st/vd55g0_mshw0472_patch.bin
REPO=$(realpath "${1:-$HERE/../out/rpms}")
if [ $LOCAL_FW = 1 ]; then
	OUT=$(realpath -m "${2:-$HERE/../out/iso-PRIVATE}")
	ISONAME=Fedora-SL7-Live-45-aarch64-PRIVATE-firmware.iso
	[ -f "$FWDIR/Romulus/qcadsp8380.mbn" ] || { echo "no firmware in $FWDIR: run sl7-firmware first"; exit 1; }
else
	OUT=$(realpath -m "${2:-$HERE/../out/iso}")
	ISONAME=Fedora-SL7-Live-45-aarch64.iso
fi
[ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
[ -f "$REPO/repodata/repomd.xml" ] || { echo "no dnf repository in $REPO: run ./build-all.sh first"; exit 1; }
command -v livemedia-creator >/dev/null || { echo "sudo dnf install lorax-lmc-novirt"; exit 1; }
[ ! -e "$OUT" ] || { echo "$OUT already exists: remove it first"; exit 1; }
[ "$(getenforce 2>/dev/null || echo Disabled)" != Enforcing ] || { echo "SELinux must be permissive: sudo setenforce 0"; exit 1; }

# anaconda mounts efivarfs in the install root on UEFI machines: impossible when UEFI
# runtime services are off (Surface Laptop 7 booted in EL2 mode).
if [ -d /sys/firmware/efi ] && ! mountpoint -q /sys/firmware/efi/efivars; then
	echo "UEFI variables are not available (EL2 boot?): build the ISO from a normal (EL1) boot"; exit 1
fi
! mountpoint -q /mnt/sysimage || { echo "/mnt/sysimage is still mounted by an earlier run: sudo umount -R /mnt/sysimage"; exit 1; }
# anaconda keeps a failed run's error in /run/anaconda and reloads it on the next start
# (the next run then stops at once on the progress screen): start clean.
rm -f /run/anaconda/installation-error-msg

KS=$(mktemp --suffix=.ks)
TMPL=$(mktemp -d)
trap 'rm -rf -- "$KS" "$TMPL"' EXIT

# lorax templates + our boot menu, plain kernel and device trees (Ventoy's GRUB2 mode
# cannot start the stubble vmlinuz: see iso/grub2-efi.cfg)
cp -a /usr/share/lorax/templates.d/99-generic/. "$TMPL/"
cp "$HERE/grub2-efi.cfg" "$TMPL/live/config_files/aarch64/grub2-efi.cfg"
python3 -I - "$TMPL/live/aarch64.tmpl" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p).read()
anchor = "    installinitrd images-${basearch} ${kernel.initrd.path} ${KERNELDIR}/initrd.img\n"
if s.count(anchor) != 1:
    sys.exit("lorax' live/aarch64.tmpl has changed: update iso/build-iso.sh")
s = s.replace(anchor, anchor +
    "    install usr/lib/modules/${kernel.version}/Image-el2 ${KERNELDIR}/Image\n"
    "    install usr/lib/modules/${kernel.version}/dtb/qcom/x1e80100-microsoft-romulus13.dtb ${KERNELDIR}/romulus13.dtb\n"
    "    install usr/lib/modules/${kernel.version}/dtb/qcom/x1e80100-microsoft-romulus15.dtb ${KERNELDIR}/romulus15.dtb\n")
open(p, "w").write(s)
PYEOF
# On a host booted with SELinux disabled the kernel has no selinuxfs, but anaconda's
# default (selinux "not set") still mounts one in the install root and fails.
# --noselinux avoids that (anaconda.conf cannot: the command line overrides it);
# livemedia-creator relabels the tree with setfiles afterwards and the kickstart %post
# sets the image's own SELinux mode.
SELINUX_ARGS=()
if [ "$(getenforce 2>/dev/null || echo Disabled)" = Disabled ]; then
	SELINUX_ARGS=(--anaconda-arg=--noselinux)
fi
sed "s|@SL7REPO@|file://$REPO|" "$HERE/sl7-live.ks" > "$KS"
if [ $LOCAL_FW = 1 ]; then
	# runs on the build host after the chroot %post; livemedia-creator rebuilds the
	# live initramfs afterwards, and sl7-base's dracut.conf.d puts the DSP firmware in it
	cat >> "$KS" <<KSEOF

%post --nochroot
set -e
mkdir -p "\$ANA_INSTALL_PATH$FWDIR"
cp -a "$FWDIR/." "\$ANA_INSTALL_PATH$FWDIR/"
if [ -f "$IRFW" ]; then install -D -m644 "$IRFW" "\$ANA_INSTALL_PATH$IRFW"; fi
echo "PRIVATE image: contains non-redistributable firmware, do not publish" > "\$ANA_INSTALL_PATH/etc/sl7-private-firmware"
# firmware already there: sl7-firmware.service has nothing to do
mkdir -p "\$ANA_INSTALL_PATH/var/lib/sl7-firmware" && touch "\$ANA_INSTALL_PATH/var/lib/sl7-firmware/done"
%end
KSEOF
fi

livemedia-creator --ks "$KS" --lorax-templates "$TMPL" --no-virt --make-iso --iso-only "${SELINUX_ARGS[@]}" \
	--project "Fedora SL7" --releasever 45 \
	--volid "Fedora-SL7-45-aarch64" --iso-name "$ISONAME" \
	--extra-boot-args "clk_ignore_unused pd_ignore_unused" \
	--resultdir "$OUT" --logfile "$OUT.log"
ls -la "$OUT"
if [ $LOCAL_FW = 1 ]; then echo "PRIVATE ISO with non-redistributable firmware: for your own machine only, never publish it"; fi
