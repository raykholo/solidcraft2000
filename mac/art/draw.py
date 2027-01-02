#!/usr/bin/env python3
"""Draws the Mac app's icon and the disk image's background.

The pictures are committed beside this script, so a build needs neither Pillow
nor this font. To change them: edit, run `python3 mac/art/draw.py`, LOOK at
them, and commit. Needs Pillow (MIT-CMU) and the Liberation Sans fonts (OFL).

  SolidCraft2000.iconset/   every size iconutil wants, from 16 to 1024 pixels
  background.png, @2x       the window of the disk image, 660 x 480 points
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
FONTS = Path("/usr/share/fonts/liberation-sans-fonts")

NAVY = (0, 0, 128)
YELLOW = (255, 255, 0)
SHADE = (232, 200, 0)
CYAN = (0, 255, 255)
BLACK = (0, 0, 0)
WHITE = (255, 255, 255)
TEAL_DARK = (0, 80, 88)
TEAL_LIGHT = (120, 170, 180)
FACE = (212, 208, 200)

# The box of src/SolidCraft2000.ico, pixel for pixel: . nothing, N navy, C cyan, Y yellow, B black
BOX = """
.....NNNN.....
...NNCCCCNN...
.NNCCCBBCCCNN.
NCCCCBBBBCCCCN
NNCCCCBBCCCCNN
NYNNCCCCCCNNYN
NYYYNNCCNNYYYN
NYYYYYNNYYYYYN
NYYYYYYNYYYYYN
NYYYYYYNYYYYYN
NNYYYYYNYYYYNN
..NNYYYNYYNN..
....NNYNNN....
......NN......
""".split()


def blend(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def gradient(w, h, top, bottom):
    strip = Image.new("RGB", (1, h))
    for y in range(h):
        strip.putpixel((0, y), blend(top, bottom, y / max(1, h - 1)))
    return strip.resize((w, h))


def plate(size, inset, radius):
    """The icon's own opaque plate. Without one the system draws a gray one."""
    k = 4
    mask = Image.new("L", (size * k, size * k))
    ImageDraw.Draw(mask).rounded_rectangle(
        (inset * k, inset * k, (size - inset) * k - 1, (size - inset) * k - 1), radius * k, fill=255)
    out = gradient(size, size, TEAL_LIGHT, (20, 100, 110)).convert("RGBA")
    out.putalpha(mask.resize((size, size), Image.LANCZOS))
    return out


def small_icon(size):
    """16 and 32 pixels: whole pixels only, so nothing is blurred."""
    zoom = size // 16
    out = plate(size, 0, 3 * zoom)
    colors = {"N": NAVY, "C": CYAN, "Y": YELLOW, "B": BLACK}
    for y, row in enumerate(BOX):
        for x, c in enumerate(row):
            if c != ".":
                for i in range(zoom):
                    for j in range(zoom):
                        out.putpixel(((x + 1) * zoom + i, (y + 1) * zoom + j), colors[c] + (255,))
    return out


def big_icon(size):
    """The same box with lines, on Apple's 1024 grid: an 824 plate, 100 from the edge."""
    k = 4 if size < 1024 else 2
    s = size * k
    u = s / 1024
    out = plate(size, round(100 * size / 1024), 185 * size / 1024).resize((s, s), Image.LANCZOS)
    d = ImageDraw.Draw(out)

    def p(x, y):
        return (x * u, y * u)

    left, mid, right = 242, 512, 782
    top, rim, side, low = 232, 367, 637, 772
    near = 2 * rim - top
    d.polygon([p(left, rim), p(mid, near), p(mid, low), p(left, side)], fill=YELLOW)
    d.polygon([p(mid, near), p(right, rim), p(right, side), p(mid, low)], fill=SHADE)
    d.polygon([p(mid, top), p(right, rim), p(mid, near), p(left, rim)], fill=CYAN)
    d.ellipse([p(mid - 92, rim - 50), p(mid + 92, rim + 50)], fill=BLACK)
    w = round(max(30 * u, 1.3 * k))
    for line in ([(left, rim), (mid, top), (right, rim), (right, side), (mid, low), (left, side), (left, rim)],
                 [(left, rim), (mid, near), (right, rim)], [(mid, near), (mid, low)]):
        pts = [p(*q) for q in line]
        d.line(pts, fill=NAVY, width=w, joint="curve")
        for x, y in pts:
            d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=NAVY)
    return out.resize((size, size), Image.LANCZOS)


def icons():
    folder = HERE / "SolidCraft2000.iconset"
    folder.mkdir(exist_ok=True)
    for base in (16, 32, 128, 256, 512):
        for scale in (1, 2):
            n = base * scale
            picture = small_icon(n) if n <= 32 else big_icon(n)
            picture.save(folder / f"icon_{base}x{base}{'@2x' if scale == 2 else ''}.png", optimize=True)


# ---- the disk image's window ----

WIDTH, HEIGHT = 660, 480            # taller than the window, so no white shows if it's made bigger
# Finder writes the icons' names in black on a light Mac, and in white on a dark
# one. This tone reads with both: the contrast is about 4.6 to 1 either way.
LABEL_TONE = (88, 122, 129)
ICON_Y, APP_X, APPLICATIONS_X = 176, 165, 495


def luminance(c):
    v = [x / 255 for x in c]
    v = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in v]
    return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]


def background(k):
    im = Image.new("RGB", (WIDTH * k, HEIGHT * k), LABEL_TONE)
    d = ImageDraw.Draw(im)

    def font(name, points):
        return ImageFont.truetype(str(FONTS / f"LiberationSans-{name}.ttf"), round(points * k))

    def box(x0, y0, x1, y1):
        return (x0 * k, y0 * k, x1 * k - 1, y1 * k - 1)

    # the caption bar of 2000, dark teal to light
    for x in range(WIDTH * k):
        d.line((x, 0, x, 54 * k), fill=blend(TEAL_DARK, TEAL_LIGHT, x / (WIDTH * k)))
    d.line((0, 54 * k, WIDTH * k, 54 * k), fill=TEAL_DARK, width=k)
    wire(d, 40 * k, 27 * k, 9 * k, k)
    d.text((72 * k, 27 * k), "SolidCraft 2000", font=font("Bold", 23), fill=WHITE, anchor="lm")

    # the arrow, a raised grey one
    y, x0, x1 = ICON_Y, 268, 392
    shape = [(x0, y - 12), (x1 - 38, y - 12), (x1 - 38, y - 32), (x1, y), (x1 - 38, y + 32), (x1 - 38, y + 12), (x0, y + 12)]
    for dx, color in ((3, (48, 74, 80)), (0, FACE)):
        d.polygon([((a + dx) * k, (b + dx) * k) for a, b in shape], fill=color)
    d.line([(a * k, b * k) for a, b in (shape[6], shape[0], shape[1], shape[2], shape[3])], fill=WHITE, width=2 * k)
    d.line([(a * k, b * k) for a, b in (shape[3], shape[4], shape[5], shape[6])], fill=(128, 124, 116), width=2 * k)

    # the two lines, on a raised grey panel
    x0, y0, x1, y1 = 40, 306, 620, 386
    d.rectangle(box(x0, y0, x1, y1), fill=FACE)
    for i in range(2):
        d.line([((x0 + i) * k, (y1 - i) * k), ((x0 + i) * k, (y0 + i) * k), ((x1 - i) * k, (y0 + i) * k)], fill=WHITE, width=k)
        d.line([((x1 - i) * k, (y0 + i) * k), ((x1 - i) * k, (y1 - i) * k), ((x0 + i) * k, (y1 - i) * k)], fill=(128, 124, 116), width=k)
    middle = (x0 + x1) / 2 * k
    d.text((middle, (y0 + 26) * k), "Drag SolidCraft 2000 to Applications", font=font("Bold", 18), fill=BLACK, anchor="mm")
    d.text((middle, (y0 + 56) * k), "First start: open it once, then System Settings > Privacy & Security > Open Anyway",
           font=font("Regular", 13.5), fill=BLACK, anchor="mm")
    return im


def wire(d, x, y, r, k):
    """The little wire box that's in the program's caption bars."""
    h = r / 2
    top = [(x - 2 * h * 1.7, y - h), (x, y - 2 * h * 1.1 - h), (x + 2 * h * 1.7, y - h), (x, y + h * 0.3)]
    down = h * 1.8
    d.line(top + top[:1], fill=WHITE, width=round(1.5 * k))
    for a in (top[0], top[3], top[2]):
        d.line([a, (a[0], a[1] + down)], fill=WHITE, width=round(1.5 * k))
    d.line([(a[0], a[1] + down) for a in (top[0], top[3], top[2])], fill=WHITE, width=round(1.5 * k))


def main():
    icons()
    tone = luminance(LABEL_TONE) + 0.05
    black, white = tone / 0.05, 1.05 / tone
    assert min(black, white) >= 4.5, (black, white)
    background(1).save(HERE / "background.png", dpi=(72, 72), optimize=True)
    background(2).save(HERE / "background@2x.png", dpi=(144, 144), optimize=True)
    print(f"drawn; the icons' names have a contrast of {black:.1f} in black and {white:.1f} in white")


if __name__ == "__main__":
    main()
