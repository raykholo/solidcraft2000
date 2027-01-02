# SolidCraft Update. Run with SC2000_UPDATE_TEST=v1.10.0: a newer version shows
# up by itself a few seconds after the start. Then by hand, from the Help menu.
rm -f tests/out/u0*.png
sleep 4
shot u01-by-itself
key Escape
sleep 1
key alt+h
key p
sleep 1
shot u02-by-hand
key alt+g
sleep 1
shot u03-got-it
grep -A3 "^\[Update\]" "$INI" || echo "no Update section in $INI"
