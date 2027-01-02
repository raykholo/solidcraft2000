#!/bin/bash
# Lays out the installed program under <root>/usr: what the .deb and the
# AppImage have in common. A missing icon, sample, or license stops it.
# Usage: tree.sh <program> <root>
set -euo pipefail
exe=$(realpath "$1"); root=$(realpath -m "$2")
here=$(cd "$(dirname "$0")" && pwd); repo=$(dirname "$here")
v=$("$exe" --version | sed -n 's/^SolidCraft 2000 \([0-9.]*\)$/\1/p')
[ -n "$v" ] || { echo "tree.sh: $exe doesn't say its version" >&2; exit 1; }
name=solidcraft2000
u=$root/usr
day=$(date -u -d "@${SOURCE_DATE_EPOCH:-$(git -C "$repo" log -1 --format=%ct 2>/dev/null || date +%s)}" +%F)

install -Dm755 "$exe" "$u/bin/$name"
for n in 16 22 24 32 48 64 128 256 512; do
  from=$here/icons/hicolor/${n}x$n; to=$u/share/icons/hicolor/${n}x$n
  for f in "$from/apps/$name.png" "$from/mimetypes/application-x-$name-part.png"; do
    [ -s "$f" ] || { echo "tree.sh: the icon $f is missing" >&2; exit 1; }
  done
  install -Dm644 -t "$to/apps" "$from/apps/$name.png"
  install -Dm644 -t "$to/mimetypes" "$from/mimetypes/application-x-$name-part.png"
done
install -Dm644 "$here/share/$name.desktop" "$u/share/applications/$name.desktop"
install -Dm644 "$here/share/$name.mime.xml" "$u/share/mime/packages/$name.xml"
fill() { sed "s/@VERSION@/$v/g; s/@DATE@/$day/g" "$1"; }
mkdir -p "$u/share/metainfo" "$u/share/man/man1" "$u/share/doc/$name" "$u/share/$name/samples"
fill "$here/share/$name.metainfo.xml.in" > "$u/share/metainfo/io.github.raykholo.$name.metainfo.xml"
fill "$here/share/$name.1.in" | gzip -9n > "$u/share/man/man1/$name.1.gz"
install -m644 "$here/share/copyright" "$repo/LICENSE" "$repo/NOTICE" "$u/share/doc/$name/"
cp "$repo"/samples/* "$u/share/$name/samples/"
[ "$(ls "$u/share/$name/samples" | wc -l)" -ge 5 ] || { echo "tree.sh: the sample parts are missing" >&2; exit 1; }
ln -s "../../$name/samples" "$u/share/doc/$name/examples"
find "$root" -type d -exec chmod 755 {} +
find "$u/share" -type f -exec chmod 644 {} +
echo "$v"
