#!/bin/bash
# Packs the program as an AppImage with its update data and .zsync file, on the
# kind of computer it's for. The tool and the runtime are pinned; the runtime is
# the static one, so the AppImage doesn't need libfuse2.
# Usage: appimage.sh <program> <out dir>      (needs curl, file, and zsync)
#   SC_DL: a folder to keep the two downloads in
set -euo pipefail
exe=$(realpath "$1"); mkdir -p "$2"; out=$(realpath "$2")
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
name=solidcraft2000; app=$tmp/SolidCraft2000.AppDir
TOOL=1.9.1 RUNTIME=20251108
arch=$(uname -m)
case $arch in
  x86_64)  toolsha=ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0
           rtsha=2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d ;;
  aarch64) toolsha=f0837e7448a0c1e4e650a93bb3e85802546e60654ef287576f46c71c126a9158
           rtsha=00cbdfcf917cc6c0ff6d3347d59e0ca1f7f45a6df1a428a0d6d8a78664d87444 ;;
  *) echo "appimage.sh: for x86_64 and aarch64, and this is $arch" >&2; exit 2 ;;
esac
dl=${SC_DL:-$tmp/dl}; mkdir -p "$dl"
get() {       # url, file, sha
  [ -f "$dl/$2" ] || curl -sSLf --retry 3 -o "$dl/$2" "$1"
  echo "$3  $dl/$2" | sha256sum -c --quiet -
}
get "https://github.com/AppImage/appimagetool/releases/download/$TOOL/appimagetool-$arch.AppImage" "appimagetool-$arch.AppImage" $toolsha
get "https://github.com/AppImage/type2-runtime/releases/download/$RUNTIME/runtime-$arch" "runtime-$arch" $rtsha

v=$(bash "$here/tree.sh" "$exe" "$app")
ln -s usr/bin/$name "$app/AppRun"
ln -s usr/share/applications/$name.desktop "$app/$name.desktop"
cp "$here/icons/hicolor/256x256/apps/$name.png" "$app/$name.png"
ln -s $name.png "$app/.DirIcon"

f=SolidCraft2000-$v-linux-$arch.AppImage
cp "$dl/appimagetool-$arch.AppImage" "$tmp/tool"; chmod +x "$tmp/tool"
# without the AppImage mark in its header an emulator takes it for what it is, a program
printf '\0\0\0' | dd of="$tmp/tool" bs=1 seek=8 conv=notrunc status=none
cd "$out"; rm -f "$f" "$f.zsync"
# the AppStream file is checked by linux/check.sh, with a tool that says more
ARCH=$arch APPIMAGE_EXTRACT_AND_RUN=1 "$tmp/tool" --no-appstream --runtime-file "$dl/runtime-$arch" \
  -u "gh-releases-zsync|raykholo|solidcraft2000|latest|SolidCraft2000-*-linux-$arch.AppImage.zsync" "$app" "$f" > "$tmp/log" 2>&1 \
  || { cat "$tmp/log" >&2; exit 1; }
[ -s "$f.zsync" ] || { cat "$tmp/log" >&2; echo "appimage.sh: no .zsync file" >&2; exit 1; }
chmod 755 "$f"
echo "$out/$f"
