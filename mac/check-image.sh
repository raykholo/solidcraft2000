#!/bin/bash
# Mounts the disk image and checks everything in it. Needs mac/requirements.txt.
set -euo pipefail
source "$(dirname "$0")/settings.sh"
[ "$#" = 0 ] || DMG=$1
M=$(mktemp -d)
hdiutil verify "$DMG"
hdiutil attach "$DMG" -nobrowse -readonly -noautoopen -mountpoint "$M" >/dev/null
trap 'hdiutil detach "$M" >/dev/null || true' EXIT
fails=0
[ "$(diskutil info -plist "$M" | plutil -extract VolumeName raw -o - -)" = "$VOLUME" ] && echo "  ok   the volume is called $VOLUME" \
  || { echo "  FAIL the volume's name"; fails=1; }
python3 "$MAC/check-image.py" "$M" "$VERSION" || fails=1
A="$M/$NAME.app"
archs=$(lipo -archs "$A/Contents/MacOS/$EXE" | tr ' ' '\n' | sort | xargs)
[ "$archs" = "arm64 x86_64" ] && echo "  ok   universal: $archs" || { echo "  FAIL not universal: $archs"; fails=1; }
codesign --verify --deep --strict "$A" && echo "  ok   the signature" || { echo "  FAIL the signature"; fails=1; }
[ $fails = 0 ] || die "the disk image isn't right"
echo "the disk image is right"
