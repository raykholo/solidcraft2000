#!/bin/bash
# Prints the version. It's written in one place, freebasic/src/version.bi.
v=$(sed -n 's/^Const SC_VERSION = "\([0-9][0-9.]*\)"$/\1/p' "$(dirname "$0")/../freebasic/src/version.bi")
[ -n "$v" ] || { echo "version.sh: no version in freebasic/src/version.bi" >&2; exit 1; }
echo "$v"
