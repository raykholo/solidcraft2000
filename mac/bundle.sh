#!/bin/bash
# Makes "SolidCraft 2000.app" from both compiled programs, and signs it ad hoc.
set -euo pipefail
source "$(dirname "$0")/settings.sh"
for cpu in aarch64 x86_64; do [ -f "$OUT/$cpu/$EXE" ] || die "$OUT/$cpu/$EXE isn't there. compile.sh makes it."; done
[ ! -e "$APP" ] || rm -r "$APP"
C=$APP/Contents
mkdir -p "$C/MacOS" "$C/Resources/Samples"
lipo -create "$OUT/aarch64/$EXE" "$OUT/x86_64/$EXE" -output "$C/MacOS/$EXE"
chmod 755 "$C/MacOS/$EXE"
sed -e "s/@VERSION@/$VERSION/g" -e "s/@MINIMUM@/$MINIMUM/g" "$MAC/Info.plist.in" > "$C/Info.plist"
plutil -lint "$C/Info.plist"
printf 'APPL????' > "$C/PkgInfo"

# the icon: all ten sizes or none
for n in 16x16 16x16@2x 32x32 32x32@2x 128x128 128x128@2x 256x256 256x256@2x 512x512 512x512@2x; do
  [ -f "$MAC/art/SolidCraft2000.iconset/icon_$n.png" ] || die "the icon's $n picture is missing"
done
iconutil -c icns "$MAC/art/SolidCraft2000.iconset" -o "$C/Resources/SolidCraft2000.icns"

cp "$ROOT/LICENSE" "$ROOT/NOTICE" "$C/Resources/"
cp "$ROOT"/samples/*.sc2 "$ROOT"/samples/*.sc98 "$ROOT"/samples/*.solidcraft "$C/Resources/Samples/"
xattr -cr "$APP"
codesign -s - --force --deep --identifier "$ID" "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"
echo "made $APP: $(lipo -archs "$C/MacOS/$EXE")"
