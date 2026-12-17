#!/bin/bash
# SPDX-License-Identifier: MIT
# Rebuilds the current Fedora version of a package with the SL7 patches (as a normal user).
#   tools/rebuild-fedora-srpm.sh NAME PATCHDIR RPMDIR [WORKDIR]
# The release becomes <fedora release>.sl7.1, so it wins over the Fedora build until Fedora
# ships a newer version (then sl7-keeper rebuilds it on installed systems).
set -euo pipefail
NAME=$1 PDIR=$(realpath "$2") RPMDIR=$(realpath "$3") WORK=${4:-$(mktemp -d)}
TOP=$(mktemp -d "$WORK/$NAME.XXXX")
mkdir -p "$TOP"/{SOURCES,SPECS,SRPM}
dnf download -q --source --repo=fedora --repo=updates --destdir "$TOP/SRPM" "$NAME"
SRPM=$(ls "$TOP"/SRPM/*.src.rpm | head -1)
rpm -K "$SRPM" >/dev/null
(cd "$TOP/SOURCES" && rpm2cpio "$SRPM" | cpio -idmu --quiet)
mv "$TOP"/SOURCES/*.spec "$TOP/SPECS/"
SPEC=$(ls "$TOP"/SPECS/*.spec)
V=$(rpm -qp --qf '%{VERSION}' "$SRPM")
R=$(rpm -qp --qf '%{RELEASE}' "$SRPM" | sed -E 's/\.fc[0-9]+$//')
PATCHES=$(cd "$PDIR" && ls ./*.patch | sed 's|^\./||')
cp "$PDIR"/*.patch "$TOP/SOURCES/"
# shellcheck disable=SC2086
python3 -I - "$SPEC" "$R.sl7.1" "$V" $PATCHES <<'EOF'
import re, sys, time
path, rel, ver, *patches = sys.argv[1:]
s = open(path).read()
s, n1 = re.subn(r"(?m)^Release:\s*.*$", "Release:        %s%%{?dist}" % rel, s, count=1)
lines = "".join("\nPatch%d:      %s" % (9000 + i, p) for i, p in enumerate(patches))
s, n2 = re.subn(r"(?m)^(Source0?:.*)$", r"\1\n# SL7" + lines.replace("\\", r"\\"), s, count=1)
m = re.search(r"(?m)^%autosetup\b.*$", s)
if not (n1 and n2 and m):
	sys.exit("unexpected spec (Release/Source0/%autosetup)")
if not re.search(r"\s-p\d", m.group(0)):
	s = s[:m.start()] + m.group(0) + " -p1" + s[m.end():]
s, _ = re.subn(r"(?m)^%changelog$", "%%changelog\n* %s SL7 Fedora - %s-%s\n- SL7 patches: %s\n"
	% (time.strftime("%a %b %d %Y"), ver, rel, ", ".join(patches)), s, count=1)
open(path, "w").write(s)
EOF
if ! rpmbuild -bb --nocheck --define "_topdir $TOP" --define "_buildhost sl7-fedora" "$SPEC" > "$TOP/build.log" 2>&1; then
	tail -20 "$TOP/build.log"
	echo "failed, log: $TOP/build.log (missing deps? sudo dnf builddep $SPEC)"
	exit 1
fi
find "$TOP/RPMS" -name '*.rpm' ! -name '*debug*' -exec cp {} "$RPMDIR/" \;
echo "$NAME $V-$R.sl7.1 built"
