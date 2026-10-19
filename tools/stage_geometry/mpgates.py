"""Multi puzzle gate walls (2026-10-19): static coop_hazard columns with one gap per example route.
python mpgates.py [--write]   (re-runnable: drops earlier GateWall nodes/shapes first)
"""
import math, os, re, sys

ROOT = r"C:\GodotProjects\graph-escape\graph_escape"
OX, OY, PPU = 120.0, 560.0, 50.0
YMIN, YMAX = -1.0, 9.0
W = 0.48           # column thickness (24px spikes)
PAD = 0.65         # sample half width around the wall (body half 0.3 + wall half 0.24 + margin)
exp = math.exp


def slope(f, x): return abs(f(x + 0.01) - f(x - 0.01)) / 0.02


def band(f, xc, inverted=False, extra=()):
    xs = [xc - PAD + i * 0.05 for i in range(int(2 * PAD / 0.05) + 1)]
    ys = [f(x) for x in xs] + list(extra)
    s = max(slope(f, x) for x in xs)
    lo, hi = min(ys), max(ys)
    if inverted:
        return (lo - 1.4 - 0.3 * s, hi + 0.3)
    return (lo - 0.3, hi + 1.4 + 0.3 * s)


# stage: list of (x, [bands], bottom, top)
def plan():
    P = {}
    # 1 두 갈래
    p1 = lambda x: 0.3 * x + 1.5
    p2 = lambda x: 1.0
    P[1] = [(5.5, [band(p1, 5.5), band(p2, 5.5)], YMIN, YMAX), (11.0, [band(p1, 11.0), band(p2, 11.0)], YMIN, YMAX)]
    # 2 엇갈린 길
    q1 = lambda x: 6 - 0.28 * x - 1.2 * exp(-((x - 10) / 1.6) ** 2)
    q2 = lambda x: 1.5 + 0.33 * x - 1.2 * exp(-((x - 13) / 1.6) ** 2)
    P[2] = [(4.0, [band(q1, 4.0), band(q2, 4.0)], YMIN, YMAX), (16.0, [band(q1, 16.0), band(q2, 16.0)], YMIN, YMAX)]
    # 3 대신 먹기: P1 only, above the spike ceiling (y 0.8) that covers P2.
    r1 = lambda x: 3 + 0.25 * x
    P[3] = [(6.5, [band(r1, 6.5)], 1.2, YMAX)]
    # 4 뒤집힌 하늘: both lower routes at x 5.9 (clear of the SpikeMover, x < 5.5); P2 only at x 12.3 (P1 hangs from y = 8 only after G at x 7).
    s1 = lambda x: 2.5
    s2 = lambda x: 1.0
    P[4] = [(5.9, [band(s1, 5.9, extra=(3.3,)), band(s2, 5.9, extra=(1.7,))], YMIN, YMAX), (12.3, [band(s2, 12.3, extra=(1.7,))], YMIN, YMAX)]
    # 5 주고받기: before the Items both walk left past x 14 (after them both routes stay at x < 10).
    t1 = lambda x: 0.1 * x + 6.5
    t2 = lambda x: 0.8
    P[5] = [(14.0, [band(t1, 14.0, extra=(8.6,)), band(t2, 14.0, extra=(1.5,))], YMIN, YMAX)]
    # 6 마지막 문: P1 y = 3 and P2's late ramp -0.8x + 14.4 (x > 12), above the spike ceiling.
    u1 = lambda x: 3.0
    u2 = lambda x: -0.8 * x + 14.4
    P[6] = [(13.0, [band(u1, 13.0), band(u2, 13.0)], 1.2, YMAX)]
    return P


def pieces(bands, bottom, top):
    bands = sorted(bands)
    merged = []
    for a, b in bands:
        if merged and a <= merged[-1][1] + 0.5:  # Gaps closer than 0.5 merge (no thin slivers).
            merged[-1] = (merged[-1][0], max(merged[-1][1], b))
        else:
            merged.append((a, b))
    out, cur = [], bottom
    for a, b in merged:
        if a - cur >= 0.4: out.append((cur, min(a, top)))
        cur = max(cur, b)
    if top - cur >= 0.4: out.append((cur, top))
    return [(a, b) for a, b in out if b - a >= 0.4], merged


def write(n, walls):
    path = os.path.join(ROOT, "scenes", f"coop_stage_{n}.tscn")
    t = open(path, encoding="utf-8").read()
    t = re.sub(r'\[sub_resource type="RectangleShape2D" id="GateShape\d+"\]\nsize = Vector2\([^)]*\)\n\n', "", t)
    t = t.split('\n[node name="GateWall1"')[0].rstrip("\n") + "\n"
    subs, nodes, k = [], [], 0
    for x, ps in walls:
        for a, b in ps:
            k += 1
            length = (b - a) * PPU
            cx, cy = OX + x * PPU, OY - (a + b) / 2 * PPU
            subs.append(f'[sub_resource type="RectangleShape2D" id="GateShape{k}"]\nsize = Vector2({length:.1f}, {W * PPU:.0f})\n\n')
            nodes.append(f'\n[node name="GateWall{k}" type="Area2D" parent="WorldView/Viewport/World"]\n'
                         f'position = Vector2({cx:.1f}, {cy:.1f})\nrotation = 1.5707964\nmonitoring = false\n'
                         f'script = ExtResource("9")\ntravel_distance = 0.0\nhazard_size = Vector2({length:.1f}, {W * PPU:.0f})\n\n'
                         f'[node name="Shape" type="CollisionShape2D" parent="WorldView/Viewport/World/GateWall{k}"]\n'
                         f'shape = SubResource("GateShape{k}")\n')
    first = t.index("\n[node ")
    t = t[:first + 1] + "".join(subs) + t[first + 1:]
    t = t.rstrip("\n") + "\n" + "".join(nodes)
    open(path, "w", encoding="utf-8", newline="\n").write(t)


for n, ws in plan().items():
    walls = []
    for x, bands, bottom, top in ws:
        ps, merged = pieces(bands, bottom, top)
        walls.append((x, ps))
        print(n, f"x{x}", "gaps", [(round(a, 2), round(b, 2)) for a, b in merged], "pieces", [(round(a, 2), round(b, 2)) for a, b in ps])
    if "--write" in sys.argv:
        write(n, walls)
