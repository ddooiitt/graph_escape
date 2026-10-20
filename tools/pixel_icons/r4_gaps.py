"""R4-13 (2026-10-20, main session task): candidate pictures for the last
gaps in docs/r4_asset_mapping.md section 4 (pressure plate / gate pieces,
electric tower, spear, targets, bosses) and the puzzle spike choice sheet
(single puzzle floor spikes / multiplayer spike wall). Drawing only, not
copied into the game.

python tools/pixel_icons/r4_gaps.py
  -> assets/sprites/r4_candidates/gaps/*.png (1x; A = same size as the game
     file, x2/ = double size; file names = game file names where one exists)
  -> assets/sprites/r4_candidates/gaps_sheet.png   (now | candidates, 8x)
  -> assets/sprites/r4_candidates/boss_sheet.png   (now | 3 bosses, 8x)
  -> assets/sprites/r4_candidates/spikes_choice.png (A now / B / C, 8x + in-game strip)
"""
import math
import os

from PIL import Image, ImageDraw

from r4_samples import SOURCE, Grid, ROOT, current
from r4_hazards import disc
from r4_sheet import CREAM, NAVY, _font, save_frames, sheet

CAND = os.path.join(ROOT, "assets", "sprites", "r4_candidates")
OUT = os.path.join(CAND, "gaps")
WORLD = os.path.join(ROOT, "assets", "sprites", "world")


class Png:
    """The old game picture shown next to the candidates (same interface as
    Grid). Read from icons.json when it is there, so the "now" column stays
    the old picture after r4_apply.py has copied a candidate over the game
    file (review R4-13A R2)."""

    def __init__(self, name):
        if name in SOURCE["icons"]:
            self.img = current(name).image()
        else:
            self.img = Image.open(os.path.join(WORLD, name + ".png")).convert("RGBA")
        self.w, self.h = self.img.size

    def image(self):
        return self.img


def strip(grids, gap=0):
    """Grids side by side in one Grid (for tiled previews)."""
    out = Grid(sum(g.w for g in grids) + gap * (len(grids) - 1), max(g.h for g in grids))
    x = 0
    for g in grids:
        for y in range(g.h):
            for xx in range(g.w):
                if g.c[y][xx] != ".":
                    out.put(x + xx, y, g.c[y][xx])
        x += g.w + gap
    return out


def stack(grids):
    """Grids top to bottom in one Grid (tower preview)."""
    out = Grid(max(g.w for g in grids), sum(g.h for g in grids))
    y = 0
    for g in grids:
        for yy in range(g.h):
            for x in range(g.w):
                if g.c[yy][x] != ".":
                    out.put(x, y + yy, g.c[yy][x])
        y += g.h
    return out


# ------------------------------------------------------------ plate / gate

def plate_tile(s):
    """Pressure plate 9-patch piece, 16 x 8 (s = 1, margin 4) or 32 x 16
    (s = 2, margin 8): yellow lit top with a light lip, grey base with bolts
    in the end pieces only (the middle tiles cleanly)."""
    g = Grid(16 * s, 8 * s)
    W, H = g.w - 1, g.h - 1
    g.rect(0, 0, W, H, "K")
    g.rect(1, 1, W - 1, 3 * s - 1, "Y")
    g.rect(1, 1, W - 1, s, "L")  # Light lip.
    g.rect(1, 3 * s, W - 1, 4 * s - 1, "y")
    g.rect(1, 4 * s + (s - 1), W - 1, H - 1, "G")
    g.rect(1, H - 1, W - 1, H - 1, "g" if s == 1 else "G")
    if s == 2:
        g.rect(1, 9, W - 1, 9, "g")
        for x in (3, W - 3):  # Bolts in the 8 px end pieces.
            g.put(x, 11, "W")
            g.put(x, 12, "g")
        for x in range(10, W - 9, 4):  # Ribs along the yellow top (period 4 = middle 16).
            g.put(x, 3, "y")
            g.put(x, 4, "y")
    else:
        g.put(2, 6, "W")
        g.put(W - 2, 6, "W")
    return g


def gate_tile(s):
    """Gate (barrier) 9-patch piece, 16 x 16 (margin 3) or 32 x 32 (margin 6):
    metal frame with corner rivets, diagonal coral / cream warning stripes in
    the middle whose period equals the middle size, so tiles join cleanly."""
    n = 16 * s
    m = 3 * s
    g = Grid(n, n)
    g.rect(0, 0, n - 1, n - 1, "K")
    g.rect(1, 1, n - 2, n - 2, "G")
    g.rect(1, 1, n - 2, s, "g")  # Top light edge.
    g.rect(1, 1, s, n - 2, "g")
    g.rect(m - 1, m - 1, n - m, n - m, "K")
    mid = n - 2 * m
    for y in range(m, n - m):
        for x in range(m, n - m):
            k = (x - m + y - m) % mid
            g.put(x, y, "R" if k < mid // 2 else "w")
            if s == 2 and k in (0, mid // 2):  # Darker leading edge of each band.
                g.put(x, y, "r" if k == 0 else "g")
    for (x, y) in ((s, s), (n - 1 - s, s), (s, n - 1 - s), (n - 1 - s, n - 1 - s)):
        g.put(x, y, "W")
    return g


# ------------------------------------------------------------ electric tower (32 px)

def _rails(g, y0, y1):
    for y in range(y0, y1 + 1):
        g.put(8, y, "K"); g.put(9, y, "g"); g.put(10, y, "G"); g.put(11, y, "K")
        g.put(20, y, "K"); g.put(21, y, "G"); g.put(22, y, "G"); g.put(23, y, "K")


def tower_mid():
    """32 x 32 lattice, period 16: two rails, an X brace and a strut."""
    g = Grid(32, 32)
    for y0 in (0, 16):
        g.line(12, y0, 19, y0 + 13, "G")
        g.line(19, y0, 12, y0 + 13, "G")
        g.rect(12, y0 + 14, 19, y0 + 14, "g")
        g.rect(12, y0 + 15, 19, y0 + 15, "K")
    _rails(g, 0, 31)
    return g


def tower_base():
    """32 x 32 feet: rails spread to a concrete footing."""
    g = Grid(32, 32)
    _rails(g, 0, 11)
    g.line(12, 0, 19, 10, "G")
    g.line(19, 0, 12, 10, "G")
    g.line(9, 11, 3, 26, "G", 3)
    g.line(20, 11, 26, 26, "G", 3)
    g.line(9, 11, 3, 26, "g")
    g.rect(9, 18, 22, 19, "G")  # Cross strut.
    g.rect(9, 18, 22, 18, "g")
    g.rect(1, 27, 30, 31, "B")
    g.rect(1, 27, 30, 27, "E")
    g.rect(1, 31, 30, 31, "b")
    g.outline("K")
    g.rect(0, 26, 31, 26, "K")
    return g


def tower_top(state):
    """32 x 32 cap: crossbar with insulators and a lamp. state 0 = off
    (dim lamp), 1 / 2 = powered (lit lamp, sparks on alternating sides)."""
    g = Grid(32, 32)
    _rails(g, 22, 31)
    g.rect(3, 18, 28, 21, "G")  # Crossbar.
    g.rect(3, 18, 28, 18, "g")
    for x in (4, 25):  # Insulator stacks hanging under the bar ends.
        for k in range(3):
            g.rect(x, 22 + k * 2, x + 2, 22 + k * 2, "T" if state else "t")
    g.rect(13, 14, 18, 17, "G")  # Lamp neck.
    lit = state != 0
    body, shade, shine = ("Y", "y", "L") if lit else ("2", "1", "3")
    disc(g, 15.5 + 0.5, 9.5, 6.2, body)
    for y in range(4, 16):
        for x in range(10, 22):
            if g.get(x, y) == body and x + y > 26:
                g.put(x, y, shade)
    g.rect(13, 6, 14, 7, shine)
    if lit:
        g.rect(15, 8, 16, 10, "W")
    g.outline("K")
    if lit:  # Sparks (after the outline so they float free).
        side = (1, 2) if state == 1 else (2, 1)
        for (x, y, which) in ((5, 7, 1), (26, 5, 2), (3, 14, 2), (28, 12, 1)):
            if which == side[0]:
                g.put(x, y, "W"); g.put(x - 1, y, "L"); g.put(x + 1, y, "L"); g.put(x, y - 1, "L"); g.put(x, y + 1, "L")
            else:
                g.put(x, y, "L")
    return g


# ------------------------------------------------------------ spear, targets

def spear():
    """16 x 48 vertical set (margin top 16 / bottom 16, middle 16 tiles):
    metal leaf head with a yellow collar, wooden shaft, metal butt cap."""
    g = Grid(16, 48)
    head = [(7, 8), (6, 9), (6, 9), (5, 10), (5, 10), (4, 11), (4, 11), (4, 11),
            (4, 11), (5, 10), (5, 10), (6, 9)]
    for i, (a, b) in enumerate(head):
        g.rect(a, i + 1, b, i + 1, "G")
        g.put(a, i + 1, "g")
    g.rect(7, 2, 7, 10, "W")  # Ridge glint.
    g.rect(5, 13, 10, 15, "Y")  # Collar.
    g.rect(5, 15, 10, 15, "y")
    g.rect(6, 16, 9, 43, "B")
    g.rect(8, 16, 9, 43, "b")
    g.rect(6, 16, 6, 43, "E")
    for y in range(18, 44, 8):  # Grip wraps, period 8 in the middle.
        g.rect(6, y, 9, y, "b")
    g.rect(5, 44, 10, 46, "G")
    g.rect(5, 44, 10, 44, "g")
    g.outline("K")
    return g


def target(on):
    """32 x 32 floating cannon target: off = coral rings, on = mint rings with
    a white check (same two states as the code's red / green)."""
    g = Grid(32, 32)
    main, dark, light = ("M", "m", "n") if on else ("R", "r", "l")
    for r, ch in ((14.5, main), (10.5, "w"), (7.0, main), (3.5, "w")):
        disc(g, 16, 16, r, ch)
    for y in range(32):
        for x in range(32):
            d = math.hypot(x + 0.5 - 16, y + 0.5 - 16)
            if g.get(x, y) == main and x + y > 36 and (d > 12.5 or 5.5 > d > 3.5):
                g.put(x, y, dark)
    g.put(9, 6, light); g.put(10, 5, light); g.put(8, 7, light)
    if on:
        disc(g, 16, 16, 5.0, "m")
        g.line(12, 15, 14, 18, "W", 2)
        g.line(14, 18, 19, 12, "W", 2)
    g.outline("K")
    return g


def bomb_target(frame):
    """32 x 32 bomb target: a coral shield with a cream eye and an X; frame 1
    is cracked (just before it breaks)."""
    g = Grid(32, 32)
    disc(g, 16, 16, 14.5, "C")
    for y in range(32):
        for x in range(32):
            if g.get(x, y) == "C" and math.hypot(x + 0.5 - 16, y + 0.5 - 16) > 11.5:
                g.put(x, y, "c" if x + y > 32 else "C")
    disc(g, 16, 16, 7.0, "w")
    g.line(12, 12, 19, 19, "C", 2)
    g.line(19, 12, 12, 19, "C", 2)
    for a in range(0, 360, 45):  # Studs on the rim.
        t = math.radians(a)
        g.put(round(15.5 + 12.8 * math.cos(t)), round(15.5 + 12.8 * math.sin(t)), "l")
    if frame:
        for (a, b) in (((16, 2), (13, 9)), ((13, 9), (17, 14)), ((17, 14), (11, 22)),
                       ((11, 22), (14, 29)), ((17, 14), (25, 18)), ((25, 18), (29, 16))):
            g.line(a[0], a[1], b[0], b[1], "K")
    g.outline("K")
    return g


# ------------------------------------------------------------ bosses (48 x 48, 4 frames)

def _spark(g, x, y, core, glow):
    g.put(x, y, core)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        if g.get(x + dx, y + dy) == ".":
            g.put(x + dx, y + dy, glow)


def _core(g):
    """Dark core (the code draws the eye and pupil over it: keep it plain)."""
    disc(g, 24, 24, 13.5, "D")
    for y in range(48):
        for x in range(48):
            d = math.hypot(x + 0.5 - 24, y + 0.5 - 24)
            if 12.5 < d <= 13.5 and x + y < 44:
                g.put(x, y, "p")


def boss_castle(frame):
    """3-3 demon castle: violet aura ring, battlement crown on top, eight
    sparks turning (violet / teal) like the current boss."""
    g = Grid(48, 48)
    disc(g, 24, 24, 17.5, "V")
    disc(g, 24, 24, 15.5, "p")
    for x0 in (14, 21, 28):  # Crown merlons with gaps between.
        g.rect(x0, 2, x0 + 5, 9, "P")
        g.rect(x0, 2, x0 + 5, 2, "v")
        g.rect(x0 + 2, 5, x0 + 3, 7, "p")
    g.rect(14, 8, 33, 10, "P")
    _core(g)
    g.outline("K")
    for i in range(8):
        t = 2 * math.pi * i / 8 + frame * (2 * math.pi / 8) / 4
        x, y = round(23.5 + 21 * math.cos(t)), round(23.5 + 21 * math.sin(t))
        _spark(g, x, y, "W", "v" if i % 2 == 0 else "e")
    return g


def boss_generator(frame):
    """6-3 generator: riveted metal ring with a teal glow inside, four yellow
    bolts turning around it."""
    g = Grid(48, 48)
    disc(g, 24, 24, 19.5, "G")
    for y in range(48):
        for x in range(48):
            d = math.hypot(x + 0.5 - 24, y + 0.5 - 24)
            if g.get(x, y) == "G" and x + y < 40 and d > 17.5:
                g.put(x, y, "g")
    disc(g, 24, 24, 15.5, "d")
    disc(g, 24, 24, 14.5, "e" if frame % 2 == 0 else "d")
    for i in range(8):  # Rivets.
        t = 2 * math.pi * (i + 0.5) / 8
        g.put(round(23.5 + 17.5 * math.cos(t)), round(23.5 + 17.5 * math.sin(t)), "W")
    for i in range(4):  # Vent notches.
        t = 2 * math.pi * i / 4
        x, y = round(23.5 + 18.5 * math.cos(t)), round(23.5 + 18.5 * math.sin(t))
        g.rect(x - 1, y - 1, x + 1, y + 1, "K")
    _core(g)
    g.outline("K")
    for i in range(4):
        t = 2 * math.pi * i / 4 + frame * (2 * math.pi / 4) / 4 + math.pi / 4
        cx, cy = 23.5 + 21.5 * math.cos(t), 23.5 + 21.5 * math.sin(t)
        # Small zigzag bolt along the tangent.
        tx, ty = -math.sin(t), math.cos(t)
        pts = [(cx - 2.5 * tx, cy - 2.5 * ty), (cx + 0.8 * math.cos(t), cy + 0.8 * math.sin(t)),
               (cx - 0.8 * math.cos(t), cy - 0.8 * math.sin(t)), (cx + 2.5 * tx, cy + 2.5 * ty)]
        for (a, b) in zip(pts, pts[1:]):
            g.line(round(a[0]), round(a[1]), round(b[0]), round(b[1]), "Y")
        g.put(round(cx), round(cy), "L")
    return g


def boss_gatekeeper(frame):
    """Gatekeeper: stone ring with two horns and six coral runes that glow in
    turn (one bright rune walks round)."""
    g = Grid(48, 48)
    for side in (-1, 1):  # Horns.
        for k in range(9):
            x = 24 + side * (13 + k // 2)
            g.rect(min(x, x + side * 2), 9 - k, max(x, x + side * 2), 9 - k, "g")
    disc(g, 24, 24, 19.5, "g")
    for y in range(48):
        for x in range(48):
            d = math.hypot(x + 0.5 - 24, y + 0.5 - 24)
            if g.get(x, y) == "g" and x + y > 52 and d > 16:
                g.put(x, y, "G")
    for (a, b) in (((9, 18), (12, 20)), ((36, 33), (39, 30)), ((30, 7), (28, 10))):  # Cracks.
        g.line(a[0], a[1], b[0], b[1], "G")
    _core(g)
    for i in range(6):
        t = 2 * math.pi * i / 6 - math.pi / 2
        x, y = round(23.5 + 17 * math.cos(t)), round(23.5 + 17 * math.sin(t))
        lit = i in (frame, (frame + 3) % 6)
        ch = "l" if lit else "C"
        g.rect(x - 1, y - 1, x + 1, y + 1, "c")
        g.put(x, y, ch)
        g.put(x, y - 1, ch)
        g.put(x - 1, y + 1, ch)
        g.put(x + 1, y + 1, ch)
    g.outline("K")
    return g


# ------------------------------------------------------------ spikes (choice)

def spikes_b():
    """16 x 16, same tooth as the adventure spike strip (8 px teeth, light
    edge near the tip) on the current base rows: a drop-in for spikes.png."""
    g = Grid(16, 16)
    for x0 in (0, 8):
        for i in range(8):
            h = 7 - abs(i * 2 - 7)
            if h > 0:
                g.rect(x0 + i, 12 - h - 1, x0 + i, 11, "R")
        g.put(x0 + 3, 6, "l")
        g.put(x0 + 3, 7, "l")
        g.rect(x0 + 5, 9, x0 + 5, 11, "r")
    g.rect(0, 12, 15, 12, "K")
    g.rect(0, 13, 15, 13, "r")
    g.rect(0, 14, 15, 14, "K")
    g.outline("K")
    return g


def spikes_c():
    """32 x 32 (same 1:1 ratio, twice the detail): two shaded teeth, a white
    glint at each tip, a riveted metal base."""
    g = Grid(32, 32)
    for x0 in (0, 16):
        for i in range(16):
            h = 17 - abs(i * 2 - 15)
            top = 24 - h
            g.rect(x0 + i, top, x0 + i, 23, "R" if i < 8 else "r")
        g.rect(x0 + 6, 10, x0 + 6, 19, "l")
        g.rect(x0 + 7, 8, x0 + 7, 9, "W")
    g.rect(0, 24, 31, 25, "K")
    g.rect(0, 26, 31, 27, "G")
    g.rect(0, 26, 31, 26, "g")
    for x in (3, 12, 19, 28):
        g.put(x, 27, "W")
    g.rect(0, 28, 31, 29, "K")
    g.outline("K")
    return g


def spikes_choice(path, options):
    """A / B / C rows: the tile at 8x, its size, and a 6-tile strip at the
    same on-screen height (64 px tile) as the game repeats it."""
    font, big, small = _font(26), _font(56), _font(20, bold=False)
    rows_h = max(o[3].h for o in options) * 8 + 130
    img = Image.new("RGB", (1880, 150 + rows_h * len(options)), CREAM)
    draw = ImageDraw.Draw(img)
    draw.text((40, 30), "가시 고르기: 싱글 퍼즐 바닥 가시 · 멀티 가시 벽 (둘 다 같은 spikes.png)", fill=NAVY, font=_font(32))
    draw.text((40, 78), "칸마다 A/B/C 하나. 두 곳을 다르게 고르면 파일을 하나 더 둔다. 판정 크기는 그대로(그림만).", fill=NAVY, font=small)
    y = 150
    for letter, title, note, tile in options:
        draw.text((40, y), letter, fill=NAVY, font=big)
        draw.text((120, y + 4), title, fill=NAVY, font=font)
        draw.text((120, y + 40), note, fill=NAVY, font=small)
        pic = tile.image()
        big_tile = pic.resize((pic.width * 8, pic.height * 8), Image.NEAREST)
        img.paste(big_tile, (120, y + 80), big_tile)
        k = 64 // pic.width * 2  # Strip at a 128 px tile: same screen size for every option.
        row = Image.new("RGBA", (pic.width * 6, pic.height), (0, 0, 0, 0))
        for i in range(6):
            row.paste(pic, (i * pic.width, 0))
        row = row.resize((row.width * k, row.height * k), Image.NEAREST)
        x0 = 120 + big_tile.width + 60
        draw.rectangle((x0 - 8, y + 80 - 8, x0 + row.width + 8, y + 80 + row.height + 8), fill=(0xD8, 0xCD, 0xB8))
        img.paste(row, (x0, y + 80), row)
        draw.text((x0, y + 80 + row.height + 12), "6칸 이어 붙인 모습(게임에서 반복되는 방식)", fill=NAVY, font=small)
        y += rows_h
    img.save(path)


# ------------------------------------------------------------ main

def main():
    files = {
        "plate_tile": [plate_tile(1)],
        "gate_tile": [gate_tile(1)],
        "tower_mid": [tower_mid()],
        "tower_base": [tower_base()],
        "tower_top": [tower_top(0)],
        "tower_on": [tower_top(1), tower_top(2)],
        "spear": [spear()],
        "target": [target(False), target(True)],
        "bomb_target": [bomb_target(0), bomb_target(1)],
        "boss_castle": [boss_castle(f) for f in range(4)],
        "boss_generator": [boss_generator(f) for f in range(4)],
        "boss_gatekeeper": [boss_gatekeeper(f) for f in range(4)],
        "spikes_b": [spikes_b()],
        "spikes_c": [spikes_c()],
    }
    for key, grids in files.items():
        save_frames(OUT, key, grids)
    save_frames(os.path.join(OUT, "x2"), "plate_tile", [plate_tile(2)])
    save_frames(os.path.join(OUT, "x2"), "gate_tile", [gate_tile(2)])

    tower = stack([tower_top(1), tower_mid(), tower_mid(), tower_base()])
    rows = [
        ("압력판 조각 A / B", "지금 16×8 | A 16×8(코드 그대로) | B 32×16(배율 줄 필요) | A 6칸",
         [Png("plate_tile"), plate_tile(1), plate_tile(2), strip([plate_tile(1)] * 3)]),
        ("차단막 조각 A / B", "지금 | A 16×16 여백 3(코드 그대로) | B 32×32 여백 6 | A 3×2칸",
         [Png("gate_tile"), gate_tile(1), gate_tile(2), stack([strip([gate_tile(1)] * 3)] * 2)]),
        ("전기 탑 32 px", "지금 위·가운데·아래 | 새 꺼짐 · 켜짐 2 · 가운데 · 아래 | 조립(켜짐)",
         [Png("tower_top"), Png("tower_mid"), Png("tower_base"), tower_top(0), tower_top(1), tower_top(2),
          tower_mid(), tower_base(), tower]),
        ("창 16×48", "지금 16×16(안 쓰임) | 새 세로 세트: 머리 16 · 자루 16 반복 · 끝 16",
         [Png("spear"), spear()]),
        ("대포 과녁", "지금 그림 없음(원 도형) | 꺼짐(빨강) · 맞음(민트, 체크)", [target(False), target(True)]),
        ("폭탄 과녁", "지금 그림 없음(원 도형) | 보통 · 금 감(부서지기 직전)", [bomb_target(0), bomb_target(1)]),
    ]
    sheet(os.path.join(CAND, "gaps_sheet.png"), rows, scale=8, width=2200,
          title="R4-13 빈 칸 후보 (그림만, 게임에 안 넣음) — 8배")
    boss_rows = [
        ("지금 보스(3종 공용)", "boss_0..3 32 px, 눈·눈동자는 코드가 위에 그림", [Png("boss_%d" % f) for f in range(4)]),
        ("3-3 마왕 성", "보라 기운 + 성 왕관, 불꽃 8개가 돈다(4프레임)", files["boss_castle"]),
        ("6-3 발전기", "리벳 금속 고리 + 청록 빛, 노란 번개 4개가 돈다", files["boss_generator"]),
        ("문지기", "돌 고리 + 뿔, 산호 룬이 차례로 빛난다", files["boss_gatekeeper"]),
    ]
    sheet(os.path.join(CAND, "boss_sheet.png"), boss_rows, scale=8, width=1800,
          title="R4-13 보스 후보 48 px (가운데 검은 원 = 코드 눈 자리) — 8배")
    spikes_choice(os.path.join(CAND, "spikes_choice.png"), [
        ("A", "지금 그대로 (spikes.png 16×16)", "바꾸지 않음", Png("spikes")),
        ("B", "모험 가시 띠와 같은 이빨 (16×16)", "파일만 교체 — 싱글·멀티 코드 그대로", spikes_b()),
        ("C", "32×32 고해상도 (명암·리벳 받침)", "싱글은 파일만, 멀티 가시 벽은 coop_hazard.gd의 16을 그림 크기로(한 줄)", spikes_c()),
    ])


if __name__ == "__main__":
    main()
