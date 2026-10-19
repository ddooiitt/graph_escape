"""R4-5 (2026-10-20, user decision): character design candidates — six bodies,
each in P1 teal and P2 orange, with idle / walk / jump frames. The current
player is not replaced (the user picks first). All fit the current 16 x 16
body square (feet on the bottom row but one), so a swap keeps the collision.

python tools/pixel_icons/r4_characters.py
  -> assets/sprites/r4_candidates/characters/<design>_<p1|p2>.png
     a 7-frame strip of 16 x 16 frames:
     0 idle, 1 idle blink, 2..5 walk, 6 jump
  -> assets/sprites/r4_candidates/characters_sheet.png (6x, labelled)
  -> assets/sprites/r4_candidates/characters_walk.gif (walk preview, 6x)
"""
import os

from PIL import Image, ImageDraw, ImageFont

from r4_samples import Grid, ROOT, PALETTE

OUT = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "characters")
SHEET = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "characters_sheet.png")

# Role letters in the maps: @ main, % shade, + light (team colours).
TEAMS = {
    "p1": {"@": "T", "%": "t", "+": "e"},
    "p2": {"@": "O", "%": "o", "+": "j"},
}

FEET = {
    "stand": "...KK......KK...",
    "step_a": "..KK......KK....",
    "step_b": "....KK......KK..",
    "tuck": "....KK....KK....",
}

DESIGNS = [
    ("cube", "큐브 (지금 모양 다듬기)", [
        "...KKKKKKKKKK...",
        "..K++@@@@@@@@K..",
        ".K+@@@@@@@@@@@K.",
        ".K+@@@@@@@@@@@K.",
        ".K@@@WW@@WW@@@K.",
        ".K@@@WK@@WK@@@K.",
        ".K@@@WK@@WK@@@K.",
        ".K@C@@@@@@@@C@K.",
        ".K@@@@@KK@@@@@K.",
        ".K%@@@@@@@@@@%K.",
        ".K%%%%%%%%%%%%K.",
        "..KKKKKKKKKKKK..",
    ], {5: ".K@@@@@@@@@@@@K.", 6: ".K@@@KK@@KK@@@K."}, None),
    ("slime", "슬라임", [
        "................",
        "......KKKK......",
        "....KK@@@@KK....",
        "...K++@@@@@@K...",
        "..K+@@@@@@@@@K..",
        "..K@@WK@@WK@@K..",
        ".K@@@WK@@WK@@@K.",
        ".K@C@@@@@@@@C@K.",
        ".K@@@@@KK@@@@@K.",
        "K%@@@@@@@@@@@@%K",
        "K%%@@@@@@@@@@%%K",
        "K%%%%%%%%%%%%%%K",
        ".KKKKKKKKKKKKKK.",
    ], {5: "..K@@@@@@@@@@K..", 6: ".K@@@KK@@KK@@@K."}, "none"),
    ("robot", "로봇", [
        ".......Y........",
        ".......K........",
        "..KKKKKKKKKKKK..",
        "..K++++@@@@@@K..",
        "..K+KKKKKKKK@K..",
        "..K+KMMKKMMK@K..",
        "..K@KKKKKKKK@K..",
        "..K@@@@@@@@@@K..",
        ".KKKKKKKKKKKKKK.",
        ".K%@@@gY@@@@@%K.",
        ".K%%%%%%%%%%%%K.",
        "..KKKKKKKKKKKK..",
    ], {5: "..K+KKKKKKKK@K.."}, "..KGGK....KGGK.."),
    ("cat", "고양이", [
        "..KK........KK..",
        "..K@K......K@K..",
        "..K+@KKKKKK@@K..",
        ".K+@@@@@@@@@@@K.",
        ".K@@@@@@@@@@@@K.",
        ".K@@WK@@@@WK@@K.",
        ".K@@KK@@@@KK@@K.",
        ".KW@@@@CC@@@@WK.",
        ".K@@@@K@@K@@@@K.",
        ".K%@@@@KK@@@@%K.",
        ".K%%%%%%%%%%%%K.",
        "..KKKKKKKKKKKK..",
    ], {5: ".K@@@@@@@@@@@@K.", 6: ".K@@KK@@@@KK@@K."}, None),
    ("astronaut", "우주인", [
        "....KKKKKKKK....",
        "...KWWWWWWWWK...",
        "..KWWKKKKKKWWK..",
        "..KWKfWKKKKKWK..",
        "..KWKK+KK+KKWK..",
        "..KWKKKKKKKKWK..",
        "..KWWWWWWWWWWK..",
        "...KKKKKKKKKK...",
        "..K+@@@YY@@@%K..",
        ".K+@@@@YY@@@@%K.",
        ".K%%%%%%%%%%%%K.",
        "..KKKKKKKKKKKK..",
    ], {4: "..KWKKKKKKKKWK.."}, None),
    ("pencil", "연필 꼬마", [
        "....KKKKKKKK....",
        "...KllllllllK...",
        "...KllllllllK...",
        "..KKggGggGggKK..",
        "..K+@@@@@@@@%K..",
        "..K+@WK@@WK@%K..",
        "..K+@WK@@WK@%K..",
        "..K+@@@@@@@@%K..",
        "..K+@@@KK@@@%K..",
        "..K+@@@@@@@@%K..",
        "..K+%%%%%%%%%K..",
        "...KKKKKKKKKK...",
    ], {5: "..K+@@@@@@@@%K..", 6: "..K+@KK@@KK@%K.."}, None),
]


def frame(rows, blink, feet, kind, step):
    """One 16 x 16 frame. The body sits on rows 1..len, feet on row 14."""
    g = Grid(16, 16)
    body = list(rows)
    if kind == "blink":
        for index, row in blink.items():
            body[index] = row
    top = 14 - len(body) if feet == "none" else 13 - len(body) + 1
    foot = None
    if feet != "none":
        pattern = feet or FEET["stand"]
        if kind == "walk" and feet is None:
            pattern = (FEET["step_a"], FEET["stand"], FEET["step_b"], FEET["stand"])[step]
        if kind == "jump" and feet is None:
            pattern = FEET["tuck"]
        foot = (pattern, 14)
    if kind == "walk" and step in (1, 3):
        top -= 1  # Bob up on the passing frames.
    if kind == "jump":
        top -= 1
        if foot is not None:
            foot = (foot[0], 13)
    if feet == "none" and kind == "walk" and step in (0, 2):
        # Slime squash: drop the top row, the body sits one lower.
        body = body[1:] if body[0].strip(".") == "" else body
        top = 14 - len(body) + 1
    for y, row in enumerate(body):
        for x, ch in enumerate(row):
            if ch != ".":
                g.put(x, top + y, ch)
    if foot is not None:
        legs = kind == "walk" and step in (1, 3)  # Body up: the feet reach it.
        for x, ch in enumerate(foot[0]):
            if ch != ".":
                g.put(x, foot[1], ch)
                if legs:
                    g.put(x, foot[1] - 1, ch)
    return g


def paint(g, team):
    out = Grid(g.w, g.h)
    for y in range(g.h):
        for x in range(g.w):
            ch = g.c[y][x]
            out.c[y][x] = TEAMS[team].get(ch, ch)
    return out


def strip(frames):
    img = Image.new("RGBA", (16 * len(frames), 16), (0, 0, 0, 0))
    for i, g in enumerate(frames):
        img.paste(g.image(), (16 * i, 0))
    return img


def main():
    os.makedirs(OUT, exist_ok=True)
    for row in TEAMS["p1"].values():
        assert row in PALETTE
    scale = 6
    font_path = "C:/Windows/Fonts/malgunbd.ttf"
    font = ImageFont.truetype(font_path, 24) if os.path.exists(font_path) else ImageFont.load_default()
    small = ImageFont.truetype(font_path, 18) if os.path.exists(font_path) else ImageFont.load_default()
    names = ["대기", "깜빡", "걷기 1", "걷기 2", "걷기 3", "걷기 4", "점프"]
    cell = 16 * scale + 14
    width = 40 + 2 * (7 * cell + 40)
    sheet = Image.new("RGB", (width, 40 + len(DESIGNS) * (16 * scale + 90) + 20), (0xFC, 0xF0, 0xDD))
    draw = ImageDraw.Draw(sheet)
    for d, (key, label, rows, blink, feet) in enumerate(DESIGNS):
        base = [frame(rows, blink, feet, "idle", 0), frame(rows, blink, feet, "blink", 0)]
        base += [frame(rows, blink, feet, "walk", s) for s in range(4)]
        base += [frame(rows, blink, feet, "jump", 0)]
        y0 = 40 + d * (16 * scale + 90)
        draw.text((40, y0), "%d. %s" % (d + 1, label), fill=(0x21, 0x38, 0x4F), font=font)
        for t, team in enumerate(("p1", "p2")):
            frames = [paint(g, team) for g in base]
            strip(frames).save(os.path.join(OUT, "%s_%s.png" % (key, team)))
            for i, g in enumerate(frames):
                x = 40 + t * (7 * cell + 40) + i * cell
                img = g.image().resize((16 * scale, 16 * scale), Image.NEAREST)
                sheet.paste(img, (x, y0 + 36), img)
                if d == 0:
                    draw.text((x, 8), ("P1 " if i == 0 and t == 0 else ("P2 " if i == 0 else "")) + names[i], fill=(0x5F, 0x6B, 0x73), font=small)
    sheet.save(SHEET)
    # A walking preview for the phone: every design and team, walk 4 frames then a jump.
    order = [2, 3, 4, 5, 2, 3, 4, 5, 6, 6, 0, 1]
    frames_out = []
    for k in order:
        canvas = Image.new("RGB", (40 + 6 * 112, 40 + 2 * 112), (0xFC, 0xF0, 0xDD))
        for d, (key, *_rest) in enumerate(DESIGNS):
            for t, team in enumerate(("p1", "p2")):
                strip_img = Image.open(os.path.join(OUT, "%s_%s.png" % (key, team)))
                one = strip_img.crop((16 * k, 0, 16 * k + 16, 16)).resize((96, 96), Image.NEAREST)
                canvas.paste(one, (40 + d * 112, 20 + t * 112), one)
        frames_out.append(canvas)
    frames_out[0].save(os.path.join(os.path.dirname(SHEET), "characters_walk.gif"), save_all=True,
                       append_images=frames_out[1:], duration=160, loop=0)
    print("ok", len(DESIGNS), "designs")


if __name__ == "__main__":
    main()
