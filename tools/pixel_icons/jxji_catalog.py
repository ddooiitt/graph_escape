"""Graph Escape art as JXJI documents (user 2026-10-21: open our pictures in the
installed JXJI app). Every PNG becomes an editable JXJI pixel asset that shares
one palette; numbered pictures (name_0, name_1, ...) of the same size become one
asset with frames. The PNGs themselves are only read, never changed.

python tools/pixel_icons/jxji_catalog.py   -> JXJI/게임_그림.jxji.json, JXJI/후보_그림.jxji.json
"""
import glob
import json
import os
import re
import base64
import io

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SPRITES = os.path.join(ROOT, "assets", "sprites")
OUT = os.path.join(ROOT, "JXJI")
INDEX = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
PAGE_W = 1500
NOW = "2026-10-21T00:00:00Z"

# Pages of the game document: (title, note, name pattern). First match wins.
GAME_PAGES = [
    ("캐릭터", "플레이어 그림. p1·p2 = 멀티 1P·2P, single = 싱글", r"^(p1_|p2_|player_)"),
    ("땅·발판", "월드별 땅 타일·턱·반 블록·판. tile/ledge는 16 px 여백 9-patch", r"^(tile_|half_block|plate|gate_tile|column_socket)"),
    ("위험물", "가시·톱·떨어지는 돌·막대 등", r"^(spike|thorn|saw|falling_rock|moving_hazard|barrier|spear)"),
    ("장치·물건", "복제기·대포·발사대·레버·상자 등", r"^(clone|cannon|launcher|lever|dial|box|ball|arrow|bomb|pencil|shield|repair|target|area_door|area_lift|gate)"),
    ("문·코인·깃발·아이템", "", r"^(door|coin|flag|item_)"),
    ("보스·탑", "", r"^(boss|tower)"),
    ("사망·폭발 연출", "프레임을 넘겨 보면 움직임 순서", r"^(death|explosion)"),
]
CANDIDATE_PAGES = [
    ("characters", "캐릭터 후보"), ("death", "사망 연출 후보"), ("devices", "장치 후보"),
    ("fill", "채움 그림 후보"), ("fuse", "도화선 세트 후보"), ("gaps", "빈 곳 채움 후보"),
    ("gaps/x2", "빈 곳 채움 후보 (2배)"), ("graph_hazards", "그래프 위험물 후보"),
    ("hazards", "위험물 후보"), ("sets", "세트 후보"), ("t2", "T2 그림"),
]


class Doc:
    def __init__(self, name, palette, page_w=PAGE_W, image_w=720):
        self.name = name
        self.page_w = page_w
        self.image_w = image_w
        self.palette = palette
        self.lookup = {c: INDEX[i] for i, c in enumerate(palette)}
        self.assets = {}
        self.nodes = {}
        self.pages = []
        self.serial = 0

    def _id(self, prefix):
        self.serial += 1
        return "%s_%s" % (prefix, base62(self.serial))

    def pixel_asset(self, name, frames):
        """frames: list of (frame name, RGBA image, path), all the same size."""
        w, h = frames[0][1].size
        out = []
        for fname, image, _ in frames:
            rows = []
            for y in range(h):
                row = []
                for x in range(w):
                    r, g, b, a = image.getpixel((x, y))
                    row.append("." if a < 128 else self.lookup["#%02X%02X%02X" % (r, g, b)])
                rows.append("".join(row))
            out.append({"name": fname, "rows": rows})
        aid = self._id("px")
        self.assets[aid] = {"kind": "pixel", "name": name, "w": w, "h": h, "palette": "pal_ge", "frames": out}
        return aid

    def image_asset(self, path):
        with open(path, "rb") as f:
            data = base64.b64encode(f.read()).decode("ascii")
        w, h = load(path).size
        aid = self._id("img")
        self.assets[aid] = {"kind": "image", "name": os.path.basename(path), "mime": "image/png",
                            "w": w, "h": h, "data": "data:image/png;base64," + data}
        return aid

    def fits(self, frames):
        return all(a < 128 or "#%02X%02X%02X" % (r, g, b) in self.lookup
                   for _, image, _ in frames for r, g, b, a in image.getdata())

    def page(self, title, note, items, by_world=False):
        """items: list of (label lines, asset name, frames, card colour)."""
        pid = self._id("pg")
        children = []

        def add(node):
            nid = self._id({"text": "txt", "rect": "rct", "pixel": "pix", "image": "img"}[node["type"]])
            node["parent"] = pid
            self.nodes[nid] = node
            children.append(nid)

        add({"type": "text", "name": "제목", "x": 0, "y": 0, "w": self.page_w, "h": 32,
             "text": title, "fontSize": 24, "fontWeight": 700, "color": "#1C1917"})
        if note:
            add({"type": "text", "name": "설명", "x": 0, "y": 36, "w": self.page_w, "h": 20,
                 "text": note, "fontSize": 14, "fontWeight": 400, "color": "#57534E"})
        x, y, row_h = 0, 76, 0
        world = None
        for lines, name, frames, card in items:
            if by_world and _world(name) != world:
                world = _world(name)
                if x:
                    x, y, row_h = 0, y + row_h + 20, 0
                if world:
                    add({"type": "text", "name": "월드 %d" % world, "x": 0, "y": y, "w": 300, "h": 22,
                         "text": "월드 %d" % world, "fontSize": 16, "fontWeight": 700, "color": "#0E7C6B"})
                    y += 30
            w, h = frames[0][1].size
            pixel = self.fits(frames)
            if pixel:
                scale = 3 if max(w, h) <= 48 else 2 if max(w, h) <= 96 else 1
                dw, dh = w * scale, h * scale
            else:
                dw = min(w, self.image_w)
                dh = round(h * dw / w)
            cell_w = max(dw, 132) + 16
            cell_h = dh + 16 + 18 * len(lines) + 8
            if x and x + cell_w > self.page_w:
                x, y, row_h = 0, y + row_h + 20, 0
            add({"type": "rect", "name": name + " 판", "x": x, "y": y, "w": cell_w, "h": dh + 16,
                 "fill": card, "stroke": "#D6D3CC", "radius": 6})
            if pixel:
                add({"type": "pixel", "name": name, "x": x + (cell_w - dw) // 2, "y": y + 8, "w": dw, "h": dh,
                     "asset": self.pixel_asset(name, frames)})
            else:
                add({"type": "image", "name": name, "x": x + (cell_w - dw) // 2, "y": y + 8, "w": dw, "h": dh,
                     "asset": self.image_asset(frames[0][2]), "fit": "contain", "pixelated": True})
            for i, line in enumerate(lines):
                add({"type": "text", "name": name + " 이름표", "x": x, "y": y + dh + 20 + 18 * i, "w": cell_w, "h": 16,
                     "text": line, "fontSize": 12, "fontWeight": 700 if i == 0 else 400,
                     "color": "#1C1917" if i == 0 else ("#0E7C6B" if "적용됨" in line else "#78716C")})
            x += cell_w + 20
            row_h = max(row_h, cell_h)
        self.pages.append({"id": pid, "name": title, "children": children})

    def gif_asset(self, name, frames, ms):
        """frames: [(frame name, RGBA image, path)] -> one looping GIF (transparent back)."""
        buf = io.BytesIO()
        images = [image for _, image, _ in frames]
        images[0].save(buf, "GIF", save_all=True, append_images=images[1:], duration=ms, loop=0, disposal=2, optimize=False)
        w, h = images[0].size
        aid = self._id("img")
        self.assets[aid] = {"kind": "image", "name": name + ".gif", "mime": "image/gif", "w": w, "h": h,
                            "data": "data:image/gif;base64," + base64.b64encode(buf.getvalue()).decode("ascii")}
        return aid

    def gif_page(self, title, note, items):
        """items: [(asset name, frames, frame ms)] shown as moving GIFs, 4x and nearest."""
        pid = self._id("pg")
        children = []

        def add(node):
            nid = self._id({"text": "txt", "rect": "rct", "image": "img"}[node["type"]])
            node["parent"] = pid
            self.nodes[nid] = node
            children.append(nid)

        add({"type": "text", "name": "제목", "x": 0, "y": 0, "w": self.page_w, "h": 32,
             "text": title, "fontSize": 24, "fontWeight": 700, "color": "#1C1917"})
        add({"type": "text", "name": "설명", "x": 0, "y": 36, "w": self.page_w, "h": 20,
             "text": note, "fontSize": 14, "fontWeight": 400, "color": "#57534E"})
        x, y, row_h = 0, 76, 0
        for name, frames, ms in items:
            w, h = frames[0][1].size
            scale = 4 if max(w, h) <= 48 else 2
            dw, dh = w * scale, h * scale
            cell_w = max(dw, 140) + 16
            if x and x + cell_w > self.page_w:
                x, y, row_h = 0, y + row_h + 20, 0
            add({"type": "rect", "name": name + " 판", "x": x, "y": y, "w": cell_w, "h": dh + 16,
                 "fill": "#FFFFFF", "stroke": "#D6D3CC", "radius": 6})
            add({"type": "image", "name": name, "x": x + (cell_w - dw) // 2, "y": y + 8, "w": dw, "h": dh,
                 "asset": self.gif_asset(name, frames, ms), "fit": "contain", "pixelated": True})
            for i, line in enumerate([name, "%d×%d · %d프레임 · %d ms" % (w, h, len(frames), ms)]):
                add({"type": "text", "name": name + " 이름표", "x": x, "y": y + dh + 20 + 18 * i, "w": cell_w, "h": 16,
                     "text": line, "fontSize": 12, "fontWeight": 700 if i == 0 else 400,
                     "color": "#1C1917" if i == 0 else "#78716C"})
            x += cell_w + 20
            row_h = max(row_h, dh + 16 + 44)
        self.pages.append({"id": pid, "name": title, "children": children})

    def save(self, filename):
        doc = {
            "format": "jxji", "version": 1,
            "meta": {"name": self.name, "revision": 1, "createdAt": NOW, "updatedAt": NOW},
            "settings": {"canvasBackground": "#F2F2EF", "gridSize": 8, "snap": True, "showReviews": True},
            "palettes": {"pal_ge": {"name": "그래프 이스케이프 게임 (%d색)" % len(self.palette), "colors": self.palette}} if self.palette else {},
            "assets": self.assets, "pages": self.pages, "nodes": self.nodes, "reviews": [],
        }
        with open(os.path.join(OUT, filename), "w", encoding="utf-8") as f:
            json.dump(doc, f, ensure_ascii=False, separators=(",", ":"))


def _frame_ms(name):
    """About the game's speed: deaths and explosions 12.5 fps, walking 8, the rest 6 (GIF counts in 10 ms)."""
    if name.startswith(("death", "explosion")):
        return 80
    if "walk" in name or name.startswith("saw"):
        return 120
    return 160


def base62(n):
    s = ""
    while True:
        n, r = divmod(n, 62)
        s = INDEX[r] + s
        if not n:
            return s


def load(path):
    return Image.open(path).convert("RGBA")


def grouped(paths):
    """[(asset name, [(frame name, image, path)])], numbered same-size pictures joined."""
    groups = {}
    order = []
    for p in sorted(paths, key=_natural):
        stem = os.path.splitext(os.path.basename(p))[0]
        m = re.match(r"^(.*)_(\d+)$", stem)
        base = m.group(1) if m else stem
        image = load(p)
        key = (base, image.size) if m else (stem, None)
        if key not in groups:
            groups[key] = []
            order.append(key)
        groups[key].append((stem, image, p))
    out = []
    for key in order:
        frames = groups[key]
        name = key[0] if len(frames) > 1 else frames[0][0]
        out.append((name, frames))
    return out


def _natural(path):
    return [int(t) if t.isdigit() else t for t in re.split(r"(\d+)", os.path.basename(path))]


def _world(name):
    m = re.search(r"_w([123])(?:_|$)", name)
    return int(m.group(1)) if m else 0


def label(name, frames, extra):
    w, h = frames[0][1].size
    second = "%d×%d" % (w, h) + (" · %d프레임" % len(frames) if len(frames) > 1 else "")
    world = _world(name)
    if world:
        second += " · 월드 %d" % world
    return [name, second] + ([extra] if extra else [])


def palette(paths):
    colours = set()
    for p in paths:
        colours |= {"#%02X%02X%02X" % px[:3] for px in load(p).getdata() if px[3] >= 128}
    if len(colours) > len(INDEX):
        raise SystemExit("too many colours for one JXJI palette: %d" % len(colours))

    def lum(c):
        r, g, b = (int(c[i:i + 2], 16) for i in (1, 3, 5))
        return 0.299 * r + 0.587 * g + 0.114 * b
    return sorted(colours, key=lum)


# S6 (user 2026-10-21): every map capture (JXJI/maps, by the UXUI session) as
# plain images, one page per mode / world.
MAP_PAGES = [
    ("튜토리얼", "튜토리얼", None, "연습 단계 1~12"),
    ("싱글 퍼즐", "싱글퍼즐", None, "스테이지 1~16, 편집 화면의 맵 영역"),
    ("싱글 모험 · 월드 1", "싱글모험", None, "스테이지 1-1~1-6, 구역 1~3"),
    ("멀티 퍼즐", "멀티퍼즐", None, "스테이지 1~6 · 연결 없이 찍어 플레이어가 없고 출구가 흰 상자로 보임"),
    ("멀티 모험 · 월드 1", "멀티모험", 1, "스테이지 1~3, 구역 1~3 · 연결 없이 찍어 플레이어가 없음"),
    ("멀티 모험 · 월드 2", "멀티모험", 2, "스테이지 4~6, 구역 1~3 · 연결 없이 찍어 플레이어가 없음"),
    ("멀티 모험 · 월드 3", "멀티모험", 3, "스테이지 7~9, 구역 1~3 · 연결 없이 찍어 플레이어가 없음"),
]


def maps():
    doc = Doc("그래프 이스케이프 · 맵 전체", [], page_w=1880, image_w=900)
    for title, folder, world, note in MAP_PAGES:
        items = []
        for path in sorted(glob.glob(os.path.join(OUT, "maps", folder, "*.png")), key=_natural):
            stem = os.path.splitext(os.path.basename(path))[0]
            m = re.search(r"_(\d+)-(\d+)", stem)
            if world and m and (int(m.group(1)) + 2) // 3 != world:
                continue
            image = load(path)
            items.append(([stem, "%d×%d" % image.size], stem, [(stem, image, path)], "#FFFFFF"))
        doc.page(title, note, items)
    doc.save("맵_전체.jxji.json")


def main():
    os.makedirs(OUT, exist_ok=True)
    world = glob.glob(os.path.join(SPRITES, "world", "*.png"))
    ui = glob.glob(os.path.join(SPRITES, "ui", "*.png"))
    cand = glob.glob(os.path.join(SPRITES, "r4_candidates", "*", "*.png")) + \
        glob.glob(os.path.join(SPRITES, "r4_candidates", "*", "*", "*.png"))
    samples = glob.glob(os.path.join(SPRITES, "r4_samples", "*.png"))
    pal = palette(world + ui + cand)
    applied = set(json.load(open(os.path.join(ROOT, "tools", "pixel_icons", "r4_applied.json"), encoding="utf-8")))

    game = Doc("그래프 이스케이프 · 게임에 쓰는 그림", pal)
    groups = grouped(world)
    used = set()
    for title, note, pattern in GAME_PAGES:
        items = [(n, f) for n, f in groups if re.match(pattern, n) and n not in used]
        items.sort(key=lambda it: (_world(it[0]), _natural(it[0])))
        used |= {n for n, _ in items}
        game.page(title, note, [(label(n, f, ""), n, f, "#FFFFFF") for n, f in items], by_world=True)
    rest = [(n, f) for n, f in groups if n not in used]
    if rest:
        game.page("기타", "위 분류에 안 들어간 그림", [(label(n, f, ""), n, f, "#FFFFFF") for n, f in rest])
    game.page("UI 아이콘", "메뉴·HUD 아이콘(흰색이라 어두운 판 위에 둠)",
              [(label(n, f, ""), n, f, "#2B2F37") for n, f in grouped(ui)])
    # User 2026-10-30: JXJI plays GIFs, so every picture with frames also moves.
    moving = [(n, f, _frame_ms(n)) for n, f in groups if len(f) > 1]
    moving.sort(key=lambda it: _natural(it[0]))
    game.gif_page("움직이는 그림 (GIF)", "프레임이 여럿인 그림을 게임 속도로 돌린 GIF · 4배(큰 그림 2배) · 위 페이지의 도트 에셋과 같은 그림", moving)
    game.save("게임_그림.jxji.json")

    cands = Doc("그래프 이스케이프 · 후보 그림", pal)
    for folder, title in CANDIDATE_PAGES:
        paths = glob.glob(os.path.join(SPRITES, "r4_candidates", *folder.split("/"), "*.png"))
        items = []
        for n, f in grouped(paths):
            done = all(stem in applied for stem, _, _ in f) or n in applied
            items.append((label(n, f, "적용됨" if done else "후보"), n, f, "#FFFFFF"))
        cands.page(title, "r4_candidates/%s · 초록 \"적용됨\" = 게임에 들어간 그림" % folder, items)
    cands.page("R4 표본", "r4_samples · 처음 그림 방향을 정할 때 쓴 표본",
               [(label(n, f, ""), n, f, "#FFFFFF") for n, f in grouped(samples)])
    cands.save("후보_그림.jxji.json")
    maps()
    for name in ("게임_그림.jxji.json", "후보_그림.jxji.json", "맵_전체.jxji.json"):
        print(name, os.path.getsize(os.path.join(OUT, name)))


if __name__ == "__main__":
    main()
