"""R4 (2026-10-20, user decision): World 1 ground tile sample — grass over soil,
in the team palette (icons.json). Adventure modes first; drawing only.

python tools/pixel_icons/r4_tiles.py
  -> assets/sprites/world/tile_w1.png       64 x 64 nine-patch: 16 px corners
     and edges, a 32 px soil fill in the middle (repeats less often), used for
     ground and walls.
  -> assets/sprites/world/tile_w1_ledge.png 48 x 10 thin ledge (left cap,
     middle, right cap) for strips under 40 px tall.
  -> assets/sprites/r4_samples/tiles_w1.png  8x sheet with labels.

The game draws them at 3x (one tile = 48 px) with NinePatchRect TILE mode, so
every edge tile and the fill repeat seamlessly when the middle is a whole
number of 32 px tiles (otherwise the last one is cut: a small seam) (see adventure_art.gd dress_solid).
"""
import os
import random

from PIL import Image, ImageDraw, ImageFont

from r4_samples import Grid, ROOT

WORLD = os.path.join(ROOT, "assets", "sprites", "world")
SAMPLES = os.path.join(ROOT, "assets", "sprites", "r4_samples")

# Palette keys (icons.json): K navy outline, n/M/m grass light/main/dark,
# E soil, B soil shade, b deep shade, g pebble, G pebble shade.
GRASS_ROWS = 5  # Outline + grass on the top tiles.


def soil(g, x0, y0, w, h, seed):
    """Soil with specks and a few pebbles (the caller makes it repeat)."""
    g.rect(x0, y0, x0 + w - 1, y0 + h - 1, "E")
    rnd = random.Random(seed)
    for _ in range(w * h // 26):
        x = x0 + rnd.randrange(w)
        y = y0 + rnd.randrange(h)
        g.put(x, y, "B")
    for _ in range(max(1, w * h // 420)):
        x = x0 + rnd.randrange(1, max(2, w - 3))
        y = y0 + rnd.randrange(1, max(2, h - 2))
        g.rect(x, y, x + 1, y, "g")
        g.put(x + 2, y, "G")
        g.rect(x, y + 1, x + 2, y + 1, "G")


def grass_top(g, x0, y0, w):
    """Navy line, two light rows, then a dark fringe that drips into the soil."""
    g.rect(x0, y0, x0 + w - 1, y0, "K")
    g.rect(x0, y0 + 1, x0 + w - 1, y0 + 1, "n")
    g.rect(x0, y0 + 2, x0 + w - 1, y0 + 3, "M")
    for x in range(x0, x0 + w):
        k = (x - x0) % 32  # The middle edge is 32 px: one fringe pattern per repeat.
        g.put(x, y0 + 4, "m")
        if k in (1, 2, 5, 9, 10, 11, 17, 18, 22, 25, 26, 29):
            g.put(x, y0 + 5, "m")
        if k in (2, 10, 26):
            g.put(x, y0 + 6, "m")
        if k in (4, 13, 20, 28):
            g.put(x, y0 + 2, "n")  # Blade tips.


N = 64  # Texture size: 16 px corners, 32 px middle.


def nine_patch():
    g = Grid(N, N)
    tile = Grid(32, 32)
    soil(tile, 0, 0, 32, 32, 7)
    # Every part reads the 32 px fill at its own offset, so edges and the
    # middle meet without seams when NinePatchRect repeats the middle.
    for y in range(N):
        for x in range(N):
            g.c[y][x] = tile.c[(y - 16) % 32][(x - 16) % 32]
    grass_top(g, 0, 0, N)
    last = N - 1
    # Left / right navy edges with a shade line inside.
    for y in range(N):
        if g.get(0, y) != "K":
            g.put(0, y, "K")
            g.put(last, y, "K")
        if y >= GRASS_ROWS:
            g.put(1, y, "B")
            g.put(last - 1, y, "b")
    # Grass wraps the top corners a little.
    for y in range(1, 4):
        g.put(1, y, "M")
        g.put(last - 1, y, "m")
    # Bottom: deep shade and navy line.
    g.rect(1, last - 1, last - 1, last - 1, "b")
    g.rect(0, last, last, last, "K")
    # Rounded corners: cut one pixel and re-outline.
    for (x, y, ox, oy) in ((0, 0, 1, 1), (last, 0, last - 1, 1), (0, last, 1, last - 1), (last, last, last - 1, last - 1)):
        g.put(x, y, ".")
        g.put(ox, oy, "K")
    return g


def ledge():
    g = Grid(48, 10)
    g.rect(0, 0, 47, 9, "E")
    rnd = random.Random(3)
    for _ in range(5):
        g.put(16 + rnd.randrange(16), 5 + rnd.randrange(3), "B")
    # The middle tile repeats: copy its specks to the caps' soil.
    for y in range(10):
        for x in range(16):
            g.c[y][x] = g.c[y][16 + x]
            g.c[y][32 + x] = g.c[y][16 + x]
    g.rect(0, 0, 47, 0, "K")
    g.rect(0, 1, 47, 1, "n")
    g.rect(0, 2, 47, 3, "M")
    g.rect(0, 4, 47, 4, "m")
    g.rect(0, 8, 47, 8, "b")
    g.rect(0, 9, 47, 9, "K")
    for y in range(10):
        g.put(0, y, "K")
        g.put(47, y, "K")
    for (x, y, ox, oy) in ((0, 0, 1, 1), (47, 0, 46, 1), (0, 9, 1, 8), (47, 9, 46, 8)):
        g.put(x, y, ".")
        g.put(ox, oy, "K")
    return g


def main():
    os.makedirs(SAMPLES, exist_ok=True)
    patch, thin = nine_patch(), ledge()
    patch.image().save(os.path.join(WORLD, "tile_w1.png"))
    thin.image().save(os.path.join(WORLD, "tile_w1_ledge.png"))
    # Sheet: the nine-patch, a wider block built the way NinePatchRect tiles
    # it (middle repeated), and the ledge.
    scale = 6
    font_path = "C:/Windows/Fonts/malgunbd.ttf"
    font = ImageFont.truetype(font_path, 28) if os.path.exists(font_path) else ImageFont.load_default()
    block = Grid(16 + 32 * 4 + 16, 16 + 32 * 2 + 16)
    for y in range(block.h):
        sy = y if y < 16 else (y - (block.h - N) if y >= block.h - 16 else 16 + (y - 16) % 32)
        for x in range(block.w):
            sx = x if x < 16 else (x - (block.w - N) if x >= block.w - 16 else 16 + (x - 16) % 32)
            block.c[y][x] = patch.c[sy][sx]
    sheet = Image.new("RGB", (40 + N * scale + 60 + block.w * scale + 40, 40 + 50 + block.h * scale + 60 + 50 + 10 * scale + 40), (0xFC, 0xF0, 0xDD))
    draw = ImageDraw.Draw(sheet)
    items = [("타일 원본 (16·32·16)", patch, (40, 40)), ("이어 붙인 땅", block, (40 + N * scale + 60, 40)),
             ("얇은 발판 (높이 40 px 미만)", thin, (40, 40 + 50 + block.h * scale + 60))]
    for label, g, (x0, y0) in items:
        draw.text((x0, y0), label, fill=(0x21, 0x38, 0x4F), font=font)
        img = g.image().resize((g.w * scale, g.h * scale), Image.NEAREST)
        sheet.paste(img, (x0, y0 + 50), img)
    sheet.save(os.path.join(SAMPLES, "tiles_w1.png"))
    print("ok tiles")


if __name__ == "__main__":
    main()
