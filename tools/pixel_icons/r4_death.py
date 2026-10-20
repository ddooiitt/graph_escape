"""R4-9 (2026-10-20, user decision): player death pictures for the cube body
(the user keeps the cube for now; skins come after the thesis). Two deaths:
electric shock (flash / skeleton / charred / ash) and spikes (hit, burst into
pieces). Team colours: P1 teal, P2 orange — single play uses the P1 teal body
(player_single = the P1 colours), so its frames are the p1 strips. Shared
overlays (sparks, burst) do not depend on the body shape, so later skins can
reuse them. Drawing only, not wired into the game.

python tools/pixel_icons/r4_death.py
  -> assets/sprites/r4_candidates/death/shock_<p1|p2>.png   6 frames, 32 x 32 strip
  -> assets/sprites/r4_candidates/death/spike_<p1|p2>.png   5 frames, 48 x 48 strip
  -> assets/sprites/r4_candidates/death/overlay_spark_0..2.png (32 x 32)
  -> assets/sprites/r4_candidates/death/overlay_burst_0..1.png (48 x 48)
  -> assets/sprites/r4_candidates/death_sheet.png (6x, labelled), death_preview.gif
Every frame keeps the body centre at the canvas centre.
"""
import math
import os

from PIL import Image

from r4_samples import Grid, ROOT
from r4_hazards import disc, poly
from r4_characters import DESIGNS, frame as body_frame, paint
from r4_sheet import sheet

OUT = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "death")
SHEET = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "death_sheet.png")
GIF = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "death_preview.gif")

_KEY, _LABEL, CUBE_ROWS, CUBE_BLINK, CUBE_FEET = DESIGNS[0]


def cube():
    """The cube idle frame in role letters (@ main, % shade, + light)."""
    return body_frame(CUBE_ROWS, CUBE_BLINK, CUBE_FEET, "idle", 0)


def place(src, w, h, dx=0, dy=0):
    """Put a 16 x 16 body in the middle of a w x h canvas."""
    g = Grid(w, h)
    ox, oy = (w - 16) // 2 + dx, (h - 16) // 2 + dy
    for y in range(16):
        for x in range(16):
            if src.c[y][x] != ".":
                g.put(ox + x, oy + y, src.c[y][x])
    return g, ox, oy


def interior(src, x, y):
    return src.c[y][x] not in (".", "K")


# ------------------------------------------------------------ shared overlays

def spark_overlay(frame):
    """32 px: yellow bolts around the body (body area left clear)."""
    g = Grid(32, 32)
    bolts = [
        [((3, 5), (8, 9), (5, 11), (10, 15))],
        [((27, 4), (23, 9), (27, 12), (22, 16))],
        [((4, 27), (9, 23), (6, 21), (11, 18))],
        [((28, 26), (23, 22), (26, 19), (21, 17))],
    ]
    pick = ((0, 3), (1, 2), (0, 1, 2, 3))[frame]
    for i in pick:
        for path in bolts[i]:
            for (ax, ay), (bx, by) in zip(path, path[1:]):
                g.line(ax, ay, bx, by, "Y")
            g.put(path[0][0], path[0][1], "W")
    dots = (((15, 2), (2, 16), (29, 15)), ((16, 29), (14, 3), (30, 20)), ((1, 12), (30, 9), (15, 30)))[frame]
    for x, y in dots:
        g.put(x, y, "W")
        g.put(x + 1, y, "Y")
    g.outline("K")  # Bolts must read on the cream map too.
    return g


def burst_overlay(frame):
    """48 px white / yellow star burst behind the pieces (2 frames)."""
    g = Grid(48, 48)
    r_out, r_in = (14, 6) if frame == 0 else (20, 9)
    pts = []
    for i in range(16):
        a = i * math.pi / 8 + (0.2 if frame else 0)
        r = r_out if i % 2 == 0 else r_in
        pts.append((24 + r * math.cos(a), 24 + r * math.sin(a)))
    poly(g, pts, "L" if frame else "W")
    if frame == 0:
        disc(g, 24, 24, 5, "Y")
    else:
        disc(g, 24, 24, 7, ".")
    g.outline("K")
    return g


# ------------------------------------------------------------ electric shock

def shock_flash(k):
    """Body lit white-yellow, rim in the team colour, eyes turn dark."""
    src = cube()
    g, ox, oy = place(src, 32, 32, dy=(0, -1)[k % 2])
    for y in range(16):
        for x in range(16):
            ch = src.c[y][x]
            if ch == "K":
                g.put(ox + x, oy + y, "@")
            elif ch in ("@", "%", "+", "C"):
                g.put(ox + x, oy + y, "L" if (x + y) % 5 == 0 else "W")
            elif ch == "W":
                g.put(ox + x, oy + y, "K")  # Eyes turn dark on the flash.
    g.stamp(spark_overlay(k % 3).c, 0, 0)
    return g


def shock_skeleton(k):
    """X-ray frame: team-colour outline, dark inside, white bones."""
    src = cube()
    g, ox, oy = place(src, 32, 32, dy=(0, -1)[k % 2])
    for y in range(16):
        for x in range(16):
            ch = src.c[y][x]
            if ch == "K":
                g.put(ox + x, oy + y, "@")
            elif ch != ".":
                g.put(ox + x, oy + y, "D")
    bones = [
        "................",
        "................",
        "....WWWWWWWW....",
        "...WWWWWWWWWW...",
        "...WWDDWWDDWW...",
        "...WWDDWWDDWW...",
        "...WWWWDDWWWW...",
        "....WDWDWDWW....",
        ".......WW.......",
        "....WWWWWWWW....",
        ".......WW.......",
        "....WWWWWWWW....",
        "................",
        "................",
        "...WW......WW...",
        "................",
    ]
    for y, row in enumerate(bones):
        for x, ch in enumerate(row):
            if ch != "." and src.c[y][x] != ".":
                g.put(ox + x, oy + y, ch)
            elif ch == "W" and y == 14:
                g.put(ox + x, oy + y, "W")  # Foot bones.
    g.stamp(spark_overlay((k + 1) % 3).c, 0, 0)
    return g


def shock_charred():
    """Burnt body: navy-black, a last bit of team shade at the bottom, white
    dot eyes, a smoke puff on top."""
    src = cube()
    g, ox, oy = place(src, 32, 32)
    for y in range(16):
        for x in range(16):
            ch = src.c[y][x]
            if ch == ".":
                continue
            if ch == "K":
                g.put(ox + x, oy + y, "D")
            elif ch == "%":
                g.put(ox + x, oy + y, "%")
            elif ch == "W":
                g.put(ox + x, oy + y, "W")
            else:
                g.put(ox + x, oy + y, "K" if (x * 3 + y) % 7 else "G")
    for cx, cy, r in ((14, 6, 2.5), (17, 4, 3), (20, 6, 2)):
        disc(g, cx, cy, r, "g")
    g.put(16, 3, "w")
    return g


def shock_ash():
    """Ash pile where the body stood (feet line), smoke rising."""
    g = Grid(32, 32)
    base = 8 + 14  # The body's feet row in the 32 canvas.
    for x in range(9, 23):
        h = round(3.5 * math.sin(math.pi * (x - 9) / 13))
        for y in range(base - h, base + 1):
            g.put(x, y, "G" if (x + y) % 3 else "D")
    g.put(12, base - 1, "%")
    g.put(19, base, "%")
    g.put(15, base - 3, "W")
    g.put(17, base - 3, "W")
    for cx, cy, r in ((15, 14, 2), (17, 10, 2.5), (15, 6, 1.6)):
        disc(g, cx, cy, r, "g")
    return g


def shock_frames():
    return [shock_flash(0), shock_skeleton(0), shock_flash(1), shock_skeleton(1), shock_charred(), shock_ash()]


# ------------------------------------------------------------ spikes

def spike_hit():
    """Hit: the body squashes down onto the spikes, white rim, red marks."""
    src = cube()
    g = Grid(48, 48)
    ox, oy = 16, 16
    # Squash: drop every 4th row from the top half and widen by one.
    rows = [src.c[y] for y in range(16)]
    squashed = [r for i, r in enumerate(rows) if not (2 <= i <= 9 and i % 3 == 0)]
    top = oy + 16 - len(squashed)
    for y, row in enumerate(squashed):
        for x, ch in enumerate(row):
            if ch != ".":
                g.put(ox + x, top + y, "W" if ch == "K" else ch)
    g.outline("K")
    for x in (19, 24, 29):
        g.line(x, oy + 13, x + 1, oy + 15, "R")
    return g


def pieces(src):
    """Cut the body into four quadrant pieces (role letters)."""
    out = []
    for qx, qy in ((0, 0), (1, 0), (0, 1), (1, 1)):
        p = Grid(8, 8)
        for y in range(8):
            for x in range(8):
                p.put(x, y, src.c[qy * 8 + y][qx * 8 + x])
        out.append((p, qx, qy))
    return out


def spike_burst(t):
    """t = 1..3: four pieces fly out (and fall a little), tiny bits around.
    t = 4: only small bits and a puff left."""
    g = Grid(48, 48)
    if t == 1:
        g.stamp(burst_overlay(0).c, 0, 0)
    elif t == 2:
        g.stamp(burst_overlay(1).c, 0, 0)
    src = cube()
    if t <= 3:
        spread = (0, 4, 9, 13)[t]
        fall = (0, -1, 0, 3)[t]
        for p, qx, qy in pieces(src):
            sx = -1 if qx == 0 else 1
            sy = -1 if qy == 0 else 1
            px = 16 + qx * 8 + sx * spread
            py = 16 + qy * 8 + sy * spread + fall
            # Re-outline each piece so it reads on its own.
            q = Grid(10, 10)
            for y in range(8):
                for x in range(8):
                    ch = p.c[y][x]
                    if ch not in (".", "K"):
                        q.put(x + 1, y + 1, ch)
            q.outline("K")
            g.stamp(q.c, px - 1, py - 1)
    bits = {1: [], 2: [(8, 22), (40, 26), (24, 6)], 3: [(5, 20), (43, 30), (24, 2), (12, 42)], 4: [(4, 30), (44, 36), (20, 44), (30, 43)]}[t]
    for x, y in bits:
        g.put(x, y, "@")
        g.put(x + 1, y, "%")
    if t == 4:
        for cx, cy, r in ((22, 30, 3), (27, 29, 2.5), (24, 26, 2)):
            disc(g, cx, cy, r, "g")
    return g


def spike_frames():
    return [spike_hit()] + [spike_burst(t) for t in range(1, 5)]


# ------------------------------------------------------------ output

def save_strip(frames, team, name):
    painted = [paint(f, team) for f in frames]
    w, h = painted[0].w, painted[0].h
    img = Image.new("RGBA", (w * len(painted), h), (0, 0, 0, 0))
    for i, f in enumerate(painted):
        img.paste(f.image(), (w * i, 0))
    img.save(os.path.join(OUT, "%s_%s.png" % (name, team)))
    return painted


def main():
    os.makedirs(OUT, exist_ok=True)
    shock, spike = shock_frames(), spike_frames()
    entries = []
    gif_rows = []
    for team, tag in (("p1", "P1 청록 · 싱글"), ("p2", "P2 주황")):
        s1 = save_strip(shock, team, "shock")
        s2 = save_strip(spike, team, "spike")
        entries.append(("감전사 · %s · 6프레임" % tag, "번쩍 → 뼈 → 번쩍 → 뼈 → 탄 몸 → 재(0.08초씩 앞 4장, 뒤 2장은 0.2초)", s1))
        entries.append(("가시 사망 · %s · 5프레임" % tag, "찔려 납작 → 터짐 → 조각이 흩어짐 → 떨어짐 → 부스러기·연기", s2))
        gif_rows.append((s1, s2))
    for f in range(3):
        spark_overlay(f).image().save(os.path.join(OUT, "overlay_spark_%d.png" % f))
    for f in range(2):
        burst_overlay(f).image().save(os.path.join(OUT, "overlay_burst_%d.png" % f))
    entries.append(("공용 오버레이: 전기 불꽃 · 3프레임 (32 px)", "몸 모양과 상관없음 — 다른 스킨에도 몸 위에 겹쳐 씀", [spark_overlay(f) for f in range(3)]))
    entries.append(("공용 오버레이: 터짐 별 · 2프레임 (48 px)", "가시 사망 조각 뒤에 겹침(다른 스킨 공용)", [burst_overlay(f) for f in range(2)]))
    sheet(SHEET, entries, title="플레이어 사망 표현 (R4-9, 큐브 몸 · 그림만)")
    # Phone preview: both deaths for both teams, looping.
    scale = 5
    frames_out = []
    for k in range(8):
        canvas = Image.new("RGB", (40 + 2 * (48 * scale + 40) * 2, 40 + 48 * scale), (0xFC, 0xF0, 0xDD))
        for t, (s1, s2) in enumerate(gif_rows):
            a = s1[min(k, 5)].image().resize((32 * scale, 32 * scale), Image.NEAREST)
            b = s2[min(k, 4)].image().resize((48 * scale, 48 * scale), Image.NEAREST)
            x0 = 40 + t * 2 * (48 * scale + 40)
            canvas.paste(a, (x0 + 8 * scale, 20 + 8 * scale), a)
            canvas.paste(b, (x0 + 48 * scale + 40, 20), b)
        frames_out.append(canvas)
    durations = [90, 90, 90, 90, 220, 400, 300, 600]
    frames_out[0].save(GIF, save_all=True, append_images=frames_out[1:], duration=durations, loop=0)
    print("ok")


if __name__ == "__main__":
    main()
