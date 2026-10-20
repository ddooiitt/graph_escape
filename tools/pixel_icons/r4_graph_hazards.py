"""R4-7 (2026-10-20, user decision): hazards with a maths / graph feel — drawing
only, not wired into the game. Each entry carries a one-line idea of how it
could work (candidate only). Palette = icons.json.

python tools/pixel_icons/r4_graph_hazards.py
  -> assets/sprites/r4_candidates/graph_hazards/<name>[_<frame>].png (1x)
  -> assets/sprites/r4_candidates/graph_hazards_sheet.png (6x, labelled)
"""
import math
import os

from r4_samples import Grid, ROOT
from r4_hazards import disc, poly
from r4_sheet import save_frames, sheet, text

OUT = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "graph_hazards")
SHEET = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "graph_hazards_sheet.png")


# ------------------------------------------------------------ curve saw

def curve_saw(frame):
    """24 px saw that rides a function curve: purple teeth (graph colour),
    a hub with a tiny parabola; frames turn 22.5 degrees."""
    g = Grid(24, 24)
    turn = frame * math.pi / 8
    pts = []
    for i in range(16):
        a = turn + i * math.pi / 8
        r = 11 if i % 2 == 0 else 7.5
        pts.append((12 + r * math.cos(a), 12 + r * math.sin(a)))
    poly(g, pts, "P")
    disc(g, 12, 12, 6.8, "v")
    disc(g, 12, 12, 5.6, "g")
    for x in range(9, 16):  # A parabola on the hub.
        y = round(15 - ((x - 12) ** 2) * 0.55)
        g.put(x, y, "p")
    disc(g, 12, 12, 1.2, "K")
    for i in range(16):
        a = turn + i * math.pi / 8
        if i % 2 == 0 and math.cos(a - math.pi * 1.25) > 0.5:
            g.put(round(12 + 9 * math.cos(a)), round(12 + 9 * math.sin(a)), "W")
    g.outline("K")
    return g


def curve_rail_dot():
    """8 px rail dot: the game stamps one every 12 px along f(x)."""
    g = Grid(8, 8)
    disc(g, 4, 4, 2.6, "P")
    g.put(3, 3, "W")
    g.outline("K")
    return g


def curve_saw_preview():
    """96 x 48 how it reads on a map: dotted parabola rail + the saw on it."""
    g = Grid(96, 48)
    rail = curve_rail_dot()
    pts = []
    for x in range(4, 92, 12):
        t = (x - 48) / 44.0
        pts.append((x, round(8 + t * t * 30)))
    for x, y in pts:
        g.stamp(rail.c, x - 4, y - 4)
    saw = curve_saw(1)
    g.stamp(saw.c, 64 - 12, round(8 + ((64 - 48) / 44.0) ** 2 * 30) - 12)
    return g


# ------------------------------------------------------------ asymptote wall

def asymptote_wall(frame):
    """16 x 48 vertical piece (repeats every 8 px up/down): a red dashed line
    x = a with push chevrons on both sides; frame 1 shifts the dashes."""
    g = Grid(16, 48)
    shift = 4 * frame
    for y in range(48):
        if (y + shift) % 8 < 5:
            g.rect(7, y, 8, y, "R")
            g.put(6, y, "l")
            g.put(9, y, "l")
    for y0 in range(2 + shift, 48, 8):  # Chevrons pointing away (it pushes).
        for k in range(3):
            g.put(3 - k + 1, y0 + k, "l")
            g.put(3 - k + 1, y0 + 4 - k, "l")
            g.put(11 + k, y0 + k, "l")
            g.put(11 + k, y0 + 4 - k, "l")
    return g


def asymptote_cap():
    """16 x 12 cap at the ends of the wall with its equation (here x = 2)."""
    g = Grid(16, 12)
    g.rect(0, 0, 15, 11, "K")
    g.rect(1, 1, 14, 10, "w")
    text(g, "x=2", 2, 3, "R")
    return g


# ------------------------------------------------------------ sine spikes

def sine_spikes(frame):
    """48 x 18 strip (repeats sideways, one full period = 48 px): six
    spikes whose height follows sin; 4 frames move the wave a quarter on."""
    g = Grid(48, 18)
    phase = frame * math.pi / 2
    for i in range(6):
        h = 4 + 4.5 * (1 + math.sin(2 * math.pi * i / 6 - phase))
        x0 = i * 8
        base = 14
        poly(g, [(x0, base), (x0 + 8, base), (x0 + 4, base - h)], "R")
        for y in range(base):
            for x in (x0 + 2, x0 + 3):
                if g.get(x, y) == "R" and g.get(x - 1, y) != "R":
                    g.put(x, y, "l")  # Light on the left face.
    g.outline("K")
    g.rect(0, 14, 47, 17, "G")
    g.rect(0, 14, 47, 14, "g")
    for x in range(0, 48, 8):  # Bolts on the base.
        g.put(x + 4, 16, "K")
    return g


# ------------------------------------------------------------ grid laser

def grid_node(frame):
    """16 px node where grid lasers cross: navy plate with a crosshair; the
    centre lights up when its lines are on (frame 1)."""
    g = Grid(16, 16)
    g.rect(1, 1, 14, 14, "K")
    g.rect(2, 2, 13, 13, "G")
    g.rect(2, 2, 13, 2, "g")
    g.rect(7, 3, 8, 12, "K")
    g.rect(3, 7, 12, 8, "K")
    g.rect(6, 6, 9, 9, "R" if frame == 1 else "a")
    if frame == 1:
        g.put(6, 6, "W")
    return g


def grid_beam(frame):
    """16 x 8 horizontal beam piece on a grid line: 0 off (dotted guide),
    1 warning (thin pink), 2 on (red glow + white core). Rotate for x = n."""
    g = Grid(16, 8)
    if frame == 0:
        for x in range(0, 16, 4):
            g.put(x + 1, 3, "G")
            g.put(x + 2, 3, "G")
    elif frame == 1:
        g.rect(0, 3, 15, 4, "l")
        for x in (3, 11):
            g.put(x, 2, "l")
    else:
        g.rect(0, 1, 15, 6, "R")
        g.rect(0, 3, 15, 4, "W")
        for x in (2, 9, 13):
            g.put(x, 0, "l")
            g.put(x + 1, 7, "l")
    return g


def grid_laser_preview(frame):
    """64 x 48: lines y = 1 and x = 2 on while the others wait (tick labels)."""
    g = Grid(64, 48)
    for gy in (8, 24, 40):
        for x in range(0, 64, 16):
            on = (gy == 24 and frame == 1)
            g.stamp(grid_beam(2 if on else (1 if gy == 24 else 0)).c, x, gy - 4)
    for gx in (8, 40):
        for y in range(0, 48, 16):
            beam = grid_beam(2 if (gx == 40 and frame == 1) else 0)
            rows = ["".join(beam.c[7 - x][yy] for x in range(8)) for yy in range(16)]
            g.stamp(rows, gx - 4, y)
    for gx in (8, 40):
        for gy in (8, 24, 40):
            g.stamp(grid_node(1 if frame == 1 and (gx == 40 or gy == 24) else 0).c, gx - 8, gy - 8)
    return g


# ------------------------------------------------------------ rose spinner

def rose_spinner(frame):
    """32 px three-petal rose r = cos(3 theta) blade, spins 40 degrees per
    frame (the shape repeats every 120)."""
    g = Grid(32, 32)
    turn = frame * math.radians(40)
    for y in range(32):
        for x in range(32):
            dx, dy = x + 0.5 - 16, y + 0.5 - 16
            r = math.hypot(dx, dy)
            th = math.atan2(dy, dx) - turn
            petal = max(math.cos(3 * th), 0) * 14.5
            if r <= petal:
                g.put(x, y, "P" if r > petal - 2.2 else "v")
    for k in range(3):  # Blade edge highlight on each petal's leading side.
        a = turn + k * 2 * math.pi / 3 + 0.18
        for rr in range(5, 12):
            g.put(round(16 + rr * math.cos(a)), round(16 + rr * math.sin(a)), "W")
    disc(g, 16, 16, 3.5, "K")
    disc(g, 16, 16, 1.6, "Y")
    g.outline("K")
    return g


# ------------------------------------------------------------ area flood

def area_fill():
    """16 px fill tile (repeats both ways): textbook hatching for 'the area
    under the curve' — purple with diagonal stripes."""
    g = Grid(16, 16)
    g.rect(0, 0, 15, 15, "p")
    for y in range(16):
        for x in range(16):
            if (x + y) % 6 in (0, 1):
                g.put(x, y, "P")
    return g


def area_surface(frame):
    """16 x 8 top edge of the rising area (repeats sideways), 2 frames."""
    g = Grid(16, 8)
    for x in range(16):
        top = 3 + round(1.5 * math.sin(2 * math.pi * (x / 16.0) + frame * math.pi))
        for y in range(top, 8):
            g.put(x, y, "p" if (x + y) % 6 > 1 else "P")
        g.put(x, top, "v")
        g.put(x, top - 1, "K")
    g.put(4 + frame * 6, 5, "W")
    return g


def area_flood_preview():
    """64 x 40: the area under a curve filled up to the line."""
    g = Grid(64, 40)
    fill = area_fill()
    for x in range(64):
        top = round(30 - 22 * math.sin(math.pi * x / 64))
        for y in range(top, 40):
            g.put(x, y, fill.c[y % 16][x % 16])
        g.put(x, top, "v")
        g.put(x, top - 1, "K")
    g.rect(0, 39, 63, 39, "K")
    return g


# ------------------------------------------------------------ open-dot floor

def dot_closed():
    """12 px closed dot ● — the graph includes this end: safe to stand on."""
    g = Grid(12, 12)
    disc(g, 6, 6, 5, "K")
    disc(g, 6, 6, 3.6, "T")
    g.put(4, 4, "W")
    return g


def dot_open(frame):
    """12 px open dot ○ — the graph skips this point: you fall through.
    Frame 1 blinks red as a warning."""
    g = Grid(12, 12)
    disc(g, 6, 6, 5, "K")
    disc(g, 6, 6, 3.6, "w" if frame == 0 else "l")
    disc(g, 6, 6, 1.6, "." if frame == 0 else "R")
    return g


def jump_floor():
    """56 x 12 piece of a graph floor (teal line) from a ● to a ○."""
    g = Grid(56, 12)
    g.rect(6, 4, 49, 7, "T")
    g.rect(6, 4, 49, 4, "e")
    g.rect(6, 7, 49, 7, "t")
    g.rect(6, 3, 49, 3, "K")
    g.rect(6, 8, 49, 8, "K")
    g.stamp(dot_closed().c, 0, 0)
    g.stamp(dot_open(0).c, 44, 0)
    disc(g, 50, 6, 1.6, ".")
    return g


# ------------------------------------------------------------ slope arrow

def slope_arrow(frame):
    """24 x 16 arrow fired along the tangent (slope 1/2 here): orange shaft,
    navy head, coral fletching; a faint rise/run triangle shows the slope it
    follows. Frame 1 adds a motion trail."""
    g = Grid(24, 16)
    g.line(1, 15, 9, 15, "G")  # Rise / run under the tail.
    g.line(9, 11, 9, 15, "G")
    g.line(5, 12, 15, 7, "O")
    g.line(5, 13, 15, 8, "o")
    poly(g, [(23.6, 2.6), (14.6, 4.0), (17.4, 9.4)], "K")
    g.put(19, 5, "G")
    g.line(3, 10, 5, 14, "C")  # Fletching.
    g.line(5, 9, 7, 13, "C")
    if frame == 1:
        for x in (0, 2):
            g.put(x, 12 + x // 2, "l")
    return g


# ------------------------------------------------------------ |x| jaw

def abs_jaw(frame):
    """32 x 24 V-shaped jaw y = a|x|: two blades that close from open (0) to
    shut (2) — a grows each frame."""
    g = Grid(32, 24)
    slope = (0.35, 0.9, 2.4)[frame]
    for x in range(32):
        dx = abs(x + 0.5 - 16)
        y = 21 - dx * slope
        if y < 1:
            continue
        for t in range(3):
            g.put(x, round(y) - t, "G" if t else "W")
        g.put(x, round(y) - 3, "g")
    # Teeth on the inner edge.
    for x in range(2, 30, 4):
        dx = abs(x + 0.5 - 16)
        y = round(21 - dx * slope)
        if 2 < y < 22:
            g.put(x, y - 4, "R")
    disc(g, 16, 21, 2.5, "K")
    disc(g, 16, 21, 1, "Y")
    g.outline("K")
    return g


ENTRIES = [
    ("curve_saw", "함수 곡선 톱니 · 4프레임", "f(x) 곡선 레일(점 8 px, 12 px 간격)을 따라 왕복. 레일 식이 장치 위에 보임", [curve_saw(f) for f in range(4)]),
    ("curve_rail_dot", "곡선 레일 점", "게임이 f(x)를 따라 12 px마다 찍음", [curve_rail_dot()]),
    ("curve_saw_preview", "함수 곡선 톱니 · 맵 모습", "포물선 레일 위 톱니(미리보기, 게임에선 조립)", [curve_saw_preview()]),
    ("asymptote_wall", "점근선 벽 x = a · 2프레임", "가까이 갈수록 밀려 절대 못 넘음. 그래프는 이 줄을 지나지 못하게 그려야 함", [asymptote_wall(f) for f in range(2)]),
    ("asymptote_cap", "점근선 벽 끝 표지", "벽 위·아래 끝에 한 번", [asymptote_cap()]),
    ("sine_spikes", "사인파 가시 · 4프레임", "가시 높이가 sin 물결로 출렁(한 주기 48 px). 낮은 곳을 노려 지나감", [sine_spikes(f) for f in range(4)]),
    ("grid_beam", "좌표 격자 레이저 빛 · 꺼짐/경고/켜짐", "정수 좌표 줄(y = n, x = n)이 차례로 켜짐. 세로는 90° 회전", [grid_beam(f) for f in range(3)]),
    ("grid_node", "격자 교점", "줄이 켜지면 가운데가 빨강", [grid_node(f) for f in range(2)]),
    ("grid_laser_preview", "좌표 격자 레이저 · 맵 모습", "y = 1, x = 2 줄이 켜진 순간(미리보기)", [grid_laser_preview(f) for f in range(2)]),
    ("rose_spinner", "장미 곡선 칼날 r = cos 3θ · 3프레임", "세 잎 칼날이 축을 두고 회전(40°씩, 120°마다 같은 모양)", [rose_spinner(f) for f in range(3)]),
    ("area_fill", "넓이 물 채움 칸", "그래프 아래 넓이만큼 보라 빗금 물이 차오름(가로·세로 반복)", [area_fill()]),
    ("area_surface", "넓이 물 표면 · 2프레임", "채움 위 물결(가로 반복)", [area_surface(f) for f in range(2)]),
    ("area_flood_preview", "넓이 물 · 맵 모습", "곡선 아래까지 찬 모습(미리보기)", [area_flood_preview()]),
    ("dot_closed", "닫힌 점 ●", "그래프가 그 점을 포함 — 밟을 수 있음", [dot_closed()]),
    ("dot_open", "열린 점 ○ · 2프레임", "그 점만 비어 있음 — 밟으면 떨어짐(1프레임 경고)", [dot_open(f) for f in range(2)]),
    ("jump_floor", "불연속 발판 ●──○", "구간 그래프 발판: 왼쪽 끝은 안전, 오른쪽 끝은 구멍", [jump_floor()]),
    ("slope_arrow", "기울기 화살 · 2프레임", "발사대가 그 자리 그래프의 접선 기울기 방향으로 쏨", [slope_arrow(f) for f in range(2)]),
    ("abs_jaw", "절댓값 집게 y = a|x| · 3프레임", "a가 커지며 V자 날이 닫힘. 꼭짓점 아래에 서 있으면 위험", [abs_jaw(f) for f in range(3)]),
]


def main():
    for key, _label, _idea, grids in ENTRIES:
        save_frames(OUT, key, grids)
    sheet(SHEET, [(label, idea, grids) for _k, label, idea, grids in ENTRIES], title="그래프·수학 장애물 후보 (R4-7, 그림만)")
    print("ok", len(ENTRIES), "entries")


if __name__ == "__main__":
    main()
