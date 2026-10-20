"""R4-11 (2026-10-20, user decision "fill the gaps if time is left"): 32 px
redraws of map pictures that had no R4 replacement yet — docs/r4_asset_mapping.md
section 4, priority 1 to 3 (not the electric tower: ART.tower sizes its
parts from 16 px art). World 2 / 3 blocks are also saved as tile_w2 / tile_w3. Each file uses the SAME NAME as the game file in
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
from r4_sets import block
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


# ------------------------------------------------------------ priority 3

def arrow():
    """32 px arrow pointing right: brown shaft, metal head, white fletching."""
    g = Grid(32, 32)
    g.rect(5, 15, 22, 16, "B")
    g.rect(5, 16, 22, 16, "b")
    poly(g, [(21, 10), (31.5, 15.5), (21, 21)], "G")
    poly(g, [(21, 10), (31.5, 15.5), (21, 15.5)], "g")
    poly(g, [(1, 10), (8, 14.5), (5, 14.5)], "W")
    poly(g, [(1, 21), (8, 16.5), (5, 16.5)], "W")
    g.put(2, 11, "l")
    g.put(2, 20, "l")
    g.outline("K")
    return g


def launcher():
    """32 px wall launcher: metal block, a nozzle to the right with a coral
    rim and the arrow's tip inside, a small red lamp."""
    g = Grid(32, 32)
    g.rect(1, 6, 20, 26, "G")
    g.rect(1, 6, 20, 8, "g")
    g.rect(1, 24, 20, 26, "K")
    for y in (12, 18):
        g.rect(3, y, 16, y, "K")
    g.rect(20, 12, 28, 19, "K")
    g.rect(21, 13, 28, 18, "G")
    g.rect(28, 12, 30, 19, "C")
    g.rect(28, 12, 30, 12, "l")
    g.rect(22, 15, 29, 16, "b")
    disc(g, 6, 15, 1.8, "R")
    g.put(5, 14, "W")
    g.outline("K")
    return g


def dial():
    """32 px dial with its post below (as now): cream face, tick marks, a
    coral pointer; the game draws its moving pointer on top."""
    g = Grid(32, 32)
    g.rect(14, 22, 17, 31, "K")
    disc(g, 16, 12, 11.5, "E")
    disc(g, 16, 12, 9, "w")
    for k in range(8):
        a = k * math.pi / 4
        g.put(round(16 + 7.5 * math.cos(a)), round(12 + 7.5 * math.sin(a)), "K")
    g.line(16, 12, 21, 7, "C", 2)
    disc(g, 16, 12, 1.6, "K")
    g.put(12, 4, "W")
    g.outline("K")
    return g


def repair():
    """32 px repair device: teal screen on a post with a mint bar on top and
    a white graph whose gap is being mended (a spark in the gap)."""
    g = Grid(32, 32)
    g.rect(14, 24, 17, 31, "K")
    g.rect(2, 3, 29, 24, "T")
    g.rect(2, 3, 29, 6, "M")
    g.rect(2, 22, 29, 24, "t")
    for path in (((5, 19), (10, 15), (14, 16)), ((18, 12), (22, 9), (26, 10))):
        for (ax, ay), (bx, by) in zip(path, path[1:]):
            g.line(ax, ay, bx, by, "W", 2)
    g.put(16, 13, "Y")
    g.put(15, 14, "L")
    g.put(17, 12, "L")
    g.outline("K")
    return g


def bomb(frame):
    """32 px bomb: navy ball with a grey shine, cord to the upper right; the
    spark grows on frame 1."""
    g = Grid(32, 32)
    disc(g, 14, 19, 10.5, "K")
    disc(g, 10, 15, 3.2, "G")
    disc(g, 9, 14, 1.4, "g")
    g.rect(18, 7, 22, 10, "K")
    g.line(21, 7, 25, 3, "b", 2)
    if frame == 0:
        disc(g, 27, 2, 1.8, "C")
        g.put(27, 2, "Y")
    else:
        disc(g, 27, 2, 2.6, "O")
        g.put(27, 2, "W")
        for x, y in ((30, 0), (31, 4), (24, 0), (29, 6)):
            g.put(x, y, "Y")
    return g


def cannon_stand():
    """32 px cannon carriage: wooden wedge, a wheel, metal socket on top."""
    g = Grid(32, 32)
    poly(g, [(4, 28), (28, 28), (24, 14), (8, 14)], "B")
    g.rect(8, 14, 24, 15, "E")
    g.rect(11, 9, 20, 14, "G")
    g.rect(11, 9, 20, 10, "g")
    disc(g, 16, 22, 4.5, "b")
    disc(g, 16, 22, 3.2, "h")
    disc(g, 16, 22, 1.5, "G")
    g.rect(4, 27, 28, 28, "b")
    g.outline("K")
    return g


def cannon_barrel():
    """32 x 16 barrel pointing right: metal tube, light top, dark mouth."""
    g = Grid(32, 16)
    g.rect(1, 3, 26, 12, "G")
    g.rect(1, 3, 26, 5, "g")
    g.rect(1, 11, 26, 12, "K")
    g.rect(26, 1, 30, 14, "G")
    g.rect(26, 1, 30, 2, "g")
    g.rect(28, 5, 30, 10, "D")
    g.outline("K")
    return g


def launcher_pad():
    """32 x 16 bomb launcher pad: metal base, coral cup on top."""
    g = Grid(32, 16)
    g.rect(8, 1, 23, 5, "C")
    g.rect(8, 1, 23, 1, "l")
    g.rect(10, 4, 21, 5, "c")
    g.rect(1, 6, 30, 14, "G")
    g.rect(1, 6, 30, 7, "g")
    for x in (6, 16, 25):
        g.put(x, 11, "K")
    g.outline("K")
    return g


def clone_button():
    """32 x 48 clone button on a post (same layout as the 16 x 24 one)."""
    g = Grid(32, 48)
    g.rect(14, 24, 17, 47, "K")
    g.rect(6, 2, 25, 23, "G")
    g.rect(6, 2, 25, 4, "g")
    disc(g, 16, 13, 6.5, "C")
    disc(g, 14, 11, 2.2, "l")
    g.put(13, 10, "W")
    g.outline("K")
    return g


def clone_booth(frame):
    """32 x 48 clone booth: navy frame, mint caps, light glass, a white scan
    line that moves up over the 3 frames."""
    g = Grid(32, 48)
    g.rect(2, 2, 29, 47, "K")
    g.rect(5, 8, 26, 41, "n")
    g.rect(5, 5, 26, 7, "M")
    g.rect(5, 42, 26, 47, "M")
    g.rect(5, 42, 26, 42, "m")
    scan = (34, 23, 12)[frame]
    g.rect(6, scan, 25, scan, "W")
    g.rect(6, scan + 1, 25, scan + 1, "f")
    g.rect(6, 9, 6, 40, "W")
    g.rect(0, 0, 31, 1, "K")
    return g


def tile_ledge(theme):
    """48 x 10 thin ledge for World 2 (metal girder) / World 3 (stone slab):
    16 px caps and a 16 px middle that repeats, like tile_w1_ledge."""
    g = Grid(48, 10)
    mid = Grid(16, 10)
    if theme == "w2":
        mid.rect(0, 0, 15, 9, "G")
        mid.rect(0, 1, 15, 2, "Y")
        for x in range(16):
            if (x // 4) % 2 == 0:
                mid.put(x, 2, "K")
        mid.rect(0, 3, 15, 3, "K")
        mid.put(4, 6, "W")
        mid.put(12, 6, "W")
        mid.rect(0, 8, 15, 8, "K")
    else:
        mid.rect(0, 0, 15, 9, "g")
        mid.rect(0, 1, 15, 2, "W")
        mid.rect(0, 3, 15, 3, "G")
        mid.rect(15, 4, 15, 8, "G")
        mid.put(5, 6, "G")
        mid.put(10, 5, "G")
        mid.rect(0, 8, 15, 8, "b")
        for x in (3, 9):
            mid.put(x, 1, "m")  # Moss on the old stone.
        mid.put(4, 1, "M")
    for y in range(10):
        for x in range(48):
            g.c[y][x] = mid.c[y][x % 16]
    g.rect(0, 0, 47, 0, "K")
    g.rect(0, 9, 47, 9, "K")
    for y in range(10):
        g.put(0, y, "K")
        g.put(47, y, "K")
    for (x, y, ox, oy) in ((0, 0, 1, 1), (47, 0, 46, 1), (0, 9, 1, 8), (47, 9, 46, 8)):
        g.put(x, y, ".")
        g.put(ox, oy, "K")
    return g


ENTRIES_3 = [
    ("arrow", "화살", "오른쪽을 가리킴(게임이 돌림)", [arrow()]),
    ("launcher", "화살 발사기", "벽에 붙는 상자 + 오른쪽 구멍", [launcher()]),
    ("dial", "다이얼", "얼굴 + 아래 기둥. 움직이는 바늘은 게임이 위에 그림", [dial()]),
    ("repair", "수리 장치", "화면 속 끊긴 그래프를 잇는 불꽃", [repair()]),
    ("bomb", "폭탄 · 2프레임", "심지 불꽃이 커짐(bomb_0·bomb_1)", [bomb(f) for f in range(2)]),
    ("cannon_stand", "대포 받침", "나무 받침 + 바퀴", [cannon_stand()]),
    ("cannon_barrel", "대포 포신 32 × 16", "오른쪽이 포구(게임이 돌림)", [cannon_barrel()]),
    ("launcher_pad", "폭탄 발사대 32 × 16", "쇠 받침 + 산호 컵", [launcher_pad()]),
    ("clone_button", "분신 버튼 32 × 48", "기둥 위 버튼", [clone_button()]),
    ("clone_booth", "분신 칸 32 × 48 · 3프레임", "흰 훑는 줄이 위로", [clone_booth(f) for f in range(3)]),
    ("tile_w2_ledge", "월드 2 얇은 발판 48 × 10", "금속 들보, 노랑 줄무늬(월드 2 블록과 짝)", [tile_ledge("w2")]),
    ("tile_w3_ledge", "월드 3 얇은 발판 48 × 10", "돌 판 + 이끼(월드 3 블록과 짝)", [tile_ledge("w3")]),
]


def main():
    for key, _label, _idea, grids in ENTRIES + ENTRIES_3:
        save_frames(OUT, key, grids)
    flag(0).image().save(os.path.join(OUT, "flag.png"))  # Still picture for ART.sprite("flag").
    # World 2 / 3 blocks under the names _dress_tiles loads (tile_<theme>.png).
    for theme, name in (("metal", "tile_w2"), ("stone", "tile_w3")):
        block(theme)[0].image().save(os.path.join(OUT, name + ".png"))
    rows = []
    for key, label, idea, grids in ENTRIES:
        rows.append((label + " · 지금 16 | 새 32", idea, [current(key)] + grids))
    for key, label, idea, grids in ENTRIES_3:
        if key.startswith("tile_"):
            rows.append((label + " (새로)", idea, grids))
        else:
            now = current(key + "_0" if key in ("bomb", "clone_booth") else key)
            rows.append((label + " · 지금 | 새", idea, [now] + grids))
    sheet(SHEET, rows, title="빈 칸 채우기 (R4-11): 지금 16 px → 새 32 px, 파일 이름 = 게임 파일 이름")
    print("ok", len(ENTRIES) + len(ENTRIES_3), "pictures")


if __name__ == "__main__":
    main()
