"""Easy stages: wide-opening hazard walls that fill empty space without changing the route.
python fill.py [--write]
Opening = union of every route/platform/coin band near the wall, from lo-0.6 to hi+3.0
(jump height ~2.1 + body 0.6 + margin), clipped to the grid. Pieces shorter than 0.8 are dropped.
"""
import re, sys, math, os

ROOT = r"C:\GodotProjects\graph-escape\graph_escape"
PPU = 50.0
W = 0.6
NEAR = 0.7
exp = math.exp

def lin(a, b): return lambda x: a * x + b

# routes: (x0, x1, f) in math units; extra candidate xs per stage
ST = {
    1: dict(routes=[(0, 20, lambda x: 0.0)]),
    2: dict(routes=[(0, 20, lambda x: 0.25 * x)]),
    3: dict(routes=[(0, 20, lambda x: 0.0), (14.6, 20.6, lambda x: 0.65 * (x - 14.6))]),
    4: dict(routes=[(0, 20, lambda x: 0.038 * (x - 10) ** 2 - 1.9)]),
    6: dict(routes=[(0, 20, lambda x: 0.0), (10.6, 17.3, lambda x: 0.7 * (x - 10.6)), (17.2, 20.6, lambda x: 4.6)]),
    7: dict(routes=[(1, 9.5, lambda x: 0.08 * (x - 5) ** 2 - 1), (10.6, 20, lambda x: 0.08 * (x - 15) ** 2 - 1)]),
    8: dict(routes=[(0, 20, lambda x: 0.0), (8, 20.6, lambda x: 0.5 * (x - 8))]),
    9: dict(routes=[(0, 20, lambda x: 3.8 * exp(-((x - 10) ** 2) / 12))]),
    10: dict(routes=[(0, 12, lambda x: 0.04 * x * x - 1.05), (0, 12, lambda x: 0.0133 * x ** 3 - 1.05 * x + 1.0)]),
    12: dict(routes=[(0, 20, lambda x: 0.4 * ((x - 10) + abs(x - 10)))]),
}


def parse(n):
    t = open(os.path.join(ROOT, "stages", f"stage_{n}.tscn"), encoding="utf-8").read()
    t = t.split('\n[node name="FillWall1"')[0].rstrip("\n") + "\n"  # Re-run: drop the earlier filler section.
    d = open(os.path.join(ROOT, "stages", f"stage_{n}.tres"), encoding="utf-8").read()
    def num(key, default):
        m = re.search(rf"^{key} = (.+)$", d, re.M)
        return m.group(1) if m else default
    o = re.findall(r"[-\d.]+", num("graph_origin", "Vector2(120, 560)").replace("Vector2", ""))
    origin = (float(o[0]), float(o[1]))
    xr = (float(num("graph_x_min", "0")), float(num("graph_x_max", "20")))
    yr = (float(num("graph_y_min", "-1")), float(num("graph_y_max", "9")))
    shapes = {k: tuple(map(float, v.split(","))) for k, v in re.findall(r'\[sub_resource type="RectangleShape2D" id="([^"]+)"\]\nsize = Vector2\(([^)]+)\)', t)}
    blocks, coins, avoid = [], [], []
    for m in re.finditer(r'\[node name="([^"]+)"([^\]]*)\]\n((?:[a-z_/]+ = .*\n)*)', t):
        name, attrs, body = m.groups()
        pos = re.search(r"position = Vector2\(([^)]+)\)", body)
        if not pos: continue
        px, py = map(float, pos.group(1).split(","))
        mx, my = (px - origin[0]) / PPU, (origin[1] - py) / PPU
        if 'type="StaticBody2D"' in attrs:
            sh = re.search(rf'\[node name="CollisionShape2D"[^\]]*parent="{name}"[^\]]*\]\nshape = SubResource\("([^"]+)"\)', t)
            w, h = shapes[sh.group(1)]
            blocks.append((mx - w / 2 / PPU, mx + w / 2 / PPU, my - h / 2 / PPU, my + h / 2 / PPU, name))
        elif 'parent="Coins"' in attrs:
            coins.append((mx, my))
        elif "instance=" in attrs:
            travel = re.search(r"travel_distance = ([-\d.]+)", body)
            vertical = "movement_axis = 1" in body
            r = float(travel.group(1)) / PPU if travel and not vertical else 0.0
            if travel is None and "Moving" in attrs and not vertical: r = 180 / PPU
            sc = re.search(r"scale = Vector2\(([^)]+)\)", body)
            hw = (60 * float(sc.group(1).split(",")[0]) / PPU) if sc else 0.6
            avoid.append((mx - hw + min(r, 0) - 0.4, mx + hw + max(r, 0) + 0.4, name))
    return t, origin, xr, yr, blocks, coins, avoid


def plan(n):
    t, origin, xr, yr, blocks, coins, avoid = parse(n)
    routes = ST[n]["routes"]
    walls = []
    x = xr[0] + 2.5
    while x <= xr[1] - 1.5:
        bad = any(b[0] - 0.9 < x < b[1] + 0.9 for b in blocks if b[4] in ("Ground", "GoalGround")) or any(a[0] < x < a[1] for a in avoid) or \
            any(w_ > x - 2.4 for w_, *_ in walls)
        if not bad:
            ys = []
            for x0, x1, f in routes:
                for i in range(15):
                    xs = x - NEAR + i * NEAR * 2 / 14
                    if x0 <= xs <= x1: ys.append(f(xs))
            for b in blocks:
                if b[4] not in ("Ground", "GoalGround") and b[0] - 0.9 < x < b[1] + 0.9:
                    ys += [b[2], b[3]]
            ys += [cy - 0.3 for cx, cy in coins if abs(cx - x) < 1.2]
            ys += [cy + 0.3 for cx, cy in coins if abs(cx - x) < 1.2]
            if ys:
                lo, hi = min(ys) - 1.8, max(ys) + 3.6
                pieces = [(yr[0], lo), (hi, yr[1])]
                pieces = [(a, b) for a, b in pieces if b - a >= 0.8]
                if pieces: walls.append((x, pieces))
        x += 0.5
    return t, origin, walls


def write(n, t, origin, walls):
    if 'path="res://scenes/hazard.tscn"' in t:
        hid = re.search(r'path="res://scenes/hazard.tscn" id="([^"]+)"', t).group(1)
    else:
        hid = "FillHazard"
        first = t.index("\n[ext_resource")
        t = t[:first] + f'\n[ext_resource type="PackedScene" uid="uid://dleiyl6mckh3n" path="res://scenes/hazard.tscn" id="{hid}"]' + t[first:]
    out = [""]  # .tscn has no '#' comments: a stray line breaks the node above it.
    k = 0
    for x, pieces in walls:
        for a, b in pieces:
            k += 1
            cx = origin[0] + x * PPU
            cy = origin[1] - (a + b) / 2 * PPU
            out.append(f'[node name="FillWall{k}" parent="." instance=ExtResource("{hid}")]\n'
                       f'position = Vector2({cx:.1f}, {cy:.1f})\nscale = Vector2({W * PPU / 120:.4f}, {(b - a) * PPU / 30:.4f})\n')
    t = t.rstrip("\n") + "\n" + "\n".join(out)
    open(os.path.join(ROOT, "stages", f"stage_{n}.tscn"), "w", encoding="utf-8", newline="\n").write(t)


for n in ST:
    t, origin, walls = plan(n)
    print(n, " ".join(f"x{x:.1f}:" + ",".join(f"[{a:.1f},{b:.1f}]" for a, b in p) for x, p in walls))
    if "--write" in sys.argv:
        write(n, t, origin, walls)
