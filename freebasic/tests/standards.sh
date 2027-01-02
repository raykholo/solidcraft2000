#!/bin/bash
# What a new person meets: the first minute on an empty account, errors that
# name the thing and help, and SolidCraft Update. Each check starts the program
# on an empty home folder and drives it by the names on the screen (--remote).
# Usage: tests/standards.sh [build/sc2000] [folder for pictures]
cd "$(dirname "$0")/.."
exe=$(readlink -f "${1:-build/sc2000}"); pics=$(realpath -m "${2:-tests/out}"); mkdir -p "$pics"
samples=$(readlink -f ../samples)
V=$(sed -n 's/^Const SC_VERSION = "\(.*\)"/\1/p' src/version.bi)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
unset CI XDG_CONFIG_HOME XDG_RUNTIME_DIR SC2000_UPDATE_TEST SC2000_UPDATE_AUTO

# run <name> [program's arguments]: the steps come on standard input, one a line;
# what the program says goes to $work/<name>.txt. $H is the home folder.
run() { local n=$1; shift; timeout 60 "$exe" --remote --headless --log "$work/$n.log" "$@" > "$work/$n.txt" 2>&1 || echo "exit $?" >> "$work/$n.txt"
  sed -i 's# / # #g' "$work/$n.txt"; }          # where a line on the screen is broken doesn't matter here
want() { grep -qF -- "$2" "$work/$1.txt" || { echo "FAIL $1: the screen doesn't say: $2"; touch "$work/failed"; }; }
never() { ! grep -qF -- "$2" "$work/$1.txt" || { echo "FAIL $1: the screen says: $2"; touch "$work/failed"; }; }
there() { [ -s "$2" ] || { echo "FAIL $1: no file $2"; touch "$work/failed"; }; }
gone() { [ ! -e "$2" ] || { echo "FAIL $1: there shouldn't be a $2"; touch "$work/failed"; }; }
home() { export HOME="$work/home-$1"; mkdir -p "$HOME"; cd "$HOME" || exit 1; }

defaults() {  # every suggested value accepted, on an account without a Documents folder
  home defaults
  run defaults <<< "look
shot $pics/s01_first_screen.bmp
click New part
key r enter e enter ctrl+s
look
key enter
look
menu File > Export for Rapid Prototyping (*.stl)...
key enter
look
shot $pics/s02_exported.bmp
quit"
  want defaults 'button [New part]'; want defaults 'button [Open a sample part]'; want defaults 'button [Open...]'
  want defaults "Saved $HOME/Documents/Part1.sc2"; want defaults 'Exported 12 triangles'
  there defaults "$HOME/Documents/Part1.sc2"
  [ "$(stat -c %s "$HOME/Documents/Part1.stl")" = 684 ] || { echo "FAIL defaults: the STL isn't a box"; touch "$work/failed"; }
  # the next Part1 doesn't suggest the old one's name
  run defaults2 <<< "key r enter ctrl+s
look
key enter
quit"
  want defaults2 '[Part1 (2)]'; there defaults "$HOME/Documents/Part1 (2).sc2"
}

documents() {  # the desktop's own name for the folder, made when it's used
  home documents; mkdir .config
  echo 'XDG_DOCUMENTS_DIR="$HOME/Meine Entwürfe"' > .config/user-dirs.dirs
  run documents <<< "key r enter ctrl+s
wait 100
shot $pics/s03_documents.bmp
key enter
look
quit"
  there documents "$HOME/Meine Entwürfe/Part1.sc2"; gone documents "$HOME/Documents"
}

sample() {  # a sample opens as a copy: Save asks where
  home sample
  run sample <<< "click Open a sample part
look
shot $pics/s04_samples.bmp
key enter
look
shot $pics/s05_sample.bmp
key ctrl+s
look
key enter
quit"
  want sample 'Filleted Plate.sc2  (selected)'; want sample 'Part window "Filleted Plate" (the active one)'
  never sample 'Part window "Part1"'; want sample 'Dialog "Save As", on top'
  there sample "$HOME/Documents/Filleted Plate.sc2"
}

opening() {  # a part that's gone, in a folder that's gone, no part at all, cut short
  home opening; mkdir -p drawings; cp "$samples/Filleted Plate.sc2" good.sc2
  echo "a shopping list" > drawings/list.sc2; head -c 2000 good.sc2 > drawings/short.sc2
  run opening "$HOME/drawings/Bracket.sc2" "$HOME/old/Gear.sc2" "$HOME/drawings/list.sc2" "$HOME/drawings/short.sc2" "$HOME/drawings" <<< "look
shot $pics/s06_gone.bmp
key esc
look
key esc
look
key esc
look
key esc
look
click Choose another file...
look
type $HOME/good.sc2
key enter
look
quit"
  want opening '"Bracket.sc2" was not opened.'; want opening "This file does not exist: $HOME/drawings/Bracket.sc2"
  want opening 'button [Choose another file...] (default: Enter presses it)'
  want opening "This folder does not exist: $HOME/old"
  want opening "This file is not a SolidCraft part: $HOME/drawings/list.sc2"
  want opening 'This part is damaged: it has 2000 bytes, and should have 8648.'
  grep -q "blue screen" "$work/opening.log" && { echo "FAIL opening: a blue screen over the message"; touch "$work/failed"; }
  want opening "This is a folder, not a part: $HOME/drawings"
  want opening 'Part window "good" (the active one)'
}

saving() {  # the folder vanishes while the part is open
  home saving; mkdir stick; cp "$samples/Filleted Plate.sc2" stick/Plate.sc2
  { printf '%s\n' "wait 500" "key r enter"; sleep 4; rm -r stick; printf '%s\n' "key ctrl+s" look "shot $pics/s07_folder_gone.bmp" \
    "click Choose another folder..." look "key enter" look "type x" quit; } | run saving "$HOME/stick/Plate.sc2"
  want saving '"Plate.sc2" was not saved.'; want saving "This folder does not exist: $HOME/stick"
  want saving 'button [Choose another folder...] (default: Enter presses it)'
  there saving "$HOME/Documents/Plate.sc2"; gone saving "$HOME/stick"
  # a folder typed by hand isn't made behind anybody's back
  run typed <<< "key r enter ctrl+s
type $HOME/nowhere/A.sc2
key enter
look
quit"
  want typed "This folder does not exist: $HOME/nowhere"; gone typed "$HOME/nowhere"
  if [ "$(id -u)" != 0 ]; then
    mkdir locked; chmod 555 locked
    run locked <<< "key r enter ctrl+s
type $HOME/locked/A.sc2
key enter
look
quit"
    want locked "You don't have permission to write in this folder: $HOME/locked"
  fi
}

update() {  # SolidCraft Update, with the answer given (SC2000_UPDATE_TEST)
  home update; mkdir bin
  printf '#!/bin/sh\necho "$@" > "%s/opened"\n' "$HOME" > bin/xdg-open; chmod +x bin/xdg-open
  local help="menu Help > SolidCraft Update..." P="$HOME/bin:$PATH"
  PATH=$P SC2000_UPDATE_TEST=v1.10 run ready <<< "$help
look
shot $pics/s08_checking.bmp
wait 1500
look
shot $pics/s09_ready.bmp
click Get it
wait 1000
look
quit"
  want ready "SolidCraft 2000 1.10 is ready. You have $V."; want ready 'button [Later]'; want ready 'check box [Look for a new version once a day] (checked)'
  sleep 0.3; grep -qx 'https://github.com/raykholo/solidcraft2000/releases/latest' opened || { echo "FAIL ready: the release page wasn't opened"; touch "$work/failed"; }
  SC2000_UPDATE_TEST=v${V%.0} run newest <<< "$help
wait 2500
look
click Look for a new version once a day
look
quit"
  want newest "SolidCraft 2000 $V is the newest version."; want newest 'once a day] (not checked)'
  grep -qx 'update-daily=0' .config/SolidCraft2000/settings.ini || { echo "FAIL newest: the check box wasn't remembered"; touch "$work/failed"; }
  SC2000_UPDATE_TEST=offline run offline <<< "$help
wait 2500
look
shot $pics/s10_offline.bmp
quit"
  want offline 'SolidCraft 2000 could not reach GitHub, so it does not know whether there is a newer version.'
  want offline 'button [Try again]'; want offline 'button [Close]'; want offline '(not checked)'
  # the check box is off: nothing by itself
  SC2000_UPDATE_AUTO=1 SC2000_UPDATE_TEST=v9 run off <<< "wait 9000
look
quit"
  never off 'is ready'
}

byitself() {  # once a day, and only if there's something to say
  home byitself; mkdir bin
  # a curl that answers from here, and writes down what it was asked
  cat > bin/curl <<'C'
#!/bin/sh
echo "$@" >> "$HOME/asked"
while [ $# -gt 1 ]; do [ "$1" = -o ] && echo '{"url": "u", "tag_name": "v9.8.7", "body": "x"}' > "$2"; shift; done
C
  chmod +x bin/curl
  PATH="$HOME/bin:$PATH" SC2000_UPDATE_AUTO=1 run auto <<< "look
wait 9000
look
quit"
  want auto 'Dialog "SolidCraft Update", on top'; want auto 'SolidCraft 2000 9.8.7 is ready.'
  PATH="$HOME/bin:$PATH" SC2000_UPDATE_AUTO=1 run again <<< "wait 9000
look
quit"
  never again 'SolidCraft Update", on top'
  [ "$(wc -l < asked)" = 1 ] || { echo "FAIL again: it asked more than once a day"; touch "$work/failed"; }
  ! grep -q "$V" asked || { echo "FAIL auto: the question says more than it should"; touch "$work/failed"; }
}

silent() {  # the newest already, or no network: not a word by itself
  home silent
  SC2000_UPDATE_AUTO=1 SC2000_UPDATE_TEST=offline run silent <<< "wait 9000
look
quit"
  never silent 'Dialog'
  # and where CI is set it doesn't even ask
  rm -rf .config
  CI=true SC2000_UPDATE_TEST=v9 run ci <<< "wait 9000
look
quit"
  never ci 'Dialog'
}

settings() {  # version 1.2's Stability Pack is still installed
  home settings; mkdir -p .config/solidcraft2000; echo 1 > .config/solidcraft2000/stability-pack
  run settings <<< "menu Help
look
key esc
menu Help > Uninstall Stability Pack...
key y enter
menu Help
look
quit"
  want settings 'Uninstall Stability Pack...'; want settings 'Install Stability Pack...'
  grep -qx 'stability-pack=0' .config/SolidCraft2000/settings.ini || { echo "FAIL settings: not remembered"; touch "$work/failed"; }
}

numbers() {  # a number that can't be: it says why, and the box comes back with what was typed
  home numbers
  run numbers <<< "key r
type 61
key tab
type -5
key enter
look
key enter
look
key ctrl+a esc
look
key r
type abc
key enter
look
key enter esc
key f1
look
quit"
  want numbers 'Width and height must be more than zero.'; want numbers '61'
  want numbers 'Width (mm) wants a number, such as 25'; never numbers 'Sketch1'
  [ "$(grep -c 'Dialog "Sketch Rectangle", on top' "$work/numbers.txt")" -ge 1 ] || { echo "FAIL numbers: the box didn't come back"; touch "$work/failed"; }
}

turning() {  # the part turns on the spot, and the toolbar works after a double-click
  home turning
  run turning <<< "click New part
key r enter e enter f
look
drag 400 200 520 260
look
doubleclick Extrude1
key enter
click Save Part
look
quit"
  [ "$(grep -o 'middle at [0-9]*, [0-9]*' "$work/turning.txt" | sort -u | wc -l)" = 1 ] || { echo "FAIL turning: the part moved: $(grep -o 'middle at [0-9, ]*' "$work/turning.txt" | tr '\n' ' ')"; touch "$work/failed"; }
  want turning 'Dialog "Save As", on top'
}

help_() {  # the joke, and then the help
  home help_
  run help_ <<< "menu Help > Contents
look
shot $pics/s06_help.bmp
key enter
quit"
  want help_ "Cannot find the file 'SOLIDCRAFT.HLP'"; want help_ 'makes the STL file for a 3D printer'
}

all="turning numbers help_ defaults documents sample opening saving update byitself silent settings"
for t in $all; do ( $t ) & done
wait
if [ -e "$work/failed" ]; then
  [ -n "$KEEP" ] && mkdir -p "$KEEP" && cp "$work"/*.txt "$work"/*.log "$KEEP/"
  echo "standards: FAILED"; exit 1
fi
echo "standards: ok ($(wc -w <<< "$all") groups)"
