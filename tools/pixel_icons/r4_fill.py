"""R4-11 (2026-10-20, user decision "fill the gaps if time is left"): 32 px
redraws of map pictures that had no R4 replacement yet — docs/r4_asset_mapping.md
section 4, priority 1 and 2. Each file uses the SAME NAME as the game file in
assets/sprites/world/ and the same aspect ratio, so applying it is a copy (the
game code sets the display size). Drawing only, not copied into the game.

python tools/pixel_icons/r4_fill.py
  -> assets/sprites/r4_candidates/fill/<world name>[_<frame>].png (1x)
  -> assets/sprites/r4_candidates/fill_sheet.png (now 16 px | new 32 px, 6x)
"""
import math
import os

from r4_samples import Grid, ROOT, coin, current, door
from r4_hazards import disc, poly
from r4_sheet import save_frames, sheet

OUT = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "fill")
SHEET = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "fill_sheet.png")


def recolor(g, table):
    out = Grid(g.w, g.h)
    for y in range(g.h):
        for x in range(g.w):
            out.c[y][x] = table.get(g.c[y][x], g.c[y][x])
    return out


# ------------------------------------------------------------ doors / coins

# The sample door leaf uses M (main), m (shade), n (light), Y/L/y knob.
DOOR_COLOURS = {
    "door_p1": {"M": "T", "m": "t", "n": "e"},
    "door_p2": {"M": "O", "m": "o", "n": "j"},
    "door_shared": {"M": "Y", "m": "y", "n": "L", "Y": "C", "L": "l", "y": "c"},
    "door_portal": {"M": "P", "m": "p", "n": "v"},
}


def team_door(name):
    g = recolor(door(), DOOR_COLOURS[name])
    if name == "door_portal":  # A ring on the upper panel: it leads elsewhere.
        for a in range(24):
            t = a * math.pi / 12
            g.put(round(15.5 + 4.2 * math.cos(t)), round(16 + 4.2 * math.sin(t)), "W")
        g.rect(15, 15, 16, 16, "W")
    if name == "door_shared":  # Two dots on the upper panel: both players.
        disc(g, 13, 16, 1.6, "K")
        disc(g, 18, 16, 1.6, "K")
    return g


# The sample coin uses 1 (rim), 2, 3, 4 (light), Y / y bands.
COIN_COLOURS = {
    "coin_p1": {"1": "a", "2": "d", "3": "e", "4": "f", "Y": "T", "y": "t"},
    "coin_p2": {"1": "h", "2": "i", "3": "j", "4": "k", "Y": "O", "y": "o"},
}


# ------------------------------------------------------------ items

def card(bg, band, band_dark):
    """Item card like the integral sample: navy rim, light face, bottom band."""
    g = Grid(32, 32)
    g.rect(2, 0, 29, 31, "K")
    g.rect(0, 2, 31, 29, "K")
    g.rect(1, 1, 30, 30, "K")
    g.rect(2, 2, 29, 29, bg)
    g.rect(2, 26, 29, 29, band)
    g.rect(2, 29, 29, 29, band_dark)
    return g


def item_derivative():
    """Derivative: a hump-shaped curve and its tangent touching at one point
    (dark coral line, the point ringed) on a coral card."""
    g = card("l", "C", "c")

    def f(x):
        return 21 - 12 * math.sin(math.pi * (x - 4) / 24.0)

    last = None
    for x in range(4, 29):
        y = round(f(x))
        if last is not None:
            g.line(last[0], last[1], x, y, "K", 2)
        last = (x, y)
    x0 = 9.0
    y0 = f(x0)
    m = -12 * math.pi / 24.0 * math.cos(math.pi * (x0 - 4) / 24.0)
    g.line(4, round(y0 + m * (4 - x0)) - 1, 16, round(y0 + m * (16 - x0)) - 1, "c", 2)
    disc(g, x0, y0 - 0.5, 2.6, "K")
    disc(g, x0, y0 - 0.5, 1.4, "W")
    return g


def item_gravity():
    """Gravity: a bold down arrow onto a ground line (yellow card)."""
    g = card("L", "Y", "y")
    g.rect(13, 4, 18, 13, "K")
    poly(g, [(7, 13), (25, 13), (16, 22.5)], "K")
    g.rect(14, 5, 15, 12, "y")  # Shade on the shaft's left.
    g.rect(6, 24, 26, 24, "K")
    for x, y in ((8, 6), (23, 8), (9, 17)):
        g.put(x, y, "y")
        g.put(x, y + 1, "y")
    return g


# ------------------------------------------------------------ adventure

def flag(frame):
    """32 px checkpoint flag: yellow-lit pole, coral cloth that waves
    (2 frames), stone foot. Grey-tinted in the game until it is lit."""
    g = Grid(32, 32)
    g.rect(5, 2, 7, 27, "Y")
    g.rect(5, 2, 5, 27, "L")
    g.rect(7, 2, 7, 27, "y")
    disc(g, 6, 2, 2, "Y")
    wave = (0, 1)[frame]
    for x in range(8, 28):
        dy = round(1.5 * math.sin((x - 8) / 6.0 + wave * math.pi))
        top = 4 + dy + (x - 8) // 5
        bottom = 17 + dy - (x - 8) // 5
        if top > bottom:
            continue
        g.rect(x, top, x, bottom, "C")
        g.put(x, bottom, "c")
        if x < 12:
            g.put(x, top, "l")
    g.rect(10, 8 + wave, 11, 9 + wave, "W")
    g.rect(2, 27, 10, 29, "G")
    g.rect(2, 27, 10, 27, "g")
    g.outline("K")
    return g


def lever(on):
    """32 px lever: wooden base, metal stick, mint knob (on, leaning right) or
    coral knob (off, leaning left) — same layout as the 16 px pair."""
    g = Grid(32, 32)
    pivot = (16, 23)
    tip = (24, 7) if on else (8, 7)
    g.line(pivot[0] - 1, pivot[1], tip[0] - 1, tip[1], "G", 3)
    g.line(pivot[0] - 1, pivot[1], tip[0] - 1, tip[1], "g")
    disc(g, tip[0], tip[1], 4, "M" if on else "C")
    disc(g, tip[0] - 1, tip[1] - 1, 1.5, "n" if on else "l")
    g.rect(5, 23, 26, 26, "B")
    g.rect(5, 23, 26, 23, "E")
    g.rect(5, 26, 26, 26, "b")
    g.rect(14, 21, 18, 23, "b")
    g.outline("K")
    return g


def box():
    """32 px wooden crate: light top rim, X brace, nail heads."""
    g = Grid(32, 32)
    g.rect(1, 1, 30, 30, "B")
    g.rect(1, 1, 30, 3, "E")
    g.rect(1, 28, 30, 30, "b")
    g.rect(1, 1, 3, 30, "E")
    g.rect(28, 1, 30, 30, "b")
    for i in range(4, 28):
        g.rect(i, i, i + 1, i, "b")
        g.rect(31 - i - 1, i, 31 - i, i, "b")
    for x, y in ((5, 5), (25, 5), (5, 25), (25, 25)):
        g.put(x, y, "G")
    g.outline("K")
    for x in range(32):
        g.put(x, 0, "K")
        g.put(x, 31, "K")
    for y in range(32):
        g.put(0, y, "K")
        g.put(31, y, "K")
    return g


def ball():
    """32 px coral ball: shaded lower-right, a light spot upper-left and a
    curved seam so the roll reads."""
    g = Grid(32, 32)
    disc(g, 16, 16, 13, "C")
    for y in range(32):
        for x in range(32):
            d = math.hypot(x + 0.5 - 16, y + 0.5 - 16)
            if d <= 13 and (x - 16) + (y - 16) > 9:
                g.put(x, y, "c")
    disc(g, 11, 10, 3.5, "l")
    g.put(10, 9, "W")
    g.put(11, 9, "W")
    for t in range(-10, 11):  # Seam: a curve across the ball.
        x = 16 + t
        y = round(18 + (t / 10.0) ** 2 * -5)
        if math.hypot(x + 0.5 - 16, y + 0.5 - 16) <= 12:
            g.put(x, y, "c" if x < 22 else "r")
    g.outline("K")
    return g


ENTRIES = [
    ("item_derivative", "미분 아이템", "곡선 + 한 점의 접선(기울기 삼각형). 적분 견본과 같은 카드", [item_derivative()]),
    ("item_gravity", "중력 아이템", "굵은 아래 화살표 + 바닥 선", [item_gravity()]),
    ("door_p1", "P1 문 32 × 48", "출구 문 견본 모양, 청록", [team_door("door_p1")]),
    ("door_p2", "P2 문 32 × 48", "주황", [team_door("door_p2")]),
    ("door_shared", "공용 문 32 × 48", "노랑, 두 사람 점 두 개", [team_door("door_shared")]),
    ("door_portal", "연결 문 32 × 48", "보라, 다른 곳으로 이어지는 고리", [team_door("door_portal")]),
    ("coin_p1", "P1 코인", "코인 견본 모양, 청록(멀티 퍼즐 코인 교체용)", [recolor(coin(), COIN_COLOURS["coin_p1"])]),
    ("coin_p2", "P2 코인", "주황", [recolor(coin(), COIN_COLOURS["coin_p2"])]),
    ("flag", "깃발 · 2프레임", "펄럭임. 게임은 켜지기 전 회색으로 물들임", [flag(f) for f in range(2)]),
    ("lever_on", "레버 켜짐", "민트 손잡이, 오른쪽", [lever(True)]),
    ("lever_off", "레버 꺼짐", "산호 손잡이, 왼쪽", [lever(False)]),
    ("box", "상자", "나무 상자, X 버팀목", [box()]),
    ("ball", "공", "산호 공, 굴러가는 게 보이게 이음선", [ball()]),
]


def main():
    for key, _label, _idea, grids in ENTRIES:
        save_frames(OUT, key, grids)
    flag(0).image().save(os.path.join(OUT, "flag.png"))  # Still picture for ART.sprite("flag").
    rows = []
    for key, label, idea, grids in ENTRIES:
        rows.append((label + " · 지금 16 | 새 32", idea, [current(key)] + grids))
    sheet(SHEET, rows, title="빈 칸 채우기 (R4-11): 지금 16 px → 새 32 px, 파일 이름 = 게임 파일 이름")
    print("ok", len(ENTRIES), "pictures")


if __name__ == "__main__":
    main()
