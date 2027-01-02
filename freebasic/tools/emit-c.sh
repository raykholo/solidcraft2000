#!/bin/bash
# FreeBASIC to C: fbc writes the whole program as one C file for a kind of
# computer. tools/link.sh compiles it there. fbc itself runs on a 64-bit PC.
# Usage: emit-c.sh x86_64|aarch64|armv6 <out.c>
set -eo pipefail
out=$(realpath -m "$2"); mkdir -p "$(dirname "$out")"     # before cd: it can be a relative path
cd "$(dirname "$0")/.."
case $1 in
  x86_64)  t=(-target linux-x86_64) ;;
  aarch64) t=(-target linux-aarch64) ;;
  armv6)   t=(-target linux-arm -arch armv6) ;;
  *) echo "emit-c.sh: x86_64, aarch64, or armv6, not '$1'" >&2; exit 2 ;;
esac
rm -f "$out"
# warning 38 is about "a And b = c" style conditions, which the VB source is full of
log=$(fbc "${t[@]}" -gen gcc -w all -exx -r -m sc2000 "${SC_SRC:-src}/sc2000.bas" -o "$out" 2>&1) || { echo "$log"; exit 1; }
grep -v "warning 38" <<<"$log" || true
test -s "$out" || { echo "emit-c.sh: fbc wrote nothing"; exit 1; }
