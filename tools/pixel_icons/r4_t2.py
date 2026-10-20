"""T2 A1~A5 (2026-10-20, user play feedback via the main session): candidate
pictures and mock-ups only, nothing copied into the game.

A1  adventure spike strip "||" seam: simulates ART.spike_strip (NinePatchRect,
    middle TILE_FIT) for real trap widths, next to the proposed fix.
A2  hanging (mid-air) spike strips attached to a piece of ground: A = the
    world's ledge (tile_w*_ledge) above the strip, B = a ragged clump.
A4  new upright picture for the puzzle's pink laser pillars (stages 1, 4, 7,
    10, 13, 16): A = pixel laser gate, B = thorn pillar, C = spike column.
A5  multiplayer puzzle spike walls in the single puzzle look, sunk into the
    ground: spike column + metal socket where it meets terrain.

python tools/pixel_icons/r4_t2.py
  -> assets/sprites/r4_candidates/t2/*.png (1x)
  -> assets/sprites/r4_candidates/t2_sheet.png (8x pieces + in-game mock-ups)
"""
import math
import os

from PIL import Image, ImageDraw

from r4_samples import Grid, ROOT
from r4_sheet import CREAM, NAVY, _font, save_frames

CAND = os.path.join(ROOT, "assets", "sprites", "r4_candidates")
OUT = os.path.join(CAND, "t2")
WORLD = os.path.join(ROOT, "assets", "sprites", "world")


def png(name):
    return Image.open(os.path.join(WORLD, name + ".png")).convert("RGBA")


# ------------------------------------------------------------ A1 seam

def nine_patch_row(texture, out_w, side, mode):
    """One NinePatchRect row in texels: ends `side` wide once, the middle
    (texture x side..w-side) repeated. mode "fit" = TILE_FIT (tiles squeezed
    to a whole count), "tile" = TILE (last tile cut)."""
    w, h = texture.size
    mid_src = texture.crop((side, 0, w - side, h))
    out = Image.new("RGBA", (out_w, h), (0, 0, 0, 0))
    out.paste(texture.crop((0, 0, side, h)), (0, 0))
    out.paste(texture.crop((w - side, 0, w, h)), (out_w - side, 0))
    middle = out_w - 2 * side
    if middle > 0:
        tile = mid_src.width
        if mode == "fit":
            count = max(1, round(middle / tile))
            strip = Image.new("RGBA", (tile * count, h))
            for i in range(count):
                strip.paste(mid_src, (i * tile, 0))
            strip = strip.resize((middle, h), Image.NEAREST)
        else:
            strip = Image.new("RGBA", (middle, h))
            for x in range(0, middle, tile):
                strip.paste(mid_src, (x, 0))
        out.paste(strip, (side, 0))
    return out


def strip_now(width, height=40):
    """ART.spike_strip as it is: pixel = height / 12, side = min(16, T / 2)."""
    tex = png("spike_strip")
    pixel = height / 12.0
    texels = width / pixel
    side = min(16, math.floor(texels * 0.5))
    row = nine_patch_row(tex, round(texels), side, "fit")
    return row.resize((width, height), Image.NEAREST)


def strip_fixed(width, height=40):
    """Proposed: middle = whole teeth (multiple of 8 texels), plain TILE, the
    leftover spread by a tiny horizontal scale (no squeezed tooth)."""
    tex = png("spike_strip")
    pixel = height / 12.0
    texels = width / pixel
    if texels >= 32:
        out_w = 32 + 8 * max(0, round((texels - 32) / 8))
        side = 16
    else:
        out_w = 16
        side = 8
    row = nine_patch_row(tex, out_w, side, "tile")
    return row.resize((width, height), Image.NEAREST)


# ------------------------------------------------------------ A2 hanging spikes

def clump(theme):
    """48 x 8 ragged clump (16 / 16 / 16): a rough-topped chunk of the world's
    ground, darker underside, roots or bolts hanging (not a flat platform)."""
    g = Grid(48, 8)
    top = {"w1": ("n", "M", "m"), "w2": ("Y", "G", "K"), "w3": ("W", "g", "G")}[theme]
    body, under = {"w1": ("E", "B"), "w2": ("G", "K"), "w3": ("g", "G")}[theme]
    bumps = [2, 1, 0, 1, 2, 1, 1, 0]  # Rough top, period 8 (whole tooth).
    for x in range(48):
        t = bumps[x % 8]
        g.rect(x, t, x, 7, body)
        g.put(x, t, top[0])
        if t + 1 < 8:
            g.put(x, t + 1, top[1])
        g.put(x, 6, under)
        g.put(x, 7, under)
    for x in range(3, 48, 8):  # Roots / bolts between teeth.
        g.put(x, 4, under)
    if theme == "w2":
        for x in range(4, 48, 8):
            g.put(x, 4, "W")
    g.outline("K")
    return g


def teeth_down():
    """The strip's teeth rows 1..7 flipped (what the game draws today)."""
    tex = png("spike_strip").crop((0, 1, 48, 8))
    return tex.transpose(Image.FLIP_TOP_BOTTOM)


def hanging_mock(width, theme, variant, pixel=20 / 6.0):
    """Mock-up at game scale for a 20 px tall hanging trap of `width`.
    The dashed box is the hit rect (unchanged)."""
    texels = 32 + 8 * max(0, round((width / pixel - 32) / 8))  # Whole teeth (the A1 fix).
    teeth = nine_patch_row(teeth_down(), texels, 16, "tile")
    if variant == "A":
        ground = nine_patch_row(png("tile_%s_ledge" % theme), texels, 16, "tile")
    else:
        ground = nine_patch_row(clump(theme).image(), texels, 16, "tile")
    pic = Image.new("RGBA", (texels, ground.height + teeth.height - 1), (0, 0, 0, 0))
    pic.paste(ground, (0, 0), ground)
    pic.paste(teeth, (0, ground.height - 1), teeth)
    return pic.resize((width, round(pic.height * pixel)), Image.NEAREST), round(ground.height * pixel) - round(pixel)


# ------------------------------------------------------------ A4 upright pictures (16 x 48, cap 12)

def laser_gate(frame):
    """Pixel laser gate: navy/metal emitters at both ends (12 rows), a calm
    coral beam with a pale core between (24 rows repeat), two pulse frames.
    Dimmer than the old drawn glow (T1-H)."""
    g = Grid(16, 48)
    for y in range(12, 36):
        for x in range(3, 13):
            d = abs(x - 7.5)
            k = (y + frame * 3) % 6
            if d < 1.6:
                g.put(x, y, "k" if k < 3 else "l")
            elif d < 3.6:
                g.put(x, y, "C" if (k + int(d)) % 6 < 4 else "l")
            elif d < 5.1:
                g.put(x, y, "c")
    for y0 in (0, 36):
        g.rect(1, y0, 14, y0 + 11, "K")
        g.rect(2, y0 + 1, 13, y0 + 10, "G")
        g.rect(2, y0 + 1, 13, y0 + 2, "g")
        g.rect(4, y0 + 4, 11, y0 + 7, "K")
        g.rect(5, y0 + 5, 10, y0 + 6, "C" if frame == 0 else "R")
        g.put(3, y0 + 9, "W")
        g.put(12, y0 + 9, "W")
    return g


def thorn_pillar():
    """Thorn pillar: a dark wooden post wrapped in red thorns on both sides,
    metal caps at the ends (12 rows), middle 24 rows repeat (thorn every 8)."""
    g = Grid(16, 48)
    g.rect(5, 0, 10, 47, "b")
    g.rect(6, 0, 7, 47, "B")
    for y0 in range(12, 36, 8):
        for side in (-1, 1):
            base = 5 if side < 0 else 10
            for i in range(4):
                g.put(base + side * (i + 1), y0 + 3 - (i // 2), "R" if i < 3 else "r")
                g.put(base + side * (i + 1), y0 + 4 - (i // 2), "r")
            g.put(base + side, y0 + 5, "R")
        g.rect(5, y0 + 6, 10, y0 + 6, "r")  # Vine band.
    for y0 in (0, 36):
        g.rect(3, y0 + 2, 12, y0 + 9, "G")
        g.rect(3, y0 + 2, 12, y0 + 3, "g")
        g.put(4, y0 + 7, "W")
        g.put(11, y0 + 7, "W")
    g.outline("K")
    return g


def upright_mock(texture, length, thickness=30, cap=12):
    """How S13._draw_upright_art lays a 16 px picture along a tall hazard."""
    w, h = texture.size
    pixel = thickness / w
    texels = round(length / pixel)
    end = min(cap, texels // 2)
    out = Image.new("RGBA", (w, texels), (0, 0, 0, 0))
    out.paste(texture.crop((0, 0, w, end)), (0, 0))
    out.paste(texture.crop((0, h - end, w, h)), (0, texels - end))
    middle = texture.crop((0, cap, w, h - cap))
    y = end
    while y < texels - end:
        piece = middle.crop((0, 0, w, min(middle.height, texels - end - y)))
        out.paste(piece, (0, y))
        y += middle.height
    return out.resize((thickness, length), Image.NEAREST)


# ------------------------------------------------------------ A5 socket

def column_socket():
    """16 x 8 metal socket where a spike column meets ground or a ceiling: the
    column looks sunk into the terrain."""
    g = Grid(16, 8)
    g.rect(0, 2, 15, 7, "G")
    g.rect(0, 2, 15, 2, "g")
    g.rect(3, 0, 12, 2, "G")
    g.rect(3, 0, 12, 0, "g")
    g.put(2, 5, "W")
    g.put(13, 5, "W")
    g.rect(0, 7, 15, 7, "K")
    g.outline("K")
    return g


def coop_wall_mock(length, socket_top, socket_bottom, thickness=24):
    col = upright_mock(png("spike_column"), length, thickness, 0)
    sock = column_socket().image()
    scale = thickness / 16 * 1.4  # Socket a bit wider than the column.
    s = sock.resize((round(16 * scale), round(8 * scale)), Image.NEAREST)
    pad = (s.width - thickness) // 2
    out = Image.new("RGBA", (s.width, length + 2 * s.height), (0, 0, 0, 0))
    out.paste(col, (pad, s.height), col)
    if socket_bottom:
        out.paste(s, (0, s.height + length - s.height // 2), s)
    if socket_top:
        flipped = s.transpose(Image.FLIP_TOP_BOTTOM)
        out.paste(flipped, (0, s.height // 2), flipped)
    return out


# ------------------------------------------------------------ sheet

def main():
    os.makedirs(OUT, exist_ok=True)
    for theme in ("w1", "w2", "w3"):
        save_frames(OUT, "spike_clump_%s" % theme, [clump(theme)])
    save_frames(OUT, "laser_gate", [laser_gate(0), laser_gate(1)])
    save_frames(OUT, "thorn_pillar", [thorn_pillar()])
    save_frames(OUT, "column_socket", [column_socket()])

    font, big, small = _font(26), _font(40), _font(19, bold=False)
    W = 2000
    img = Image.new("RGB", (W, 3000), CREAM)
    d = ImageDraw.Draw(img)
    y = 30
    d.text((40, y), "T2 그림 후보 (A1~A5) — 그림만, 게임에 안 넣음. 고를 것은 A2·A4 두 가지", fill=NAVY, font=_font(32))
    y += 60

    def title(text, note):
        nonlocal y
        d.text((40, y), text, fill=NAVY, font=font)
        d.text((40, y + 34), note, fill=NAVY, font=small)
        y += 72

    def paste(pic, x, scale=1, box=None):
        p = pic.resize((pic.width * scale, pic.height * scale), Image.NEAREST)
        img.paste(p, (x, y), p)
        return p

    # A1
    title("A1 모험 가시 띠 '||' (원인 + 고친 모습, 2배 확대)",
          "원인: 가운데 칸이 TILE_FIT이라 길이가 16의 배수가 아니면 이빨 칸을 눌러 넣음(120 px 띠 = 가운데 4텍셀에 16 px 칸). 고침: 가운데를 이빨(8텍셀) 배수로, TILE + 가로 배율로 남는 폭 흡수")
    for width in (120, 300, 150):
        d.text((40, y + 30), "%d × 40 지금" % width, fill=NAVY, font=small)
        paste(strip_now(width), 240, 2)
        d.text((900, y + 30), "고친 뒤", fill=NAVY, font=small)
        p = strip_fixed(width)
        img.paste(p.resize((p.width * 2, p.height * 2), Image.NEAREST), (1000, y), p.resize((p.width * 2, p.height * 2), Image.NEAREST))
        y += 100
    y += 20

    # A2
    title("A2 공중 가시 — 고를 것: A 땅 띠(월드 발판 그림) / B 울퉁불퉁한 흙덩이",
          "판정 칸(남색 테두리, 20 px)과 이빨은 그대로, 받침은 칸 위 바깥. A는 '땅'처럼 또렷하지만 밟을 수 있어 보일 수 있음, B는 발판으로 덜 보임. 게임 크기의 2배")
    for variant in ("A", "B"):
        x = 40
        d.text((x, y + 40), variant, fill=NAVY, font=big)
        x += 70
        for theme in ("w1", "w2", "w3"):
            pic, ground_h = hanging_mock(250, theme, variant)
            big_pic = pic.resize((pic.width * 2, pic.height * 2), Image.NEAREST)
            img.paste(big_pic, (x, y), big_pic)
            top = y + ground_h * 2
            d.rectangle((x, top, x + big_pic.width, top + 40), outline=(0x21, 0x38, 0x4F), width=2)
            d.text((x, y + big_pic.height + 8), {"w1": "월드 1", "w2": "월드 2", "w3": "월드 3"}[theme], fill=NAVY, font=small)
            x += big_pic.width + 50
        y += 170
    d.text((40, y), "B 조각(8배):", fill=NAVY, font=small)
    x = 220
    for theme in ("w1", "w2", "w3"):
        p = clump(theme).image()
        p = p.resize((p.width * 8, p.height * 8), Image.NEAREST)
        img.paste(p, (x, y), p)
        x += p.width + 40
    y += 100

    # A4
    title("A4 퍼즐 분홍 기둥(레이저 모양: 스테이지 1·4·7·10·13·16) — 고를 것: A / B / C",
          "판정·위치 그대로, 16 px 그림을 기둥 두께(30 px)에 맞춰 길이 방향 반복. 왼쪽 8배 조각, 오른쪽 게임 크기(230 px 기둥)")
    options = [("A", "픽셀 레이저 문(2프레임, 차분한 빛)", laser_gate(0).image(), laser_gate(1).image()),
               ("B", "가시 덩굴 기둥(새)", thorn_pillar().image(), None),
               ("C", "가시 기둥(스테이지 2·5·8…와 같은 그림)", png("spike_column"), None)]
    x = 40
    for letter, name, pic, second in options:
        d.text((x, y), letter, fill=NAVY, font=big)
        d.text((x + 50, y + 10), name, fill=NAVY, font=small)
        p = pic.resize((pic.width * 8, pic.height * 8), Image.NEAREST)
        img.paste(p, (x, y + 50), p)
        if second is not None:
            q = second.resize((second.width * 8, second.height * 8), Image.NEAREST)
            img.paste(q, (x + 140, y + 50), q)
        cap = 12 if letter != "C" else 0
        mock = upright_mock(pic, 230, 30, cap)
        img.paste(mock, (x + (290 if second is not None else 160), y + 60), mock)
        x += 620
    d.text((40, y + 450), "지금(레이저, 코드로 그림): 분홍 반투명 빛 + 남색 발사기 — 사용자: 새 장애물 그림으로", fill=NAVY, font=small)
    y += 500

    # A5
    title("A5 멀티 퍼즐 가시 벽 → 싱글 퍼즐 장애물 그림 + 땅에 박힌 받침 (기본안, 고를 필요 없음)",
          "세로 벽(두께 24, 대부분) = 가시 기둥 그림, 땅·천장에 닿는 끝에 금속 받침(소켓). 바닥·천장 띠(가로) = 가시 C + 싱글 퍼즐과 같은 금속 받침판(코드로 그림)")
    sock = column_socket().image()
    sp = sock.resize((sock.width * 8, sock.height * 8), Image.NEAREST)
    img.paste(sp, (40, y), sp)
    d.text((40, y + 70), "받침 16×8 (8배)", fill=NAVY, font=small)
    mock = coop_wall_mock(200, True, True)
    img.paste(mock, (330, y), mock)
    d.text((300, y + mock.height + 6), "양끝 박힘(게임 크기)", fill=NAVY, font=small)
    mock = coop_wall_mock(120, False, True)
    img.paste(mock, (520, y), mock)
    d.text((490, y + mock.height + 6), "바닥에만", fill=NAVY, font=small)
    y += 290

    img = img.crop((0, 0, W, y + 20))
    img.save(os.path.join(CAND, "t2_sheet.png"))


if __name__ == "__main__":
    main()
