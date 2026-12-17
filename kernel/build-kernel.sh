#!/bin/bash
# SPDX-License-Identifier: GPL-2.0
# Build the kernel-sl7 RPM for the Surface Laptop 7 (Snapdragon X Elite).
#
#   build-kernel.sh [--src DIR] [--build DIR] [--jobs N] [--out DIR]
#
# Without --src, the Ubuntu base (tag Ubuntu-7.3.0-5.5 of the "stonking"
# tree) is cloned into $KWORK/linux (default /var/tmp/sl7-kernel) and our patches are applied with git am.
# With --src, DIR must already contain the patched tree.
# --build reuses an existing build directory (make O=DIR) instead of $KWORK/build.
#
# Build deps (Fedora): gcc make flex bison bc openssl-devel elfutils-libelf-devel
#   dwarves perl rpm-build dtc python3 systemd-ukify stubble git
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
BASE_REPO=https://git.launchpad.net/~ubuntu-kernel/ubuntu/+source/linux/+git/stonking
BASE_TAG=Ubuntu-7.3.0-5.5
# Fedora-style release ending in .ARCH: lorax (livemedia-creator) only finds
# kernels named vmlinuz-<version>.<arch>.
KVER=7.3.0-rc3-sl7.aarch64
SRC="" B="" JOBS=$(( $(nproc) * 3 / 4 )) OUT=$HERE/work
# Kernel source and build trees live under a neutral path: UBSAN (and some other
# options) embed absolute source paths in vmlinux and the modules, and no
# -f*-prefix-map option rewrites them, so building from /home/<user> would
# publish that path.
KWORK=${KWORK:-/var/tmp/sl7-kernel}
while [ $# -gt 0 ]; do
	case $1 in
	--src) SRC=$(realpath "$2"); shift 2 ;;
	--build) B=$(realpath "$2"); shift 2 ;;
	--jobs) JOBS=$2; shift 2 ;;
	--out) OUT=$(realpath -m "$2"); shift 2 ;;
	*) echo "usage: $0 [--src DIR] [--build DIR] [--jobs N] [--out DIR]"; exit 2 ;;
	esac
done
mkdir -p "$OUT"

for t in ukify fdtput fdtoverlay dtc rpmbuild; do
	command -v $t >/dev/null || { echo "missing $t (see build deps at the top of this script)"; exit 1; }
done
STUB=/usr/lib/stubble/stubble.efi
HWIDS=/usr/share/stubble/hwids
[ -f "$STUB" ] || { echo "missing $STUB: dnf install stubble"; exit 1; }

if [ -z "$SRC" ]; then
	SRC=$KWORK/linux
	if [ ! -d "$SRC/.git" ]; then
		git clone --depth 1 --branch "$BASE_TAG" "$BASE_REPO" "$SRC"
		git -C "$SRC" -c user.name=build -c user.email=build@localhost am -q "$HERE"/patches/*.patch
	fi
fi

B=${B:-$KWORK/build}
case "$SRC" in /home/*) echo "warning: source tree under /home: its path ends up in the binaries" ;; esac
# neutral identity in the kernel banner (/proc/version) instead of the builder's user@host
export KBUILD_BUILD_USER=sl7-fedora KBUILD_BUILD_HOST=localhost
mkdir -p "$B"
cmp -s "$HERE/config-$KVER" "$B/.config" || cp "$HERE/config-$KVER" "$B/.config"
make -C "$SRC" O="$B" LOCALVERSION= olddefconfig
nice -n 19 make -C "$SRC" O="$B" LOCALVERSION= -j"$JOBS" Image modules dtbs
REL=$(cat "$B/include/config/kernel.release")
[ "$REL" = "$KVER" ] || { echo "unexpected kernel release $REL (expected $KVER)"; exit 1; }

# --- staging tree
ST=$OUT/stage
rm -rf -- "$ST"
M=$ST/lib/modules/$KVER
make -C "$SRC" O="$B" LOCALVERSION= INSTALL_MOD_PATH="$ST" INSTALL_MOD_STRIP=1 DEPMOD=true modules_install
rm -f "$M/build" "$M/source"
"$HERE/dts/mkdtbs.sh" "$SRC" "$B/arch/arm64/boot/dts/qcom" "$M/dtb/qcom" >/dev/null
# EL1 (normal boot): stubble image, picks the 13.8" or 15" DTB by hardware ID
# --os-release= : no .osrel section, otherwise kernel-install treats the image as a
# UKI (layout=uki) and GRUB/BLS (20-grub.install) skip it: nothing lands in /boot.
ukify build --linux="$B/arch/arm64/boot/Image" --stub="$STUB" --hwids="$HWIDS" --os-release= \
	--devicetree-auto="$M/dtb/qcom/x1e80100-microsoft-romulus13.dtb" \
	--devicetree-auto="$M/dtb/qcom/x1e80100-microsoft-romulus15.dtb" \
	--output="$M/vmlinuz"
# EL2: plain Image, the DTB is given by GRUB (see el2/)
install -m644 "$B/arch/arm64/boot/Image" "$M/Image-el2"
install -m644 "$B/System.map" "$M/System.map"
install -m644 "$B/.config" "$M/config"

# --- RPM
rpmbuild -bb "$HERE/kernel-sl7.spec" --define "_buildhost sl7-fedora" \
	--define "_topdir $OUT/rpmbuild" --define "sl7_stage $ST" --define "sl7_kver $KVER"
find "$OUT/rpmbuild/RPMS" -name 'kernel-sl7-*.rpm'
