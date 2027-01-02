# A number that can't be: it says why, and the box comes back with what was typed.
rm -f tests/out/d0*.png
key r
type_ 61
key Tab
type_ -5
key Return
sleep 2
shot d01-refused
key Return
sleep 2
shot d02-again
key Escape
key r
type_ abc
key Return
sleep 2
shot d03-not-a-number
key Return
key Escape
key F1
sleep 2
shot d04-help
key Return
