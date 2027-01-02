#!/bin/bash
# Builds FreeBASIC's runtime (rtlib and gfxlib2) from source, for the kind of
# computer this runs on, into <out>: for ARMv6 (an original Raspberry Pi can't
# run FreeBASIC's own ARM packages, which are for ARMv7) and for 64-bit ARM.
# Only the runtime is needed: the x86-64 fbc writes the C (tools/emit-c.sh),
# and gcc here compiles and links it (tools/link.sh).
# Usage: rtlib.sh <out dir>
set -e
out=$(realpath -m "$1")
v=1.10.1
sha=2fae2c66b435240d4de11bb534843baa188574508a8a5bdaa5020bf729bf0a3e
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
curl -sSLfo src.tar.xz https://github.com/freebasic/fbc/releases/download/$v/FreeBASIC-$v-source-bootstrap.tar.xz
echo "$sha  src.tar.xz" | sha256sum -c -
tar xf src.tar.xz
cd FreeBASIC-$v-source-bootstrap
echo 'CFLAGS += -DDISABLE_OPENGL' > config.mk
case $(gcc -dumpmachine) in
  aarch64*) kind=linux-aarch64; want='Machine:.*AArch64' ;;
  arm*) kind=linux-arm; want='Tag_CPU_arch: v6' ;;
  *) echo "rtlib.sh: for ARM only, and this is $(gcc -dumpmachine)" >&2; exit 2 ;;
esac
make rtlib gfxlib2 -j"$(nproc)" > /dev/null
ls "lib/freebasic/$kind/libfb.a" "lib/freebasic/$kind/libfbgfx.a" > /dev/null
mkdir -p "$out"
cp "lib/freebasic/$kind"/* "$out/"
{ readelf -h "$out/libfb.a"; readelf -A "$out/libfb.a"; } 2>/dev/null > info.txt
grep -m1 "$want" info.txt
