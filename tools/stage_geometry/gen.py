"""Single puzzle difficulty pass: hazard walls (gates) generator + checks.
Run: python gen.py <stage> [--write]   (prints report; --write rewrites stages/stage_N.tscn)
"""
import math, sys, os

ROOT = r"C:\GodotProjects\graph-escape\graph_escape"
PPU = 50.0
W = 0.6          # wall width (units)
SAMPLE_PAD = 0.4  # player half width + margin
BODY = 0.6
exp = math.exp
sin = math.sin
def g(x, c, w): return exp(-((x - c) ** 2) / w)

def slope(f, x): return (f(x + 0.01) - f(x - 0.01)) / 0.02


class Stage:
    def __init__(s, n, origin, xr, yr, header):
        s.n, s.origin, s.xr, s.yr, s.header = n, origin, xr, yr, header
        s.nodes, s.subs, s.walls, s.routes = [], [], [], []
        s.hz = 0

    def px(s, x, y): return (s.origin[0] + x * PPU, s.origin[1] - y * PPU)

    # ---------------- grounds
    def ground(s, name, x0, x1, surface, thick=30, ceiling=False, meta_only=False):
        w = (x1 - x0) * PPU
        cx = s.origin[0] + (x0 + x1) / 2 * PPU
        sy = s.origin[1] - surface * PPU
        cy = sy - thick / 2 if ceiling else sy + thick / 2
        sid = name + "Shape"
        s.subs.append(f'[sub_resource type="RectangleShape2D" id="{sid}"]\nsize = Vector2({w:g}, {thick:g})\n')
        meta = "metadata/visual_orientation_degrees = 180\n" if ceiling else ""
        hw, hh = w / 2, thick / 2
        s.nodes.append(
            f'[node name="{name}" type="StaticBody2D" parent="."]\nposition = Vector2({cx:g}, {cy:g})\n{meta}'
            f'[node name="CollisionShape2D" type="CollisionShape2D" parent="{name}"]\nshape = SubResource("{sid}")\n'
            f'[node name="Polygon2D" type="Polygon2D" parent="{name}"]\ncolor = Color(0.43, 0.5, 0.61, 1)\n'
            f'polygon = PackedVector2Array({-hw:g}, {-hh:g}, {hw:g}, {-hh:g}, {hw:g}, {hh:g}, {-hw:g}, {hh:g})\n')

    # ---------------- walls
    def opening(s, xc, f, inverted):
        xs = [xc - W / 2 - SAMPLE_PAD + i * 0.02 for i in range(int((W + 2 * SAMPLE_PAD) / 0.02) + 1)]
        ys = [f(x) for x in xs]
        lo, hi = min(ys), max(ys)
        sm = max(abs(slope(f, x)) for x in xs)
        if inverted:
            return (lo - BODY - 0.3 * sm - 0.3, hi + 0.2)
        return (lo - 0.2, hi + BODY + 0.3 * sm + 0.3)

    def wall(s, xc, openings, bottom=None, top=None, names=()):
        bottom = s.yr[0] if bottom is None else bottom
        top = s.yr[1] if top is None else top
        trip = sorted(((s.opening(xc, f, inv), inv, f) for f, inv in openings), key=lambda t: t[0])
        ops = [t[0] for t in trip]
        s.walls.append((xc, ops, [t[1] for t in trip], [t[2] for t in trip]))
        segs, cur = [], bottom
        for a, b in ops:
            if a > cur + 0.05: segs.append((cur, a))
            cur = max(cur, b)
        if top > cur + 0.05: segs.append((cur, top))
        for i in range(len(ops) - 1):
            assert ops[i][1] < ops[i + 1][0] - 0.2, f"wall {xc}: openings overlap {ops}"
        names = list(names)
        for y0, y1 in segs:
            s.hazard_rect(xc, y0, y1, names.pop(0) if names else None)

    def hazard_rect(s, xc, y0, y1, name=None):
        s.hz += 1
        name = name or f"Gate{s.hz}"
        cx, cy = s.px(xc, (y0 + y1) / 2)
        sx = W * PPU / 120.0
        sy = (y1 - y0) * PPU / 30.0
        s.nodes.append(f'[node name="{name}" parent="." instance=ExtResource("Hazard")]\n'
                       f'position = Vector2({cx:.1f}, {cy:.1f})\nscale = Vector2({sx:.4f}, {sy:.4f})\n')

    # ---------------- entities
    def coin(s, name, x, y):
        cx, cy = s.px(x, y)
        s.coins.append(f'[node name="{name}" parent="Coins" instance=ExtResource("Coin")]\nposition = Vector2({cx:.1f}, {cy:.1f})\n')

    def on(s, f, x, inverted=False, off=0.35): return f(x) - off if inverted else f(x) + off

    def item(s, name, kind, x, y):
        cx, cy = s.px(x, y)
        text = {"differentiate": "d/dx", "integrate": "∫", "gravity": "G"}[kind]
        s.nodes.append(f'[node name="{name}" parent="." instance=ExtResource("Item")]\nposition = Vector2({cx:.1f}, {cy:.1f})\n'
                       f'item_id = &"{kind}"\ndisplay_text = "{text}"\n')

    def moving(s, name, x, y, axis, dist_units, speed):
        cx, cy = s.px(x, y)
        ax = "movement_axis = 1\n" if axis == 1 else ""
        s.nodes.append(f'[node name="{name}" parent="." instance=ExtResource("Moving")]\nposition = Vector2({cx:.1f}, {cy:.1f})\n'
                       f'{ax}travel_distance = {dist_units * PPU:.1f}\nmove_speed = {speed:g}\n')

    def raw(s, text): s.nodes.append(text)

    def exit(s, x, y, ceiling=False):
        cx, cy = s.px(x, y)
        meta = "metadata/visual_orientation_degrees = 180\n" if ceiling else ""
        s.nodes.append(f'[node name="Exit" parent="." instance=ExtResource("Exit")]\nposition = Vector2({cx:.1f}, {cy:.1f})\n{meta}')

    def route(s, name, f, x0, x1, inverted=False): s.routes.append((name, f, x0, x1, inverted))

    # ---------------- checks
    def report(s, max_graphs):
        print(f"== Stage {s.n}")
        for name, f, x0, x1, inv in s.routes:
            sm = max(abs(slope(f, x0 + i * 0.05)) for i in range(int((x1 - x0) / 0.05)))
            print(f"  route {name}: x {x0}..{x1}  y {f(x0):.3f} -> {f(x1):.3f}  max slope {sm:.2f}{'  TOO STEEP' if sm > 0.95 else ''}")
        # constant pieces per route: greedy over walls the route crosses, sorted by x
        total = 0
        for name, f, x0, x1, inv in s.routes:
            ivs = []
            for xc, ops, invs, fs in s.walls:
                if x0 <= xc <= x1:
                    # allowed constants c (line height) through openings of the same gravity
                    allowed = []
                    for (a, b), i2 in zip(ops, invs):
                        if i2 != inv: continue
                        allowed.append((a, b - BODY) if not inv else (a + BODY, b))
                    ivs.append((xc, allowed))
            ivs.sort()
            pieces, cur = 0, None
            for xc, allowed in ivs:
                if cur is not None:
                    nxt = [(max(c0, a), min(c1, b)) for c0, c1 in cur for a, b in allowed if max(c0, a) < min(c1, b)]
                    if nxt: cur = nxt; continue
                pieces += 1; cur = list(allowed)
            print(f"  route {name}: {len(ivs)} walls, constant pieces needed = {pieces}")
            total += pieces
        print(f"  total constant pieces {total} vs max graphs {max_graphs}: {'OK' if total > max_graphs else 'WEAK'}")

    def write(s):
        path = os.path.join(ROOT, "stages", f"stage_{s.n}.tscn")
        body = s.header + "\n" + "\n".join(s.subs) + "\n" + s.root + "\n" + "\n".join(s.nodes) + \
            '\n[node name="Coins" type="Node2D" parent="."]\n' + "".join(s.coins)
        with open(path, "w", encoding="utf-8", newline="\n") as fh: fh.write(body)
        print("  wrote", path)


def header(lines): return "\n".join(lines) + "\n"


# ======================================================================
def stage5():
    s = Stage(5, (120, 560), (0, 20), (-1, 9), header([
        '[gd_scene format=3 uid="uid://c7hi55hnjuq60"]', '',
        '[ext_resource type="PackedScene" uid="uid://o86duh6mffye" path="res://scenes/coin.tscn" id="Coin"]',
        '[ext_resource type="Resource" path="res://stages/stage_5.tres" id="Data"]',
        '[ext_resource type="PackedScene" uid="uid://dbh6jciytjnam" path="res://scenes/exit.tscn" id="Exit"]',
        '[ext_resource type="PackedScene" uid="uid://dleiyl6mckh3n" path="res://scenes/hazard.tscn" id="Hazard"]',
        '[ext_resource type="PackedScene" path="res://scenes/math_item.tscn" id="Item"]',
        '[ext_resource type="PackedScene" path="res://scenes/moving_hazard.tscn" id="Moving"]',
        '[ext_resource type="Script" uid="uid://d4dt6varka1sp" path="res://scripts/stage.gd" id="Stage"]']))
    s.root = '[node name="Stage5" type="Node2D"]\nscript = ExtResource("Stage")\ndata = ExtResource("Data")\n'
    s.coins = []
    f1 = lambda x: 0.05 * x * x
    f2 = lambda x: 0.1 * x
    s.route("f1 0.05x^2", f1, 0.8, 8.2)
    s.route("f2 0.1x", f2, 8.7, 19.6)
    s.ground("Ground", -2.4, 0.8, 0.0, 40)
    s.ground("GoalGround", 19.6, 22.8, 2.0, 40)
    s.ground("SafeGround", 7.6, 8.8, 2.9, 20)
    for xc in (3.0, 5.0, 6.5): s.wall(xc, [(f1, False)])
    for xc in (12.4, 14.5, 16.6, 18.7): s.wall(xc, [(f2, False)])  # Clear of the fall off the safe ground.
    s.item("MathItem1", "differentiate", 1.8, s.on(f1, 1.8))
    s.moving("MovingHazardV", 10.2, 2.4, 1, 2.8, 50)  # Below the safe ground edge (review 2026-10-19).
    s.moving("MovingHazardH", 15.55, 3.3, 1, 2.6, 60)
    s.exit(20.6, 2.6)
    s.coin("Coin1", 4.0, s.on(f1, 4.0))
    s.coin("Coin2", 8.2, 3.3)
    s.coin("Coin3", 11.5, s.on(f2, 11.5))
    s.coin("Coin4", 13.45, s.on(f2, 13.45))
    s.coin("Coin5", 17.65, s.on(f2, 17.65))
    return s, 1


def stage11():
    s = Stage(11, (120, 560), (0, 16), (-1, 9), header([
        '[gd_scene format=3]', '',
        '[ext_resource type="PackedScene" path="res://scenes/coin.tscn" id="Coin"]',
        '[ext_resource type="Resource" path="res://stages/stage_11.tres" id="Data"]',
        '[ext_resource type="PackedScene" path="res://scenes/exit.tscn" id="Exit"]',
        '[ext_resource type="PackedScene" path="res://scenes/hazard.tscn" id="Hazard"]',
        '[ext_resource type="PackedScene" path="res://scenes/math_item.tscn" id="Item"]',
        '[ext_resource type="PackedScene" path="res://scenes/moving_hazard.tscn" id="Moving"]',
        '[ext_resource type="Script" path="res://scripts/stage.gd" id="Stage"]']))
    s.root = '[node name="Stage11" type="Node2D"]\nscript = ExtResource("Stage")\ndata = ExtResource("Data")\n'
    s.coins = []
    f1 = lambda x: 0.5
    F = lambda x: 0.5 * x - 3.0
    s.route("f1 0.5", f1, 0.0, 7.0)
    s.route("F 0.5x-3", F, 7.0, 15.6)
    s.ground("Ground", -2.4, 0.8, 0.0, 40)
    s.ground("GoalGround", 15.6, 18.8, 4.5, 40)
    s.ground("EarlyWaitGround", 6.0, 7.0, 0.5, 20)
    for xc in (2.4, 3.9, 5.3): s.wall(xc, [(f1, False)])
    for xc in (8.6, 10.6, 12.6, 14.6): s.wall(xc, [(F, False)])
    s.item("IntegrationItem", "integrate", 1.5, s.on(f1, 1.5))
    s.moving("MovingHazardH", 9.6, 4.2, 1, 3.4, 65)
    s.moving("MovingHazardV", 11.6, 5.2, 1, 3.4, 55)
    s.exit(16.6, 5.2)
    s.coin("Coin1", 3.15, s.on(f1, 3.15))
    s.coin("Coin2", 9.6, s.on(F, 9.6))
    s.coin("Coin3", 13.6, s.on(F, 13.6) + 0.9)
    return s, 1


def stage13():
    s = Stage(13, (360, 570), (-6, 22), (-2, 9), header([
        '[gd_scene format=3]', '',
        '[ext_resource type="PackedScene" path="res://scenes/coin.tscn" id="Coin"]',
        '[ext_resource type="Resource" path="res://stages/stage_13.tres" id="Data"]',
        '[ext_resource type="PackedScene" path="res://scenes/exit.tscn" id="Exit"]',
        '[ext_resource type="PackedScene" path="res://scenes/math_item.tscn" id="Item"]',
        '[ext_resource type="PackedScene" path="res://scenes/moving_hazard.tscn" id="Moving"]',
        '[ext_resource type="PackedScene" path="res://scenes/hazard.tscn" id="Hazard"]',
        '[ext_resource type="Script" path="res://scripts/stage_13_world_visual.gd" id="Stage"]']))
    s.root = '[node name="Stage13" type="Node2D"]\nscript = ExtResource("Stage")\ndata = ExtResource("Data")\n'
    s.coins = []
    A = lambda x: 0.15 * x + 0.48 - 1.4 * g(x, -0.8, 3) + 0.9 * g(x, 4.6, 3)
    B = lambda x: 7.45 - 2.4 * g(x, 15.5, 6)
    s.route("A lower", A, -3.2, 9.2)
    s.route("B upper (inverted)", B, 11.4, 19.7, True)
    s.ground("StartGround", -7.0, -3.2, 0.0, 40)
    s.ground("GravityCeiling", 7.6, 11.6, 7.3, 30, ceiling=True)
    s.ground("ExitCeiling", 19.6, 22.0, 7.3, 30, ceiling=True)
    s.wall(-0.8, [(A, False)])
    s.wall(2.0, [(A, False)])
    s.wall(4.6, [(A, False)], names=["RouteHazard"])
    s.wall(6.9, [(A, False)])
    for xc in (12.6, 15.5, 18.4): s.wall(xc, [(B, True)])
    s.item("DifferentiateItem", "differentiate", -2.4, s.on(A, -2.4))
    s.item("IntegrationItem", "integrate", 3.3, s.on(A, 3.3))
    s.item("GravityItem", "gravity", 8.4, s.on(A, 8.4))
    s.moving("MovingHazardVertical", 10.4, 4.4, 1, -2.6, 62)
    s.moving("MovingHazardCeiling", 20.35, 7.0, 1, 2.0, 45)  # Vertical: clear of the Exit (Codex review 2026-10-19).
    s.exit(21.1, 6.6, ceiling=True)
    s.coin("CoinNegativeXY", -0.8, s.on(A, -0.8))
    s.coin("CoinDomain", 0.6, s.on(A, 0.6))
    s.coin("CoinCalculus", 5.75, s.on(A, 5.75))
    s.coin("CoinGravityEntry", 8.4, A(8.4) + 1.6)
    s.coin("CoinCeiling1", 10.0, 6.95)
    s.coin("CoinCeiling2", 16.7, s.on(B, 16.7, True))
    s.coin("CoinOptional", 14.3, s.on(B, 14.3, True) - 0.9)
    return s, 3


def stage14():
    s = Stage(14, (120, 560), (-2, 28), (-2, 9), header([
        '[gd_scene format=3]', '',
        '[ext_resource type="Script" path="res://scripts/stage.gd" id="Stage"]',
        '[ext_resource type="Resource" path="res://stages/stage_14.tres" id="Data"]',
        '[ext_resource type="PackedScene" path="res://scenes/coin.tscn" id="Coin"]',
        '[ext_resource type="PackedScene" path="res://scenes/exit.tscn" id="Exit"]',
        '[ext_resource type="PackedScene" path="res://scenes/math_item.tscn" id="Item"]',
        '[ext_resource type="PackedScene" path="res://scenes/hazard.tscn" id="Hazard"]',
        '[ext_resource type="PackedScene" path="res://scenes/moving_hazard.tscn" id="Moving"]']))
    s.root = '[node name="Stage14" type="Node2D"]\nscript = ExtResource("Stage")\ndata = ExtResource("Data")\n'
    s.coins = []
    A = lambda x: 2.75 * g(x, 6.8, 7) - 0.03
    B = lambda x: 6.9 - 1.8 * g(x, 17.3, 3.2) - 1.8 * g(x, 22.3, 3.2)
    s.route("A lower", A, 1.4, 12.4)
    s.route("B upper (inverted)", B, 14.4, 25.2, True)
    s.ground("StartGround", -2.0, 1.4, 0.0, 40)
    s.ground("GravityGround", 12.4, 15.6, 0.0, 40)
    s.ground("EntryCeiling", 12.6, 14.6, 6.7, 30, ceiling=True)
    s.ground("ExitCeiling", 25.0, 27.2, 6.7, 30, ceiling=True)
    for xc in (3.6, 6.8, 9.9, 11.5): s.wall(xc, [(A, False)], names=["StaticHazard"] if xc == 3.6 else ())
    for xc in (17.3, 19.8, 22.3): s.wall(xc, [(B, True)])
    s.item("DifferentiateItem", "differentiate", 0.0, 0.35)
    s.item("IntegrationItem", "integrate", 0.7, 0.35)
    s.item("GravityItem", "gravity", 14.0, 0.35)
    s.moving("MovingHazardVertical", 15.75, 3.8, 1, -2.4, 55)
    s.moving("MovingHazardCeiling", 24.55, 6.9, 1, 2.0, 45)
    s.exit(26.4, 6.4, ceiling=True)
    s.coin("Coin1", 2.6, s.on(A, 2.6))
    s.coin("Coin2", 5.2, s.on(A, 5.2))
    s.coin("Coin3", 8.35, s.on(A, 8.35) + 0.9)
    s.coin("Coin4", 10.7, s.on(A, 10.7))
    s.coin("Coin5", 13.6, 6.35)
    s.coin("Coin6", 18.55, s.on(B, 18.55, True))
    s.coin("Coin7", 23.6, s.on(B, 23.6, True))
    return s, 3


def stage15():
    s = Stage(15, (780, 560), (-15, 15), (-2, 9), header([
        '[gd_scene format=3]', '',
        '[ext_resource type="Script" path="res://scripts/stage.gd" id="Stage"]',
        '[ext_resource type="Resource" path="res://stages/stage_15.tres" id="Data"]',
        '[ext_resource type="PackedScene" path="res://scenes/coin.tscn" id="Coin"]',
        '[ext_resource type="PackedScene" path="res://scenes/exit.tscn" id="Exit"]',
        '[ext_resource type="PackedScene" path="res://scenes/math_item.tscn" id="Item"]',
        '[ext_resource type="PackedScene" path="res://scenes/hazard.tscn" id="Hazard"]',
        '[ext_resource type="PackedScene" path="res://scenes/orbit_hazard.tscn" id="Orbit"]']))
    s.root = '[node name="Stage15" type="Node2D"]\nscript = ExtResource("Stage")\ndata = ExtResource("Data")\n'
    s.coins = []
    # Pre-review layout (user played it 2026-10-19; walls by the Hub are visible obstacles).
    A = lambda x: 1.1 + 0.9 * sin(0.9 * x + 0.654)
    B = lambda x: 6.78 - 1.5 * g(x, 4.2, 2.4) - 1.3 * g(x, -3.6, 2.4)
    s.route("A lower", A, -12.4, 8.2)
    s.route("B upper (inverted)", B, -6.2, 7.0, True)
    s.ground("Hub", -2.0, 2.0, 3.6, 30)
    s.ground("GravityGround", 8.0, 11.2, 2.0, 40)
    s.ground("RightCeiling", 6.8, 11.6, 6.7, 30, ceiling=True)
    s.ground("ExitCeiling", -11.6, -6.0, 6.7, 30, ceiling=True)
    s.wall(-10.4, [(A, False)], top=5.9)
    s.wall(-8.0, [(A, False)], top=5.9)
    s.wall(-5.9, [(A, False), (B, True)], names=["StaticHazard"])
    s.wall(-3.6, [(A, False), (B, True)])
    s.wall(2.8, [(A, False), (B, True)])
    s.wall(4.3, [(A, False), (B, True)])
    s.wall(7.0, [(A, False), (B, True)])
    s.item("DifferentiateItem", "differentiate", -6.5, s.on(A, -6.5))
    s.item("IntegrationItem", "integrate", 8.6, 2.35)
    s.item("GravityItem", "gravity", 9.6, 2.35)
    cx, cy = s.px(5.8, A(5.8) + 1.0)
    s.raw(f'[node name="OrbitHazard" parent="." instance=ExtResource("Orbit")]\nposition = Vector2({cx:.1f}, {cy + 65:.1f})\norbit_center = Vector2({cx:.1f}, {cy:.1f})\n')
    s.exit(-10.8, 6.4, ceiling=True)
    s.coin("Coin1", -11.6, s.on(A, -11.6))
    s.coin("Coin2", -9.2, s.on(A, -9.2) + 0.9)
    s.coin("Coin3", -6.5, s.on(A, -6.5) + 0.9)
    s.coin("Coin4", 3.8, s.on(A, 3.8))
    s.coin("Coin5", -4.1, s.on(B, -4.1, True))
    s.coin("Coin6", 9.4, 6.35)
    s.coin("Coin7", 0.8, s.on(B, 0.8, True))
    s.coin("Coin8", 5.8, s.on(B, 5.8, True))
    return s, 3


CW=(5.3,); CT=6.7
def stage16():
    s = Stage(16, (780, 560), (-15, 15), (-2, 9), header([
        '[gd_scene format=3]', '',
        '[ext_resource type="Script" path="res://scripts/stage.gd" id="Stage"]',
        '[ext_resource type="Resource" path="res://stages/stage_16.tres" id="Data"]',
        '[ext_resource type="PackedScene" path="res://scenes/coin.tscn" id="Coin"]',
        '[ext_resource type="PackedScene" path="res://scenes/exit.tscn" id="Exit"]',
        '[ext_resource type="PackedScene" path="res://scenes/math_item.tscn" id="Item"]',
        '[ext_resource type="PackedScene" path="res://scenes/hazard.tscn" id="Hazard"]',
        '[ext_resource type="PackedScene" path="res://scenes/orbit_hazard.tscn" id="Orbit"]',
        '[ext_resource type="PackedScene" path="res://scenes/blink_hazard.tscn" id="Blink"]']))
    s.root = '[node name="Stage16" type="Node2D"]\nscript = ExtResource("Stage")\ndata = ExtResource("Data")\n'
    s.coins = []
    A = lambda x: 1.25 + 1.0 * sin(0.85 * x - 1.571)
    B = lambda x: 6.8 - 1.6 * g(x, -3.7, 2.6) - 1.0 * g(x, 0.0, 10.0) - 1.2 * g(x, 2.9, 2.6)  # Passes under the Goal platform (bottom 6.2).
    C = lambda x: 9.3 - 0.8 * x
    s.route("A lower", A, -8.4, 7.6)
    s.route("B upper (inverted)", B, -7.8, 4.2, True)
    s.route("C return", C, 4.9, 8.4)
    s.ground("Hub", -2.2, 2.2, 3.4, 30)
    s.ground("GravityOne", -12.4, -8.4, round(A(-8.4) + 0.02, 2), 30)
    s.ground("LeftCeiling", -11.6, -7.6, 6.7, 30, ceiling=True)
    s.ground("UpperWaitB", 4.2, 6.2, 7.5, 30, ceiling=True)
    s.ground("GravityTwoCeiling", 7.2, 12.8, 6.7, 30, ceiling=True)
    s.ground("DownLanding", 7.8, 11.4, 1.5, 30)
    s.ground("Goal", -1.6, 1.6, 6.8, 30)
    s.wall(-6.6, [(A, False), (B, True)])
    s.wall(-3.7, [(A, False), (B, True)])
    s.wall(3.0, [(A, False)], top=4.4)
    for xc in CW: s.wall(xc, [(A, False), (C, False)], top=CT)
    s.wall(8.1, [(C, False)], bottom=1.5, top=5.8)
    s.item("DifferentiateItem", "differentiate", -3.0, s.on(A, -3.0))
    s.item("IntegrationItem", "integrate", 5.2, s.on(A, 5.2))
    s.item("GravityItemOne", "gravity", -10.4, A(-8.4) + 0.37)
    s.item("GravityItemTwo", "gravity", 9.6, 6.35)
    cx, cy = s.px(-9.9, 3.6)
    s.raw(f'[node name="OrbitHazard" parent="." instance=ExtResource("Orbit")]\nposition = Vector2({cx:.1f}, {cy + 65:.1f})\norbit_center = Vector2({cx:.1f}, {cy:.1f})\n')
    p = [s.px(-1.0, s.on(B, -1.0, True)), s.px(3.0, s.on(B, 3.0, True)), s.px(10.6, 2.2)]
    s.raw(f'[node name="BlinkHazard" parent="." instance=ExtResource("Blink")]\nposition = Vector2({p[0][0]:.1f}, {p[0][1]:.1f})\n'
          f'spawn_points = PackedVector2Array({p[0][0]:.1f}, {p[0][1]:.1f}, {p[1][0]:.1f}, {p[1][1]:.1f}, {p[2][0]:.1f}, {p[2][1]:.1f})\n')
    s.exit(0.0, 7.4)
    s.coin("Coin1", -11.4, A(-8.4) + 0.4)
    s.coin("Coin2", -5.4, s.on(A, -5.4))
    s.coin("Coin3", -1.0, s.on(A, -1.0))
    s.coin("Coin4", -9.6, 6.35)
    s.coin("Coin5", -5.4, s.on(B, -5.4, True))
    s.coin("Coin6", 1.2, s.on(B, 1.2, True))
    s.coin("Coin7", 11.4, 6.35)
    s.coin("Coin8", 6.8, s.on(C, 6.8))
    s.coin("Coin9", 4.6, s.on(A, 4.6))
    return s, 4


STAGES = {5: stage5, 11: stage11, 13: stage13, 14: stage14, 15: stage15, 16: stage16}

if __name__ == "__main__":
    for n in [int(a) for a in sys.argv[1:] if a.isdigit()] or STAGES:
        st, mg = STAGES[n]()
        st.report(mg)
        for xc, ops, invs, fs in st.walls:
            print(f"    wall x={xc:5.1f} openings " + ", ".join(f"[{a:.2f},{b:.2f}]{'inv' if i else ''}" for (a, b), i in zip(ops, invs)))
        if "--write" in sys.argv: st.write()
