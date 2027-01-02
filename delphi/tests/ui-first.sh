# The first minute on an empty account (run with FIRST=1): what the window
# offers, a sample, and every suggestion taken from New to a saved .sc2 and an
# STL. No folder exists before, not even Documents.
rm -f tests/out/n*.png
shot n01-first-screen
echo "documents before: $(ls -d "$HOME/Documents" 2>/dev/null || echo none)"
# the sample, with its button's letter; Save asks for a place, the sample stays as it was
key alt+p
sleep 2
shot n02-sample
file_all
key alt+f
key c
sleep 1
shot n03-empty-again
key alt+n
sleep 1
key r
key Return
sleep 1
key e
key Return
sleep 1
key ctrl+s
sleep 2
shot n04-save-suggestion
key Return
sleep 2
shot n05-saved
file_all
key alt+f
key r
sleep 2
shot n06-export-suggestion
key Return
sleep 2
shot n07-exported
key Return
find "$HOME" -type f \( -name '*.sc2' -o -name '*.stl' \) -printf 'made %P\n'
made() { find "$HOME" -type f -name "$1" -size +0 | grep -q .; }
made '*.sc2' && made '*.stl' && echo "defaults work: yes" || echo "defaults work: NO"
# quit: the next start puts the window where it was, at the size it had
xdotool windowmove "$W" 60 40 windowsize "$W" 820 610
sleep 1
file_all
key alt+f
key x
sleep 2
kill -0 $APP 2>/dev/null && echo "quit: NO" || echo "quit: yes"
cat "$INI"
./build/SolidCraft2000 >>"$OUT/app.log" 2>&1 &
APP=$!
sleep 9
kept=NO
for w in $(xdotool search --onlyvisible --name '^SolidCraft 2000$' 2>/dev/null); do
  xdotool getwindowgeometry --shell "$w" 2>/dev/null | tr '\n' ' ' | grep -q 'X=60 Y=40 WIDTH=820 HEIGHT=610' && kept=yes
done
echo "place kept: $kept"
shot n08-next-start
