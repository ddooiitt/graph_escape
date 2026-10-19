"""R4 (2026-10-20): three sample sprites for the user to judge before the rest —
coin, exit door and integral item, redrawn at 32 px (door 32 x 48) with the same
palette as make_maps.py. Not wired into the game yet (user rule: samples first).

python tools/pixel_icons/r4_samples.py
  -> assets/sprites/r4_samples/{coin,door,item_integral}.png (1x)
  -> assets/sprites/r4_samples/compare.png (now 16 px vs sample 32 px, 8x, labelled)
"""
import json
import math
import os

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "assets", "sprites", "r4_samples")
SOURCE = json.load(open(os.path.join(HERE, "icons.json"), encoding="utf-8"))
PALETTE = SOURCE["palette"]


class Grid:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.c = [["."] * w for _ in range(h)]

    def put(self, x, y, ch):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.c[y][x] = ch

    def get(self, x, y):
        return self.c[y][x] if 0 <= x < self.w and 0 <= y < self.h else "."

    def rect(self, x0, y0, x1, y1, ch):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.put(x, y, ch)

    def line(self, x0, y0, x1, y1, ch, thick=1):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n + 1):
            x = round(x0 + (x1 - x0) * i / n)
            y = round(y0 + (y1 - y0) * i / n)
            for dx in range(thick):
                for dy in range(thick):
                    self.put(x + dx, y + dy, ch)

    def stamp(self, rows, ox, oy):
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch != ".":
                    self.put(ox + x, oy + y, ch)

    def outline(self, ch):
        """Navy edge around every filled pixel (outside), 4-neighbour."""
        edge = []
        for y in range(self.h):
            for x in range(self.w):
                if self.c[y][x] != ".":
                    continue
                if any(self.get(x + dx, y + dy) not in (".", ch) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    edge.append((x, y))
        for x, y in edge:
            self.put(x, y, ch)

    def image(self):
        img = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        for y in range(self.h):
            for x in range(self.w):
                ch = self.c[y][x]
                if ch != ".":
                    v = PALETTE[ch]
                    img.putpixel((x, y), tuple(int(v[k:k + 2], 16) for k in (0, 2, 4)) + (255,))
        return img


def coin():
    """26 px disc: navy rim, bright upper-left / shaded lower-right band, an
    inner ring and a raised face with a two-pixel shine."""
    g = Grid(32, 32)
    c = 15.5
    for y in range(32):
        for x in range(32):
            d = math.hypot(x + 0.5 - 16, y + 0.5 - 16)
            if d > 13:
                continue
            light = (x + y) < 29
            if d > 12:
                ch = "1"
            elif d > 10.2:
                ch = "4" if (x + y) < 24 else ("2" if (x + y) > 36 else "Y")
            elif d > 9.2:
                ch = "2"
            elif d > 8.2:
                ch = "y" if not light else "2"
            else:
                ch = "3" if light else "Y"
            g.put(x, y, ch)
    # A raised curve on the face (a parabola: the game's idea, not a slash).
    last = None
    for x in range(10, 22):
        y = round(20 - ((x - 10) / 11.0) ** 2 * 9)
        if last is not None:
            g.line(last[0], last[1], x, y, "2", 2)
        last = (x, y)
    # Shine.
    g.line(10, 9, 12, 7, "4")
    g.line(9, 11, 10, 10, "4")
    return g


def door():
    """32 x 48 exit door: arched navy frame, mint leaf with two inset panels,
    a yellow knob, a light lintel and a stone step."""
    g = Grid(32, 48)
    # Frame (navy) with an arch.
    for y in range(4, 44):
        for x in range(4, 28):
            g.put(x, y, "K")
    for y in range(0, 8):
        for x in range(4, 28):
            if math.hypot(x + 0.5 - 16, y + 0.5 - 12) <= 12:
                g.put(x, y, "K")
    # Leaf (mint) inside the frame.
    for y in range(3, 42):
        for x in range(6, 26):
            inside_arch = y >= 12 or math.hypot(x + 0.5 - 16, y + 0.5 - 12) <= 9.6
            if inside_arch:
                g.put(x, y, "M")
    # Left light edge, right shadow.
    for y in range(6, 42):
        if g.get(7, y) == "M":
            g.put(7, y, "n")
        g.put(24, y, "m")
    # Inset panels.
    for (y0, y1) in ((10, 22), (26, 38)):
        g.rect(9, y0, 22, y0, "m")
        g.rect(9, y0, 9, y1, "m")
        g.rect(9, y1, 22, y1, "n")
        g.rect(22, y0, 22, y1, "n")
    # Knob.
    g.rect(20, 23, 22, 25, "Y")
    g.put(20, 23, "L")
    g.put(22, 25, "y")
    # Step.
    g.rect(1, 44, 30, 47, "g")
    g.rect(1, 44, 30, 44, "W")
    g.rect(1, 47, 30, 47, "G")
    g.rect(0, 44, 0, 47, "K")
    g.rect(31, 44, 31, 47, "K")
    return g


def item_integral():
    """32 px item badge: mint card, a curve with the area under it shaded,
    and a bold ∫ on the left — the integral as an area."""
    g = Grid(32, 32)
    g.rect(2, 0, 29, 31, "K")
    g.rect(0, 2, 31, 29, "K")
    g.rect(1, 1, 30, 30, "K")
    g.rect(2, 2, 29, 29, "n")
    g.rect(2, 26, 29, 29, "M")
    # Area under a rising curve (x 14..27).
    for x in range(14, 28):
        top = round(22 - ((x - 14) / 13.0) ** 2 * 15)  # A parabola: the area under it.
        for y in range(top, 24):
            g.put(x, y, "M")
        g.put(x, top - 1, "K")
        g.put(x, top, "K")
    g.rect(14, 24, 27, 24, "K")  # Axis under the area.
    g.rect(14, 15, 14, 24, "m")  # The interval's ends.
    g.rect(27, 6, 27, 24, "m")
    # Bold ∫ on the left.
    g.stamp([
        "....KKK",
        "...KKKKK",
        "...KK..K",
        "...KK...",
        "...KK...",
        "...KK...",
        "...KK...",
        "...KK...",
        "...KK...",
        "...KK...",
        "...KK...",
        "...KK...",
        "K..KK...",
        "KKKKK...",
        ".KKK....",
    ], 3, 7)
    return g


def current(name):
    icon = SOURCE["icons"][name]
    g = Grid(icon["w"], icon["h"])
    for y, row in enumerate(icon["rows"]):
        for x, ch in enumerate(row):
            if ch != ".":
                g.put(x, y, ch)
    return g


def main():
    os.makedirs(OUT, exist_ok=True)
    samples = {"coin": coin(), "door": door(), "item_integral": item_integral()}
    for name, g in samples.items():
        g.image().save(os.path.join(OUT, name + ".png"))
    pairs = [("코인", "coin_single", "coin"), ("출구 문", "door_single", "door"), ("적분 아이템", "item_integral", "item_integral")]
    scale = 8
    font_path = "C:/Windows/Fonts/malgunbd.ttf" if os.path.exists("C:/Windows/Fonts/malgunbd.ttf") else None
    font = ImageFont.truetype(font_path, 28) if font_path else ImageFont.load_default()
    small = ImageFont.truetype(font_path, 22) if font_path else ImageFont.load_default()
    col_w, row_h, pad = 360, 48 * scale + 90, 40
    sheet = Image.new("RGB", (pad + 3 * col_w + pad, pad + 2 * row_h + pad), (0xFC, 0xF0, 0xDD))
    draw = ImageDraw.Draw(sheet)
    for i, (label, now_name, new_name) in enumerate(pairs):
        for j, (tag, g) in enumerate((("지금 16 px", current(now_name)), ("견본 32 px", samples[new_name]))):
            x0 = pad + i * col_w
            y0 = pad + j * row_h
            draw.text((x0, y0), "%s · %s" % (label, tag), fill=(0x21, 0x38, 0x4F), font=font if j else small)
            img = g.image().resize((g.w * scale, g.h * scale), Image.NEAREST)
            sheet.paste(img, (x0, y0 + 50), img)
    sheet.save(os.path.join(OUT, "compare.png"))
    print("ok", list(samples))


if __name__ == "__main__":
    main()
