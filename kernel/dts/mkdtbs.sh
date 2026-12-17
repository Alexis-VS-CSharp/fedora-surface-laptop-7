#!/bin/bash
# SPDX-License-Identifier: GPL-2.0
# Generate the Surface Laptop 7 device trees shipped by kernel-sl7.
#
#   mkdtbs.sh KERNEL_SRC BUILT_DTB_DIR OUT_DIR
#
# KERNEL_SRC     kernel source tree (for the dt-bindings includes)
# BUILT_DTB_DIR  arch/arm64/boot/dts/qcom of the kernel build (O= dir)
# OUT_DIR        where to write the DTBs
#
# Produces:
#   x1e80100-microsoft-romulus13.dtb         13.8", + RGB/IR cameras, I2C touchscreen
#   x1e80100-microsoft-romulus15.dtb         15"
#   x1e80100-microsoft-romulus13-el2.dtb     13.8" EL2 (KVM), + cameras
#   x1e80100-microsoft-romulus15-el2.dtb     15" EL2 (KVM)
# Both EL1 device trees also enable the Iris video decoder (not possible at EL2 yet).
# The EL2 variants drop the `iommus` of the ADSP and CDSP remoteprocs: under
# EL2 Linux attaches to the DSPs started by the firmware (qcom_q6v5_pas
# attach series) and must not reprogram their SMMU streams.
# Overlays cannot delete properties, hence fdtput.
set -euo pipefail
SRC=$1 BUILT=$2 OUT=$3
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT"
TMP=$(mktemp -d)
trap 'rm -r -- "$TMP"' EXIT

dtbo() { # dtso -> dtbo (C preprocessor, like Kbuild)
	cpp -nostdinc -undef -D__DTS__ -x assembler-with-cpp \
		-I "$SRC/include" -I "$SRC/scripts/dtc/include-prefixes" \
		"$1" -o "$TMP/$(basename "$1").pp"
	dtc -q -@ -I dts -O dtb -o "$TMP/$(basename "$1" .dtso).dtbo" "$TMP/$(basename "$1").pp"
}
dtbo "$HERE/sl7-camera.dtso"
dtbo "$HERE/sl7-camera-ir.dtso"
dtbo "$HERE/sl7-touchscreen-i2c.dtso"
dtbo "$HERE/sl7-video.dtso"
# 13.8" only: RGB + IR cameras, I2C touchscreen
CAMS=("$TMP/sl7-camera.dtbo" "$TMP/sl7-camera-ir.dtbo" "$TMP/sl7-touchscreen-i2c.dtbo")

no_dsp_iommus() {
	fdtput -d "$1" /soc@0/remoteproc@6800000 iommus
	fdtput -d "$1" /soc@0/remoteproc@32300000 iommus
}

fdtoverlay -i "$BUILT/x1e80100-microsoft-romulus13.dtb" -o "$OUT/x1e80100-microsoft-romulus13.dtb" "${CAMS[@]}" "$TMP/sl7-video.dtbo"
fdtoverlay -i "$BUILT/x1e80100-microsoft-romulus15.dtb" -o "$OUT/x1e80100-microsoft-romulus15.dtb" "$TMP/sl7-video.dtbo"
fdtoverlay -i "$BUILT/x1e80100-microsoft-romulus13-el2.dtb" -o "$OUT/x1e80100-microsoft-romulus13-el2.dtb" "${CAMS[@]}"
no_dsp_iommus "$OUT/x1e80100-microsoft-romulus13-el2.dtb"
cp "$BUILT/x1e80100-microsoft-romulus15-el2.dtb" "$OUT/"
no_dsp_iommus "$OUT/x1e80100-microsoft-romulus15-el2.dtb"
ls -l "$OUT"
