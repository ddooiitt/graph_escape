"""T2-D6 (user decision B, 2026-10-21): pictures that look standable but have no
collision get a light touch so they stop looking like steps. Only the top
outline changes (round, sloped or pointed tops, no flat bright top edge); size,
anchor and collision stay the same.

python tools/pixel_icons/r4_d6.py   -> r4_candidates/t2/d6/*.png + r4_candidates/t2_d6_sheet.png
Adopted pictures are copied to assets/sprites/world by r4_apply.py later.
"""
import math
import os

from PIL import Image, ImageDraw

from r4_samples import ROOT
from r4_sheet import CREAM, _font

OUT = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "t2", "d6")
NAVY = (0x21, 0x38, 0x4F, 255)
GREY = (0x8C, 0x92, 0x8F, 255)
GREY_LIGHT = (0xD8, 0xCD, 0xB8, 255)
WOOD = (0xC4, 0x89, 0x5A, 255)
CLEAR = (0, 0, 0, 0)


R4 = os.path.join(ROOT, "assets", "sprites", "r4_candidates")


def _load(name):
    """The adopted R4 picture (not world/, which holds the D6 result once applied)."""
    folder = "gaps" if name.startswith("tower") else "fill"
    return Image.open(os.path.join(R4, folder, name + ".png")).convert("RGBA")


def cannon_stand():
    """#1: the grey block on top becomes a round hub and the shoulders slope,
    so the stand reads as a mound under the barrel, not a two-step stair."""
    im = _load("cannon_stand")
    px = im.load()
    for y in range(0, 16):
        for x in range(32):
            px[x, y] = CLEAR
    # Sloped shoulders between the hub and the body (rows 13-15).
    for y, (x0, x1) in ((13, (9, 22)), (14, (8, 23)), (15, (7, 24))):
        for x in range(x0, x1 + 1):
            px[x, y] = WOOD
        px[x0 - 1, y] = NAVY
        px[x1 + 1, y] = NAVY
    for x in range(9, 23):
        if px[x, 12] == CLEAR:
            px[x, 12] = NAVY
    # Round hub (the barrel pivot) on top.
    cx, cy, r = 15.5, 12.5, 5.2
    for y in range(5, 18):
        for x in range(8, 24):
            d = math.hypot(x - cx, y - cy)
            if d <= r - 1:
                px[x, y] = GREY_LIGHT if (x - cx) + (y - cy) < -3 else GREY
            elif d <= r and y <= 15:
                px[x, y] = NAVY
    return [("cannon_stand", im)]


def clone_booth():
    """#2·#3: the flat overhanging roof becomes a rounded dome (no overhang)."""
    out = []
    for i in range(3):
        im = _load("clone_booth_%d" % i)
        px = im.load()
        widths = {0: (11, 20), 1: (7, 24), 2: (4, 27), 3: (2, 29), 4: (2, 29)}
        for y in range(5):
            x0, x1 = widths[y]
            for x in range(32):
                px[x, y] = NAVY if x0 <= x <= x1 else CLEAR
        out.append(("clone_booth_%d" % i, im))
    return out


def launcher_pad():
    """#5: the wide flat shoulders slope down to the ends and lose the bright
    top edge, so only the red button sits up top."""
    im = _load("launcher_pad")
    px = im.load()
    for x in range(32):
        side = min(x, 31 - x)
        if side >= 8:
            continue
        top = 5 + round((7 - side) * 4 / 7)   # end column top at row 9
        for y in range(5, 15):
            if y < top:
                px[x, y] = CLEAR
            elif y == top:
                px[x, y] = NAVY
            elif px[x, y] == GREY_LIGHT:
                px[x, y] = GREY
    return [("launcher_pad", im)]


def tower_caps():
    """#6: the tower cap's flat cross arm gets bevelled ends and no bright
    top line, so the low tower stops reading as a flat-topped block."""
    out = []
    for name in ("tower_top", "tower_on_0", "tower_on_1"):
        im = _load(name)
        px = im.load()
        for x in range(32):
            if px[x, 18] == GREY_LIGHT:
                px[x, 18] = GREY
        for (x, y) in ((2, 18), (3, 17), (2, 19), (29, 18), (28, 17), (29, 19)):
            px[x, y] = CLEAR
        for (x, y) in ((3, 18), (4, 17), (3, 19), (28, 18), (27, 17), (28, 19)):
            px[x, y] = NAVY
        for (x, y) in ((2, 20), (2, 21), (29, 20), (29, 21)):
            px[x, y] = CLEAR
        for (x, y) in ((3, 20), (3, 21), (28, 20), (28, 21)):
            px[x, y] = NAVY
        out.append((name, im))
    return out


def _mock_lever(new):
    """#7 (code-drawn, 3-2 lever base): two stacked plates now; a low dome later."""
    im = Image.new("RGBA", (48, 40), CLEAR)
    d = ImageDraw.Draw(im)
    if new:
        d.pieslice((6, 22, 42, 46), 180, 360, fill=NAVY)
    else:
        d.rectangle((6, 30, 41, 37), fill=NAVY)
        d.rectangle((13, 23, 34, 29), fill=NAVY)
    d.line((24, 24, 24, 4), fill=NAVY, width=2)
    d.ellipse((19, 0, 29, 9), fill=(0xE2, 0x72, 0x5B, 255))
    return im


def _mock_window(new):
    """#4 (code-drawn, 3-2 window): frame bottom ledge + yard band."""
    im = Image.new("RGBA", (120, 80), (0x5A, 0x4E, 0x6E, 255))
    d = ImageDraw.Draw(im)
    frame = (0x3A, 0x33, 0x46, 255)
    d.rectangle((10, 4, 109, 72 if not new else 66), fill=frame)
    d.rectangle((24, 18, 95, 58), fill=(0x2B, 0x24, 0x40, 255))
    yard = (0x42, 0x35, 0x5A, 255) if not new else (0x36, 0x2D, 0x4C, 255)
    d.rectangle((24, 46, 95, 58), fill=yard)
    if new:
        d.polygon([(10, 66), (109, 66), (101, 72), (18, 72)], fill=frame)
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    pairs = []
    for label, items in (("1 대포 받침", cannon_stand()), ("2·3 분신 부스", clone_booth()[:1]),
                         ("5 폭탄 발사대", launcher_pad()), ("6 전기탑 머리", tower_caps()[:1])):
        for name, image in items:
            pairs.append((label, _load(name), image))
    for items in (cannon_stand(), clone_booth(), launcher_pad(), tower_caps()):
        for name, image in items:
            image.save(os.path.join(OUT, name + ".png"))
    pairs.append(("4 3-2 창틀 턱 (코드 그림)", _mock_window(False), _mock_window(True)))
    pairs.append(("7 3-2 레버 받침 (코드 그림)", _mock_lever(False), _mock_lever(True)))

    def scale_of(image):
        return 6 if max(image.size) <= 48 else 3

    font = _font(22)
    small = _font(16)
    rows = [pairs[i:i + 2] for i in range(0, len(pairs), 2)]
    heights = [max(max(a.height * scale_of(a), b.height * scale_of(b)) for _, a, b in row) + 70 for row in rows]
    sheet = Image.new("RGB", (1500, 40 + sum(heights)), CREAM)
    d = ImageDraw.Draw(sheet)
    y = 20
    for row, row_h in zip(rows, heights):
        for i, (label, before, after) in enumerate(row):
            x = 20 + i * 740
            d.text((x, y), label, fill=(33, 56, 79), font=font)
            bx = x
            for tag, image in (("지금", before), ("바꿈", after)):
                k = scale_of(image)
                big = image.resize((image.width * k, image.height * k), Image.NEAREST)
                back = Image.new("RGB", big.size, (0x9F, 0xB8, 0xC9))
                back.paste(big, (0, 0), big)
                sheet.paste(back, (bx, y + 34))
                d.text((bx, y + 34 + big.height + 2), tag, fill=(87, 83, 78), font=small)
                bx += big.width + 40
        y += row_h
    sheet.save(os.path.join(ROOT, "assets", "sprites", "r4_candidates", "t2_d6_sheet.png"))


if __name__ == "__main__":
    main()
