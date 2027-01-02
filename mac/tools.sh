#!/bin/bash
# Gets the compiler and Lazarus. Version and SHA-256 are pinned.
#   tools.sh <folder>     Lazarus goes to <folder>/lazarus; Free Pascal is installed (sudo)
# Free Pascal has both Mac compilers in one package. Lazarus is the source: only
# its window library is used, and it's compiled with the program.
set -euo pipefail
FPC_URL="https://downloads.sourceforge.net/project/freepascal/Mac%20OS%20X/3.2.4/fpc-3.2.4.intelarm64-macosx.dmg"
FPC_SHA256=e71fa1d8cd9894299793dac0e15510ae000441501930b57458fdbddb5ff86e05
LAZARUS_URL="https://downloads.sourceforge.net/project/lazarus/Lazarus%20Zip%20_%20GZip/Lazarus%204.8/lazarus-4.8-0.tar.gz"
LAZARUS_SHA256=6b4c9ec94fe79fe4e58027dd7bf10d9b6c35c9cb2f91db5930b7580b4a201a99
DIR=${1:?the folder for the tools}
mkdir -p "$DIR"

get() {   # url sha256 file
  if ! echo "$2  $3" | shasum -a 256 -c - >/dev/null 2>&1; then
    curl -fsSL --retry 4 --retry-all-errors --max-time 600 -A "curl/8" -o "$3" "$1"
  fi
  echo "$2  $3" | shasum -a 256 -c -
}
get "$FPC_URL" $FPC_SHA256 "$DIR/fpc.dmg"
get "$LAZARUS_URL" $LAZARUS_SHA256 "$DIR/lazarus.tar.gz"

if [ "$(fpc -iV 2>/dev/null || true)" != 3.2.4 ]; then
  hdiutil attach "$DIR/fpc.dmg" -nobrowse -readonly -mountpoint "$DIR/fpc" >/dev/null
  PKG=$(find "$DIR/fpc" -maxdepth 3 -name "*.pkg" -prune | head -1)
  [ -n "$PKG" ] || { echo "no installer package in Free Pascal's disk image:"; find "$DIR/fpc" -maxdepth 3; exit 1; }
  echo "installing $PKG"
  sudo installer -pkg "$PKG" -target /
  hdiutil detach "$DIR/fpc" >/dev/null
fi
[ -d "$DIR/lazarus/lcl" ] || tar -xzf "$DIR/lazarus.tar.gz" -C "$DIR"
[ -d "$DIR/lazarus/lcl/interfaces/cocoa" ] || { echo "Lazarus isn't where it should be in the archive"; ls "$DIR"; exit 1; }
export PATH=/usr/local/bin:$PATH
fpc -iV
