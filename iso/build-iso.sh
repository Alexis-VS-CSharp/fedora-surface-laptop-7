#!/bin/bash
# SPDX-License-Identifier: MIT
# Builds the Fedora SL7 live/install ISO from the repository made by build-all.sh.
# Must run as root on Fedora 45 aarch64 (livemedia-creator --no-virt), with SELinux
# permissive or disabled.
#
#   sudo iso/build-iso.sh [REPO_DIR] [OUT_DIR]      (defaults: out/rpms, out/iso)
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(realpath "${1:-$HERE/../out/rpms}")
OUT=$(realpath -m "${2:-$HERE/../out/iso}")
[ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
[ -f "$REPO/repodata/repomd.xml" ] || { echo "no dnf repository in $REPO: run ./build-all.sh first"; exit 1; }
command -v livemedia-creator >/dev/null || { echo "sudo dnf install lorax-lmc-novirt"; exit 1; }
[ ! -e "$OUT" ] || { echo "$OUT already exists: remove it first"; exit 1; }
[ "$(getenforce 2>/dev/null || echo Disabled)" != Enforcing ] || { echo "SELinux must be permissive: sudo setenforce 0"; exit 1; }

KS=$(mktemp --suffix=.ks)
trap 'rm -f "$KS"' EXIT
sed "s|@SL7REPO@|file://$REPO|" "$HERE/sl7-live.ks" > "$KS"

livemedia-creator --ks "$KS" --no-virt --make-iso --iso-only \
	--project "Fedora SL7" --releasever 45 \
	--volid "Fedora-SL7-45-aarch64" --iso-name "Fedora-SL7-Live-45-aarch64.iso" \
	--extra-boot-args "clk_ignore_unused pd_ignore_unused" \
	--resultdir "$OUT" --logfile "$OUT.log"
ls -la "$OUT"
