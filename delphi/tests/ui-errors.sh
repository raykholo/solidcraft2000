# A part that's gone, a file that isn't a part, and a folder that's gone when
# saving: each message names it and has a button that helps. Started with the
# path of a part that isn't there.
rm -f tests/out/e0*.png
shot e01-part-gone
key Return
sleep 2
shot e02-choose-another
echo "this is a shopping list" > "$HOME/Documents/list.sc2"
type_ "$HOME/Documents/list.sc2"
key Return
sleep 2
shot e03-not-a-part
key Escape
mkdir -p "$HOME/USB"
key r
key Return
key ctrl+s
sleep 2
key ctrl+a
type_ "$HOME/USB/box.sc2"
key Return
sleep 2
rm -r "$HOME/USB"
key c
key Return
sleep 1
key ctrl+s
sleep 2
shot e04-folder-gone
key Return
sleep 2
shot e05-another-folder
key ctrl+a
type_ "$HOME/Documents/rescued.sc2"
key Return
sleep 2
shot e06-rescued
ls -la "$HOME/Documents"
test -s "$HOME/Documents/rescued.sc2" && echo "rescued: yes"
