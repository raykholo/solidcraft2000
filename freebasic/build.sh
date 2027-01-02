#!/bin/bash
# Builds build/sc2000 for a 64-bit PC in the x86-64 container (containers/build.sh):
# fbc writes the C that gcc compiles.
set -e
cd "$(dirname "$0")"
podman run --rm -v "$PWD":/w:z -w /w sc2000-fb-x86 bash -c \
  'bash tools/emit-c.sh x86_64 build/sc2000.c && bash tools/link.sh build/sc2000.c build/sc2000 /usr/local/lib/freebasic/linux-x86_64'
