#!/bin/bash
# The same program under a lower version number, as C, for the upgrade test.
# Usage: older.sh x86_64|aarch64 <out.c>     (where fbc is)
set -e
repo=$(cd "$(dirname "$0")/../.." && pwd); tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cp -r "$repo/freebasic/src" "$tmp/src"
sed -i 's/^Const SC_VERSION = ".*"/Const SC_VERSION = "1.2.9"/' "$tmp/src/version.bi"
SC_SRC=$tmp/src bash "$repo/freebasic/tools/emit-c.sh" "$1" "$2"
