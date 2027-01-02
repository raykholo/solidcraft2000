#!/bin/bash
# Compiles the C that fbc wrote (tools/emit-c.sh) on the kind of computer it's
# for, and links it with FreeBASIC's runtime. Only libX11, libm, and libc are
# needed at run time: the program stands in for the rest (src/xstubs.bas), and
# this fails if anything else creeps in.
# Usage: link.sh <c file> <out> <folder with libfb.a and libfbgfx.a>
set -e
c=$1; out=$2; L=$3
arch=()
case $(gcc -dumpmachine) in arm*) arch=(-march=armv6 -mfpu=vfp -mfloat-abi=hard) ;; esac       # the first Raspberry Pi
gcc -c -O2 "${arch[@]}" -fno-pie -fno-strict-aliasing -frounding-math -fno-math-errno -fwrapv \
    -fno-exceptions -fno-asynchronous-unwind-tables -funwind-tables -Wno-format -w "$c" -o "${out}.o"
gcc -no-pie -o "$out" "$L/fbrt0.o" "${out}.o" -Wl,--as-needed -Wl,-z,relro -Wl,-T,"$L/fbextra.x" -L"$L" -Wl,--start-group -lfbgfx -lfb -Wl,--end-group \
    -lX11 -lpthread -lm -ldl -s
rm -f "${out}.o"
needs=$(readelf -d "$out" | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' | sort | tr '\n' ' ')
echo "$(basename "$out"): $(stat -c %s "$out") bytes, needs $needs"
for l in $needs; do
  case $l in
    libX11.so.6|libm.so.6|libc.so.6|libdl.so.2|libpthread.so.0|libgcc_s.so.1|ld-linux*) ;;
    *) echo "link.sh: $l isn't supposed to be needed (src/xstubs.bas)" >&2; exit 1 ;;
  esac
done
