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


def main(out_dir):
    data = {"palette": PALETTE, "icons": {}}
    for name, g in ICONS.items():
        data["icons"][name] = {"w": g.w, "h": g.h, "rows": g.rows()}
    with open(f"{out_dir}/icons.json", "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
    # Preview sheet: each icon at x8 on cream, 6 per row.
    scale, pad, cols = 8, 16, 6
    cell = 24 * scale + pad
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
