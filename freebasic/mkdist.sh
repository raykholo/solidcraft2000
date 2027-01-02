#!/bin/bash
# Builds both programs and packs them with the samples into dist/.
# (The .deb and the AppImage for the desktop are made by ../linux.)
set -e
cd "$(dirname "$0")"
# --pack-only: pack build/sc2000 and build/arm/sc2000 as they are (CI builds them)
if [ "$1" != --pack-only ]; then
  ./build.sh
  ./build-arm.sh
fi
V=$(bash ../linux/version.sh)
D=dist/SolidCraft2000-Linux-$V
rm -rf dist && mkdir -p "$D/Samples"
cp build/sc2000 "$D/sc2000-x86_64"
cp build/arm/sc2000 "$D/sc2000-pi"
sed "s/@VERSION@/$V/" dist-readme.txt > "$D/README.TXT"
cp ../samples/* "$D/Samples/"
cp ../LICENSE ../NOTICE "$D/"
tar -C dist -czf "dist/SolidCraft2000-Linux-$V.tar.gz" "SolidCraft2000-Linux-$V"
ls -la dist/*.tar.gz "$D"
