#!/bin/bash
# Checks the menu entry, the AppStream file, the file types, the icons, and the
# packages in <out dir>. Usage: check.sh <program> <out dir>
# (needs desktop-file-utils, appstream, libxml2-utils, python3, and dpkg)
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); exe=$(realpath "$1"); out=$(realpath "$2")
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
v=$(bash "$here/tree.sh" "$exe" "$tmp/root"); s=$tmp/root/usr/share
[ "$v" = "$(bash "$here/version.sh")" ] || { echo "check.sh: the program says $v" >&2; exit 1; }
python3 "$here/icons/mkicons.py" --check
desktop-file-validate "$s/applications/solidcraft2000.desktop"
xmllint --noout "$s/mime/packages/solidcraft2000.xml"
appstreamcli validate --no-net "$s/metainfo/io.github.raykholo.solidcraft2000.metainfo.xml"
for d in "$out"/*.deb; do
  dpkg-deb -f "$d" Package Version Architecture Depends
  if dpkg-deb -c "$d" | awk '{print $2}' | grep -vx root/root; then echo "check.sh: $d has files that aren't root's" >&2; exit 1; fi
done
for a in "$out"/*.AppImage; do
  grep -aq "gh-releases-zsync|raykholo|solidcraft2000|latest|SolidCraft2000-\*-linux-" "$a" || { echo "check.sh: $a has no update data" >&2; exit 1; }
  grep -aqx "Filename: $(basename "$a")" "$a.zsync"
  # the loader's notice and the LGPL text are inside, where a user can read them
  (cd "$tmp" && "$(realpath "$a")" --appimage-extract 'usr/share/doc/*' > /dev/null)
  d=$tmp/squashfs-root/usr/share/doc/solidcraft2000/appimage-loader
  cmp "$d/NOTICE.txt" "$here/appimage-loader/NOTICE.txt"
  diff -r "$d/licenses" "$here/appimage-loader/licenses"
done
echo "check: ok"
