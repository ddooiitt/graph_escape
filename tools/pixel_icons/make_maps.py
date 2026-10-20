"""Builds Graph Escape pixel icon maps (letter grids) and a preview sheet.

Output: icons.json  {name: {"w":int,"h":int,"rows":[str,...]}} plus palette.
Each row char is a palette key; "." is transparent.
"""
import json, math, sys
from PIL import Image

PALETTE = {
    "#": "21384F",  # mono icon ink (tinted in Godot)
    "K": "21384F", "W": "FFFFFF", "w": "FFF8EC",
    "Y": "EDC76B", "y": "C99A3A", "L": "F8E3A6",
    "C": "E2725B", "c": "A94A38", "l": "F6C2B4",
    "T": "37CFC8", "t": "1E8F8A",
    "O": "FF946B", "o": "C9623D",
    "M": "73E0CC", "m": "3FA894", "n": "C9F3EA",
    "R": "E0604F", "r": "9E3527",
    "B": "C4895A", "b": "7A4A2C", "E": "E9C290",
    "G": "8C928F", "g": "D8CDB8",
    "P": "8E6BD6", "p": "5E4799",  # Linked door purple (UI-5).
    # Multi coin recipe (coop_coin.gd) in P1 / P2 colours: outline, shade, face, shine.
    "a": "195D5A", "d": "2BA19C", "e": "5BD8D2", "f": "B9EEEC",
    "h": "734330", "i": "C77353", "j": "FFA786", "k": "FFDACB",
    "D": "17121F", "V": "6A3FC2", "v": "8A4DFF",  # Boss body (UI-7).
    # Single coin = coop_coin.gd recipe on Coin Yellow EDC76B.
    "1": "6B5A30", "2": "B99B53", "3": "F0D186", "4": "F9EBCB",
}


class Grid:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.c = [["."] * w for _ in range(h)]

    def put(self, x, y, ch):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.c[y][x] = ch

    def rect(self, x0, y0, x1, y1, ch):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.put(x, y, ch)

    def line(self, x0, y0, x1, y1, ch, thick=1):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n + 1):
            x = round(x0 + (x1 - x0) * i / n)
            y = round(y0 + (y1 - y0) * i / n)
            for dx in range(thick):
                for dy in range(thick):
                    self.put(x + dx, y + dy, ch)

    def stamp(self, rows, ox=0, oy=0):
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch != ".":
                    self.put(ox + x, oy + y, ch)

    def recolor(self, mapping):
        for y in range(self.h):
            for x in range(self.w):
                self.c[y][x] = mapping.get(self.c[y][x], self.c[y][x])

    def outline_only(self):
        """Keep only filled pixels that touch an empty pixel (1px outline)."""
        out = Grid(self.w, self.h)
        for y in range(self.h):
            for x in range(self.w):
                if self.c[y][x] == ".":
                    continue
                edge = False
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if not (0 <= nx < self.w and 0 <= ny < self.h) or self.c[ny][nx] == ".":
                        edge = True
                out.c[y][x] = self.c[y][x] if edge else "."
        return out

    def rows(self):
        return ["".join(r) for r in self.c]


def from_rows(rows):
    for r in rows:
        assert len(r) == len(rows[0]), (r, len(r))
    g = Grid(len(rows[0]), len(rows))
    g.stamp(rows)
    return g


ICONS = {}


def add(name, grid):
    ICONS[name] = grid


# ---------------- A. UI icons: 16x16 mono ("#", tinted at runtime) ----------------
add("gear", from_rows([
    "................",
    ".......##.......",
    "...##.####.##...",
    "...##########...",
    "....########....",
    "..#####..#####..",
    ".#####....#####.",
    ".####......####.",
    ".####......####.",
    ".#####....#####.",
    "..#####..#####..",
    "....########....",
    "...##########...",
    "...##.####.##...",
    ".......##.......",
    "................",
]))
add("back", from_rows([
    "................",
    "................",
    "......##........",
    ".....###........",
    "....####........",
    "...#####........",
    "..##############",
    ".###############",
    ".###############",
    "..##############",
    "...#####........",
    "....####........",
    ".....###........",
    "......##........",
    "................",
    "................",
]))
left = from_rows([
    "................",
    "..........##....",
    ".........###....",
    "........####....",
    ".......#####....",
    "......######....",
    ".....#######....",
    "....########....",
    "....########....",
    ".....#######....",
    "......######....",
    ".......#####....",
    "........####....",
    ".........###....",
    "..........##....",
    "................",
])
add("arrow_left", left)
add("arrow_right", from_rows([r[::-1] for r in left.rows()]))
add("lock", from_rows([
    "................",
    ".....######.....",
    "....########....",
    "....##....##....",
    "....##....##....",
    "....##....##....",
    "..############..",
    "..############..",
    "..#####..#####..",
    "..#####..#####..",
    "..######.#####..",
    "..######.#####..",
    "..############..",
    "..############..",
    "................",
    "................",
]))
star = from_rows([
    ".......##.......",
    ".......##.......",
    "......####......",
    "......####......",
    ".##############.",
    "..############..",
    "...##########...",
    "....########....",
    "....########....",
    "...##########...",
    "...####..####...",
    "..####....####..",
    "..###......###..",
    "................",
    "................",
    "................",
])
def _two_tone(shape, fill, edge):
    g = from_rows(shape.rows())
    g.recolor({"#": fill})
    g.stamp([r.replace("#", edge) for r in shape.outline_only().rows()])
    return g
add("star", _two_tone(star, "Y", "K"))
add("star_empty", _two_tone(star, "g", "G"))
add("check", from_rows([
    "................",
    "................",
    "............###.",
    "...........####.",
    "..........####..",
    ".........####...",
    ".##.....####....",
    ".###...####.....",
    "..###.####......",
    "...######.......",
    "....####........",
    ".....##.........",
    "................",
    "................",
    "................",
    "................",
]))
add("volume", from_rows([
    "................",
    "......#.........",
    ".....##....#....",
    "....###.....#...",
    ".######..#...#..",
    ".######...#..#..",
    ".######...#..#..",
    ".######...#..#..",
    ".######...#..#..",
    ".######..#...#..",
    "....###.....#...",
    ".....##....#....",
    "......#.........",
    "................",
    "................",
    "................",
]))
add("mute", from_rows([
    "................",
    "......#.........",
    ".....##.........",
    "....###.........",
    ".######..##..##.",
    ".######...####..",
    ".######....##...",
    ".######...####..",
    ".######..##..##.",
    ".######.........",
    "....###.........",
    ".....##.........",
    "......#.........",
    "................",
    "................",
    "................",
]))
add("keyboard", from_rows([
    "................",
    "................",
    "................",
    ".##############.",
    ".#............#.",
    ".#.##.##.##.#.#.",
    ".#............#.",
    ".#.#.##.##.##.#.",
    ".#............#.",
    ".#..########..#.",
    ".#............#.",
    ".##############.",
    "................",
    "................",
    "................",
    "................",
]))
add("monitor", from_rows([
    "................",
    ".##############.",
    ".##############.",
    ".##..........##.",
    ".##..........##.",
    ".##..........##.",
    ".##..........##.",
    ".##..........##.",
    ".##..........##.",
    ".##############.",
    ".##############.",
    "......####......",
    "......####......",
    "....########....",
    "....########....",
    "................",
]))
add("bulb", from_rows([
    "................",
    ".....######.....",
    "....########....",
    "...###....###...",
    "...##......##...",
    "...##......##...",
    "...###....###...",
    "....###..###....",
    ".....##..##.....",
    ".....######.....",
    "................",
    ".....######.....",
    "......####......",
    "................",
    "................",
    "................",
]))
add("pause", from_rows([
    "................",
    "................",
    "...####..####...",
    "...####..####...",
    "...####..####...",
    "...####..####...",
    "...####..####...",
    "...####..####...",
    "...####..####...",
    "...####..####...",
    "...####..####...",
    "...####..####...",
    "...####..####...",
    "...####..####...",
    "................",
    "................",
]))
add("home", from_rows([
    ".......##.......",
    "......####......",
    ".....######.....",
    "....########....",
    "...##########...",
    "..############..",
    ".##############.",
    "...##########...",
    "...##########...",
    "...##########...",
    "...####..####...",
    "...####..####...",
    "...####..####...",
    "...####..####...",
    "................",
    "................",
]))
add("person", from_rows([
    "................",
    "......####......",
    ".....######.....",
    ".....######.....",
    ".....######.....",
    "......####......",
    "................",
    "....########....",
    "...##########...",
    "...##########...",
    "...##########...",
    "...##########...",
    "...##########...",
    "................",
    "................",
    "................",
]))
add("people", from_rows([
    "................",
    "...###....###...",
    "..#####..#####..",
    "..#####..#####..",
    "...###....###...",
    "................",
    ".######..######.",
    ".######..######.",
    ".######..######.",
    ".######..######.",
    ".######..######.",
    "................",
    "................",
    "................",
    "................",
    "................",
]))
add("plus", from_rows([
    "................",
    "................",
    "......####......",
    "......####......",
    "......####......",
    "......####......",
    "..############..",
    "..############..",
    "..############..",
    "......####......",
    "......####......",
    "......####......",
    "......####......",
    "................",
    "................",
    "................",
]))
g = Grid(16, 16)
g.rect(8, 1, 14, 2, "#"); g.rect(13, 1, 14, 13, "#"); g.rect(8, 12, 14, 13, "#")
g.rect(8, 1, 9, 3, "#"); g.rect(8, 10, 9, 13, "#")
g.rect(0, 6, 9, 7, "#")
g.line(4, 3, 7, 6, "#", 1); g.line(5, 3, 8, 6, "#", 1)
g.line(4, 10, 7, 7, "#", 1); g.line(5, 10, 8, 7, "#", 1)
add("join", g)
g = Grid(16, 16)
g.rect(1, 1, 2, 14, "#"); g.rect(1, 13, 15, 14, "#")
pts = [(4, 10), (6, 8), (8, 7), (10, 6), (12, 4), (14, 1)]
for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
    g.line(x0, y0, x1, y1, "#", 2)
add("graph", g)

# ---------------- B. World / inventory pictures (full colour) ----------------


def coin(base, outline, shade, face, shine, size=14):
    """Same shape as scripts/coop_coin.gd (_draw), one grid cell per pixel."""
    g = Grid(16, 16)
    half = size * 0.5
    off = (16 - size) // 2
    for y in range(size):
        for x in range(size):
            d = math.hypot(x + 0.5 - half, y + 0.5 - half)
            if d > half:
                continue
            if d > half - 1.0:
                ch = outline
            elif d > half - 2.2:
                ch = shine if x + y < size - 5 else (shade if x + y > size + 3 else base)
            elif d > half - 3.2:
                ch = shade
            else:
                ch = face
                if x == int(half) - 1 and int(half) - 2 <= y <= int(half) + 1:
                    ch = shine
            g.put(off + x, off + y, ch)
    return g


add("coin_single", coin("Y", "1", "2", "3", "4"))

DOOR = [
    "...KKKKKKKKKK...",
    "..KDDDDDDDDDDK..",
    "..KDWWDDDDDDdK..",
    "..KDWDDDDDDDdK..",
    "..KDWDDDDDDDdK..",
    "..KDWDDDDDDDdK..",
    "..KDWDDDDDDDdK..",
    "..KDWDDDDDDDdK..",
    "..KDWDDDDDDDdK..",
    "..KDWDDDDDDDdK..",
    "..KDWDDDDDDDdK..",
    "..KDWDDDDDYYdK..",
    "..KDWDDDDDYYdK..",
    "..KDWDDDDDDDdK..",
    "..KDWDDDDDDDdK..",
    "..KDWDDDDDDDdK..",
    "..KDWDDDDDDDdK..",
    "..KDWDDDDDDDdK..",
    "..KDWDDDDDDDdK..",
    "..KDWDDDDDDDdK..",
    "..KDWDDDDDDDdK..",
    "..KDDDDDDDDDdK..",
    "..KddddddddddK..",
    ".KKKKKKKKKKKKKK.",
]
for name, fill, dark in (("door_single", "M", "m"), ("door_p1", "T", "t"),
                         ("door_p2", "O", "o"), ("door_shared", "Y", "y")):
    g = from_rows(DOOR)
    g.recolor({"D": fill, "d": dark})
    add(name, g)


def badge(fill, shade):
    """16x16 rounded item badge with navy border (inventory-friendly)."""
    g = Grid(16, 16)
    g.rect(1, 0, 14, 15, "K")
    g.rect(0, 1, 15, 14, "K")
    g.rect(1, 1, 14, 14, fill)
    g.rect(1, 13, 14, 14, shade)
    g.put(1, 1, "K"); g.put(14, 1, "K"); g.put(1, 14, "K"); g.put(14, 14, "K")
    return g


# Derivative: slope line with a rise/run triangle.
g = badge("l", "C")
g.line(3, 11, 12, 3, "K", 2)
g.rect(6, 11, 11, 11, "W")
g.rect(11, 6, 11, 11, "W")
add("item_derivative", g)

# Integral: a bold ∫ sign.
g = badge("n", "M")
g.stamp([
    "....KKK.",
    "...KK.KK",
    "...KK...",
    "...KK...",
    "...KK...",
    "...KK...",
    "...KK...",
    "...KK...",
    "KK.KK...",
    ".KKK....",
], 4, 2)
add("item_integral", g)

# Gravity: heavy down arrow onto a floor line.
g = badge("L", "Y")
g.stamp([
    "...KK...",
    "...KK...",
    "...KK...",
    "...KK...",
    "KKKKKKKK",
    ".KKKKKK.",
    "..KKKK..",
    "...KK...",
], 4, 2)
g.rect(3, 11, 12, 11, "K")
add("item_gravity", g)

add("spikes", from_rows([
    "................",
    "................",
    "................",
    "................",
    "................",
    "...W.......W....",
    "..KRK.....KRK...",
    "..KRK.....KRK...",
    ".KRRrK...KRRrK..",
    ".KRRrK...KRRrK..",
    "KRRRrrK.KRRRrrK.",
    "KRRRrrK.KRRRrrK.",
    "KKKKKKKKKKKKKKKK",
    "KbbbbbbbbbbbbbbK",
    "KKKKKKKKKKKKKKKK",
    "................",
]))
add("moving_hazard", from_rows([
    ".......K........",
    "...K..KRK..K....",
    "...KK.KRK.KK....",
    "....KKRRRKK.....",
    "..KKRRRRRRRKK...",
    "KKRRRWWRWWRRRKK.",
    "..KRRWKRWKRRK...",
    "..KRRRRRRRRRK...",
    "..KRRrrrrrRRK...",
    "..KKRRRRRRRKK...",
    "....KKrrrKK.....",
    "...KK.KrK.KK....",
    "...K..KrK..K....",
    ".......K........",
    "................",
    "................",
]))
add("player_single", from_rows([
    "................",
    "...KKKKKKKKKK...",
    "..KTTTTTTTTTTK..",
    ".KTTTTTTTTTTTTK.",
    ".KTWWTTTTTTTTTK.",
    ".KTWTTTTTTTTTTK.",
    ".KTTTWWTTWWTTTK.",
    ".KTTTWKTTWKTTTK.",
    ".KTTTWKTTWKTTTK.",
    ".KTTTTTTTTTTTTK.",
    ".KTTTTTTTTTTTTK.",
    ".KtTTTTTTTTTTtK.",
    ".KttttttttttttK.",
    "..KKKKKKKKKKKK..",
    "...KK......KK...",
    "................",
]))
p2 = from_rows(ICONS["player_single"].rows())
p2.recolor({"T": "O", "t": "o"})
add("player_p2", p2)
add("pencil", from_rows([
    "................",
    "...........KK...",
    "..........KccK..",
    ".........KYcccK.",
    "........KYYYccK.",
    ".......KYYYYYK..",
    "......KYYYYYK...",
    ".....KYYYYYK....",
    "....KYYYYYK.....",
    "...KEYYYYK......",
    "...KEEYYK.......",
    "..KbEEEK........",
    "..KbbEK.........",
    ".KKKKK..........",
    "................",
    "................",
]))
add("flag", from_rows([
    "................",
    "..KK............",
    "..KYKKKKKK......",
    "..KYCCCCCCKK....",
    "..KYCCCCCCCCKK..",
    "..KYCWCCCCCCCCK.",
    "..KYCCCCCCCCKK..",
    "..KYCCCCCCKK....",
    "..KYKKKKKK......",
    "..KYK...........",
    "..KYK...........",
    "..KYK...........",
    "..KYK...........",
    ".KKKKK..........",
    "KbbbbbK.........",
    "KKKKKKK.........",
]))


# ---------------- C. Adventure world pictures (UI-5, 2026-10-17): 16x16 coloured ----------------
def _edge(g):
    """Navy 1px outline around every filled pixel (drawn on the empty side)."""
    marks = []
    for y in range(g.h):
        for x in range(g.w):
            if g.c[y][x] != ".":
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < g.w and 0 <= ny < g.h and g.c[ny][nx] not in (".", "K"):
                    marks.append((x, y))
                    break
    for x, y in marks:
        g.put(x, y, "K")
    return g


def _disc(g, cx, cy, r, ch):
    for y in range(g.h):
        for x in range(g.w):
            if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                g.put(x, y, ch)


def lever(knob):
    g = Grid(16, 16)
    g.line(5, 11, 11, 4, "G", 2)
    g.rect(11, 3, 13, 5, knob)
    g.rect(3, 12, 12, 13, "B")
    g.rect(3, 13, 12, 13, "b")
    return _edge(g)


add("lever_on", lever("M"))
add("lever_off", Grid(16, 16))
ICONS["lever_off"].stamp([r[::-1] for r in lever("C").rows()])

g = Grid(16, 16)
g.rect(3, 10, 12, 11, "Y")
g.rect(3, 11, 12, 11, "y")
g.rect(1, 13, 14, 13, "G")
add("plate", _edge(g))

g = Grid(16, 16)  # Crate: wood with a dark X.
g.rect(1, 1, 14, 14, "B")
g.rect(1, 1, 14, 1, "E")
g.rect(1, 14, 14, 14, "b")
for i in range(2, 14):
    g.put(i, i, "b")
    g.put(15 - i, i, "b")
add("box", _edge(g))

g = Grid(16, 16)  # Ball: coral with a shine.
_disc(g, 8, 8, 6.2, "C")
_disc(g, 9.5, 9.5, 4.2, "C")
for x, y in ((4, 9), (5, 11), (6, 12), (8, 13), (10, 13), (12, 11)):
    g.put(x, y, "c")
g.rect(5, 4, 6, 5, "l")
add("ball", _edge(g))

g = Grid(16, 16)  # Bomb: navy body, fuse and spark.
_disc(g, 7.5, 9.5, 5.6, "K")
g.rect(5, 6, 6, 7, "G")
g.line(10, 4, 12, 2, "b")
g.put(13, 1, "Y")
g.put(12, 1, "C")
g.put(13, 2, "C")
add("bomb", g)

g = Grid(16, 16)  # Cannon: navy barrel on a wooden wheel.
g.rect(3, 5, 13, 8, "K")
g.rect(4, 6, 12, 7, "G")
g.rect(13, 4, 14, 9, "K")
_disc(g, 6.5, 11.5, 3.6, "B")
_disc(g, 6.5, 11.5, 1.4, "b")
add("cannon", _edge(g))

g = Grid(16, 16)  # Arrow launcher: box with a slot and an arrow.
g.rect(1, 4, 9, 12, "G")
g.rect(1, 4, 9, 4, "g")
g.rect(9, 7, 10, 9, "K")
g.line(10, 8, 14, 8, "b")
g.put(14, 7, "C"); g.put(15, 8, "C"); g.put(14, 9, "C")
add("launcher", _edge(g))

g = Grid(16, 16)  # Shield: teal with a mint rim.
g.rect(3, 2, 12, 9, "T")
for y in range(10, 14):
    g.rect(3 + (y - 9), y, 12 - (y - 9), y, "T")
g.rect(4, 3, 7, 3, "M")
g.rect(4, 3, 4, 8, "M")
g.rect(7, 4, 8, 12, "t")
add("shield", _edge(g))

g = Grid(16, 16)  # Electric tower: grey lattice with a yellow bolt.
g.line(4, 14, 7, 2, "G", 1)
g.line(11, 14, 8, 2, "G", 1)
g.rect(5, 9, 10, 9, "G")
g.rect(6, 5, 9, 5, "G")
g.rect(6, 1, 9, 1, "Y")
g.line(9, 4, 7, 7, "Y")
g.line(7, 7, 9, 8, "Y")
g.line(9, 8, 7, 11, "Y")
add("tower", _edge(g))

g = Grid(16, 16)  # Clone machine: frame with a pale player shape inside.
g.rect(2, 2, 13, 14, "G")
g.rect(4, 4, 11, 13, "n")
g.rect(6, 7, 9, 11, "T")
g.put(6, 8, "W"); g.put(9, 8, "W")
g.rect(2, 2, 13, 2, "M")
add("clone_device", _edge(g))

g = Grid(16, 16)  # Gate bar: navy frame with red stripes.
g.rect(5, 0, 10, 15, "W")
for y in range(0, 16, 4):
    g.rect(5, y, 10, y + 1, "R")
add("gate", _edge(g))


# Linked door: the single door in purple, no knob (the arrow shows the way out).
_portal = Grid(ICONS["door_single"].w, ICONS["door_single"].h)
_portal.stamp(ICONS["door_single"].rows())
_portal.recolor({"M": "P", "m": "p", "Y": "P"})
add("door_portal", _portal)


# ---------------- D. Every world element (UI-6, 2026-10-17) ----------------
# Pieces marked "tile" repeat or stretch in Godot (NinePatchRect / TILE), so
# lengths that change per map (towers, gates, plates) still use pixel art.
add("coin_p1", coin("T", "a", "d", "e", "f"))
add("coin_p2", coin("O", "h", "i", "j", "k"))

g = Grid(16, 16)  # Arrow flying right.
g.line(1, 8, 11, 8, "b")
g.put(1, 7, "W"); g.put(2, 7, "W"); g.put(1, 9, "W"); g.put(2, 9, "W")
g.rect(11, 6, 12, 10, "G")
g.rect(13, 7, 13, 9, "G")
g.put(14, 8, "G")
add("arrow", _edge(g))

g = Grid(16, 16)  # Spear pointing up.
g.rect(7, 6, 8, 15, "B")
g.rect(6, 3, 9, 5, "G")
g.rect(7, 1, 8, 2, "G")
g.rect(6, 6, 9, 6, "b")
add("spear", _edge(g))

# Tower: top (terminal cap), middle (lattice, tile vertically), bottom (feet).
g = Grid(16, 16)
g.rect(5, 2, 10, 5, "Y")
g.rect(5, 5, 10, 5, "y")
g.rect(6, 6, 9, 7, "G")
g.rect(4, 8, 11, 9, "G")
g.rect(5, 10, 6, 15, "G"); g.rect(9, 10, 10, 15, "G")
add("tower_top", _edge(g))
g = Grid(16, 16)
g.rect(5, 0, 6, 15, "G"); g.rect(9, 0, 10, 15, "G")
g.line(6, 2, 9, 6, "g"); g.line(9, 8, 6, 12, "g")
g.rect(5, 7, 10, 7, "G")
add("tower_mid", g)  # Edges come from the navy columns in Godot (no top/bottom rim).
for y in range(16):
    for x in (4, 11):
        ICONS["tower_mid"].put(x, y, "K")
g = Grid(16, 16)
g.rect(5, 0, 6, 9, "G"); g.rect(9, 0, 10, 9, "G")
g.line(5, 9, 2, 13, "G", 2); g.line(10, 9, 13, 13, "G", 2)
g.rect(1, 14, 14, 15, "b")
add("tower_base", _edge(g))

g = Grid(16, 16)  # Gate tile: white with red stripes, navy rim (9-patch 3 px, tiled).
g.rect(0, 0, 15, 15, "K")
g.rect(3, 3, 12, 12, "w")
for y in (3, 4, 5, 6, 11, 12):
    g.rect(3, y, 12, y, "R")
g.rect(1, 1, 14, 2, "K"); g.rect(1, 13, 14, 14, "K")
for y in range(1, 15):
    g.put(1, y, "K"); g.put(2, y, "G"); g.put(13, y, "G"); g.put(14, y, "K")
add("gate_tile", g)

g = Grid(16, 8)  # Pressure plate tile (9-patch 4 px sides): yellow top on a grey base.
g.rect(0, 0, 15, 7, "K")
g.rect(1, 1, 14, 2, "Y")
g.rect(1, 3, 14, 4, "y")
g.rect(0, 5, 15, 7, "K")
g.rect(1, 6, 14, 6, "G")
add("plate_tile", g)

g = Grid(16, 16)  # Cannon stand (the barrel turns on its own).
g.rect(3, 9, 12, 13, "B")
g.rect(5, 6, 10, 8, "B")
g.rect(3, 13, 12, 13, "b")
g.rect(6, 6, 9, 6, "E")
_disc(g, 8, 7.5, 1.6, "G")
add("cannon_stand", _edge(g))
g = Grid(16, 8)  # Cannon barrel pointing right, pivot at the left.
g.rect(0, 1, 13, 6, "K")
g.rect(1, 2, 12, 5, "G")
g.rect(1, 2, 12, 2, "g")
g.rect(13, 0, 15, 7, "K")
g.rect(14, 1, 14, 6, "G")
add("cannon_barrel", g)

g = Grid(16, 8)  # Bomb launcher pad.
g.rect(1, 3, 14, 6, "G")
g.rect(1, 3, 14, 3, "g")
g.rect(4, 1, 11, 2, "C")
add("launcher_pad", _edge(g))

g = Grid(16, 16)  # Bomb target: bullseye on a post.
_disc(g, 8, 6.5, 5.5, "W")
_disc(g, 8, 6.5, 3.6, "R")
_disc(g, 8, 6.5, 1.6, "W")
g.rect(7, 12, 8, 15, "b")
add("target", _edge(g))

g = Grid(16, 16)  # Dial: gauge face with a needle, on a post.
_disc(g, 8, 6.5, 5.6, "E")
_disc(g, 8, 6.5, 4.0, "w")
g.line(8, 7, 11, 4, "C")
g.put(8, 7, "K")
g.rect(7, 12, 8, 15, "K")
add("dial", _edge(g))

g = Grid(16, 16)  # Repair device: teal box with a wrench.
g.rect(2, 3, 13, 11, "T")
g.rect(2, 3, 13, 3, "M")
g.line(5, 9, 9, 5, "W")
g.rect(9, 4, 11, 4, "W"); g.put(11, 5, "W"); g.put(9, 6, "W")
g.rect(7, 12, 8, 15, "K")
add("repair", _edge(g))

g = Grid(16, 24)  # Clone button: wall plate with a coral button on a post.
g.rect(4, 2, 11, 11, "G")
g.rect(4, 2, 11, 2, "g")
_disc(g, 8, 7, 2.6, "C")
g.put(7, 6, "l")
g.rect(7, 12, 8, 23, "K")
add("clone_button", _edge(g))

g = Grid(16, 24)  # Clone booth: open navy frame with a mint glow.
g.rect(1, 1, 14, 3, "K")
g.rect(1, 1, 2, 23, "K"); g.rect(13, 1, 14, 23, "K")
g.rect(3, 4, 12, 23, "n")
g.rect(3, 4, 12, 4, "M")
g.rect(3, 22, 12, 23, "M")
add("clone_booth", g)


# ---------------- E. Boss animation frames (UI-7, 2026-10-17) ----------------
# 32x32, four frames: a dark core with a purple rim and eight aura sparks that
# turn and swap mint / violet. The eye and pupil stay code-drawn on top.
import math as _m
for _f in range(4):
    g = Grid(32, 32)
    _disc(g, 16, 16, 11.4, "V")
    _disc(g, 16, 16, 9.6, "D")
    for _x, _y in ((10, 9), (11, 8), (9, 10), (12, 8)):
        g.put(_x, _y, "v")
    for _i in range(8):
        _a = _m.radians(_f * 11.25 + _i * 45.0)
        _cx = 15.5 + _m.cos(_a) * 14.2
        _cy = 15.5 + _m.sin(_a) * 14.2
        _ch = "M" if (_i + _f) % 2 == 0 else "v"
        g.put(int(_cx), int(_cy), _ch)
        g.put(int(_cx) + 1, int(_cy), _ch)
        g.put(int(_cx), int(_cy) + 1, _ch)
        g.put(int(_cx) + 1, int(_cy) + 1, _ch)
    add("boss_%d" % _f, _edge(g))


# ---------------- F. Animation frames: characters and devices (UI-7) ----------------
def _shift_up(rows, n=1):
    return rows[n:] + ["." * len(rows[0])] * n


def _player_frames(base, prefix):
    rows = base.rows()
    blink = list(rows)
    blink[6] = blink[6].replace("W", base_ch(rows))
    blink[7] = blink[7].replace("W", "K")
    blink[8] = blink[8].replace("W", base_ch(rows)).replace("K", base_ch(rows), 2)
    blink[8] = rows[8][:2] + blink[8][2:14].replace("K", base_ch(rows)) + rows[8][14:]
    add(prefix + "_blink", from_rows(blink))
    walk0 = rows[:14] + ["..KK.......KK...", "................"]
    walk1 = rows[:14] + ["....KK....KK....", "................"]
    add(prefix + "_walk_0", from_rows(walk0))
    add(prefix + "_walk_1", from_rows(walk1))
    air = _shift_up(rows[:14]) + ["................", "................"]
    air[13] = "...KKKKKKKKKK..."
    add(prefix + "_air", from_rows(air))


def base_ch(rows):
    return "T" if any("T" in r for r in rows) else "O"


_player_frames(ICONS["player_single"], "p1")
_player_frames(ICONS["player_p2"], "p2")

# Tower cap while powered: yellow sparks jump around the terminal (2 frames).
for _f, _spots in enumerate((((3, 2), (12, 4), (4, 6)), ((12, 1), (3, 5), (11, 7)))):
    g = Grid(16, 16)
    g.stamp(ICONS["tower_top"].rows())
    g.rect(5, 2, 10, 5, "L")
    for _x, _y in _spots:
        g.put(_x, _y, "Y")
        g.put(_x + 1, _y, "W")
    add("tower_on_%d" % _f, g)

# Clone booth shimmer: a bright band moving up inside (3 frames).
for _f in range(3):
    g = Grid(16, 24)
    g.stamp(ICONS["clone_booth"].rows())
    _y = 20 - _f * 6
    g.rect(3, _y, 12, _y + 1, "M")
    g.rect(4, _y - 3, 11, _y - 3, "W")
    add("clone_booth_%d" % _f, g)

# Bomb fuse spark (2 frames).
for _f in range(2):
    g = Grid(16, 16)
    g.stamp(ICONS["bomb"].rows())
    g.rect(12, 0, 14, 3, ".")
    g.line(10, 4, 12, 2, "b")
    if _f == 0:
        g.put(13, 1, "Y"); g.put(12, 1, "C"); g.put(13, 2, "C")
    else:
        g.put(13, 1, "W"); g.put(14, 0, "Y"); g.put(12, 0, "Y"); g.put(14, 2, "C")
    add("bomb_%d" % _f, g)


# T1-F (user 2026-10-20): the area-lift door, 16x32 (shown 48x96): a grey
# steel door with a yellow padlock while the area is wrong, open (dark gap,
# the leaf swung to the left) once the area matches.
g = Grid(16, 32)
g.rect(0, 0, 15, 31, "K")
g.rect(1, 1, 14, 30, "G")
g.rect(2, 1, 2, 30, "g")
for _y in (9, 22):
    g.rect(1, _y, 14, _y, "K")
for _x, _y in ((4, 4), (11, 4), (4, 27), (11, 27)):
    g.put(_x, _y, "K")
g.rect(6, 11, 9, 11, "K")  # Padlock shackle.
for _y in (12, 13, 14):
    g.put(5, _y, "K"); g.put(10, _y, "K")
g.rect(4, 15, 11, 20, "K")  # Padlock body.
g.rect(5, 16, 10, 19, "Y")
g.rect(5, 19, 10, 19, "y")
g.rect(7, 17, 8, 18, "K")  # Keyhole.
add("area_door_locked", g)
g = Grid(16, 32)
g.rect(0, 0, 15, 31, "K")
g.rect(1, 1, 14, 30, "D")
g.rect(1, 1, 3, 30, "G")  # The leaf seen edge-on.
g.rect(4, 1, 4, 30, "K")
g.rect(5, 29, 14, 30, "M")  # Mint sill: open.
add("area_door_open", g)


def main(out_dir):
    data = {"palette": PALETTE, "icons": {}}
    for name, g in ICONS.items():
        data["icons"][name] = {"w": g.w, "h": g.h, "rows": g.rows()}
    with open(f"{out_dir}/icons.json", "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
    # Preview sheet: each icon at x8 on cream, 6 per row.
    scale, pad, cols = 8, 16, 6
    cell = max(max(g.w, g.h) for g in ICONS.values()) * scale + pad
    rows_n = math.ceil(len(ICONS) / cols)
    sheet = Image.new("RGB", (cols * cell + pad, rows_n * cell + pad), (0xFD, 0xF1, 0xDE))
    for i, (name, g) in enumerate(ICONS.items()):
        ox = pad + (i % cols) * cell
        oy = pad + (i // cols) * cell
        for y, row in enumerate(g.rows()):
            for x, ch in enumerate(row):
                if ch == ".":
                    continue
                hexv = PALETTE[ch]
                col = tuple(int(hexv[k:k + 2], 16) for k in (0, 2, 4))
                for py in range(scale):
                    for px in range(scale):
                        sheet.putpixel((ox + x * scale + px, oy + y * scale + py), col)
    sheet.save(f"{out_dir}/preview.png")
    print(len(ICONS), "icons")


if __name__ == "__main__":
    main(sys.argv[1])
