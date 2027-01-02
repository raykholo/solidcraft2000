#!/usr/bin/env python3
"""Takes the names of the unwind tables out of an Intel program, so macOS finds none.

Free Pascal describes its stack frames wrongly on x86_64. AppKit walks up the
stack whenever a dialog opens, and with a wrong description it jumps to a wrong
address: choosing About ended the program. Without a description it stops at our
code, which is all it needs. The program's own exceptions don't use the tables.

Run it before signing: hide-unwind.py <program>
"""
import struct
import sys

HIDE = {b"__unwind_info": b"__unwind_hidden", b"__eh_frame": b"__eh_hidden"}


def hide(data):
    magic, cpu, _, _, count, _, _, _ = struct.unpack_from("<8I", data)
    if magic != 0xFEEDFACF or cpu != 0x01000007:
        raise SystemExit("hide-unwind: not an x86_64 program")
    at, found = 32, 0
    for _ in range(count):
        kind, size = struct.unpack_from("<2I", data, at)
        if kind == 0x19:                                # LC_SEGMENT_64, with its sections after it
            for n in range(struct.unpack_from("<I", data, at + 64)[0]):
                spot = at + 72 + n * 80
                name = bytes(data[spot:spot + 16]).rstrip(b"\0")
                if name in HIDE:
                    data[spot:spot + 16] = HIDE[name].ljust(16, b"\0")
                    found += 1
        at += size
    return found


if __name__ == "__main__":
    with open(sys.argv[1], "r+b") as f:
        program = bytearray(f.read())
        print("hide-unwind:", hide(program), "tables hidden")
        f.seek(0)
        f.write(program)
