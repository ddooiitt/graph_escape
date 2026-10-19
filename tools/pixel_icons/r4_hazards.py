"""R4-3 (2026-10-20, user decision): hazard candidates that the game does not
have yet — drawing only, not wired into the game (the user picks first).
Same palette as icons.json; frames are separate PNGs like the world sprites.

python tools/pixel_icons/r4_hazards.py
  -> assets/sprites/r4_candidates/hazards/<name>[_<frame>].png (1x)
  -> assets/sprites/r4_candidates/hazards_sheet.png (6x, labelled)
"""
import math
import os

from PIL import Image, ImageDraw, ImageFont

from r4_samples import Grid, ROOT

OUT = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "hazards")
SHEET = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "hazards_sheet.png")


# ---------------------------------------------------------------- helpers

def disc(g, cx, cy, r, ch):
    for y in range(g.h):
        for x in range(g.w):
            if math.hypot(x + 0.5 - cx, y + 0.5 - cy) <= r:
                g.put(x, y, ch)


def poly(g, points, ch):
    """Fill a polygon (pixel centres inside)."""
    n = len(points)
    for y in range(g.h):
        for x in range(g.w):
            px, py = x + 0.5, y + 0.5
            inside = False
            for i in range(n):
                x1, y1 = points[i]
                x2, y2 = points[(i + 1) % n]
                if (y1 > py) != (y2 > py) and px < x1 + (py - y1) * (x2 - x1) / (y2 - y1):
                    inside = not inside
            if inside:
                g.put(x, y, ch)


def outline(g):
    g.outline("K")


# ---------------------------------------------------------------- hazards

def saw(frame):
    """32 px saw blade: 8 teeth, grey disc, navy hub; frames turn 22.5°."""
    g = Grid(32, 32)
    turn = frame * math.pi / 8
    pts = []
    for i in range(16):
        a = turn + i * math.pi / 8
        r = 14.5 if i % 2 == 0 else 10.5
        pts.append((16 + r * math.cos(a), 16 + r * math.sin(a)))
    poly(g, pts, "G")
    disc(g, 16, 16, 9.5, "g")
    disc(g, 16, 16, 8.5, "G")
    disc(g, 16, 16, 7.5, "g")
    # Highlight on the upper-left teeth.
    for i in range(16):
        a = turn + i * math.pi / 8
        if i % 2 == 0 and math.cos(a - math.pi * 1.25) > 0.4:
            g.put(round(16 + 12 * math.cos(a)), round(16 + 12 * math.sin(a)), "W")
    # Two spokes so the turn reads between frames.
    for k in (0, 2):
        a = turn + k * math.pi / 2 + math.pi / 4
        g.line(round(16 + 3 * math.cos(a)), round(16 + 3 * math.sin(a)), round(16 + 7 * math.cos(a)), round(16 + 7 * math.sin(a)), "G")
        g.line(round(16 - 3 * math.cos(a)), round(16 - 3 * math.sin(a)), round(16 - 7 * math.cos(a)), round(16 - 7 * math.sin(a)), "G")
    disc(g, 16, 16, 3.5, "K")
    disc(g, 16, 16, 1.5, "C")
    outline(g)
    return g


def laser_emitter(frame):
    """16 px wall emitter: navy block with a red eye that pulses."""
    g = Grid(16, 16)
    g.rect(1, 2, 10, 13, "G")
    g.rect(1, 2, 10, 3, "g")
    g.rect(10, 4, 14, 11, "K")
    g.rect(11, 6, 14, 9, "R" if frame == 0 else "l")
    g.rect(12, 7, 14, 8, "W" if frame == 0 else "R")
    g.rect(3, 5, 7, 6, "K")
    g.rect(3, 9, 7, 10, "K")
    outline(g)
    return g


def laser_beam(frame):
    """16 x 8 beam piece (repeats sideways): white core, red glow, flickers."""
    g = Grid(16, 8)
    glow = "R" if frame == 0 else "l"
    g.rect(0, 2, 15, 5, glow)
    g.rect(0, 3, 15, 4, "W")
    if frame == 1:
        for x in (2, 9, 13):
            g.put(x, 1, "l")
            g.put(x + 1, 6, "l")
    return g


def spike_column():
    """16 x 48 column of spikes pointing both ways: metal pole + red teeth."""
    g = Grid(16, 48)
    g.rect(6, 0, 9, 47, "G")
    g.rect(6, 0, 6, 47, "g")
    for y0 in range(0, 48, 8):
        poly(g, [(6, y0 + 1), (6, y0 + 7), (0, y0 + 4)], "R")
        poly(g, [(10, y0 + 1), (10, y0 + 7), (16, y0 + 4)], "R")
        g.rect(3, y0 + 3, 5, y0 + 3, "l")  # Light on the upper face, shade below.
        g.rect(3, y0 + 5, 5, y0 + 5, "r")
        g.rect(10, y0 + 3, 12, y0 + 3, "l")
        g.rect(10, y0 + 5, 12, y0 + 5, "r")
    outline(g)
    return g


def falling_rock(frame):
    """24 px rock: frame 0 resting with a crack (warning), 1 falling with
    motion lines above."""
    g = Grid(24, 28)
    oy = 4 if frame == 1 else 2
    poly(g, [(5, oy + 3), (14, oy), (21, oy + 5), (22, oy + 15), (15, oy + 21), (5, oy + 19), (2, oy + 10)], "G")
    poly(g, [(6, oy + 4), (13, oy + 2), (18, oy + 6), (12, oy + 9), (5, oy + 9)], "g")
    g.line(9, oy + 11, 13, oy + 15, "K")
    g.line(13, oy + 15, 12, oy + 19, "K")
    g.line(13, oy + 15, 17, oy + 16, "K")
    outline(g)
    if frame == 1:
        for x in (6, 12, 18):
            g.rect(x, 0, x, 2, "g")
    else:
        g.put(4, 0, "G")  # Dust under the ceiling.
        g.put(19, 1, "G")
    return g


def flame_jet(frame):
    """16 x 32 floor jet: a navy nozzle and a flame that grows and flickers."""
    g = Grid(16, 32)
    heights = (10, 22, 26)
    h = heights[frame]
    top = 26 - h
    if h > 0:
        wobble = (0, 1, -1)[frame]
        poly(g, [(3, 26), (13, 26), (11 + wobble, top + h * 0.45), (8 + wobble, top), (5 + wobble, top + h * 0.5)], "O")
        poly(g, [(5, 26), (11, 26), (10 + wobble, top + h * 0.6), (8 + wobble, top + h * 0.3), (6, top + h * 0.65)], "Y")
        poly(g, [(7, 26), (10, 26), (9, top + h * 0.75), (8, top + h * 0.6)], "W")
    g.rect(2, 26, 13, 31, "K")
    g.rect(3, 27, 12, 28, "G")
    g.rect(3, 29, 12, 30, "g")
    outline(g)
    return g


def spiked_ball(frame):
    """24 px swinging spike ball on a chain link (frame 1: spikes turned)."""
    g = Grid(24, 24)
    turn = frame * math.pi / 8
    for i in range(8):
        a = turn + i * math.pi / 4
        tip = (12 + 11.5 * math.cos(a), 12 + 11.5 * math.sin(a))
        left = (12 + 7 * math.cos(a - 0.35), 12 + 7 * math.sin(a - 0.35))
        right = (12 + 7 * math.cos(a + 0.35), 12 + 7 * math.sin(a + 0.35))
        poly(g, [tip, left, right], "g")
    disc(g, 12, 12, 7.5, "R")
    disc(g, 10, 10, 3.5, "l")
    disc(g, 14, 14, 3.5, "r")
    disc(g, 12, 12, 4.5, "R")
    g.put(10, 9, "W")
    outline(g)
    return g


def icicle(frame):
    """16 x 28 icicle hanging from the ceiling; frame 1 shakes before falling."""
    g = Grid(16, 28)
    dx = 1 if frame == 1 else 0
    poly(g, [(2 + dx, 0), (14 + dx, 0), (8.5 + dx, 26)], "f")
    poly(g, [(3 + dx, 0), (7 + dx, 0), (7.5 + dx, 20)], "W")
    poly(g, [(10 + dx, 0), (14 + dx, 0), (9 + dx, 22)], "e")
    outline(g)
    if frame == 1:
        g.put(0, 4, "f")
        g.put(15, 8, "f")
    return g


def acid(frame):
    """16 x 16 acid pool piece (repeats sideways): bubbling green-teal top."""
    g = Grid(16, 16)
    g.rect(0, 4, 15, 15, "d")
    g.rect(0, 9, 15, 15, "a")
    wave = (0, 4, 8, 12) if frame == 0 else (2, 6, 10, 14)
    for x in range(16):
        g.put(x, 3, "e" if x % 4 != wave[0] % 4 else "f")
    for x in wave:
        g.put(x, 2, "e")
    bubbles = ((4, 7), (11, 11)) if frame == 0 else ((6, 6), (12, 9))
    for bx, by in bubbles:
        g.put(bx, by, "f")
        g.put(bx + 1, by, "f")
    return g


def crusher(frame):
    """32 x 48 piston crusher from the ceiling: frame 0 up, 1 slammed down."""
    g = Grid(32, 48)
    reach = 14 if frame == 0 else 34
    g.rect(10, 0, 21, reach, "G")
    g.rect(10, 0, 11, reach, "g")
    for y in range(3, reach, 6):
        g.rect(10, y, 21, y, "K")
    g.rect(2, reach + 1, 29, reach + 12, "K")
    g.rect(3, reach + 2, 28, reach + 10, "G")
    g.rect(3, reach + 2, 28, reach + 3, "g")
    # Warning stripes on the face.
    for x in range(3, 29):
        if (x // 3) % 2 == 0:
            g.put(x, reach + 8, "Y")
            g.put(x, reach + 9, "Y")
    poly(g, [(3, reach + 11), (29, reach + 11), (29, reach + 13), (3, reach + 13)], "r")
    return g


def electric_orb(frame):
    """20 px floating spark orb: violet core, sparks rotate."""
    g = Grid(20, 20)
    disc(g, 10, 10, 6.5, "v")
    disc(g, 9, 9, 3.5, "P")
    disc(g, 8, 8, 1.5, "W")
    turn = frame * math.pi / 4
    for i in range(4):
        a = turn + i * math.pi / 2
        x, y = 10 + 8.5 * math.cos(a), 10 + 8.5 * math.sin(a)
        g.line(round(10 + 6.5 * math.cos(a)), round(10 + 6.5 * math.sin(a)), round(x), round(y), "Y")
    outline(g)
    return g


def popup_spikes(frame):
    """32 x 20 floor trap: a slotted plate, then spikes rising (0 hidden, 1
    warning tips, 2 out)."""
    g = Grid(32, 20)
    rise = (0, 4, 11)[frame]
    for i in range(4):
        x0 = 2 + i * 7
        if rise > 0:
            poly(g, [(x0, 14), (x0 + 6, 14), (x0 + 3, 14 - rise)], "g" if rise < 10 else "G")
            if rise >= 10:
                g.line(x0 + 2, 13, x0 + 3, 14 - rise + 1, "W")
    g.rect(0, 14, 31, 19, "G")
    g.rect(0, 14, 31, 15, "g")
    for i in range(4):
        g.rect(2 + i * 7, 16, 8 + i * 7, 16, "K")  # Slots.
    if frame == 1:
        g.put(15, 17, "R")
        g.put(16, 17, "R")
    outline(g)
    return g


def firebar(frame):
    """40 px rotating fire bar: a navy pivot and four flame links; frames
    turn 30 degrees."""
    g = Grid(40, 40)
    a = -math.pi / 2 + frame * math.pi / 6
    for i in range(1, 5):
        cx, cy = 20 + i * 4.3 * math.cos(a), 20 + i * 4.3 * math.sin(a)
        disc(g, cx, cy, 3.2, "O")
        disc(g, cx - 0.5, cy - 0.5, 1.6, "Y")
    disc(g, 20, 20, 4.5, "K")
    disc(g, 20, 20, 2.5, "G")
    outline(g)
    return g


HAZARDS = [
    ("saw", "톱니", saw, 4),
    ("laser_emitter", "레이저 발사기", laser_emitter, 2),
    ("laser_beam", "레이저 빛(가로 반복)", laser_beam, 2),
    ("spike_column", "가시 기둥", lambda f: spike_column(), 1),
    ("falling_rock", "떨어지는 돌(금 → 낙하)", falling_rock, 2),
    ("flame_jet", "불꽃 분사구", flame_jet, 3),
    ("spiked_ball", "가시 공", spiked_ball, 2),
    ("icicle", "고드름(흔들림)", icicle, 2),
    ("acid", "독 웅덩이(가로 반복)", acid, 2),
    ("crusher", "누르개(피스톤)", crusher, 2),
    ("electric_orb", "전기 구슬", electric_orb, 2),
    ("popup_spikes", "튀어나오는 가시(숨음 → 경고 → 나옴)", popup_spikes, 3),
    ("firebar", "회전 불꽃 막대", firebar, 3),
]


def main():
    os.makedirs(OUT, exist_ok=True)
    rows = []
    for key, label, make, frames in HAZARDS:
        grids = [make(f) for f in range(frames)]
        for f, g in enumerate(grids):
            g.image().save(os.path.join(OUT, key + ("_%d" % f if frames > 1 else "") + ".png"))
        rows.append((label, grids))
    scale = 6
    font_path = "C:/Windows/Fonts/malgunbd.ttf"
    font = ImageFont.truetype(font_path, 24) if os.path.exists(font_path) else ImageFont.load_default()
    # Flow layout: each hazard is a block (label + its frames), wrapped at WIDTH.
    width, gap = 1560, 56
    blocks = []
    for label, grids in rows:
        w = max(sum(g.w * scale + 16 for g in grids) - 16, 360)
        h = 40 + max(g.h for g in grids) * scale
        blocks.append((label, grids, w, h))
    placed, x, y, line_h = [], 40, 40, 0
    for block in blocks:
        if x + block[2] > width - 40 and x > 40:
            x, y, line_h = 40, y + line_h + gap, 0
        placed.append((block, x, y))
        x += block[2] + gap
        line_h = max(line_h, block[3])
    sheet = Image.new("RGB", (width, y + line_h + 40), (0xFC, 0xF0, 0xDD))
    draw = ImageDraw.Draw(sheet)
    for (label, grids, _w, _h), x0, y0 in placed:
        draw.text((x0, y0), "%s · %d프레임" % (label, len(grids)), fill=(0x21, 0x38, 0x4F), font=font)
        x = x0
        for g in grids:
            img = g.image().resize((g.w * scale, g.h * scale), Image.NEAREST)
            sheet.paste(img, (x, y0 + 40), img)
            x += g.w * scale + 16
    sheet.save(SHEET)
    print("ok", len(rows), "hazards")


if __name__ == "__main__":
    main()
