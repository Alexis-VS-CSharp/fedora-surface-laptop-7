#!/bin/bash
# SPDX-License-Identifier: MIT
# Checks a finished ISO without root: every package of ours in the image must have the
# version that is in the repository, and the boot files must be there.
#
#   iso/check-iso.sh [ISO] [REPO_DIR]
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
ISO=$(realpath "${1:-$HERE/../out/iso/Fedora-SL7-Live-45-aarch64.iso}")
REPO=$(realpath "${2:-$HERE/../out/rpms}")
TMP=$(mktemp -d /var/tmp/check-iso.XXXXXX)
trap 'rm -rf -- "$TMP"' EXIT
bad=0
err() { echo "BAD  $*"; bad=1; }

list=$(isoinfo -R -l -i "$ISO")
for f in vmlinuz initrd.img Image romulus13.dtb romulus15.dtb squashfs.img; do
	grep -qE " $f *\$" <<<"$list" && echo "ok   $f" || err "$f missing from the ISO"
done

# the squashfs is read in place, at its offset in the ISO
lba=$(awk '$NF=="squashfs.img" {for (i=1;i<NF;i++) if ($i=="[") {print $(i+1); exit}}' <<<"$list")
[ -n "$lba" ] || { echo "squashfs.img not found"; exit 1; }
unsquashfs -q -n -no-xattrs -o $((lba * 2048)) -d "$TMP/r" "$ISO" \
	usr/lib/sysimage/rpm etc/selinux/config etc/sl7-private-firmware \
	usr/lib/firmware/updates var/lib/selinux/targeted/active/modules/400 \
	etc/NetworkManager/dispatcher.d >/dev/null 2>"$TMP/err" || true
chmod -R u+rwX "$TMP/r"   # directories come out read-only
[ -f "$TMP/r/usr/lib/sysimage/rpm/rpmdb.sqlite" ] || { cat "$TMP/err"; echo "no rpm database in the image"; exit 1; }
rpm --dbpath "$TMP/r/usr/lib/sysimage/rpm" -qa --qf '%{name} %{version}-%{release}\n' | sort > "$TMP/image"
echo "     $(wc -l < "$TMP/image") packages in the image"

rpm -qp --qf '%{name} %{version}-%{release}\n' "$REPO"/*.rpm 2>/dev/null | sort > "$TMP/repo"
while read -r n v; do
	got=$(awk -v n="$n" '$1==n {print $2}' "$TMP/image")
	[ -n "$got" ] || continue
	[ "$got" = "$v" ] && echo "ok   $n $v" || err "$n: $got in the image, $v in the repository"
done < "$TMP/repo"
for n in kernel-sl7 sl7-base sl7-keeper sl7-sensors sl7-gnome-extensions sl7-el2 iptsd howdy howdy-sl7 face-unlock-settings anaconda-live; do
	grep -q "^$n " "$TMP/image" || err "$n is not in the image"
done
! grep -E '^kernel(-core)? ' "$TMP/image" || err "a Fedora kernel is in the image"
grep -qx 'SELINUX=enforcing' "$TMP/r/etc/selinux/config" && echo "ok   SELinux enforcing" || err "SELinux is not enforcing"

[ -d "$TMP/r/var/lib/selinux/targeted/active/modules/400/howdy-sl7" ] && echo "ok   SELinux module howdy-sl7" || err "SELinux module howdy-sl7 not installed"
[ -x "$TMP/r/etc/NetworkManager/dispatcher.d/04-iscsi" ] && echo "ok   04-iscsi override" || err "04-iscsi override missing (login screen waits for the network)"

if [ -e "$TMP/r/etc/sl7-private-firmware" ]; then
	echo "NOTE private image: never publish it"
elif find "$TMP/r/usr/lib/firmware/updates" -name '*.mbn' 2>/dev/null | grep -q .; then
	err "Microsoft/Qualcomm firmware in a public image"
else
	echo "ok   no Microsoft/Qualcomm firmware"
fi
sha256sum "$ISO"
[ $bad = 0 ] && echo "RESULT: OK" || { echo "RESULT: PROBLEMS"; exit 1; }
