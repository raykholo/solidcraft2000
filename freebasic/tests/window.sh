#!/bin/bash
# The real window on a virtual screen with a window manager: its name and icon,
# its first size, that it comes back as it was, that it's never off the
# screen, typing, 125 %, and closing it. Each group has its own screen and
# empty home, and they run at the same time.
# Usage: window.sh [build/sc2000] [folder for pictures]
# (needs xvfb, openbox, xdotool, x11-utils, x11-xserver-utils, wmctrl, and imagemagick)
cd "$(dirname "$0")/.."
exe=$(readlink -f "${1:-build/sc2000}"); pics=$(realpath -m "${2:-tests/out}"); mkdir -p "$pics"
work=$(mktemp -d); trap 'kill $(cat "$work"/*.pid 2>/dev/null) 2>/dev/null; rm -rf "$work"' EXIT
export SC2000_UPDATE_AUTO=0 CI=1

fail() { echo "FAIL $g: $*"; touch "$work/failed"; }
screen() {      # WxH: a screen with a window manager, and an empty home
  export HOME=$work/$g XDG_CONFIG_HOME=$work/$g/.config; mkdir -p "$XDG_CONFIG_HOME"
  exec 9> >(cat > "$work/$g.disp"); Xvfb -displayfd 9 -screen 0 "$1x24" -nolisten tcp > /dev/null 2>&1 & echo $! > "$work/$g-x.pid"
  for i in $(seq 100); do [ -s "$work/$g.disp" ] && break; sleep 0.1; done
  export DISPLAY=:$(cat "$work/$g.disp"); exec 9>&-
  openbox > /dev/null 2>&1 & echo $! > "$work/$g-w.pid"
  for i in $(seq 100); do xprop -root _NET_SUPPORTING_WM_CHECK 2>/dev/null | grep -q "window id" && break; sleep 0.1; done
}
start() {       # args: starts it; waits for the window, then for the end of the splash
  "$exe" --stable --log "$work/$g.log" "$@" > "$work/$g.err" 2>&1 & app=$!; echo $app > "$work/$g-a.pid"
  W=; for i in $(seq 100); do W=$(xdotool search --onlyvisible --class SolidCraft2000 2>/dev/null | head -1); [ -n "$W" ] && break; xsetroot -name "$i"; sleep 0.1; done     # (openbox now and then sleeps through a new window, anyone's, till something else happens)
  [ -n "$W" ] || { fail "no window: $(cat "$work/$g.err")"; return 1; }
  for i in $(seq 100); do grep -q "status: Ready" "$work/$g.log" && break; sleep 0.1; done
  sleep "${SPLASH:-3}"; xdotool windowactivate --sync "$W"
}
quit() {        # the way the X in its title bar does it
  xdotool key --window "$W" alt+F4
  for i in $(seq 50); do kill -0 $app 2>/dev/null || return 0; sleep 0.1; done
  fail "it didn't close"; kill $app
}
geo() { xwininfo -id "$W" | awk '/Absolute upper-left X/{x=$NF}/Absolute upper-left Y/{y=$NF}/^ *Width/{w=$NF}/^ *Height/{h=$NF}END{print x,y,w,h}'; }
pic() { import -window root "$pics/$1.png"; }
inside() {      # "x y w h" W H
  set -- $1 $2 $3; [ "$1" -ge 0 ] && [ "$2" -ge 0 ] && [ $(($1+$3)) -le "$5" ] && [ $(($2+$4)) -le "$6" ]
}

g_first() {
  screen 1600x1000; start || return
  a=$(geo); set -- $a; [ "$3x$4" = 1280x800 ] || fail "the first size is $3x$4"
  inside "$a" 1600 1000 || fail "not all on the screen: $a"
  p=$(xprop -id "$W" WM_CLASS WM_NAME _NET_WM_NAME _NET_WM_PID)
  for w in '"solidcraft2000", "SolidCraft2000"' '_NET_WM_NAME(UTF8_STRING) = "SolidCraft 2000"' "_NET_WM_PID(CARDINAL) = $app"; do grep -qF "$w" <<<"$p" || fail "no $w in: $p"; done
  # 2 numbers for each size, then the pixels
  n=$(xprop -id "$W" -notype 32c _NET_WM_ICON | tr ',' '\n' | wc -l)
  [ "$n" = $((10 + 16*16 + 24*24 + 32*32 + 48*48 + 64*64)) ] || fail "the icon is $n numbers long"
  # a part made with the real mouse and keyboard
  xdotool mousemove 800 20; xdotool key --window "$W" ctrl+n; sleep 0.3
  xdotool key r; sleep 0.5; xdotool type 55; xdotool key Return; sleep 0.5
  grep -q "status: Sketch1 created: 55 x" "$work/$g.log" || fail "typing a size did nothing: $(tail -2 "$work/$g.log")"
  pic window_first
  xdotool key Escape; sleep 0.3; kill $app
}
g_place() {
  screen 1600x1000; start || return
  xdotool windowsize "$W" 900 640; xdotool windowmove "$W" 210 130; sleep 1.2
  a=$(geo); set -- $a; [ "$3x$4" = 900x640 ] || fail "resized to 900x640 it's $3x$4"
  pic window_small; quit
  for i in 1 2 3; do start || return; b=$(geo); [ "$a" = "$b" ] || fail "start $i: it was at $a, and came back at $b"; quit; done
  start || return
  wmctrl -i -r "$W" -b add,maximized_vert,maximized_horz; sleep 1.2
  b=$(geo); set -- $b; [ "$3" = 1598 ] || [ "$3" = 1600 ] || fail "maximized it's $b"
  quit; start || return
  c=$(geo); [ "$b" = "$c" ] || fail "maximized it was $b, and came back $c"
  wmctrl -i -r "$W" -b remove,maximized_vert,maximized_horz; sleep 1.2
  c=$(geo); [ "$a" = "$c" ] || fail "un-maximized it's at $c, not $a"
  quit
}
g_rescue() {    # the place was on a screen that's gone
  screen 1024x768
  mkdir -p "$XDG_CONFIG_HOME/SolidCraft2000"
  printf 'window-x=2600\nwindow-y=-900\nwindow-width=1800\nwindow-height=1100\nwindow-maximized=0\n' > "$XDG_CONFIG_HOME/SolidCraft2000/settings.ini"
  start || return
  a=$(geo); inside "$a" 1024 768 || fail "off the screen at $a"
  pic window_rescued; quit
}
g_laptop() {    # a small screen on a first start
  screen 1024x600; start || return
  a=$(geo); set -- $a; inside "$a" 1024 600 || fail "not all on the screen: $a"; [ "$3" -gt "$4" ] || fail "not landscape: $a"
  pic window_laptop; quit
}
g_bigger() {    # a desktop set to 125 %
  screen 1680x1050; echo "Xft.dpi: 120" | xrdb -merge; start || return
  a=$(geo); set -- $a; [ "$3x$4" = 1600x1000 ] || [ "$3x$4" = 1600x1010 ] || fail "at 125 % it's $3x$4"
  inside "$a" 1680 1050 || fail "not all on the screen: $a"
  xdotool key alt+h; sleep 0.3; xdotool key a; sleep 0.6; pic window_125; xdotool key Escape; sleep 0.3; quit
}

for g in first place rescue laptop bigger; do (g=$g; g_$g) & done
wait
[ -e "$work/failed" ] && exit 1
echo "window: ok (5 groups)"
