#!/bin/bash
# Runs the program under the debugger and chooses About in the app's menu.
source "$(dirname "$0")/settings.sh"
D=$OUT/x86_64; A="$OUT/$NAME.app"; C=$A/Contents
mkdir -p "$C/MacOS" "$C/Resources/Samples"; cp "$D/$EXE" "$C/MacOS/"; cp samples/*.sc2 "$C/Resources/Samples/"
sed -e "s/@VERSION@/$VERSION/g" -e "s/@MINIMUM@/$MINIMUM/g" "$MAC/Info.plist.in" > "$C/Info.plist"
codesign -s - --force --deep --identifier "$ID" "$A"
ev() { perl -e 'alarm 25; exec @ARGV' osascript -e "tell application \"System Events\" to tell (first process whose bundle identifier is \"$ID\") to $1"; }
for way in 'click menu item 1 of menu 1 of menu bar item 2 of menu bar 1' 'click menu item "SolidCraft Update..." of menu 1 of menu bar item "Help" of menu bar 1' 'click menu item "Upgrade from SolidCraft 98..." of menu 1 of menu bar item "Help" of menu bar 1'; do
  echo "== $way"
  lldb --batch -o "process handle SIGSEGV -s true -p false -n true" -o run -k "bt 40" -k "register read" -k "disassemble -c 12" -k quit "$C/MacOS/$EXE" > lldb.txt 2>&1 &
  sleep 45
  ev 'get name of every menu item of menu 1 of menu bar item 2 of menu bar 1'
  ev "$way"; sleep 6
  ev 'get name of every window'
  screencapture -x about-$((++n)).png
  sleep 5; cat lldb.txt | tail -150
  killall "$EXE" lldb debugserver; sleep 3
done
