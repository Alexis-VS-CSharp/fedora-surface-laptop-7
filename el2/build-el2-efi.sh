#!/bin/sh
# SPDX-License-Identifier: MIT
# Builds the two EFI tools used by the optional EL2 mode:
#   slbounce.efi    (TravMurav/slbounce + Surface fix) - switches the CPU to EL2 using
#                   Windows' tcblaunch.exe (Secure Launch), so Linux can run KVM.
#   qebspilaa64.efi (stephan-gh/qebspil, QEBSPIL_ALWAYS_START=1) - starts the audio/battery
#                   (ADSP) and compute (CDSP) DSPs before the switch; Linux then attaches to them.
# Usage: ./build-el2-efi.sh OUTDIR       (needs git, gcc, make, dtc)
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${1:?usage: $0 OUTDIR}
SLBOUNCE_COMMIT=c090a8cdafa25e4c99df90f8d6f73f3805d9b397
QEBSPIL_COMMIT=8e4d9e676a3b3afe136cda9b953a2139ff1a32d0
mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd)
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

fetch() { # url commit dir
	git clone -q "$1" "$3"
	git -C "$3" checkout -q "$2"
	git -C "$3" submodule -q update --init --recursive
}

fetch https://github.com/TravMurav/slbounce.git "$SLBOUNCE_COMMIT" "$W/slbounce"
git -C "$W/slbounce" apply "$HERE/patches/slbounce/"*.patch
# CROSS_COMPILE empty: native aarch64 build (set it when cross-compiling)
make -C "$W/slbounce" -j"$(nproc)" CROSS_COMPILE="${CROSS_COMPILE:-}" all
install -m644 "$W/slbounce/out/slbounce.efi" "$W/slbounce/out/sltest.efi" "$OUT/"

fetch https://github.com/stephan-gh/qebspil.git "$QEBSPIL_COMMIT" "$W/qebspil"
make -C "$W/qebspil" -j"$(nproc)" QEBSPIL_ALWAYS_START=1
install -m644 "$W/qebspil/out/qebspilaa64.efi" "$OUT/"

ls -la "$OUT"
