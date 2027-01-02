#!/bin/bash
# The AppImage loader: one exact version, its licenses, and its source.
# This folder needs nothing around it, so other programs can use a copy of it.
#   loader.sh get <folder>        downloads the loader for this computer and prints its path
#   loader.sh licenses <folder>   puts NOTICE.txt and the license texts there
#   loader.sh source <folder>     makes appimage-loader-<version>-source.tar there
set -euo pipefail
VERSION=20251108
here=$(cd "$(dirname "$0")" && pwd)
die() { echo "loader.sh: $*" >&2; exit 1; }
[ $# = 2 ] || die "get, licenses, or source, and a folder"
mkdir -p "$2"; to=$(realpath "$2")
fetch() {     # sha, file, url
  [ -f "$2" ] || curl -sSLf --retry 3 --max-time 300 -o "$2" "$3"
  echo "$1  $2" | sha256sum -c --quiet - >&2
}
case $1 in
  get)
    arch=$(uname -m)
    case $arch in
      x86_64)  sha=2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d ;;
      aarch64) sha=00cbdfcf917cc6c0ff6d3347d59e0ca1f7f45a6df1a428a0d6d8a78664d87444 ;;
      *) die "for x86_64 and aarch64, and this is $arch" ;;
    esac
    fetch $sha "$to/runtime-$arch" "https://github.com/AppImage/type2-runtime/releases/download/$VERSION/runtime-$arch"
    echo "$to/runtime-$arch" ;;
  licenses)
    [ "$(ls "$here/licenses" | wc -l)" = 8 ] || die "a license text is missing"
    install -Dm644 -t "$to" "$here/NOTICE.txt"
    install -Dm644 -t "$to/licenses" "$here"/licenses/*.txt ;;
  source)
    tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
    d=$tmp/appimage-loader-$VERSION-source; mkdir "$d"
    while read -r sha file url; do fetch "$sha" "$d/$file" "$url"; done < "$here/sources.txt"
    cp -r "$here/NOTICE.txt" "$here/sources.txt" "$here/licenses" "$d/"
    tar -C "$tmp" --sort=name --owner=0 --group=0 --numeric-owner --mtime=@1762560000 -cf "$to/appimage-loader-$VERSION-source.tar" "${d##*/}"
    echo "$to/appimage-loader-$VERSION-source.tar" ;;
  *) die "what's $1?" ;;
esac
