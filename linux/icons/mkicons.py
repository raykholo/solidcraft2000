#!/usr/bin/env python3
"""Draw SolidCraft 2000's Linux icons: the block with a hole in it, from
src/SolidCraft2000.ico.

Each size is drawn for itself. 16 px is the .ico's own pixels, one for one.
Every bigger size is drawn from shapes, with its lines on whole pixels, and
from 48 px on with the light on the faces and the inside of the hole, which a
small one has no room for. No size is another one scaled.

Usage: mkicons.py            write hicolor/<n>x<n>/... and freebasic/src/appicon.bi
       mkicons.py --check    fail if what's committed isn't what this draws
Stdlib only.
"""
import math
import os
import struct
import sys
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SIZES = (16, 22, 24, 32, 48, 64, 128, 256, 512)
WINDOW_SIZES = (16, 24, 32, 48, 64)          # what the window tells the taskbar

NAVY = (0, 0, 128)
INK = (0, 0, 40)


def ico_pixels(path, want):
    """The want x want picture in an .ico, as rows of (r, g, b, a)."""
    data = open(path, "rb").read()
    for i in range(struct.unpack_from("<H", data, 4)[0]):
        w, _, _, _, _, bpp, _, off = struct.unpack_from("<BBBBHHII", data, 6 + 16 * i)
        if w == want and bpp == 32:
            off += struct.unpack_from("<I", data, off)[0]
            rows = []
            for y in range(want):
                row = []
                for x in range(want):
                    b, g, r, a = data[off + 4 * (y * want + x):][:4]
                    row.append((r, g, b, a))
                rows.append(row)
            return rows[::-1]
    sys.exit(f"mkicons: no {want} px picture in {path}")


def mix(a, b, t):
    t = min(1.0, max(0.0, t))
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def poly_distance(pts, x, y):
    """Signed distance to a polygon: negative inside."""
    best = 1e9
    inside = False
    j = len(pts) - 1
    for i in range(len(pts)):
        (x1, y1), (x2, y2) = pts[j], pts[i]
        ex, ey = x2 - x1, y2 - y1
        t = ((x - x1) * ex + (y - y1) * ey) / (ex * ex + ey * ey)
        t = min(1.0, max(0.0, t))
        best = min(best, math.hypot(x - x1 - t * ex, y - y1 - t * ey))
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            inside = not inside
        j = i
    return -best if inside else best


def ellipse_distance(cx, cy, rx, ry, x, y):
    """Close enough to the distance near the edge, which is all that's used."""
    k = math.hypot((x - cx) / rx, (y - cy) / ry)
    if k == 0:
        return -min(rx, ry)
    g = math.hypot((x - cx) / (rx * rx), (y - cy) / (ry * ry)) / k
    return (k - 1) / g


def inset(pts, d):
    """A convex polygon (clockwise on screen) with every side moved in by d."""
    n = len(pts)
    lines = []
    for i in range(n):
        (x1, y1), (x2, y2) = pts[i], pts[(i + 1) % n]
        ln = math.hypot(x2 - x1, y2 - y1)
        nx, ny = -(y2 - y1) / ln, (x2 - x1) / ln
        lines.append((nx, ny, nx * x1 + ny * y1 + d))
    out = []
    for i in range(n):
        a1, b1, c1 = lines[i - 1]
        a2, b2, c2 = lines[i]
        det = a1 * b2 - a2 * b1
        out.append(((c1 * b2 - c2 * b1) / det, (a1 * c2 - a2 * c1) / det))
    return out


def block(n):
    """The block at n x n: rows of (r, g, b, a)."""
    line = max(1, round(n / 18))                       # the width of a line, whole pixels
    big = n >= 48
    margin = max(1, round(n / 24)) if n >= 32 else 1
    left, right = margin, n - margin
    if (right - left - line) % 2:                       # the middle line falls on whole pixels too
        right -= 1
    cx = (left + right) / 2
    top, bottom = margin, n - margin
    rise = (bottom - top) / 4
    T, B = (cx, top), (cx, bottom)
    UL, UR = (left, top + rise), (right, top + rise)
    LL, LR = (left, bottom - rise), (right, bottom - rise)
    M = (cx, top + 2 * rise)
    half = line / 2
    round_out = n / 40 if big else 0.0
    round_in = n / 64 if big else 0.0
    outline = inset([T, UR, LR, B, LL, UL], round_out)
    middle = [  # the faces' shared corner is the middle of the lines between them
        ([T, UR, M, UL], "top"), ([UL, M, B, LL], "left"), ([M, UR, LR, B], "right")]
    faces = []
    for pts, name in middle:
        # the outer sides leave a whole line, the shared ones half of it each
        outer = inset([T, UR, LR, B, LL, UL], line + round_in)
        inner = inset(pts, half + round_in)
        faces.append((inner, outer, name))
    hx, hy = cx, top + rise
    hrx, hry = (right - left) * 0.165, rise * 0.37
    if n < 32:
        hrx, hry = max(hrx, 3.2), max(hry, 1.9)
    wall = max(1.5, n * 0.035)

    def color(name, x, y):
        u, v = (x - left) / (right - left), (y - top) / (bottom - top)
        if name == "top":
            return mix((190, 255, 255), (0, 225, 235), u * 0.6 + v * 1.4) if big else (0, 255, 255)
        if name == "left":
            return mix((255, 255, 96), (250, 226, 0), v * 1.5 - 0.5) if big else (255, 255, 0)
        return mix((244, 208, 0), (206, 160, 0), v * 1.5 - 0.5) if big else (240, 214, 0)

    rows = []
    for py in range(n):
        row = []
        for px in range(n):
            x, y = px + 0.5, py + 0.5
            a = min(1.0, max(0.0, 0.5 - (poly_distance(outline, x, y) - round_out)))
            if a == 0:
                row.append((0, 0, 0, 0))
                continue
            c = NAVY
            for inner, outer, name in faces:
                d = max(poly_distance(inner, x, y), poly_distance(outer, x, y)) - round_in
                k = min(1.0, max(0.0, 0.5 - d))
                if k:
                    f = color(name, x, y)
                    if big:                             # the rounded edge catches the light
                        glow = max(0.0, 1 + (d + n / 64) / (n / 40)) if d > -n / 20 else 0.0
                        f = mix(f, (255, 255, 255), 0.55 * min(1.0, glow) * (1.0 if name == "top" else 0.55))
                    c = mix(c, f, k)
            d = ellipse_distance(hx, hy, hrx, hry, x, y)
            if big:
                k = min(1.0, max(0.0, 0.5 - (d - line * 0.55)))
                c = mix(c, NAVY, k)
                k = min(1.0, max(0.0, 0.5 - d))
                # inside: the far wall in the light, and the dark below it
                deep = min(1.0, max(0.0, 0.5 - ellipse_distance(hx, hy + wall, hrx, hry, x, y)))
                c = mix(c, mix((0, 120, 136), INK, deep), k)
            else:
                c = mix(c, (0, 0, 0), min(1.0, max(0.0, 0.5 - d)))
            row.append(tuple(int(round(v)) for v in c) + (int(round(a * 255)),))
        rows.append(row)
    return rows


def sheet(n):
    """The icon of a part: a sheet of paper with a folded corner, and the block on it."""
    m = max(1, round(n / 16))
    l, r, t, b = 2 * m, n - 2 * m, m if n >= 24 else 0, n - m if n >= 24 else n
    fold = max(3, round(n * 0.22))
    line = max(1, round(n / 48))
    page = [(l, t), (r - fold, t), (r, t + fold), (r, b), (l, b)]
    flap = [(r - fold, t), (r, t + fold), (r - fold, t + fold)]
    inner = inset(page, line)
    size = (r - l) - 2 * line - (2 if n >= 32 else 0)
    if size >= 18:
        art = block(size)
    elif size >= 16:
        art, size = ico_pixels(os.path.join(ROOT, "src", "SolidCraft2000.ico"), 16), 16
    else:                                    # 16 px: a small block, pixel by pixel
        small = ["....11....", "..11BB11..", ".1BB00BB1.", ".11BBBB11.", ".1E1111E1.", ".1EEE1EE1.", ".1EEE1EE1.", ".11EE1E11.", "...1111...", ".........."]
        col = {"1": NAVY, "B": (0, 255, 255), "E": (255, 255, 0), "0": (0, 0, 0)}
        art = [[col[c] + (255,) if c in col else (0, 0, 0, 0) for c in row] for row in small]
        size = 10
    ox, oy = l + (r - l - size) // 2, b - line - size - (1 if n >= 32 else 0)
    rows = []
    for py in range(n):
        row = []
        for px in range(n):
            x, y = px + 0.5, py + 0.5
            a = min(1.0, max(0.0, 0.5 - poly_distance(page, x, y)))
            c = mix((96, 104, 112), (255, 255, 255), 0.5 - poly_distance(inner, x, y))
            k = min(1.0, max(0.0, 0.5 - poly_distance(flap, x, y)))
            c = mix(c, (176, 190, 198), k)
            if 0 <= px - ox < size and 0 <= py - oy < size:
                p = art[py - oy][px - ox]
                c = mix(c, p[:3], p[3] / 255)
            row.append(tuple(int(round(v)) for v in c) + (int(round(a * 255)),) if a else (0, 0, 0, 0))
        rows.append(row)
    return rows


def png(rows):
    h, w = len(rows), len(rows[0])
    raw = b"".join(b"\0" + b"".join(bytes(p) for p in row) for row in rows)

    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) +
            chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def pixels_of(data):
    """A PNG's pixels (as this writes them), so a check doesn't depend on zlib's version."""
    w, h = struct.unpack_from(">II", data, 16)
    at, body = 8, b""
    while at < len(data):
        ln, kind = struct.unpack_from(">I4s", data, at)
        if kind == b"IDAT":
            body += data[at + 8:at + 8 + ln]
        at += 12 + ln
    return w, h, zlib.decompress(body)


def bi(pictures):
    """appicon.bi: width, height, and ARGB pixels for each size, as _NET_WM_ICON wants them."""
    v = []
    for rows in pictures:
        v += [len(rows[0]), len(rows)]
        v += [(a << 24) | (r << 16) | (g << 8) | b for row in rows for r, g, b, a in row]
    out = ["' Generated by linux/icons/mkicons.py. Do not edit.",
           "' The window's icon for the taskbar, in " + ", ".join(str(len(p)) for p in pictures) + " px:",
           "' width, height, and the pixels as &hAARRGGBB, one picture after the other.",
           f"Const APPICON_COUNT = {len(v)}",
           f"Dim Shared AppIcon(0 To {len(v) - 1}) As ULong = {{ _"]
    lines = ["    " + ", ".join(f"&h{x:X}" if x > 9 else str(x) for x in v[i:i + 16]) for i in range(0, len(v), 16)]
    return "\n".join(out) + "\n" + ", _\n".join(lines) + " }\n"


def main():
    check = "--check" in sys.argv[1:]
    files = {}
    drawn = {}
    for n in SIZES:
        drawn[n] = ico_pixels(os.path.join(ROOT, "src", "SolidCraft2000.ico"), 16) if n == 16 else block(n)
        files[f"linux/icons/hicolor/{n}x{n}/apps/solidcraft2000.png"] = png(drawn[n])
        files[f"linux/icons/hicolor/{n}x{n}/mimetypes/application-x-solidcraft2000-part.png"] = png(sheet(n))
    files["freebasic/src/appicon.bi"] = bi([drawn[n] for n in WINDOW_SIZES]).encode()
    bad = []
    for name, data in files.items():
        path = os.path.join(ROOT, name)
        if check:
            try:
                old = open(path, "rb").read()
            except OSError:
                bad.append(f"{name} is missing")
                continue
            same = pixels_of(old) == pixels_of(data) if name.endswith(".png") else old == data
            if not same:
                bad.append(f"{name} isn't what mkicons.py draws")
        else:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "wb") as f:
                f.write(data)
    if bad:
        sys.exit("mkicons: " + "; ".join(bad))
    print(f"mkicons: {len(files)} files {'as committed' if check else 'written'}")


if __name__ == "__main__":
    main()
