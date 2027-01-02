#!/bin/bash
# Compiles the program and the core test for one kind of Mac.
#   compile.sh aarch64|x86_64 <folder of tools.sh>
# The program lands in build/mac/<cpu>/SolidCraft2000. Then the core test runs here
# and leaves the files it wrote in build/mac/<cpu>/core.
set -euo pipefail
source "$(dirname "$0")/settings.sh"
CPU=${1:?aarch64 or x86_64}
L=$(cd "${2:?the folder of tools.sh}" && pwd)/lazarus
export PATH=/usr/local/bin:$PATH
SDK=$(xcrun --sdk macosx --show-sdk-path)
D=$OUT/$CPU
mkdir -p "$D/units" "$D/core-units"
cd "$ROOT/delphi"

# The classic linker: the new one writes unwind tables that libunwind can't read
# for this compiler's code. On Intel, AppKit reads them whenever a dialog opens, so
# a dialog opened from a menu ended the program.
compile() {   # log, then what to compile
  local log=$1; shift
  if fpc -P"$CPU" -Tdarwin -MObjFPC -Scghi -O2 -WM$MINIMUM "-XR$SDK" -k-ld_classic -Fusrc -Fisrc \
      "-Fu$L/components/lazutils" "-Fi$L/components/lazutils" "$@" > "$log" 2>&1; then
    grep -i "^ld: warning" "$log" | sort -u | head -5 || true
  else
    grep -iE "error|fatal|^ld|undefined" "$log" | head -40
    tail -15 "$log"
    die "$log"
  fi
}
# the switches Lazarus's own lcl/interfaces/lcl.lpk uses for Cocoa
compile "$D/program.txt" -dLCL -dLCLcocoa -dcocoa -dNoCarbon -Xs \
  -k-weak_framework -kAppKit -k-weak_framework -kUserNotifications \
  "-Fu$L/lcl" "-Fu$L/lcl/widgetset" "-Fu$L/lcl/nonwin32" "-Fu$L/lcl/forms" "-Fi$L/lcl/include" \
  "-Fu$L/lcl/interfaces/cocoa" "-Fi$L/lcl/interfaces/cocoa" "-Fu$L/components/freetype" \
  "-FU$D/units" "-o$D/$EXE" SolidCraft2000.lpr
compile "$D/coretest.txt" "-FU$D/core-units" "-o$D/coretest" tests/coretest.pas
lipo -info "$D/$EXE"

HOST=$(uname -m); [ "$HOST" != arm64 ] || HOST=aarch64
if [ "$CPU" != "$HOST" ]; then
  echo "NOT TESTED: this Mac is $HOST, so the $CPU core test didn't run"
  exit 0
fi
mkdir -p tests/out
"$D/coretest" > "$D/core.txt" || { grep FAIL "$D/core.txt"; die "the core test"; }
tail -1 "$D/core.txt"
grep -q "core: all ok" "$D/core.txt" || die "the core test didn't finish"
mkdir -p "$D/core"
cp tests/out/*.sc2 tests/out/*.stl tests/out/*.DXF "$D/core/"
cp "$D/core.txt" "$D/core/"
