#!/bin/bash
# Runs SolidCraft 2000 on a virtual screen and drives it with a script.
# Usage, from delphi/ (the samples are in ../samples):
#   podman run --rm -v "$PWD/..":/r:Z -w /r/delphi sc2000-lz-x86 bash tests/x11.sh tests/ui-basic.sh [args]
# The script is sourced; it can use: key, type, click, dblclick, shot, wait, open_path.
# FIRST=1: an empty account, with no window size remembered (and no Documents).
# CI is set, so the daily look for a new version stays off; SC2000_UPDATE_TEST
# gives it an answer without a network.
set -u
STEPS=$1; shift
OUT=tests/out
mkdir -p "$OUT"
export DISPLAY=:77
# a home of its own: Documents for the flat patterns, and the Stability Pack's setting
export HOME=$(mktemp -d)
export XDG_CONFIG_HOME=$HOME/.config
INI="$XDG_CONFIG_HOME/SolidCraft 2000/SolidCraft2000.ini"
if [ "${FIRST:-}" != 1 ]; then
  mkdir -p "$HOME/Documents" "$(dirname "$INI")"
  # the scripts click at places in an 800 x 600 window
  printf '[Window]\nLeft=112\nTop=84\nWidth=800\nHeight=600\n' > "$INI"
fi
export CI=true
HERE=$PWD
SAMPLES=$(cd ../samples && pwd)
Xvfb :77 -screen 0 1024x768x24 >/dev/null 2>&1 &
XPID=$!
for i in $(seq 1 60); do xdotool getdisplaygeometry >/dev/null 2>&1 && break; sleep 0.5; done
./build/SolidCraft2000 "$@" >"$OUT/app.log" 2>&1 &
APP=$!
# keys during the splash must do nothing; then wait for the main window
for i in $(seq 1 60); do
  xdotool key z 2>/dev/null
  W=$(xdotool search --onlyvisible --name '^SolidCraft 2000$' 2>/dev/null | while read -r w; do
        xdotool getwindowgeometry --shell "$w" 2>/dev/null | grep -q '^WIDTH=\(4[89]\|[5-9]\|1[0-9]\{3\}\)' && echo "$w"; done | head -1)
  [ -n "$W" ] && break
  sleep 0.5
done
sleep 2
wait_s() { sleep "$1"; }
key() { xdotool key --delay 80 "$@"; sleep 0.4; }
type_() { xdotool type --delay 60 -- "$1"; sleep 0.3; }
click() { xdotool mousemove "$1" "$2" click 1; sleep 0.5; }
rclick() { xdotool mousemove "$1" "$2" click 3; sleep 0.5; }
dblclick() { xdotool mousemove "$1" "$2" click --repeat 2 --delay 80 1; sleep 0.6; }
drag() { xdotool mousemove "$1" "$2" mousedown 1; sleep 0.2; xdotool mousemove "$3" "$4"; sleep 0.2; xdotool mousemove "$5" "$6"; sleep 0.3; xdotool mouseup 1; sleep 0.5; }
shot() { import -window root "$OUT/$1.png"; echo "shot $1"; }
# Personalized Menus hide what you haven't used: show everything, then use it
file_all() { key alt+f; key a; }
# The dialog may have put a file's name in the box already: type over it
open_path() { key ctrl+o; sleep 2; key slash; key ctrl+a; type_ "$1"; sleep 1; key Return; }
turbo_on() { key alt+v; key a; key alt+v; key t; }
alive() { kill -0 $APP 2>/dev/null && echo "app alive" || echo "APP GONE"; }
source "$STEPS"
alive
kill $APP 2>/dev/null
sleep 0.5
kill $XPID 2>/dev/null
echo "--- app log"; tail -20 "$OUT/app.log"
# an error nobody expected is a failed test, whatever the pictures show
if grep -q "^Unhandled" "$OUT/app.log"; then grep -A12 "^Unhandled" "$OUT/app.log" | head -40; exit 1; fi
