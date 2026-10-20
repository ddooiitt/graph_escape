"""R4-8 (2026-10-20, user decision): pictures for the fuse graph interaction
(a later feature) — the graph becomes a fuse and a flame runs along it. Rope,
burning and burnt pieces, the flame head, igniters and what reacts at the end
(bomb, powder keg, blast door). Drawing only; candidate rules are in
docs/r4_new_devices.md section 4.

python tools/pixel_icons/r4_fuse.py
  -> assets/sprites/r4_candidates/fuse/<name>[_<frame>].png (1x)
  -> assets/sprites/r4_candidates/fuse_sheet.png (6x, labelled)
"""
import math
import os

from r4_samples import Grid, ROOT
from r4_hazards import disc, poly
from r4_sheet import save_frames, sheet

OUT = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "fuse")
SHEET = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "fuse_sheet.png")


# ------------------------------------------------------------ line pieces
# 16 x 6 strips meant as a Line2D texture (texture_mode = TILE): the strip
# runs along the curve, so one piece = 16 px of fuse along the graph.

def rope():
    """Twisted brown cord: diagonal light / dark twists every 4 px."""
    g = Grid(16, 6)
    g.rect(0, 1, 15, 4, "B")
    for x in range(16):
        k = x % 4
        g.put(x, 1 + (k if k < 3 else 2), "E")
        g.put(x, 4 - (k if k < 3 else 2) // 2, "b")
    g.rect(0, 0, 15, 0, "K")
    g.rect(0, 5, 15, 5, "K")
    return g


def rope_burning(frame):
    """The few pieces right behind the flame: the cord glows (embers move)."""
    g = Grid(16, 6)
    g.rect(0, 1, 15, 4, "h")
    for x in range(16):
        if (x + frame * 2) % 5 in (0, 1):
            g.put(x, 2, "O")
            g.put(x, 3, "C")
        if (x + frame * 3) % 7 == 0:
            g.put(x, 2, "Y")
    g.rect(0, 0, 15, 0, "K")
    g.rect(0, 5, 15, 5, "K")
    return g


def rope_burnt():
    """Burnt mark (탄 자국): a thin black-grey ash line, a few grey flecks."""
    g = Grid(16, 6)
    g.rect(0, 2, 15, 3, "D")
    for x in (1, 6, 7, 12):
        g.put(x, 2, "G")
    for x in (3, 10, 14):
        g.put(x, 1, "G")
        g.put(x + 1, 4, "G")
    return g


def flame_head(frame):
    """16 px flame at the burning point (anchor = bottom centre (8, 13)):
    a flickering teardrop and sparks flying off; 4 frames."""
    g = Grid(16, 16)
    wob = (0, 1, 0, -1)[frame]
    tall = (8.5, 9.5, 8.0, 9.0)[frame]
    poly(g, [(3, 13), (13, 13), (12.5 + wob * 0.5, 8), (8 + wob, 13 - tall - 2), (3.5 + wob * 0.5, 8)], "O")
    poly(g, [(5, 13), (11, 13), (10.5, 9), (8 + wob, 13 - tall + 1), (5.5, 9)], "Y")
    poly(g, [(6.5, 13), (9.5, 13), (8 + wob * 0.5, 8.5)], "W")
    g.outline("K")
    g.rect(5, 13, 10, 14, "C")  # Glowing knot on the cord.
    sparks = [((2, 6), (13, 4), (12, 9)), ((3, 3), (14, 7), (1, 10)), ((13, 2), (2, 8), (11, 12)), ((4, 1), (14, 10), (2, 12))][frame]
    for x, y in sparks:
        g.put(x, y, "Y")
    g.put(sparks[0][0] + 1, sparks[0][1] + 1, "O")
    return g


def smoke(frame):
    """12 px puff left behind the flame: grows and thins out (3 frames)."""
    g = Grid(12, 12)
    r = (3.2, 4.0, 4.8)[frame]
    col = ("G", "g", "g")[frame]
    disc(g, 6, 7 - frame, r, col)
    disc(g, 4, 6 - frame, r * 0.6, "w" if frame < 2 else ".")
    if frame == 2:
        for x, y in ((3, 3), (8, 4), (6, 7), (2, 6), (9, 7)):
            g.put(x, y, ".")
    return g


def socket():
    """12 px brass ring where a fuse must end (like the tower terminal):
    a fuse passing within 0.25 grid units of it connects."""
    g = Grid(12, 12)
    disc(g, 6, 6, 5, "K")
    disc(g, 6, 6, 4, "Y")
    disc(g, 6, 6, 2.2, "y")
    disc(g, 6, 6, 1.2, "D")
    g.put(4, 3, "L")
    return g


# ------------------------------------------------------------ igniters

def plunger(frame):
    """32 x 32 plunger detonator: wooden box with a T handle; frame 1 pushed
    down with a spark at the wire socket."""
    g = Grid(32, 32)
    up = 0 if frame == 0 else 7
    g.rect(14, 4 + up, 17, 17, "G")  # Rod.
    g.rect(14, 4 + up, 14, 17, "g")
    g.rect(6, 2 + up, 25, 5 + up, "b")  # T handle.
    g.rect(6, 2 + up, 25, 2 + up, "B")
    g.rect(4, 16, 27, 29, "B")  # Box.
    g.rect(4, 16, 27, 17, "E")
    g.rect(4, 28, 27, 29, "b")
    for x in (10, 21):
        g.rect(x, 18, x, 27, "b")
    g.rect(8, 22, 23, 23, "R")  # Warning band.
    g.outline("K")
    g.stamp(socket().c, 26, 18)
    if frame == 1:
        for x, y in ((29, 17), (31, 19), (30, 15)):
            g.put(x, y, "Y")
        g.put(28, 16, "W")
    return g


def torch(frame):
    """16 x 32 wall torch: a fixed flame. A fuse graph passing through the
    flame (within 0.25 units) catches fire. 3 frames flicker."""
    g = Grid(16, 32)
    g.rect(6, 14, 9, 31, "b")
    g.rect(6, 14, 6, 31, "B")
    g.rect(4, 12, 11, 15, "G")
    g.rect(4, 12, 11, 12, "g")
    wob = (0, 1, -1)[frame]
    h = (9, 11, 10)[frame]
    poly(g, [(3, 12), (13, 12), (12 + wob * 0.5, 7), (8 + wob, 12 - h), (4 + wob * 0.5, 7)], "O")
    poly(g, [(5, 12), (11, 12), (10, 8), (8 + wob, 12 - h + 3), (6, 8)], "Y")
    poly(g, [(7, 12), (9, 12), (8 + wob * 0.5, 8)], "W")
    g.outline("K")
    return g


# ------------------------------------------------------------ at the end

def fuse_bomb(frame):
    """24 px round bomb with a socket on its cap; 0 waiting, 1 lit (spark on
    the cap), 2 about to blow (white flash)."""
    g = Grid(24, 24)
    body = "W" if frame == 2 else "p"
    disc(g, 12, 14, 9, body)
    if frame < 2:
        disc(g, 10, 12, 5, "V")
        disc(g, 9, 10, 2, "n")
        g.put(8, 9, "W")
    else:
        disc(g, 12, 14, 6, "l")
    g.rect(9, 3, 14, 5, "G")  # Cap.
    g.rect(9, 3, 14, 3, "g")
    g.outline("K")
    if frame >= 1:
        g.put(11, 1, "Y")
        g.put(13, 0, "O")
        g.put(10, 0, "Y")
        g.put(14, 2, "Y")
    return g


def powder_keg(frame):
    """24 x 28 powder keg: wooden barrel, two iron hoops, a red
    warning diamond, a brass fuse hole at the top; frame 1 flashes before it blows."""
    g = Grid(24, 28)
    for y in range(4, 27):
        bulge = 1.5 * math.sin(math.pi * (y - 4) / 22)
        x0, x1 = round(3 - bulge), round(20 + bulge)
        g.rect(x0, y, x1, y, "B")
        g.put(x0 + 1, y, "E")
        g.put(x1 - 1, y, "b")
    for x in range(4, 21, 4):
        g.rect(x, 5, x, 25, "b")
    for y in (7, 22):
        g.rect(2, y, 21, y + 1, "G")
        g.rect(2, y, 21, y, "g")
    poly(g, [(12, 10), (16, 14.5), (12, 19), (8, 14.5)], "W" if frame else "R")
    g.put(12, 14, "Y" if frame else "W")
    g.rect(8, 2, 15, 4, "b")
    g.outline("K")
    disc(g, 12, 2, 2.2, "Y")
    disc(g, 12, 2, 1, "D")
    if frame:
        for x, y in ((3, 2), (20, 1), (22, 6), (1, 7)):
            g.put(x, y, "Y")
    return g


def blast_door(frame):
    """32 x 48 blast door: 0 intact (stone, red X mark, socket at the foot),
    1 cracked (lit, cracks spread), 2 blown open (rubble at the sides)."""
    g = Grid(32, 48)
    if frame < 2:
        g.rect(2, 0, 29, 47, "G")
        for y in range(0, 48, 8):  # Stone courses.
            g.rect(2, y, 29, y, "K")
            off = 0 if (y // 8) % 2 == 0 else 7
            for x in range(2 + off, 30, 14):
                g.rect(x, y, x, y + 7, "K")
        g.rect(3, 1, 3, 46, "g")
        g.line(9, 14, 22, 30, "R", 2)
        g.line(22, 14, 9, 30, "R", 2)
        if frame == 1:
            for path in (((16, 22), (12, 8), (14, 2)), ((16, 22), (25, 12)), ((16, 22), (6, 38), (8, 46)), ((16, 22), (27, 40))):
                for (ax, ay), (bx, by) in zip(path, path[1:]):
                    g.line(ax, ay, bx, by, "D")
            disc(g, 16, 22, 2.5, "Y")
            g.put(16, 22, "W")
        g.rect(0, 0, 1, 47, "K")
        g.rect(30, 0, 31, 47, "K")
        g.stamp(socket().c, 10, 36)
    else:
        g.rect(0, 0, 1, 47, "K")
        g.rect(30, 0, 31, 47, "K")
        g.rect(2, 0, 5, 3, "G")  # Broken top lip.
        g.rect(26, 0, 29, 5, "G")
        g.rect(2, 0, 29, 0, "K")
        for cx, cy, r in ((6, 43, 4.5), (25, 42, 5.5), (13, 45, 3), (19, 46, 2.5), (4, 36, 2.5)):
            disc(g, cx, cy, r, "G")
            disc(g, cx - 1, cy - 1, r * 0.45, "g")
        for x, y in ((10, 40), (21, 36), (15, 41)):
            g.put(x, y, "D")
        g.outline("K")
    return g


def explosion(frame):
    """32 px blast: flash → fireball → smoke ring → last puffs (4 frames)."""
    g = Grid(32, 32)
    if frame == 0:
        pts = []
        for i in range(16):
            a = i * math.pi / 8
            r = 13 if i % 2 == 0 else 6
            pts.append((16 + r * math.cos(a), 16 + r * math.sin(a)))
        poly(g, pts, "Y")
        disc(g, 16, 16, 5, "W")
    elif frame == 1:
        disc(g, 16, 16, 13, "C")
        disc(g, 15, 15, 10, "O")
        disc(g, 14, 14, 6, "Y")
        disc(g, 13, 13, 2.5, "W")
        for a in range(0, 360, 45):
            t = math.radians(a + 20)
            g.put(round(16 + 15 * math.cos(t)), round(16 + 15 * math.sin(t)), "Y")
    elif frame == 2:
        for i in range(7):
            a = i * 2 * math.pi / 7
            disc(g, 16 + 9 * math.cos(a), 16 + 9 * math.sin(a), 5, "G")
            disc(g, 15 + 9 * math.cos(a), 15 + 9 * math.sin(a), 2.5, "g")
        disc(g, 16, 16, 6, "O")
        disc(g, 16, 16, 3, "Y")
    else:
        for i in range(5):
            a = i * 2 * math.pi / 5 + 0.3
            disc(g, 16 + 11 * math.cos(a), 16 + 11 * math.sin(a), 3.2, "g")
        for x, y in ((16, 16), (12, 19), (20, 12)):
            g.put(x, y, "G")
    if frame < 3:
        g.outline("K")
    return g


def fuse_preview(frame):
    """96 x 48 how it reads: plunger → sine fuse burning → keg. Frame 0
    halfway (burnt behind, flame, rope ahead), frame 1 at the keg (blast)."""
    g = Grid(96, 48)
    pts = []
    for x in range(14, 74):
        y = 30 + 7 * math.sin((x - 14) / 60 * 2 * math.pi)
        pts.append((x, y))
    burn_to = 44 if frame == 0 else 74
    for x, y in pts:
        if x < burn_to - 2:
            g.rect(x, round(y), x, round(y) + 1, "D")
        elif x < burn_to + 2:
            g.rect(x, round(y), x, round(y) + 1, "O")
        else:
            g.rect(x, round(y) - 1, x, round(y) + 1, "B")
            g.put(x, round(y) - 1, "E" if x % 3 == 0 else "B")
            g.put(x, round(y) + 1, "b")
    det = plunger(1)
    g.stamp(det.c, -14, 16)
    keg = powder_keg(frame)
    g.stamp(keg.c, 70, 20)
    if frame == 0:
        fy = round(30 + 7 * math.sin((44 - 14) / 60 * 2 * math.pi))
        g.stamp(flame_head(1).c, 44 - 8, fy - 11)
    else:
        g.stamp(explosion(1).c, 66, 10)
    return g


ENTRIES = [
    ("rope", "도화선 줄 조각 16 × 6", "Line2D 텍스처(TILE)로 그래프를 따라 반복. 지금 도화선 갈색(8a5a2b)과 같은 계열", [rope()]),
    ("rope_burning", "타는 중 조각 · 2프레임", "불꽃 바로 뒤 2~3조각만(불씨가 움직임)", [rope_burning(f) for f in range(2)]),
    ("rope_burnt", "탄 자국 조각", "다 탄 구간. 다시 불붙지 않음", [rope_burnt()]),
    ("flame_head", "타는 불꽃 · 4프레임", "그래프 위 타는 점. 기준점 = 아래 가운데(8, 13). 닿으면 위험 후보", [flame_head(f) for f in range(4)]),
    ("smoke", "연기 · 3프레임", "불꽃 뒤에 남는 연기, 커지며 사라짐", [smoke(f) for f in range(3)]),
    ("socket", "도화선 연결 고리", "도화선이 이 고리를 0.25칸 안에서 지나면 연결(전기 탑 단자와 같은 판정)", [socket()]),
    ("plunger", "점화 장치: 누르개 · 2프레임", "F로 눌러 점화. 오른쪽 고리에 이어진 도화선에 불", [plunger(f) for f in range(2)]),
    ("torch", "점화 장치: 횃불 · 3프레임", "늘 켜진 불. 도화선 그래프가 불꽃을 지나면 그 자리에서 불붙음", [torch(f) for f in range(3)]),
    ("fuse_bomb", "도화선 폭탄 · 3프레임", "대기 → 불붙음 → 번쩍(0.5초 뒤 폭발)", [fuse_bomb(f) for f in range(3)]),
    ("powder_keg", "폭약통 · 2프레임", "폭발 반경이 큼(금 간 벽·바위 부숨)", [powder_keg(f) for f in range(2)]),
    ("blast_door", "폭파 문 · 3프레임", "그대로 → 금 감(불이 닿음) → 무너져 열림(돌무더기)", [blast_door(f) for f in range(3)]),
    ("explosion", "폭발 · 4프레임", "번쩍 → 불덩이 → 연기 고리 → 남은 연기", [explosion(f) for f in range(4)]),
    ("fuse_preview", "맵 모습(미리보기) · 2장", "누르개 → 사인 곡선 도화선이 타 들어감 → 폭약통 폭발", [fuse_preview(f) for f in range(2)]),
]


def main():
    for key, _label, _idea, grids in ENTRIES:
        save_frames(OUT, key, grids)
    sheet(SHEET, [(label, idea, grids) for _k, label, idea, grids in ENTRIES], title="도화선 그래프 세트 (R4-8, 그림만 · 규칙 후보는 docs/r4_new_devices.md 4절)")
    print("ok", len(ENTRIES), "entries")


if __name__ == "__main__":
    main()
