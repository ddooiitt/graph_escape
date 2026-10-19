"""R4-4 (2026-10-20, user decision): size sets — pieces that assemble to any
length (3-slice) or any box (9-slice) with Godot NinePatchRect. Drawing only,
not wired into the game. Rules: assets/sprites/r4_candidates/README.md.

python tools/pixel_icons/r4_sets.py
  -> assets/sprites/r4_candidates/sets/<name>.png   one texture per set
  -> assets/sprites/r4_candidates/sets_sheet.png   pieces + assembled sizes (4x)

Every texture is laid out as [start cap | middle | end cap] with the margins in
SETS below; the middle repeats (NinePatchRect axis_stretch TILE).
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFont

from r4_samples import Grid, ROOT

OUT = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "sets")
SHEET = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "sets_sheet.png")


def copy_period(g, x0, x1, period):
    """Make columns x0..x1 repeat the first `period` columns (seamless middle)."""
    for y in range(g.h):
        for x in range(x0 + period, x1 + 1):
            g.c[y][x] = g.c[y][x0 + (x - x0) % period]


# ------------------------------------------------------------ 3-slice sets

def girder_h():
    """Horizontal steel girder 48 x 12: rivets every 8 px, bolted end plates."""
    g = Grid(48, 12)
    g.rect(0, 0, 47, 11, "K")
    g.rect(1, 1, 46, 10, "G")
    g.rect(1, 1, 46, 2, "g")
    g.rect(1, 9, 46, 10, "b")
    for x in range(16, 32):
        if (x - 16) % 8 in (2, 5):
            g.put(x, 6 if (x - 16) % 8 == 2 else 5, "g")  # Cross bracing.
        if (x - 16) % 8 == 0:
            g.rect(x, 3, x, 8, "K")
    for x0 in (2, 40):  # End plates with bolts.
        g.rect(x0, 1, x0 + 5, 10, "G")
        g.rect(x0, 1, x0 + 5, 1, "g")
        g.put(x0 + 1, 3, "K")
        g.put(x0 + 4, 3, "K")
        g.put(x0 + 1, 8, "K")
        g.put(x0 + 4, 8, "K")
    return g, (16, 16, 0, 0), "가로 들보", "TILE 가로, 높이 12 고정(배율로 키움)"


def pillar_v():
    """Vertical pillar 12 x 48: capital, fluted shaft, base (stone)."""
    g = Grid(12, 48)
    g.rect(0, 0, 11, 47, "K")
    g.rect(2, 16, 9, 31, "g")
    for y in range(16, 32):
        g.put(4, y, "G")
        g.put(7, y, "G")
        g.put(9, y, "G")
    for y0, y1 in ((1, 14), (33, 46)):
        g.rect(1, y0, 10, y1, "g")
        g.rect(1, y0, 10, y0 + 1, "W")
        g.rect(1, y1 - 1, 10, y1, "G")
    g.rect(1, 15, 10, 15, "K")
    g.rect(1, 32, 10, 32, "K")
    g.rect(2, 16, 2, 31, "W")
    return g, (0, 0, 16, 16), "세로 기둥", "TILE 세로, 폭 12 고정"


def platform_wood():
    """Floating wooden platform 48 x 12: planks, rope-tied ends."""
    g = Grid(48, 12)
    g.rect(0, 0, 47, 9, "K")
    g.rect(1, 1, 46, 8, "B")
    g.rect(1, 1, 46, 2, "E")
    g.rect(1, 8, 46, 8, "b")
    for x in range(16, 32):
        if (x - 16) % 8 == 7:
            g.rect(x, 2, x, 7, "b")  # Plank joints.
    g.put(20, 5, "b")
    g.put(27, 4, "b")
    for x0 in (3, 41):
        g.rect(x0, 0, x0 + 3, 11, "y")  # Rope.
        g.rect(x0, 3, x0 + 3, 3, "Y")
        g.rect(x0, 6, x0 + 3, 6, "Y")
        g.put(x0 + 1, 11, "K")
        g.put(x0 + 2, 11, "K")
    copy_period(g, 16, 31, 8)
    return g, (16, 16, 0, 0), "떠 있는 발판(나무)", "TILE 가로"


def spike_strip():
    """Spike strip 48 x 12: teeth every 8 px on a dark base, rounded ends."""
    g = Grid(48, 12)
    g.rect(0, 8, 47, 11, "K")
    g.rect(1, 9, 46, 10, "r")
    for x0 in range(0, 48, 8):
        for i in range(8):
            h = 7 - abs(i * 2 - 7)
            if h > 0:
                g.rect(x0 + i, 8 - h, x0 + i, 7, "R")
        g.put(x0 + 3, 2, "l")
        g.put(x0 + 3, 3, "l")
    g.outline("K")
    return g, (16, 16, 0, 0), "가시 띠", "TILE 가로(8 px마다 이가 하나)"


def barrier_v():
    """Vertical energy barrier 16 x 48: emitter caps top and bottom, a beam
    that repeats every 16 px (two frames in the sheet: _0 / _1)."""
    frames = []
    for frame in (0, 1):
        g = Grid(16, 48)
        for x in range(4, 12):
            for y in range(12, 36):
                k = (y + frame * 4 + (x - 4) * 3) % 8
                g.put(x, y, "e" if k < 3 else ("f" if k < 5 else "d"))
        g.rect(7, 12, 8, 35, "W")
        for y0 in (0, 36):  # Emitters.
            g.rect(1, y0, 14, y0 + 11, "K")
            g.rect(2, y0 + 1, 13, y0 + 10, "G")
            g.rect(2, y0 + 1, 13, y0 + 2, "g")
            g.rect(5, y0 + 4, 10, y0 + 7, "a")
            g.rect(6, y0 + 5, 9, y0 + 6, "e" if frame == 0 else "f")
        frames.append(g)
    return frames, (0, 0, 12, 12), "세로 차단막(2프레임)", "TILE 세로, 가운데 24 px"


def saw_rail():
    """Saw rail 48 x 8: a track with end stops (the saw rides on it)."""
    g = Grid(48, 8)
    g.rect(0, 2, 47, 5, "K")
    g.rect(1, 3, 46, 4, "G")
    for x in range(16, 32):
        if (x - 16) % 4 == 0:
            g.put(x, 3, "K")
    for x0 in (0, 42):
        g.rect(x0, 0, x0 + 5, 7, "K")
        g.rect(x0 + 1, 1, x0 + 4, 6, "C")
        g.rect(x0 + 1, 1, x0 + 4, 2, "l")
    return g, (16, 16, 0, 0), "톱니 레일", "TILE 가로"


# ------------------------------------------------------------ 9-slice sets

def block(theme):
    """64 x 64 nine-patch block (16 px edges, 32 px middle) for World 2 metal
    and World 3 stone, same layout as tile_w1."""
    g = Grid(64, 64)
    rnd = random.Random(11 if theme == "metal" else 5)
    tile = Grid(32, 32)
    if theme == "metal":
        tile.rect(0, 0, 31, 31, "G")
        for y in range(32):
            tile.put(0, y, "g")
            tile.put(16, y, "g")
            tile.put(15, y, "K")
            tile.put(31, y, "K")
        for x in range(32):
            tile.put(x, 0, "g")
            tile.put(x, 15, "K")
            tile.put(x, 16, "g")
            tile.put(x, 31, "K")
        for (x, y) in ((3, 3), (12, 3), (3, 12), (12, 12), (19, 19), (28, 19), (19, 28), (28, 28)):
            tile.put(x, y, "W")  # Rivets.
        for (x0, y0) in ((19, 3), (3, 19)):  # Vent slots on two plates.
            for k in range(3):
                tile.rect(x0, y0 + 2 + k * 3, x0 + 9, y0 + 2 + k * 3, "K")
    else:
        tile.rect(0, 0, 31, 31, "g")
        for y in range(32):  # Brick courses, offset every other row.
            for x in range(32):
                row = y // 8
                if y % 8 == 7 or (x + (8 if row % 2 else 0)) % 16 == 15:
                    tile.put(x, y, "G")
                elif y % 8 == 0:
                    tile.put(x, y, "W")
        for _ in range(10):
            tile.put(rnd.randrange(32), rnd.randrange(32), "G")
    for y in range(64):
        for x in range(64):
            g.c[y][x] = tile.c[(y - 16) % 32][(x - 16) % 32]
    last = 63
    top = "Y" if theme == "metal" else "W"
    g.rect(0, 0, last, 0, "K")
    g.rect(1, 1, last - 1, 2, top)  # Hazard yellow trim (metal) / light cap (stone).
    if theme == "metal":
        for x in range(1, last):
            if (x // 4) % 2 == 0:
                g.put(x, 2, "K")
    g.rect(1, 3, last - 1, 3, "K")
    for y in range(64):
        g.put(0, y, "K")
        g.put(last, y, "K")
    g.rect(1, last - 1, last - 1, last - 1, "b" if theme == "stone" else "K")
    g.rect(0, last, last, last, "K")
    for (x, y, ox, oy) in ((0, 0, 1, 1), (last, 0, last - 1, 1), (0, last, 1, last - 1), (last, last, last - 1, last - 1)):
        g.put(x, y, ".")
        g.put(ox, oy, "K")
    name = "월드 2 금속 블록" if theme == "metal" else "월드 3 돌 블록"
    return g, (16, 16, 16, 16), name, "9칸, 가운데 32 px TILE"


SETS = [
    ("girder_h", girder_h),
    ("pillar_v", pillar_v),
    ("platform_wood", platform_wood),
    ("spike_strip", spike_strip),
    ("barrier_v", barrier_v),
    ("saw_rail", saw_rail),
    ("block_metal", lambda: block("metal")),
    ("block_stone", lambda: block("stone")),
]


def assemble(g, margins, w, h):
    """What NinePatchRect TILE draws for a w x h texel box."""
    left, right, top, bottom = margins
    out = Grid(w, h)
    mid_w, mid_h = g.w - left - right, g.h - top - bottom

    def src(v, size, lo, hi, mid):
        if v < lo:
            return v
        if v >= size - hi:
            return v - (size - hi) + (lo + mid)
        return lo + (v - lo) % mid if mid > 0 else lo

    for y in range(h):
        sy = src(y, h, top, bottom, mid_h) if (top or bottom) else min(y, g.h - 1)
        for x in range(w):
            sx = src(x, w, left, right, mid_w) if (left or right) else min(x, g.w - 1)
            out.c[y][x] = g.c[sy][sx]
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    entries = []
    for key, make in SETS:
        made, margins, label, rule = make()
        frames = made if isinstance(made, list) else [made]
        for f, g in enumerate(frames):
            g.image().save(os.path.join(OUT, key + ("_%d" % f if len(frames) > 1 else "") + ".png"))
        g = frames[0]
        left, right, top, bottom = margins
        if left or right:
            sizes = [(g.w, g.h), (g.w + 32, g.h), (g.w + 80, g.h)] if not (top or bottom) else [(64, 64), (128, 48), (96, 96)]
        else:
            sizes = [(g.w, g.h), (g.w, g.h + 32), (g.w, g.h + 64)]
        entries.append((label, rule, margins, frames, [assemble(g, margins, w, h) for w, h in sizes]))
    scale = 4
    font_path = "C:/Windows/Fonts/malgunbd.ttf"
    font = ImageFont.truetype(font_path, 22) if os.path.exists(font_path) else ImageFont.load_default()
    width = 1600
    placed, x, y, line_h = [], 40, 40, 0
    for entry in entries:
        items = entry[3] + entry[4]
        w = max(sum(g.w * scale + 20 for g in items), 520)
        h = 70 + max(g.h for g in items) * scale
        if x + w > width - 40 and x > 40:
            x, y, line_h = 40, y + line_h + 50, 0
        placed.append((entry, x, y))
        x += w + 50
        line_h = max(line_h, h)
    sheet = Image.new("RGB", (width, y + line_h + 40), (0xFC, 0xF0, 0xDD))
    draw = ImageDraw.Draw(sheet)
    for (label, rule, margins, frames, built), x0, y0 in placed:
        draw.text((x0, y0), label, fill=(0x21, 0x38, 0x4F), font=font)
        draw.text((x0, y0 + 28), "조각 %s · 여백 L%d R%d T%d B%d" % (rule, *margins), fill=(0x5F, 0x6B, 0x73), font=font)
        xx = x0
        for i, g in enumerate(frames + built):
            img = g.image().resize((g.w * scale, g.h * scale), Image.NEAREST)
            if i == len(frames):
                xx += 20  # A gap between the pieces and the built sizes.
            sheet.paste(img, (xx, y0 + 64), img)
            xx += g.w * scale + 20
    sheet.save(SHEET)
    print("ok", len(entries), "sets")


if __name__ == "__main__":
    main()
