# The scheduled blue screen (start with --crashtest: the first one is at 10
# seconds). Any key puts everything back exactly as it was.
rm -f tests/out/c*.png
blue() { import -window root -crop 1x1+5+5 txt:- | grep -qi '0000AA'; }
key ctrl+n
for i in $(seq 1 40); do blue && break; sleep 0.5; done
blue && echo "blue screen: yes" || echo "blue screen: NO"
shot c01-bluescreen
key space
sleep 1
blue && echo "back: NO" || echo "back: yes"
shot c02-back
