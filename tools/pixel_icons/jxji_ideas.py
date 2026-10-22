"""Concept pictures for docs/idea_imaginary_and_3d.md (user 2026-10-22) as one
JXJI document. Every curve is computed here from the formula (complex numbers for
the imaginary world, z = f(x, w) slices for the 3D idea), not drawn by hand.
The game itself is not touched.

python tools/pixel_icons/jxji_ideas.py   -> JXJI/허수_3D_구상.jxji.json
                                            (+ a preview sheet path with --sheet <png>)
"""
import base64
import cmath
import io
import json
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
WORLD = os.path.join(ROOT, "assets", "sprites", "world")
OUT = os.path.join(ROOT, "JXJI", "허수_3D_구상.jxji.json")
NOW = "2026-10-22T00:00:00Z"
INDEX = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
PAGE_W = 1600
SS = 3  # supersampling for smooth curves

NAVY = (0x21, 0x38, 0x4F)
INK = (0x1C, 0x19, 0x17)
SUB = (0x57, 0x53, 0x4E)
GRID = (0xE4, 0xDF, 0xD5)
AXIS = (0x8C, 0x92, 0x8F)
PAPER = (0xFF, 0xFF, 0xFF)
REAL = (0x0E, 0x7C, 0x6B)       # real world ground (teal)
IMAG = (0x7B, 0x4F, 0xB0)       # imaginary world ground Re (purple)
SHADOW = (0xB8, 0x9C, 0xDB)     # shadow line Im (light purple, dashed)
ROOT_C = (0xE2, 0x72, 0x5B)     # roots / markers (red)
GOLD = (0xD9, 0xA4, 0x2B)


def font(size, bold=True):
    path = "C:/Windows/Fonts/malgunbd.ttf" if bold else "C:/Windows/Fonts/malgun.ttf"
    return ImageFont.truetype(path, size) if os.path.exists(path) else ImageFont.load_default()


# ---------------------------------------------------------------- maths
def re_im(f, p, t):
    v = f(complex(p, t))
    return v.real, v.imag


def zeros_on_line(f, p, lo, hi, n=4000):
    """t in [lo, hi] where f(p + i t) = 0 (both parts), by sampling |f| and refining."""
    out = []
    ts = [lo + (hi - lo) * k / n for k in range(n + 1)]
    mags = [abs(f(complex(p, t))) for t in ts]
    for k in range(1, n):
        if mags[k] <= mags[k - 1] and mags[k] <= mags[k + 1] and mags[k] < 0.05:
            a, b = ts[k - 1], ts[k + 1]
            for _ in range(60):  # golden-ish shrink on |f|
                m1, m2 = a + (b - a) / 3, b - (b - a) / 3
                if abs(f(complex(p, m1))) < abs(f(complex(p, m2))):
                    b = m2
                else:
                    a = m1
            t = (a + b) / 2
            if abs(f(complex(p, t))) < 1e-6 and not any(abs(t - u) < 1e-3 for u in out):
                out.append(round(t, 6))
    return out


def real_roots(f, lo, hi, n=4000):
    out = []
    xs = [lo + (hi - lo) * k / n for k in range(n + 1)]
    for a, b in zip(xs, xs[1:]):
        fa, fb = f(complex(a, 0)).real, f(complex(b, 0)).real
        if fa == 0 or fa * fb < 0 or (abs(fa) < 1e-9):
            for _ in range(60):
                m = (a + b) / 2
                fm = f(complex(m, 0)).real
                if fa * fm <= 0:
                    b = m
                else:
                    a, fa = m, fm
            r = round((a + b) / 2, 6)
            if not any(abs(r - u) < 1e-3 for u in out):
                out.append(r)
    # double roots (touching, no sign change): local minima of |f| reaching 0
    for k in range(1, n):
        v = [abs(f(complex(x, 0))) for x in xs[k - 1:k + 2]]
        if v[1] <= v[0] and v[1] <= v[2] and v[1] < 1e-6 and not any(abs(xs[k] - u) < 1e-3 for u in out):
            out.append(round(xs[k], 6))
    return sorted(out)


# ---------------------------------------------------------------- 2D plots
class Plot:
    """One graph box. Units -> pixels, drawn at SS x and shrunk at the end."""

    def __init__(self, w, h, xr, yr, title="", xlabel="x", ylabel="y", bg=PAPER):
        self.w, self.h, self.xr, self.yr = w, h, xr, yr
        self.img = Image.new("RGB", (w * SS, h * SS), bg)
        self.d = ImageDraw.Draw(self.img)
        self.pad = (36, 30 if title else 12, 14, 26)  # left, top, right, bottom
        self.title, self.xlabel, self.ylabel = title, xlabel, ylabel
        self.texts = []
        self._grid()

    def px(self, x, y):
        l, t, r, b = self.pad
        X = l + (x - self.xr[0]) / (self.xr[1] - self.xr[0]) * (self.w - l - r)
        Y = t + (self.yr[1] - y) / (self.yr[1] - self.yr[0]) * (self.h - t - b)
        return X * SS, Y * SS

    def _grid(self):
        for gx in range(math.ceil(self.xr[0]), math.floor(self.xr[1]) + 1):
            self.d.line([self.px(gx, self.yr[0]), self.px(gx, self.yr[1])], fill=GRID, width=SS)
        for gy in range(math.ceil(self.yr[0]), math.floor(self.yr[1]) + 1):
            self.d.line([self.px(self.xr[0], gy), self.px(self.xr[1], gy)], fill=GRID, width=SS)
        self.d.line([self.px(self.xr[0], 0), self.px(self.xr[1], 0)], fill=AXIS, width=2 * SS)
        self.d.line([self.px(0, self.yr[0]), self.px(0, self.yr[1])], fill=AXIS, width=2 * SS)
        l, t, r, b = self.pad
        self.text((self.w - r - 4, self.px(0, 0)[1] / SS + 3), self.xlabel, 13, SUB, "ra")
        self.text((self.px(0, 0)[0] / SS + 5, t), self.ylabel, 13, SUB, "la")
        for gx in range(math.ceil(self.xr[0]), math.floor(self.xr[1]) + 1):
            if gx and self.xr[0] < gx < self.xr[1] and (self.xr[1] - self.xr[0] <= 8 or gx % 2 == 0):
                X, Y = self.px(gx, 0)
                self.text((X / SS, Y / SS + 3), str(gx), 11, AXIS, "ma")
        for gy in range(math.ceil(self.yr[0]), math.floor(self.yr[1]) + 1):
            if gy and self.yr[0] < gy < self.yr[1] and (self.yr[1] - self.yr[0] <= 8 or gy % 2 == 0):
                X, Y = self.px(0, gy)
                self.text((X / SS - 4, Y / SS), str(gy), 11, AXIS, "rm")
        if self.title:
            self.text((10, 6), self.title, 15, INK, "la")

    def curve(self, fn, colour, width=3, dash=None, xr=None, n=600):
        lo, hi = xr or self.xr
        pts = []
        segs = []
        for k in range(n + 1):
            x = lo + (hi - lo) * k / n
            y = fn(x)
            if y is None or not math.isfinite(y) or y < self.yr[0] - 50 or y > self.yr[1] + 50:
                if len(pts) > 1:
                    segs.append(pts)
                pts = []
                continue
            pts.append(self.px(x, y))
        if len(pts) > 1:
            segs.append(pts)
        l, t, r, b = self.pad
        clip = Image.new("L", self.img.size, 0)
        ImageDraw.Draw(clip).rectangle([l * SS, t * SS, (self.w - r) * SS, (self.h - b) * SS], fill=255)
        layer = self.img.copy()
        ld = ImageDraw.Draw(layer)
        for seg in segs:
            if dash:
                acc, on = 0.0, True
                for a, b2 in zip(seg, seg[1:]):
                    step = math.dist(a, b2)
                    if on:
                        ld.line([a, b2], fill=colour, width=width * SS)
                    acc += step
                    if acc > dash * SS:
                        acc, on = 0.0, not on
            else:
                ld.line(seg, fill=colour, width=width * SS, joint="curve")
        self.img.paste(layer, (0, 0), clip)

    def vline(self, x, colour, dash=True, width=2):
        y0, y1 = self.yr
        n = 40
        for k in range(n):
            if dash and k % 2:
                continue
            a = y0 + (y1 - y0) * k / n
            b = y0 + (y1 - y0) * (k + 1) / n
            self.d.line([self.px(x, a), self.px(x, b)], fill=colour, width=width * SS)

    def dot(self, x, y, colour, r=5, label=None, where="a"):
        X, Y = self.px(x, y)
        self.d.ellipse([X - r * SS, Y - r * SS, X + r * SS, Y + r * SS], fill=colour, outline=PAPER, width=SS)
        if label:
            off = {"a": (0, -10, "md"), "b": (0, 9, "ma"), "r": (9, 0, "lm"), "l": (-9, 0, "rm")}[where]
            self.text((X / SS + off[0], Y / SS + off[1]), label, 12, colour, off[2])

    def text(self, xy, s, size, colour, anchor="la"):
        self.texts.append((xy, s, size, colour, anchor))

    def image(self):
        out = self.img.resize((self.w, self.h), Image.LANCZOS)
        d = ImageDraw.Draw(out)
        for (x, y), s, size, colour, anchor in self.texts:
            d.text((x, y), s, font=font(size), fill=colour, anchor=anchor)
        d.rectangle([0, 0, self.w - 1, self.h - 1], outline=GRID)
        return out


# ---------------------------------------------------------------- pixel scenes
def sprite(name):
    return Image.open(os.path.join(WORLD, name + ".png")).convert("RGBA")


def pixel_scene(fn, xr, yr, cols=120, rows=64, sky=(0x9F, 0xB8, 0xC9), ground="tile_w1",
                shadow=None, scale=4):
    """A game-like strip: the ground under y = fn(x) filled with the world tile
    pattern (one texel column per sample), optional dashed shadow line."""
    img = Image.new("RGBA", (cols, rows), sky + (255,))
    tile = sprite(ground)
    tex = tile.crop((16, 16, 48, 48))
    top = tile.crop((16, 0, 48, 6))

    def row_of(y):
        return round((yr[1] - y) / (yr[1] - yr[0]) * (rows - 1))

    for c in range(cols):
        x = xr[0] + (xr[1] - xr[0]) * c / (cols - 1)
        r0 = max(0, min(rows, row_of(fn(x))))
        for r in range(r0, rows):
            depth = r - r0
            src = top.getpixel((c % 32, depth)) if depth < 6 else tex.getpixel((c % 32, (r - r0) % 32))
            img.putpixel((c, r), src)
    if shadow:
        for c in range(cols):
            if (c // 2) % 2:
                continue
            x = xr[0] + (xr[1] - xr[0]) * c / (cols - 1)
            r = row_of(shadow(x))
            if 0 <= r < rows:
                img.putpixel((c, r), SHADOW + (255,))
    return img, (lambda x: round((x - xr[0]) / (xr[1] - xr[0]) * (cols - 1))), row_of


def paste(img, spr, x, bottom):
    """Stand the sprite's lowest opaque row on `bottom` (sprites have empty rows below)."""
    low = spr.getbbox()[3]
    img.alpha_composite(spr, (int(x - spr.width / 2), int(bottom - low)))


def badge(d, xy, s, colour=NAVY, size=16):
    f = font(size)
    if xy is None:  # top-left corner
        xy = (14 + d.textlength(s, font=f) / 2, 26)
    l, t, r, b = d.textbbox(xy, s, font=f, anchor="mm")
    d.rounded_rectangle([l - 7, t - 4, r + 7, b + 4], radius=5, fill=colour)
    d.text(xy, s, font=f, fill=PAPER, anchor="mm")


def big(img, scale):
    return img.resize((img.width * scale, img.height * scale), Image.NEAREST).convert("RGB")


# ---------------------------------------------------------------- document
class Doc:
    def __init__(self, name):
        self.name = name
        self.assets, self.nodes, self.pages = {}, {}, []
        self.serial = 0
        self.previews = []

    def _id(self, prefix):
        self.serial += 1
        s, n = "", self.serial
        while True:
            n, r = divmod(n, 62)
            s = INDEX[r] + s
            if not n:
                break
        return "%s_%s" % (prefix, s)

    def new_page(self, title, note):
        self.cur = {"id": self._id("pg"), "name": title, "children": []}
        self.pages.append(self.cur)
        self.canvas = Image.new("RGB", (PAGE_W, 2400), (0xF2, 0xF2, 0xEF))
        self.bottom = 0
        self.text(0, 0, PAGE_W, 34, title, 26, True, INK)
        if note:
            self.text(0, 40, PAGE_W, 22, note, 15, False, SUB)

    def _add(self, prefix, node):
        nid = self._id(prefix)
        node["parent"] = self.cur["id"]
        self.nodes[nid] = node
        self.cur["children"].append(nid)
        self.bottom = max(self.bottom, node["y"] + node["h"])

    def text(self, x, y, w, h, s, size, bold, colour):
        s = wrap(s, w, font(size, bold))
        h = max(h, round(size * 1.45) * (s.count("\n") + 1))
        self._add("txt", {"type": "text", "name": s.split("\n")[0][:24], "x": x, "y": y, "w": w, "h": h,
                          "text": s, "fontSize": size, "fontWeight": 700 if bold else 400,
                          "lineHeight": 1.45, "color": "#%02X%02X%02X" % colour})
        ImageDraw.Draw(self.canvas).multiline_text((x, y), s, font=font(size, bold), fill=colour, spacing=round(size * 0.45))

    def picture(self, x, y, image, name, caption=None):
        buf = io.BytesIO()
        image.save(buf, "PNG", optimize=True)
        aid = self._id("img")
        self.assets[aid] = {"kind": "image", "name": name + ".png", "mime": "image/png",
                            "w": image.width, "h": image.height,
                            "data": "data:image/png;base64," + base64.b64encode(buf.getvalue()).decode("ascii")}
        self._add("img", {"type": "image", "name": name, "x": x, "y": y, "w": image.width, "h": image.height,
                          "asset": aid, "fit": "contain", "pixelated": False})
        self.canvas.paste(image.convert("RGB"), (x, y))
        if caption:
            self.text(x, y + image.height + 6, image.width, 40, caption, 13, False, SUB)

    def end_page(self):
        self.previews.append(self.canvas.crop((0, 0, PAGE_W, self.bottom + 10)))

    def save(self):
        doc = {"format": "jxji", "version": 1,
               "meta": {"name": self.name, "revision": 1, "createdAt": NOW, "updatedAt": NOW},
               "settings": {"canvasBackground": "#F2F2EF", "gridSize": 8, "snap": True, "showReviews": True},
               "palettes": {}, "assets": self.assets, "pages": self.pages, "nodes": self.nodes, "reviews": []}
        with open(OUT, "w", encoding="utf-8") as f:
            json.dump(doc, f, ensure_ascii=False, separators=(",", ":"))


def imag_name(t):
    """0, i, -i, 2i ..."""
    if not t:
        return "0"
    return ("-" if t < 0 else "") + ("i" if abs(t) == 1 else fmt(abs(t)) + "i")


def wrap(s, w, f):
    probe = ImageDraw.Draw(Image.new("RGB", (1, 1)))
    out = []
    for para in s.split("\n"):
        line = ""
        for word in para.split(" "):
            test = (line + " " + word) if line else word
            if line and probe.textlength(test, font=f) > w:
                out.append(line)
                line = word
            else:
                line = test
        out.append(line)
    return "\n".join(out)


def fmt(v):
    return ("%.3f" % v).rstrip("0").rstrip(".")


# ---------------------------------------------------------------- pages
FUNCS = [  # name, f(z), note
    ("x²", lambda z: z * z, "골짜기가 산이 됨"),
    ("x² + 1", lambda z: z * z + 1, "숨은 근 ±i가 땅에 닿음"),
    ("x³", lambda z: z ** 3, "바닥 평평, 모양은 그림자로"),
    ("sin x", cmath.sin, "바닥 평평, 그림자 = sinh t"),
    ("cos x", cmath.cos, "물결이 그릇(cosh t)이 됨"),
    ("e^x", cmath.exp, "지수함수가 물결이 됨 (오일러)"),
]


def page_concept(doc):
    f = lambda z: z * z + 1
    p = 0.5
    doc.new_page("1. 허수 세계 개념 — 같은 식, 다른 지형",
                 "예: f(x) = x² + 1, 들어가는 점 p = 0.5. 실수 세계 x = p에서 C → 복소 직선 x = p + i·t 위를 걷는다.")
    a = Plot(500, 360, (-3, 3), (-1, 5), "① 실수 세계  y = f(x)", "x", "y")
    a.curve(lambda x: f(complex(x, 0)).real, REAL)
    a.vline(p, ROOT_C)
    a.dot(p, f(p).real, ROOT_C, 6, "x = p = 0.5  (여기서 C)", "r")
    doc.picture(0, 80, a.image(), "실수 세계", "땅 = f(x). 실근이 없어 땅(0)에 닿지 않는다.")

    b = Plot(380, 360, (-2, 2), (-2.5, 2.5), "② 복소평면에서 x가 움직이는 길", "Re x", "Im x")
    b.vline(p, IMAG, dash=False, width=3)
    b.curve(lambda x: 0.0, REAL, 4, xr=(-2, 2))
    for t in zeros_on_line(f, 0, -3, 3):
        b.dot(0, t, ROOT_C, 5, "근 %si" % ("+" if t > 0 else "-"), "r")
    b.dot(p, 0, ROOT_C, 6, "p", "b")
    b.text((b.px(p, 2.1)[0] / SS + 8, b.px(p, 2.1)[1] / SS), "x = p + i·t", 13, IMAG, "lm")
    b.text((b.px(-1.9, 0)[0] / SS, b.px(-1.9, 0)[1] / SS - 12), "실수 세계 = 이 가로줄", 12, REAL, "ld")
    doc.picture(520, 80, b.image(), "복소 직선", "실수 세계는 가로줄(Im x = 0), 허수 세계는 p를 지나는 세로줄.")

    c = Plot(560, 360, (-3, 3), (-3, 5), "③ 허수 세계  땅 = Re f(p+it), 그림자 = Im", "t", "")
    c.curve(lambda t: re_im(f, p, t)[0], IMAG)
    c.curve(lambda t: re_im(f, p, t)[1], SHADOW, 3, dash=7)
    c.dot(0, f(p).real, ROOT_C, 6, "t = 0: 높이 %s = f(p)" % fmt(f(p).real), "a")
    doc.picture(920, 80, c.image(), "허수 세계",
                "Re f(0.5 + it) = 1.25 - t² (밟는 땅), Im = t (점선, 밟을 수 없음).\nt = 0에서 두 세계 높이가 같아 들어가는 순간 발밑이 끊기지 않는다.")
    doc.text(0, 520, PAGE_W, 24, "색: 초록 = 실수 세계 땅 · 보라 = 허수 세계 땅(Re) · 연보라 점선 = 그림자 선(Im) · 빨강 = 들어가는 점·근",
             14, True, NAVY)
    doc.end_page()


def page_functions(doc):
    doc.new_page("2. 함수별 비교 (p = 0, 즉 x = i·t)",
                 "왼쪽 실수 세계 y = f(x), 오른쪽 허수 세계 땅 Re f(it)·그림자 Im f(it). 두 칸 축 크기 같음(-3~3). 빨간 점 = 근(f = 0).")
    w, h = 360, 220
    for i, (name, f, note) in enumerate(FUNCS):
        col, row = i % 2, i // 2
        x0 = col * 790
        y0 = 80 + row * 290
        a = Plot(w, h, (-3, 3), (-3, 3), "실수  y = %s" % name, "x", "")
        a.curve(lambda x, f=f: f(complex(x, 0)).real, REAL)
        for r in real_roots(f, -3, 3):
            a.dot(r, 0, ROOT_C, 5)
        b = Plot(w, h, (-3, 3), (-3, 3), "허수  땅 Re · 그림자 Im", "t", "")
        b.curve(lambda t, f=f: re_im(f, 0, t)[1], SHADOW, 3, dash=7)
        b.curve(lambda t, f=f: re_im(f, 0, t)[0], IMAG)
        hidden = zeros_on_line(f, 0, -3, 3)
        for t in hidden:
            b.dot(t, 0, ROOT_C, 5, ("t = %s" % fmt(t)) if t else None, "a")
        doc.picture(x0, y0, a.image(), name + " 실수")
        doc.picture(x0 + w + 10, y0, b.image(), name + " 허수")
        roots = ", ".join(imag_name(t) for t in hidden) or "없음"
        doc.text(x0, y0 + h + 6, 2 * w + 10, 40, "%s — %s.  허수 세계 근: %s" % (name, note, roots), 13, False, SUB)
    doc.end_page()


def page_p_shift(doc):
    f = lambda z: z * z - 2 * z + 2
    doc.new_page("3. p를 바꾸면 — x² - 2x + 2 (근 1 ± i)",
                 "어디서 들어가느냐가 퍼즐이 된다. p = 0에서는 땅에 닿지 않고, p = 1에서 들어가면 땅이 1 - t²가 되어 t = ±1에서 0에 닿는다.")
    a = Plot(480, 340, (-2, 4), (-1, 6), "실수 세계  y = x² - 2x + 2", "x", "y")
    a.curve(lambda x: f(complex(x, 0)).real, REAL)
    for p, lab in ((0, "p = 0"), (1, "p = 1")):
        a.vline(p, ROOT_C if p else AXIS)
        a.dot(p, f(p).real, ROOT_C if p else AXIS, 6, lab, "r")
    doc.picture(0, 80, a.image(), "실수 세계")
    for i, p in enumerate((0, 1)):
        b = Plot(500, 340, (-3, 3), (-3, 5), "허수 세계  p = %d" % p, "t", "")
        b.curve(lambda t, p=p: re_im(f, p, t)[1], SHADOW, 3, dash=7)
        b.curve(lambda t, p=p: re_im(f, p, t)[0], IMAG)
        b.dot(0, f(p).real, AXIS, 5)
        hidden = zeros_on_line(f, p, -3, 3)
        for t in hidden:
            b.dot(t, 0, ROOT_C, 6, "근 %s %s i" % (p, "+" if t > 0 else "-"), "a")
        cap = ("땅 Re = 2 - t², 그림자 Im = -2t. 근이 이 줄에 없어 땅 높이와 그림자가 동시에 0이 되지 않음."
               if p == 0 else "땅 Re = 1 - t², 그림자 Im = 0. t = %s에서 땅에 닿음 = 숨은 근." % ", ".join(fmt(t) for t in hidden))
        doc.picture(500 + i * 520, 80, b.image(), "허수 p=%d" % p, cap)
    doc.end_page()


def page_single(doc):
    doc.new_page("4. 싱글: C로 세계 오가기",
                 "만화 3컷. 실수 세계 땅 = 0.25x² + 1(실근 없음). 허수 세계(p = 0) 땅 = 1 - 0.25t², 숨은 근 t = ±2에 스위치. 게임 도트(월드 1 타일·큐브 캐릭터)로 그림.")
    real = lambda x: 0.25 * x * x + 1
    imag_re = lambda t: re_im(lambda z: 0.25 * z * z + 1, 0, t)[0]
    xr, yr, S = (-5, 5), (-3, 7), 4
    player, lever_off, lever_on, gate = sprite("player_single"), sprite("lever_off"), sprite("lever_on"), sprite("gate_tile")

    def scene(panel):
        if panel == 2:
            img, cx, ry = pixel_scene(imag_re, xr, yr, rows=80, sky=(0x5A, 0x4E, 0x6E), ground="tile_w3",
                                      shadow=lambda t: re_im(lambda z: 0.25 * z * z + 1, 0, t)[1] + 0.02)
        else:
            img, cx, ry = pixel_scene(real, xr, yr, rows=80)
        # The blocking wall right of the player in the real world (open in panel 3).
        if panel != 2:
            wx = cx(2.2)
            for k in range(2 if panel == 1 else 0):
                img.alpha_composite(gate, (wx - 8, ry(real(2.2)) - 16 * (k + 1)))
        if panel == 1:
            paste(img, player, cx(0), ry(real(0)))
        elif panel == 2:
            paste(img, lever_on, cx(2), ry(0) + 1)
            paste(img, lever_off, cx(-2), ry(0) + 1)
            paste(img, player, cx(1.7), ry(imag_re(1.7)))
        else:
            paste(img, player, cx(0), ry(real(0)))
        out = big(img, S)
        d = ImageDraw.Draw(out)
        if panel == 1:
            badge(d, (cx(0) * S, (ry(real(0)) - 26) * S), "C")
            d.text((cx(2.2) * S, (ry(real(2.2)) - 40) * S), "막힌 벽", font=font(15), fill=INK, anchor="mm")
        elif panel == 2:
            d.text((cx(-2) * S, (ry(0) - 36) * S), "숨은 근 t = -2", font=font(14), fill=PAPER, anchor="mm")
            d.text((cx(2) * S, (ry(0) - 36) * S), "숨은 근 t = 2", font=font(14), fill=PAPER, anchor="mm")
            badge(d, (cx(0) * S, (ry(1) - 22) * S), "t = 0 (들어온 곳)", IMAG, 13)
        else:
            badge(d, (cx(0) * S, (ry(real(0)) - 26) * S), "C → x = p")
            d.text((cx(2.2) * S + 60, (ry(real(2.2)) - 16) * S), "벽 열림 →", font=font(15), fill=INK, anchor="mm")
        return out

    caps = ["① 실수 세계 x = 0. 오른쪽 벽에 막힘 → C",
            "② 허수 세계 t = 0에 나타남(높이 1 그대로). 땅 1 - 0.25t²를 걸어 숨은 근 t = 2의 스위치를 누름",
            "③ 다시 C → 들어온 점 x = 0으로 돌아옴. 스위치로 벽이 열려 지나감"]
    for i in range(3):
        img = scene(i + 1)
        doc.picture(i * (img.width + 20), 80, img, "컷 %d" % (i + 1), caps[i])
    doc.text(0, 80 + 80 * S + 70, PAGE_W, 50,
             "기본안: 허수 세계에서는 그래프 편집 불가(관찰·이동만). 실수 세계에서 식을 바꾸면 허수 지형이 같이 바뀐다.\n"
             "다른 퍼즐: 그림자 선(점선) 높이가 맞을 때 열리는 문, 실수 세계 벽을 허수 세계로 우회.", 14, False, SUB)
    doc.end_page()


def page_multi(doc):
    doc.new_page("5. 멀티: P1 실수 / P2 허수",
                 "같은 식(그래프)을 공유. 큰 화면 = 자기 세계, 구석 거울 창 = 상대 세계·상대 위치(몸을 겹쳐 그리지 않음). 예: f(x) = x² - 2x + 2, P2는 p = 1에서 들어감.")
    f = lambda z: 0.3 * (z * z - 2 * z + 2)
    real = lambda x: f(complex(x, 0)).real
    imre = lambda t: re_im(f, 1, t)[0]
    imim = lambda t: re_im(f, 1, t)[1]
    p1, p2 = sprite("p1_walk_0"), sprite("p2_walk_0")

    def screen(me):
        if me == 1:
            main, cx, ry = pixel_scene(real, (-4, 6), (-3, 5), 160, 90)
            paste(main, p1, cx(-1.5), ry(real(-1.5)))
            mini, mx, my = pixel_scene(imre, (-4, 4), (-3, 5), 160, 90, (0x5A, 0x4E, 0x6E), "tile_w3", imim)
            paste(mini, p2, mx(-1), my(imre(-1)))
        else:
            main, cx, ry = pixel_scene(imre, (-4, 4), (-3, 5), 160, 90, (0x5A, 0x4E, 0x6E), "tile_w3", imim)
            paste(main, p2, cx(-1), ry(imre(-1)))
            mini, mx, my = pixel_scene(real, (-4, 6), (-3, 5), 160, 90)
            paste(mini, p1, mx(-1.5), my(real(-1.5)))
        out = big(main, 4)
        m = big(mini, 1).resize((200, 112), Image.NEAREST)
        d = ImageDraw.Draw(out)
        d.rectangle([out.width - 222, 10, out.width - 10, 132], fill=NAVY)
        out.paste(m, (out.width - 216, 16))
        d.text((out.width - 116, 140), "거울 창: %s 세계" % ("P2 허수" if me == 1 else "P1 실수"), font=font(14), fill=PAPER,
               anchor="ma", stroke_width=3, stroke_fill=NAVY)
        badge(d, None, "P%d · %s" % (me, "실수 세계" if me == 1 else "허수 세계 p = 1"), (0x2F, 0x6F, 0xC0) if me == 1 else IMAG, 15)
        return out

    a, b = screen(1), screen(2)
    doc.picture(0, 80, a, "P1 화면", "P1 화면: 땅 = 0.3(x² - 2x + 2). 실근 없음 → 땅(0)에 닿지 않음.")
    doc.picture(a.width + 20, 80, b, "P2 화면", "P2 화면(p = 1): 땅 = 0.3(1 - t²), t = ±1에서 0 = 숨은 근 1 ± i.")
    y = 80 + a.height + 60
    cards = [("실근 스위치 → 상대 문", "P1이 실수 세계 땅이 0인 곳(실근)의 스위치를 누르면 P2 세계의 문이 열림.", REAL),
             ("숨은 근 → 상대 다리", "P2가 허수 세계 숨은 근(땅 0)에 서 있으면 P1 세계에 다리가 생김.", IMAG),
             ("그림자 높이 → 전기", "그림자 선(Im)이 정해진 높이를 지나는 구간에서만 전기 장치가 켜짐.", GOLD)]
    for i, (title, body, colour) in enumerate(cards):
        card = Image.new("RGB", (500, 120), PAPER)
        d = ImageDraw.Draw(card)
        d.rectangle([0, 0, 8, 120], fill=colour)
        d.text((22, 14), "협동 장치 %d · %s" % (i + 1, title), font=font(17), fill=INK)
        lines, line = [], ""
        for word in body.split(" "):
            if d.textlength(line + " " + word, font=font(14, False)) > 460:
                lines.append(line)
                line = word
            else:
                line = (line + " " + word).strip()
        lines.append(line)
        d.multiline_text((22, 48), "\n".join(lines), font=font(14, False), fill=SUB, spacing=6)
        doc.picture(i * 530, y, card, "협동 장치 %d" % (i + 1))
    doc.text(0, y + 140, PAGE_W, 24, "네트워크: 새로 필요한 상태는 '누가 어느 세계·p 값' 정도. 지형은 두 피어가 같은 식으로 각자 계산(Host 확정 규칙 그대로). 어려운 맵은 거울 창 끔.",
             14, False, SUB)
    doc.end_page()


# ---------------------------------------------------------------- 3D
def surface_picture(fz, xr, wr, zr, slices, title, size=(560, 420), az=-0.85, el=0.45):
    """Wireframe of z = f(x, w) (oblique projection) with highlighted slices.
    slices: list of ("w", c, colour) or ("x", a, colour)."""
    W, H = size
    img = Image.new("RGB", (W * SS, H * SS), PAPER)
    d = ImageDraw.Draw(img)
    ca, sa, ce, se = math.cos(az), math.sin(az), math.cos(el), math.sin(el)
    span = max(xr[1] - xr[0], wr[1] - wr[0])
    zs = (zr[1] - zr[0])

    def proj(x, w, z):
        X = x * ca - w * sa
        Y = x * sa + w * ca
        sx = X
        sy = -z * ce * span / zs * 0.9 + Y * se
        return ((W / 2 + sx * W * 0.62 / span) * SS, (H * 0.56 + sy * H * 0.62 / span) * SS)

    def clampz(z):
        return max(zr[0], min(zr[1], z))

    n = 24
    for k in range(n + 1):
        w = wr[0] + (wr[1] - wr[0]) * k / n
        d.line([proj(x, w, clampz(fz(x, w))) for x in [xr[0] + (xr[1] - xr[0]) * j / 80 for j in range(81)]], fill=GRID, width=SS)
        x = xr[0] + (xr[1] - xr[0]) * k / n
        d.line([proj(x, w2, clampz(fz(x, w2))) for w2 in [wr[0] + (wr[1] - wr[0]) * j / 80 for j in range(81)]], fill=GRID, width=SS)
    # axes
    for a, b, lab in (((xr[0], 0, 0), (xr[1], 0, 0), "x"), ((0, wr[0], 0), (0, wr[1], 0), "w (깊이)"), ((0, 0, zr[0]), (0, 0, zr[1]), "z")):
        d.line([proj(*a), proj(*b)], fill=AXIS, width=2 * SS)
    for kind, v, colour in slices:
        if kind == "w":
            pts = [proj(x, v, clampz(fz(x, v))) for x in [xr[0] + (xr[1] - xr[0]) * j / 160 for j in range(161)]]
        else:
            pts = [proj(v, w, clampz(fz(v, w))) for w in [wr[0] + (wr[1] - wr[0]) * j / 160 for j in range(161)]]
        d.line(pts, fill=colour, width=4 * SS, joint="curve")
    out = img.resize((W, H), Image.LANCZOS)
    d = ImageDraw.Draw(out)
    for a, lab in (((xr[1], 0, 0), "x"), ((0, wr[1], 0), "w (깊이)"), ((0, 0, zr[1]), "z")):
        X, Y = proj(*a)
        d.text((X / SS + 6, Y / SS), lab, font=font(14), fill=SUB, anchor="lm")
    d.text((10, 8), title, font=font(15), fill=INK)
    d.rectangle([0, 0, W - 1, H - 1], outline=GRID)
    return out


FRONT = (0x2F, 0x6F, 0xC0)  # front-view slice (blue)
SIDE = (0xE2, 0x72, 0x5B)   # side-view slice (red)


def page_3d(doc):
    fz = lambda x, w: math.sin(x) * math.cos(w)
    c, a = 0.6, 1.2
    doc.new_page("6. 3D 축 이동 개념 — 단면을 걷는다",
                 "맵 지형 = 2변수 함수 z = f(x, w)의 단면(w = 깊이). 진짜 3D 화면 없이 2D 그대로. 예: z = sin x · cos w, 깊이 c = 0.6, 옆면 위치 a = 1.2.")
    s = surface_picture(fz, (-3, 3), (-3, 3), (-1.2, 1.2), [("w", c, FRONT), ("x", a, SIDE)], "곡면 z = sin x · cos w")
    doc.picture(0, 80, s, "곡면", "파랑 = 정면 단면(w = c), 빨강 = 옆면 단면(x = a). 두 단면은 (a, c)에서 만난다.")
    p = Plot(470, 300, (-3, 3), (-1.5, 1.5), "정면 보기  z = f(x, c)  (좌우 = x)", "x", "z")
    p.curve(lambda x: fz(x, c), FRONT)
    p.dot(a, fz(a, c), INK, 6, "만나는 점 높이 %s" % fmt(fz(a, c)), "a")
    doc.picture(590, 80, p.image(), "정면 보기")
    q = Plot(470, 300, (-3, 3), (-1.5, 1.5), "옆면 보기  z = f(a, w)  (좌우 = w)", "w", "z")
    q.curve(lambda w: fz(a, w), SIDE)
    q.dot(c, fz(a, c), INK, 6, "같은 높이 %s" % fmt(fz(a, c)), "a")
    doc.picture(590 + 490, 80, q.image(), "옆면 보기")
    doc.text(590, 400, 960, 90,
             "회전 장치(또는 키)로 90° 돌면 정면 ↔ 옆면. 돌 때 서 있는 높이는 같다(교차점이 같으므로).\n"
             "깊이 레버: 정면 보기에서 c를 바꾸면 같은 꼴의 곡선 가족 — 여기서는 물결 크기가 cos c배, c = π/2에서 평평.\n"
             "멀티: P1 정면 / P2 옆면 — 두 단면이 만나는 교차 기둥에서만 서로 만남, 교차점 높이가 같아야 열리는 문.", 14, False, SUB)
    doc.end_page()


def page_saddle(doc):
    fz = lambda x, w: x * x - w * w
    doc.new_page("7. 안장 z = x² - w² — 돌면 골짜기가 산이 됨",
                 "정면(w = 0) = 위로 열린 포물선 x², 옆면(x = 0) = 아래로 열린 포물선 -w². 허수 세계 x²(1·2쪽)와 같은 모양.")
    s = surface_picture(fz, (-2, 2), (-2, 2), (-4, 4), [("w", 0, FRONT), ("x", 0, SIDE)], "안장 z = x² - w²", (520, 400))
    doc.picture(0, 80, s, "안장 곡면")
    p = Plot(330, 260, (-2.5, 2.5), (-4, 4), "정면 z = x²", "x", "z")
    p.curve(lambda x: fz(x, 0), FRONT)
    doc.picture(540, 80, p.image(), "정면")
    q = Plot(330, 260, (-2.5, 2.5), (-4, 4), "옆면 z = -w²", "w", "z")
    q.curve(lambda w: fz(0, w), SIDE)
    doc.picture(540 + 350 + 180, 80, q.image(), "옆면")
    # Rotate device between them (computed arc arrow).
    dev = Image.new("RGB", (160 * SS, 260 * SS), (0xF2, 0xF2, 0xEF))
    d = ImageDraw.Draw(dev)
    cx, cy, r = 80 * SS, 120 * SS, 46 * SS
    d.ellipse([cx - r, cy - r * 0.45, cx + r, cy + r * 0.45], fill=(0x8C, 0x92, 0x8F), outline=NAVY, width=3 * SS)
    d.rectangle([cx - r, cy, cx + r, cy + 14 * SS], fill=(0x6B, 0x70, 0x6E))
    d.ellipse([cx - r, cy + 14 * SS - r * 0.45, cx + r, cy + 14 * SS + r * 0.45], outline=NAVY, width=3 * SS)
    arc = [(cx + (r + 18 * SS) * math.cos(t), cy - 36 * SS + (r * 0.45 + 8 * SS) * math.sin(t))
           for t in [math.pi * (1.1 + 0.8 * k / 40) for k in range(41)]]
    d.line(arc, fill=GOLD, width=5 * SS, joint="curve")
    ex, ey = arc[-1]
    d.polygon([(ex + 10 * SS, ey + 4 * SS), (ex - 8 * SS, ey - 8 * SS), (ex - 6 * SS, ey + 12 * SS)], fill=GOLD)
    dev = dev.resize((160, 260), Image.LANCZOS)
    d = ImageDraw.Draw(dev)
    d.text((80, 40), "회전 장치 90°", font=font(15), fill=INK, anchor="mm")
    d.text((80, 200), "← 정면 ↔ 옆면 →", font=font(13, False), fill=SUB, anchor="mm")
    d.text((80, 222), "원점 높이 0 그대로", font=font(13, False), fill=SUB, anchor="mm")
    doc.picture(540 + 345, 80, dev, "회전 장치")
    fam = Plot(700, 300, (-2.5, 2.5), (-3, 4), "깊이 레버: 정면 단면 z = x² - c² (곡선 가족)", "x", "z")
    shades = [(0x2F, 0x6F, 0xC0), (0x4F, 0x8C, 0xD6), (0x7F, 0xAE, 0xE5), (0xB0, 0xCD, 0xEF)]
    for k, cval in enumerate((0, 0.5, 1, 1.5)):
        fam.curve(lambda x, cval=cval: fz(x, cval), shades[k])
        fam.dot(0, fz(0, cval), shades[k], 4)
        fam.text((fam.px(0, fz(0, cval))[0] / SS + 8, fam.px(0, fz(0, cval))[1] / SS + 2), "c = %s  (꼭짓점 %s)" % (fmt(cval), fmt(fz(0, cval))), 12, NAVY, "la")
    doc.picture(540, 360, fam.image(), "곡선 가족",
                "c를 바꾸면 같은 포물선이 c²만큼 내려간다(그릇 x² + w²이면 c²만큼 올라감).\n깊이 레버로 다리·발판 높이를 맞추는 퍼즐.")
    # lever icon from the game
    lev = Image.new("RGBA", (96, 96), (0xF2, 0xF2, 0xEF, 255))
    lev.alpha_composite(sprite("lever_on").resize((96, 96), Image.NEAREST))
    doc.picture(540 + 720, 380, lev, "깊이 레버")
    doc.end_page()


def page_memo(doc):
    doc.new_page("8. 구현 메모", "docs/idea_imaginary_and_3d.md 구현 메모 요약. 구상 단계이며 구현 여부·시기는 사용자가 정함(기본: 졸업 빌드 뒤 후보).")
    left = ("허수 세계 (새 모드급)\n"
            "• 수식 해석기에 복소수 계산이 필요.\n"
            "  + - × ÷ ^(정수), sin cos exp는 공식이 깔끔.\n"
            "  sqrt log ^(실수)는 가지(branch) 문제 → 허수 세계에서는 막거나 주가지만.\n"
            "• 땅이 0(평평)인 구간이 많아 맵이 단조로울 수 있음\n"
            "  → 그림자 선(Im)을 장치 판정에 써서 보완.\n"
            "• 규모: 해석기 확장 + 세계 전환 + 맵.\n"
            "• 멀티 새 상태: 누가 어느 세계·p 값. 지형은 두 피어가 같은 식으로 계산.")
    right = ("3D 축 이동 (허수 세계보다 쉬운 편)\n"
             "• 진짜 3D 렌더링 불필요. 단면 곡선을 지금 그래프 지형 생성(build_graph)에 넘김.\n"
             "• 수식에 두 번째 변수 w 지원이 필요.\n"
             "• 회전 장치 = 시점 전환(정면 x ↔ 옆면 w), 깊이 레버 = c 값.\n\n"
             "다음에 정할 것 (사용자, 급하지 않음)\n"
             "• 둘 중 무엇을 먼저, 졸업 빌드 뒤에 할지.\n"
             "• 허수 세계에서 그래프 편집 허용 여부.\n"
             "• 멀티에서 상대가 보이는 방식(거울 창 / 안 보임).")
    doc.text(0, 80, 760, 320, left, 17, False, INK)
    doc.text(800, 80, 760, 320, right, 17, False, INK)
    doc.end_page()


def main():
    doc = Doc("그래프 이스케이프 · 허수 세계·3D 구상")
    for page in (page_concept, page_functions, page_p_shift, page_single, page_multi, page_3d, page_saddle, page_memo):
        page(doc)
    doc.save()
    print(OUT, os.path.getsize(OUT), len(doc.nodes), "nodes")
    if "--sheet" in sys.argv:
        path = sys.argv[sys.argv.index("--sheet") + 1]
        gap = 30
        sheet = Image.new("RGB", (PAGE_W + 40, sum(p.height + gap for p in doc.previews) + 20), (0xD6, 0xD3, 0xCC))
        y = 20
        for p in doc.previews:
            sheet.paste(p, (20, y))
            y += p.height + gap
        sheet.save(path)


if __name__ == "__main__":
    main()
