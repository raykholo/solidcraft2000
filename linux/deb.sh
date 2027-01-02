#!/bin/bash
# Packs the program as a .deb, on the kind of computer it's for.
# Usage: deb.sh <program> <out dir>     (needs dpkg-dev)
set -euo pipefail
exe=$(realpath "$1"); mkdir -p "$2"; out=$(realpath "$2")
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
name=solidcraft2000; root=$tmp/root
v=$(bash "$here/tree.sh" "$exe" "$root")
arch=$(dpkg --print-architecture)

# what it needs, as the libraries themselves say it
mkdir -p "$tmp/debian"; printf 'Source: %s\n\nPackage: %s\nArchitecture: any\n' $name $name > "$tmp/debian/control"
needs=$(cd "$tmp" && dpkg-shlibdeps -O "root/usr/bin/$name" | sed -n 's/^shlibs:Depends=//p')
grep -q libc6 <<<"$needs" && grep -q libx11-6 <<<"$needs" || { echo "deb.sh: odd dependencies: $needs" >&2; exit 1; }

printf '%s (%s) stable; urgency=medium\n\n  * See https://github.com/raykholo/solidcraft2000/releases\n\n -- SolidCraft 2000 contributors <raykholo@users.noreply.github.com>  %s\n' \
  $name "$v" "$(date -u -R -d "@${SOURCE_DATE_EPOCH:-$(stat -c %Y "$exe")}")" | gzip -9n > "$root/usr/share/doc/$name/changelog.gz"
chmod 644 "$root/usr/share/doc/$name/changelog.gz"
mkdir "$root/DEBIAN"
cat > "$root/DEBIAN/control" <<CONTROL
Package: $name
Version: $v
Architecture: $arch
Maintainer: SolidCraft 2000 contributors <raykholo@users.noreply.github.com>
Installed-Size: $(du -sk "$root/usr" | cut -f1)
Depends: $needs
Recommends: curl, xdg-utils, shared-mime-info, desktop-file-utils, hicolor-icon-theme
Section: graphics
Priority: optional
Homepage: https://github.com/raykholo/solidcraft2000
Description: parametric CAD, the way it was done in 2000
 A small CAD program that looks and works as if the year were 2000. Sketch
 a shape, make it solid, drill holes, round the edges, bend sheet
 metal, and export an STL file for a 3D printer.
 .
 SolidCraft 2000 is a parody. It is not affiliated with SolidCraft.
CONTROL
(cd "$root" && find usr -type f -print0 | sort -z | xargs -0 md5sum > DEBIAN/md5sums)
deb=$out/${name}_${v}_$arch.deb
dpkg-deb --root-owner-group -Zxz --build "$root" "$deb" > /dev/null
echo "$deb: needs $needs"
