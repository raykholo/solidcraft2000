#!/bin/bash
# Builds the ARMv6 (Raspberry Pi 1) program: fbc writes C for linux-arm, then
# gcc in the ARMv6 image compiles it against FreeBASIC's ARMv6 runtime.
# Output: build/arm/sc2000
set -e
cd "$(dirname "$0")"
podman run --rm -v "$PWD":/w:z -w /w sc2000-fb-x86 bash tools/emit-c.sh armv6 build/arm/sc2000.c
podman run --rm --platform linux/arm/v6 -v "$PWD":/w:z -w /w sc2000-fb-arm bash tools/link.sh build/arm/sc2000.c build/arm/sc2000 /usr/local/lib/freebasic/linux-arm
