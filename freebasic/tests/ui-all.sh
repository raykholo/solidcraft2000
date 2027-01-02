#!/bin/bash
# Runs every UI script (tests/ui*.txt) headless at the same time, each in its own
# empty home with the samples in Documents. Fails if one doesn't end well, and
# checks what some of them must have done. Screenshots and logs go to <out>.
# Usage: ui-all.sh [build/sc2000] [out]
cd "$(dirname "$0")/.."
exe=$(readlink -f "${1:-build/sc2000}"); out=$(realpath -m "${2:-tests/out}"); mkdir -p "$out"
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
n=0
for f in tests/ui*.txt; do
  t=$(basename "$f" .txt); d=$work/$t; n=$((n+1))
  mkdir -p "$d/tests/out" "$d/home/Documents"
  cp ../samples/* "$d/home/Documents/"; cp "$f" "$d/script.txt"
  more=(); [ $t = ui15 ] && more=(--crashtest); [ $t = ui1 ] && more=(--splash-shot tests/out/splash.bmp)
  (cd "$d" && HOME=$d/home timeout 180 "$exe" --headless "${more[@]}" --log log.txt --script script.txt > err.txt 2>&1 || echo "$t ended with $?: $(tail -3 err.txt)" >> "$work/failed"
   cp log.txt "$out/$t.log") &
done
wait
want() { grep -q -- "$2" "$out/$1.log" || echo "$1 didn't say: $2" >> "$work/failed"; }
want ui15 "blue screen (scheduled)"
# a fillet, a chamfer, a hole pattern, undo, redo, and a sketch on a side face
want ui13 "status: Fillet1 created: R 3 mm, top edges of Extrude1"
want ui13 "status: Chamfer1 created: 2 mm x 45"
want ui13 "status: Hole1 created: 6 x D 5 mm"
want ui13 "status: Undone: Add Hole1"
want ui13 "status: Redone: Add Hole1"
want ui13 "on Extrude1 front"
# .sc2 and .sc98 parts, sheet metal, the flat pattern, both wizards, the Stability Pack
want ui14 "msgbox: This part was made in SolidCraft 98"
want ui14 "status: Unfolded. Flat pattern saved as .*SHEETM~1.DXF"
want ui14 "^bend table wizard"
want ui14 "^upgrade wizard"
want ui14 "msgbox: Changing the K-factor"
want ui14 "msgbox: The Stability Pack has been installed"
[ -s "$work/ui14/home/Documents/SHEETM~1.DXF" ] || echo "ui14 left no flat pattern" >> "$work/failed"
for b in "$work"/ui*/tests/out/*.bmp; do cp "$b" "$out/"; done
[ -e "$work/failed" ] && { cat "$work/failed"; exit 1; }
echo "ui-all: ok ($n scripts)"
