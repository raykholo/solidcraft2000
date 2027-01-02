#!/bin/bash
# Installs the app from the disk image, as somebody on a new Mac would, uses it
# through the keyboard and the menus, and takes the pictures people look at.
#   look.sh <image.dmg> <folder for the pictures> [--start-only]
# For a throwaway Mac such as GitHub's: it writes in /Applications and Documents,
# and switches the Mac between light and dark.
#
# The pictures are of the whole screen, or of one window. Where a picture of the
# screen isn't allowed, the program draws its own front window into a file
# (SC2000_PROOF); that's said, and those pictures are in <folder>/windows.
set -uo pipefail
source "$(dirname "$0")/settings.sh"
DMG=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
mkdir -p "$2/windows"
P=$(cd "$2" && pwd)
MODE=${3:-all}
[ -n "${CI:-}" ] || die "this is for a throwaway Mac: it changes /Applications, Documents, and the Mac's look"
INSTALLED="/Applications/$NAME.app"
PARTS="$HOME/Documents"
INI="$HOME/Library/Application Support/$NAME/SolidCraft2000.ini"
WORK=$(mktemp -d)
LOG=$WORK/program.txt
touch "$LOG"
fails=0

ok() { echo "  ok   $*"; }
bad() { echo "  FAIL $*"; fails=$((fails + 1)); }
check() { local what=$1; shift; if "$@"; then ok "$what"; else bad "$what"; fi; }
# nothing here waits forever: a question macOS asks nobody would answer
limit() { perl -e 'alarm shift; exec @ARGV or die' "$@"; }
osa() { limit 25 osascript -e "$1" 2>>"$WORK/osascript.txt"; }
events() { osa "tell application \"System Events\" to tell (first process whose bundle identifier is \"$ID\") to $1"; }
key() { events "keystroke \"$1\"" >/dev/null || bad "the key $1"; sleep 1; }
command_key() { events "keystroke \"$1\" using command down" >/dev/null || bad "the key Cmd+$1"; sleep 1; }
enter() { events "key code 36" >/dev/null || bad "the Return key"; sleep 1; }
escape() { events "key code 53" >/dev/null || bad "the Esc key"; sleep 1; }
menu() { events "click menu item \"$2\" of menu 1 of menu bar item \"$1\" of menu bar 1" >/dev/null || bad "the menu $1, $2"; sleep 1; }
dark() { osa "tell application \"System Events\" to tell appearance preferences to set dark mode to $1" >/dev/null || bad "switching the Mac to dark = $1"; sleep 4; }
running() { pgrep -x "$EXE" >/dev/null; }

take() {   # name [x,y,w,h]: a picture of the screen
  local file="$P/$1.png"
  if ! { [ -n "${2:-}" ] && limit 25 screencapture -x -R"$2" "$file" 2>>"$WORK/capture.txt"; }; then
    limit 25 screencapture -x "$file" 2>>"$WORK/capture.txt"
  fi
  if [ -s "$file" ] && [ "$(stat -f %z "$file")" -gt 15000 ]; then ok "picture $1"; else return 1; fi
}
window() {   # where the program's front window is, as x,y,w,h
  events 'get {position, size} of window 1' | tr -d ' ' | grep -E '^-?[0-9]+,-?[0-9]+,[0-9]+,[0-9]+$'
}
picture() {   # name [window]: the program, and its own drawing of its window beside it
  echo "$1" > "$WORK/want"; sleep 3
  [ ! -s "$WORK/$1.png" ] || mv "$WORK/$1.png" "$P/windows/"
  if ! take "$1" "$([ "${2:-}" != window ] || window)"; then
    if [ -s "$P/windows/$1.png" ]; then
      cp "$P/windows/$1.png" "$P/$1.png"
      echo "  NOTE no picture of the screen is allowed here: $1 is the program's own drawing of its window"
    else
      bad "picture $1"
    fi
  fi
}
start() {   # [NAME=value ...] [-- arguments]
  local envs=(--env CI=true --env "SC2000_PROOF=$WORK")
  while [ $# -gt 0 ] && [ "$1" != -- ]; do envs+=(--env "$1"); shift; done
  [ $# = 0 ] || shift
  if [ $# = 0 ]; then limit 30 open -n -a "$INSTALLED" --stderr "$LOG" "${envs[@]}"
  else limit 30 open -n -a "$INSTALLED" --stderr "$LOG" "${envs[@]}" --args "$@"; fi
  sleep 9
  check "it's running" running
}
quit() {
  osa "tell application id \"$ID\" to quit" >/dev/null
  for _ in 1 2 3 4 5 6 7 8 9 10; do running || break; sleep 1; done
  if running; then bad "it quits"; killall "$EXE"; sleep 2; else ok "it quits"; fi
}

sw_vers; uname -m
echo "== the disk image"
MOUNTED="/Volumes/$VOLUME"
limit 120 hdiutil attach "$DMG" -noautoopen >/dev/null
check "mounts as $VOLUME" test -d "$MOUNTED/$NAME.app"
if [ "$MODE" = all ]; then
  dark false
  for look in light dark; do
    [ $look = light ] || dark true
    limit 20 open "$MOUNTED"; sleep 6
    osa 'tell application "Finder" to activate' >/dev/null
    # the window with 24 points around it
    at=$(osa 'tell application "Finder" to get bounds of front window' | tr -d ' ' |
      awk -F, 'NF == 4 { x = $1 > 24 ? $1 - 24 : 0; y = $2 > 24 ? $2 - 24 : 0; print x "," y "," $3 - x + 24 "," $4 - y + 24 }')
    take "mac-installer-$look" "$at" || bad "picture mac-installer-$look"
    osa 'tell application "Finder" to close every window' >/dev/null
  done
  dark false
fi
[ ! -e "$INSTALLED" ] || die "$INSTALLED is there already"
ditto "$MOUNTED/$NAME.app" "$INSTALLED"
limit 60 hdiutil detach "$MOUNTED" >/dev/null || limit 60 hdiutil detach -force "$MOUNTED" >/dev/null
check "the signature after copying" codesign --verify --deep --strict "$INSTALLED"

echo "== the first start, on an account that never had it"
check "no settings yet" test ! -e "$INI"
start
picture mac-first-screen
at=$(window); echo "  the window: $at"
check "it's wider than high, and on the screen" awk -v at="$at" 'BEGIN { split(at, w, ","); exit !(w[3] > w[4] && w[4] > 300 && w[1] >= 0 && w[2] >= 0) }'
echo "== every suggestion taken: New, a box, Save, Export"
command_key n
key r; enter
key e; enter
command_key s; sleep 2; enter; sleep 3
menu File "Export for Rapid Prototyping (*.stl)..."; sleep 2; enter; sleep 3
picture mac-defaults-work
enter
check "Part1.sc2 is in Documents" test -s "$PARTS/Part1.sc2"
check "Part1.stl is in Documents" test -s "$PARTS/Part1.stl"
check "the STL has the box's 12 triangles" test "$(stat -f %z "$PARTS/Part1.stl" 2>/dev/null)" = 684
quit
check "the window's place is remembered" grep -q "^Width=" "$INI"

if [ "$MODE" = all ]; then
  echo "== a part opened from Finder: light, then dark"
  cp "$INSTALLED/Contents/Resources/Samples/Filleted Plate.sc2" "$PARTS/"
  for look in light dark; do
    [ $look = light ] || dark true
    start
    limit 30 open -a "$INSTALLED" "$PARTS/Filleted Plate.sc2"; sleep 3
    key s; sleep 3
    picture "mac-$look"
    quit
  done
  dark false
  echo "== a part that's gone"
  start -- "$HOME/Documents/Old parts/Bracket.sc2"
  picture mac-error
  escape
  quit
  echo "== About, and the icon in the Dock"
  start
  events 'click menu item 1 of menu 1 of menu bar item 2 of menu bar 1' >/dev/null || bad "About, in the app's menu"
  sleep 2
  picture mac-about window
  picture mac-icon
  enter
  quit
  echo "== dialogs opened from the menus"
  start
  for entry in "SolidCraft Update..." "Upgrade from SolidCraft 98..."; do
    menu Help "$entry"; sleep 2
    check "$entry opens, and the program is still there" running
    escape
    # the wizard asks whether you're sure, and Return says yes
    [ "$entry" = "SolidCraft Update..." ] || enter
  done
  quit
  echo "== a newer version"
  start SC2000_UPDATE_TEST=v1.10.0
  picture mac-update
  escape
  quit
fi

echo "== what the program said"
cat "$LOG"
check "no error nobody expected" bash -c "! grep -q '^Unhandled' '$LOG'"
if [ "$MODE" = all ]; then
  for p in installer-light installer-dark first-screen defaults-work icon light dark error about update; do
    check "mac-$p.png" test -s "$P/mac-$p.png"
  done
fi
sort "$WORK/osascript.txt" "$WORK/capture.txt" 2>/dev/null | uniq -c | head -20
[ $fails = 0 ] || die "$fails things went wrong"
echo "all good"
