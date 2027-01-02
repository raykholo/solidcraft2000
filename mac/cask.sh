#!/bin/bash
# Writes build/mac/solidcraft2000.rb for the disk image that was just built.
set -euo pipefail
source "$(dirname "$0")/settings.sh"
[ -f "$DMG" ] || die "$DMG isn't there. image.sh makes it."
SUM=$(shasum -a 256 "$DMG" | cut -d' ' -f1)
sed -e '/^# /d' -e "s/@VERSION@/$VERSION/" -e "s/@SHA256@/$SUM/" "$MAC/solidcraft2000.rb" > "$OUT/solidcraft2000.rb"
! grep -q "@" "$OUT/solidcraft2000.rb" || die "the cask still has a blank in it"
ruby -c "$OUT/solidcraft2000.rb"
head -4 "$OUT/solidcraft2000.rb"
