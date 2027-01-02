#!/bin/bash
# Uses the packages the way a person would on a fresh Ubuntu or Debian (run it
# as root in a container): installs an older .deb, starts it from the menu of a
# small desktop with an empty home, upgrades it, makes a part with every default,
# opens one by its file type, runs the AppImage without libfuse2, and removes it
# all again. What it sees goes to <pictures>/linux-*.png.
# Usage: desktop-test.sh <folder with the packages> <folder with the older .deb> <pictures>
# (linux/ci/deps.sh installs what it needs)
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
# whole paths: apt takes folder/name.deb for the name of a package
new=$(ls "$(realpath "$1")"/solidcraft2000_*_"$(dpkg --print-architecture)".deb); old=$(ls "$(realpath "$2")"/solidcraft2000_*_"$(dpkg --print-architecture)".deb)
app=$(ls "$(realpath "$1")"/SolidCraft2000-*-linux-"$(uname -m)".AppImage)
pics=$(realpath -m "$3"); mkdir -p "$pics"; rm -f "$pics"/*.png
v=$(dpkg-deb -f "$new" Version); vold=$(dpkg-deb -f "$old" Version)
H=/home/tester; C=$H/.config/SolidCraft2000/settings.ini
bad=0
apt_() { apt-get install -y -qq "$1" > /tmp/apt.log 2>&1 || tail -5 /tmp/apt.log; }
ok() { echo "ok:   $*"; }
fail() { echo "FAIL: $*"; bad=1; }
is() { if eval "$2"; then ok "$1"; else fail "$1"; fi; }
export DEBIAN_FRONTEND=noninteractive

# every file of the system except what apt and dpkg keep for themselves
files() { find /etc /opt /usr /var -xdev \( -path /var/lib/dpkg -o -path /var/lib/apt -o -path /var/cache -o -path /var/log \) -prune -o -print | grep -v '\.pyc$\|__pycache__' | sort; }

id tester > /dev/null 2>&1 || useradd -m tester
rm -f /usr/share/applications/display-im*.desktop       # the menu's Graphics is ours alone, which keeps the clicks below simple
files > /tmp/before.txt

# ---- the desktop ----
Xvfb :9 -screen 0 1440x900x24 -noreset -nolisten tcp > /dev/null 2>&1 &
export DISPLAY=:9
for i in $(seq 100); do xdpyinfo > /dev/null 2>&1 && break; sleep 0.1; done
eval "$(runuser -u tester -- env -i HOME=$H dbus-launch --sh-syntax)"
# CI turns the program's own look for a new version off
u() { runuser -u tester -- env -i PATH=/usr/local/bin:/usr/bin:/bin:/usr/games HOME=$H USER=tester LANG=C.UTF-8 DISPLAY=$DISPLAY CI=1 \
      DBUS_SESSION_BUS_ADDRESS="$DBUS_SESSION_BUS_ADDRESS" XDG_CURRENT_DESKTOP=LXDE ${X:-} "$@"; }
mkdir -p $H/.config/lxpanel/default/panels $H/.config/openbox $H/.config/gtk-3.0
cp "$here/panel" $H/.config/lxpanel/default/panels/panel
chown -R tester: $H/.config
look() {        # light or dark: the desktop's theme
  [ -n "${wm:-}" ] && kill $wm $panel 2>/dev/null
  local t=Clearlooks dark=0 bg='#9fb4c8' pb='#e4e4e4' pf='#101010'
  [ "$1" = dark ] && { t=Onyx; dark=1; bg='#20242c'; pb='#202020'; pf='#f0f0f0'; }
  printf '<?xml version="1.0"?>\n<openbox_config xmlns="http://openbox.org/3.4/rc"><theme><name>%s</name></theme><keyboard><keybind key="A-F4"><action name="Close"/></keybind></keyboard></openbox_config>\n' $t > $H/.config/openbox/rc.xml
  printf 'gtk-icon-theme-name="nuoveXT2"\ngtk-font-name="DejaVu Sans 9"\ngtk-menu-images=1\n' > $H/.gtkrc-2.0
  printf '[Settings]\ngtk-icon-theme-name=nuoveXT2\ngtk-menu-images=1\ngtk-application-prefer-dark-theme=%s\n' $dark > $H/.config/gtk-3.0/settings.ini
  sed -i "s/^  tintcolor=.*/  tintcolor=$pb/; s/^  background=.*/  background=0/; s/^  transparent=.*/  transparent=1/; s/^  fontcolor=.*/  fontcolor=$pf/" $H/.config/lxpanel/default/panels/panel
  xsetroot -solid "$bg"
  u openbox > /dev/null 2>&1 & wm=$!
  sleep 1
  u lxpanel --profile default > /tmp/panel.log 2>&1 & panel=$!
  sleep 2
}
pic() { sleep 0.4; import -window root "$pics/linux-$1.png"; }
win() { xdotool search --onlyvisible --class SolidCraft2000 2>/dev/null | head -1; }
waitwin() {     # the window, and the end of the splash
  W=; for i in $(seq 150); do W=$(win); [ -n "$W" ] && break; xsetroot -name "$i"; sleep 0.1; done
  [ -n "$W" ] || { fail "no window"; cat /tmp/run.log 2>/dev/null; import -window root "$pics/failed.png"; echo "(stopped here, see failed.png)"; exit 1; }
  sleep 3.5; xdotool windowactivate --sync "$W"; sleep 0.3
}
run() { u "$@" > /tmp/run.log 2>&1 & waitwin; }
quit() { xdotool key alt+F4; for i in $(seq 60); do [ -z "$(win)" ] && return; sleep 0.1; done; fail "it didn't close"; pkill -u tester -f solidcraft2000; sleep 0.5; }
key() { for k in "$@"; do xdotool key "$k"; sleep 0.4; done; }
geo() { xwininfo -id "$(win)" | awk '/Absolute upper-left X/{x=$NF}/Absolute upper-left Y/{y=$NF}/^ *Width/{w=$NF}/^ *Height/{h=$NF}END{print x,y,w,h}'; }
prog() { pgrep -u tester -x "${1:-solidcraft2000}" | head -1; }
at() {          # x y: clicks there, in the program's window
  set -- "$1" "$2" $(geo); xdotool mousemove $(($3+$1)) $(($4+$2)) click 1; sleep 0.5
}
setting() { sed -n "s/^$1=//p" $C 2>/dev/null; }

# ---- an older version: installed, then started from the menu ----
apt_ "$old"; is "the $vold package installs" "[ \"\$(dpkg-query -W -f='\${Version}' solidcraft2000)\" = $vold ]"
is "nothing is missing that it needs" "! ldd /usr/bin/solidcraft2000 | grep -q 'not found'"
look light
menu() {        # the menu, its Graphics, and the pointer on SolidCraft 2000
  local top= i
  for i in 1 2 3 4 5; do                  # the panel needs a moment after it starts
    xdotool mousemove 12 885 click 1; sleep 1.2
    top=$(xwininfo -root -tree | sed -n 's/.*("lxpanel" "Lxpanel").*+0+\([0-9]*\)$/\1/p' | head -1)
    [ -n "$top" ] && break
  done
  [ -n "$top" ] || { fail "no menu"; return; }
  xdotool mousemove 50 $((top + 14)); sleep 0.3; xdotool mousemove_relative 10 2; sleep 1.2
  local sub; sub=$(xwininfo -root -tree | sed -n 's/.*("lxpanel" "Lxpanel") *[0-9x]*+\([1-9][0-9]*\)+\([0-9]*\) .*/\1 \2/p' | sort -n | tail -1)
  set -- $sub; xdotool mousemove $(($1 + 40)) $(($2 + 14)); sleep 0.5
}
menu; pic menu-old; xdotool click 1
waitwin; ok "it starts from the menu"
is "an empty home has nothing of it but its settings" "[ -f $C ]"
xdotool windowsize "$W" 1000 700; xdotool windowmove "$W" 300 90; sleep 1.2
key alt+h d; sleep 1; key alt+o Escape
g1=$(geo); quit
is "the settings are kept" "[ \"\$(setting update-daily)\" = 0 ] && [ \"\$(setting window-width)\" = 1000 ]"

# ---- the upgrade ----
apt_ "$new"; is "the $v package takes its place" "[ \"\$(dpkg-query -W -f='\${Version}' solidcraft2000)\" = $v ]"
X="SC2000_UPDATE_TEST=$v" run solidcraft2000
g2=$(geo); is "the window is where it was ($g1)" "[ \"$g1\" = \"$g2\" ]"
key alt+h d; sleep 1; pic upgrade
is "the setting is as it was" "[ \"\$(setting update-daily)\" = 0 ]"
key Escape; quit

# ---- a first start, on an empty home ----
rm -rf $H/.config/SolidCraft2000 $H/Documents
menu; xdotool click 1; waitwin
pic first-screen
set -- $(geo); is "it's all on the screen, and landscape ($*)" "[ $1 -ge 0 ] && [ $2 -ge 0 ] && [ $(($1+$3)) -le 1440 ] && [ $(($2+$4)) -le 900 ] && [ $3 -gt $4 ]"
is "the menu started the package's program" "[ \"\$(u readlink /proc/\$(prog)/exe)\" = /usr/bin/solidcraft2000 ]"
menu; pic package; key Escape Escape Escape Escape; xdotool windowactivate --sync "$W"

# every default: a rectangle, an extrude, Save, and Export
key n                                      # the Welcome panel's New part
key r Return; key Escape; key e Return
key ctrl+s; sleep 0.5; pic save; key Return; sleep 0.8
is "Save with every default" "ls $H/Documents/*.sc2"
key alt+f a r; sleep 0.5; pic export; key Return; sleep 1.2; pic exported; key Return; sleep 0.5
is "Export with every default" "ls $H/Documents/*.stl"
key ctrl+o; sleep 0.5; pic defaults-work; key Escape Escape
quit

# ---- opening a part by its file type ----
part="$H/Müller Parts/Filleted Plate.sc2"
u mkdir -p "$H/Müller Parts"; u cp "/usr/share/solidcraft2000/samples/Filleted Plate.sc2" "$part"; u cp "/usr/share/solidcraft2000/samples/Mounting Plate.sc98" "$H/Müller Parts/"
is ".sc2 is a SolidCraft 2000 part" "u gio info -a standard::content-type '$part' | grep -q application/x-solidcraft2000-part"
is ".sc98 is a SolidCraft 98 part" "u gio info -a standard::content-type '$H/Müller Parts/Mounting Plate.sc98' | grep -q application/x-solidcraft98-part"
u pcmanfm "$H/Müller Parts" > /dev/null 2>&1 &
for i in $(seq 100); do F=$(xdotool search --onlyvisible --class pcmanfm 2>/dev/null | head -1); [ -n "$F" ] && break; xsetroot -name "$i"; sleep 0.1; done
sleep 2; xdotool windowsize "$F" 720 420; xdotool windowmove "$F" 60 60; xdotool windowactivate --sync "$F"; sleep 1; pic icon
key ctrl+a; xdotool key Escape; xdotool type "Filleted"; sleep 0.5; key Return Return; waitwin
is "the file manager opens it with the program" "tr '\\0' ' ' < /proc/\$(prog)/cmdline | grep -q 'Filleted Plate.sc2'"
pic opened; quit; xdotool windowclose "$F" 2>/dev/null
run xdg-open "$part"; is "xdg-open does too" "[ -n \"\$(prog)\" ]"; pic light

# ---- the screens ----
key alt+h a; pic about; key Escape; quit
run solidcraft2000 "$H/Müller Parts/Bracket.sc2"; pic error; key Escape; quit
X="SC2000_UPDATE_TEST=1.10" run solidcraft2000; key alt+h d; sleep 1; pic update; key Escape; quit
look dark
run solidcraft2000 "/usr/share/solidcraft2000/samples/Sheet Metal Tray.sc2"; pic dark; quit
look light

# ---- the AppImage ----
is "there's no libfuse2 here" "! ldconfig -p | grep -q libfuse.so.2"
cp "$app" $H/; chown tester: $H/*.AppImage; chmod +x $H/*.AppImage
[ -e /dev/fuse ] && chmod 666 /dev/fuse 2>/dev/null
[ -e /dev/fuse ] || { X="APPIMAGE_EXTRACT_AND_RUN=1"; echo "note: no /dev/fuse here, so the AppImage unpacks itself to run"; }
rm -f /tmp/app.log; run "$H/$(basename "$app")" --log /tmp/app.log; is "the AppImage runs" "[ -n \"\$(win)\" ]"
key Down Down Return; sleep 0.6; pic appimage; key Return; sleep 1
is "its samples open" "grep -q 'status: Opened .*/usr/share/solidcraft2000/samples/' /tmp/app.log"; quit; X=

# ---- and off again ----
apt-get purge -y -qq solidcraft2000 > /tmp/apt.log 2>&1
files > /tmp/after.txt
left=$(comm -13 /tmp/before.txt /tmp/after.txt | grep -i 'solidcraft\|sc2000'); [ -z "$left" ] && ok "removed, with nothing left" || fail "left behind: $left"
is "the file types are gone too" "! grep -rqi solidcraft /usr/share/mime/globs2 /usr/share/applications/mimeinfo.cache 2>/dev/null"
is "the person's own parts and settings are still there" "[ -f '$part' ] && [ -f $C ]"

for p in package first-screen defaults-work icon light dark error about update upgrade; do [ -s "$pics/linux-$p.png" ] || fail "no picture linux-$p.png"; done
kill $wm $panel 2>/dev/null
[ $bad = 0 ] && echo "desktop-test: ok ($(. /etc/os-release; echo "$PRETTY_NAME"), $(uname -m), version $v)"
exit $bad
