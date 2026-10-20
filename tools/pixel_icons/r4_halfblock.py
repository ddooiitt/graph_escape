"""T2-D5 (user 2026-10-20: the A2 earth clump looked standable, so it becomes a
real standable half block): a 48 x 12 half-block tile per world, drawn like the
ledges in r4_fill.py. 16 px left end, 16 px middle that repeats, 16 px right
end (a 9-patch with 16 px side margins). Drawn at 3x (36 px tall) its pixels
match the 3x ground tiles next to it.

python tools/pixel_icons/r4_halfblock.py   -> r4_candidates/t2/half_block_w1..3.png
python tools/pixel_icons/r4_apply.py       -> assets/sprites/world/
"""
import os

from PIL import Image, ImageDraw

from r4_samples import Grid, ROOT
from r4_sheet import CREAM, _font, save_frames

OUT = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "t2")
W, H = 48, 12


def _middle(theme):
    """16 x 12 repeating column of the half block (top surface, body, bottom)."""
    m = Grid(16, H)
    if theme == "w1":  # Grass over warm soil.
        m.rect(0, 0, 15, 11, "E")
        m.rect(0, 1, 15, 1, "n")
        m.rect(0, 2, 15, 3, "M")
        for x in (1, 2, 6, 10, 11, 14):
            m.put(x, 4, "m")  # Grass drips over the soil.
        m.put(4, 7, "B")
        m.put(12, 6, "B")
        m.put(9, 9, "B")
        m.rect(0, 10, 15, 10, "B")
    elif theme == "w2":  # Riveted metal with a hazard-stripe top.
        m.rect(0, 0, 15, 11, "G")
        m.rect(0, 1, 15, 2, "Y")
        for x in range(16):
            if (x // 4) % 2 == 0:
                m.put(x, 2, "K")
        m.rect(0, 3, 15, 3, "K")
        m.rect(0, 4, 15, 4, "g")
        m.put(4, 7, "W")
        m.put(12, 7, "W")
        m.rect(15, 5, 15, 9, "K")  # Panel seam every 16 px.
        m.rect(0, 10, 15, 10, "K")
    else:  # w3: snow-capped stone slab.
        m.rect(0, 0, 15, 11, "g")
        m.rect(0, 1, 15, 2, "W")
        m.put(3, 3, "W")
        m.put(11, 3, "W")
        m.rect(0, 3, 15, 3, "G")
        m.put(3, 3, "W")
        m.put(11, 3, "W")
        m.rect(15, 4, 15, 9, "G")  # Block joint.
        m.put(5, 6, "G")
        m.put(10, 8, "G")
        m.put(2, 1, "m")  # A little moss in the snow, like the stone ledge.
        m.rect(0, 10, 15, 10, "G")
    return m


def half_block(theme):
    g = Grid(W, H)
    mid = _middle(theme)
    for y in range(H):
        for x in range(W):
            g.c[y][x] = mid.c[y][x % 16]
    g.rect(0, 0, W - 1, 0, "K")
    g.rect(0, H - 1, W - 1, H - 1, "K")
    for y in range(H):
        g.put(0, y, "K")
        g.put(W - 1, y, "K")
    # Rounded corners: the corner pixel is cut, the one inside it is outline.
    for (x, y, ox, oy) in ((0, 0, 1, 1), (W - 1, 0, W - 2, 1), (0, H - 1, 1, H - 2), (W - 1, H - 1, W - 2, H - 2)):
        g.put(x, y, ".")
        g.put(ox, oy, "K")
    return g


def main():
    os.makedirs(OUT, exist_ok=True)
    pictures = []
    for theme in ("w1", "w2", "w3"):
        g = half_block(theme)
        save_frames(OUT, "half_block_%s" % theme, [g])
        pictures.append((theme, g.image()))
    # 8x labelled preview, plus each tile laid 4 middles long.
    font = _font(22)
    sheet = Image.new("RGB", (1300, 3 * 150 + 20), CREAM)
    d = ImageDraw.Draw(sheet)
    for row, (theme, image) in enumerate(pictures):
        y = 20 + row * 150
        d.text((20, y), "half_block_%s  48 x 12" % theme, fill=(33, 56, 79), font=font)
        big = image.resize((W * 8, H * 8), Image.NEAREST)
        sheet.paste(big, (20, y + 30), big)
        long = Image.new("RGBA", (16 + 16 * 4 + 16, H), (0, 0, 0, 0))
        long.paste(image.crop((0, 0, 16, H)), (0, 0))
        for i in range(4):
            long.paste(image.crop((16, 0, 32, H)), (16 + 16 * i, 0))
        long.paste(image.crop((32, 0, 48, H)), (16 + 64, 0))
        long = long.resize((long.width * 6, H * 6), Image.NEAREST)
        sheet.paste(long, (440, y + 40), long)
    sheet.save(os.path.join(ROOT, "assets", "sprites", "r4_candidates", "t2_half_block_sheet.png"))


if __name__ == "__main__":
    main()
