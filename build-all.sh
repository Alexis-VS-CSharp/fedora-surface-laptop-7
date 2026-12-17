#!/bin/bash
# SPDX-License-Identifier: MIT
# Builds every RPM of the project into OUT/rpms and makes it a dnf repository.
# Runs as a normal user on Fedora 45 aarch64. Missing build dependencies are listed
# with the command to install them.
#
#   ./build-all.sh [--out DIR] [--skip-kernel] [--howdy-srpms DIR]
#
# KERNEL_SRC=DIR reuses an already patched kernel tree (see kernel/build-kernel.sh --src),
# KERNEL_BUILD=DIR an existing build directory (kernel/build-kernel.sh --build).
# --howdy-srpms: directory with the Fedora 45 source RPMs of dlib, python-keyboard,
#   python-elevate, python-pyv4l2 and howdy (Fedora 45 has no Howdy: they come from
#   the starfish/howdy-beta COPR). Without it, Howdy itself is not built.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=$HERE/out
SKIP_KERNEL=0
HOWDY_SRPMS=""
while [ $# -gt 0 ]; do
	case $1 in
		--out) OUT=$2; shift ;;
		--skip-kernel) SKIP_KERNEL=1 ;;
		--howdy-srpms) HOWDY_SRPMS=$2; shift ;;
		*) sed -n '3,15s/^# \{0,1\}//p' "$0"; exit 1 ;;
	esac
	shift
done
mkdir -p "$OUT/rpms" "$OUT/work"
OUT=$(cd "$OUT" && pwd)
RPMS=$OUT/rpms
log() { printf '\n=== %s\n' "$*"; }

rpmb() { # spec sourcedir [rpmbuild args...]
	local spec=$1 src=$2; shift 2
	local top
	# Neutral build path and host name: __FILE__ paths and the RPM Buildhost
	# header end up in the published packages (no /home/<user>, no machine name).
	top=$(mktemp -d /var/tmp/sl7-rpmbuild.XXXX)
	if ! rpmbuild -bb --define "_topdir $top" --define "_sourcedir $src" --define "_buildhost sl7-fedora" "$@" "$spec" > "$top/build.log" 2>&1; then
		if grep -q 'Dépendances de construction\|Failed build dependencies' "$top/build.log"; then
			echo "Missing build dependencies: sudo dnf builddep $spec"
		fi
		tail -20 "$top/build.log"; echo "log: $top/build.log"; return 1
	fi
	find "$top/RPMS" -name '*.rpm' ! -name '*debug*' -exec cp {} "$RPMS/" \;
}

# 1. kernel
if [ $SKIP_KERNEL = 0 ]; then
	log "kernel-sl7 (long: about 1 hour)"
	"$HERE/kernel/build-kernel.sh" --out "$OUT/work/kernel" ${KERNEL_SRC:+--src "$KERNEL_SRC"} ${KERNEL_BUILD:+--build "$KERNEL_BUILD"}
	cp "$OUT"/work/kernel/rpmbuild/RPMS/*/kernel-sl7-*.rpm "$RPMS/"
fi

# 2. our packages
for p in sl7-base sl7-keeper sl7-sensors surface-kbd-autolight face-unlock-settings howdy-sl7 iptsd; do
	log "$p"
	src=$OUT/work/src-$p
	rm -rf "${src:?}"; mkdir -p "$src"
	cp -a "$HERE/packages/$p/." "$src/"
	case $p in
		sl7-keeper) cp "$HERE"/desktop/gnome-control-center/*.patch "$HERE"/desktop/gnome-boxes/*.patch "$HERE"/desktop/libcamera/*.patch "$src/" ;;
		sl7-sensors) # upstream tag + its fastrpc submodule (GitHub archives omit submodules)
			git clone -q --recursive --branch v1.1.0 https://github.com/valeronm/sl7-sensors "$src/sl7-sensors-1.1.0"
			tar -C "$src" --exclude=.git -czf "$src/sl7-sensors-1.1.0.tar.gz" sl7-sensors-1.1.0 ;;
	esac
	spectool -g -C "$src" "$src/$p.spec" >/dev/null
	rpmb "$src/$p.spec" "$src"
done

log "sl7-gnome-extensions"
src=$OUT/work/src-sl7-gnome-extensions
rm -rf "${src:?}"; mkdir -p "$src"
cp -a "$HERE/packages/sl7-gnome-extensions/." "$src/"
tar -C "$HERE/desktop/extensions" -cJf "$src/sl7-gnome-extensions.tar.xz" .
rpmb "$src/sl7-gnome-extensions.spec" "$src"

log "sl7-el2"
src=$OUT/work/src-sl7-el2
rm -rf "${src:?}"; mkdir -p "$src/efi"
cp -a "$HERE/el2/." "$src/"
"$HERE/el2/build-el2-efi.sh" "$src/efi" >/dev/null
rpmb "$src/sl7-el2.spec" "$src"

# 3. Fedora packages with our patches (same as sl7-keeper does on installed systems)
for name in gnome-control-center gnome-boxes libcamera; do
	log "$name (Fedora + SL7 patches)"
	"$HERE/tools/rebuild-fedora-srpm.sh" "$name" "$HERE/desktop/$name" "$RPMS" /var/tmp
done

# 4. Howdy chain
if [ -n "$HOWDY_SRPMS" ]; then
	for n in dlib python-keyboard python-elevate python-pyv4l2 howdy; do
		log "$n"
		f=$(ls "$HOWDY_SRPMS"/$n-[0-9]*.src.rpm | tail -1)
		top=$(mktemp -d /var/tmp/sl7-rpmbuild.XXXX)
		rpmbuild --rebuild --define "_topdir $top" --define "_buildhost sl7-fedora" "$f" > "$top/build.log" 2>&1 \
			|| { tail -20 "$top/build.log"; echo "missing deps? sudo dnf builddep $f"; exit 1; }
		find "$top/RPMS" -name '*.rpm' ! -name '*debug*' -exec cp {} "$RPMS/" \;
	done
fi

log "repository"
createrepo_c -q "$RPMS"
ls "$RPMS"
