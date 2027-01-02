#!/bin/bash
# Makes the disk image from the app. Anything missing stops it: there's no plain
# window to fall back on. Needs mac/requirements.txt.
set -euo pipefail
source "$(dirname "$0")/settings.sh"
[ -d "$APP" ] || die "$APP isn't there. bundle.sh makes it."
# one picture with both sizes in it: Finder takes the sharp one on a sharp screen
for p in background.png background@2x.png; do [ -f "$MAC/art/$p" ] || die "mac/art/$p is missing"; done
tiffutil -cathidpicheck "$MAC/art/background.png" "$MAC/art/background@2x.png" -out "$OUT/background.tiff"
[ "$(tiffutil -info "$OUT/background.tiff" 2>/dev/null | grep -c "^Directory")" = 2 ] || die "the background doesn't have both sizes"
[ ! -e "$DMG" ] || rm "$DMG"
SC_APP="$APP" SC_ICNS="$APP/Contents/Resources/SolidCraft2000.icns" SC_BACKGROUND="$OUT/background.tiff" \
  python3 -m dmgbuild -s "$MAC/dmg-settings.py" "$VOLUME" "$DMG"
hdiutil verify "$DMG"
ls -l "$DMG"
