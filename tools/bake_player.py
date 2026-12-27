#!/usr/bin/env python3
"""Bakes Characters/Player/pix.png (needs Pillow): Pix as seen in the story pictures.

3 columns (step, stand, step) x 4 rows (down, left, right, up), 40x40 px each.
"""
import os
from PIL import Image

F = 40
OUT = os.path.join(os.path.dirname(__file__), "..", "Characters", "Player", "pix.png")
COLORS = {
    "H": (186, 92, 62), "h": (142, 58, 46), "d": (98, 36, 38),      # hair
    "s": (248, 208, 184), "S": (212, 152, 130), "e": (30, 18, 28),  # skin, eyes
    "T": (104, 154, 228), "t": (66, 112, 196), "u": (44, 76, 148),  # tunic
    "b": (74, 26, 30), "g": (222, 176, 88),                         # belt, buckle
    "B": (120, 62, 48), "n": (82, 38, 36),                          # boots
    "P": (255, 248, 224), "p": (255, 222, 170),                     # the last pixel
}
OUTLINE = (16, 10, 22, 255)
GLOW = (150, 205, 255)

HEAD_FRONT = """
....hhhhhh....
..hhHHHHhhhh..
.hhHHHHHHhhhd.
.hHHHHhhhhhhd.
hhHHhhhhhhhhdd
hhHhhshhhshhdd
hhhhssshsssshd
dhhssssssssshd
dhsesssssseshd
.ssesssssses..
.sSssssssssS..
..ssssSSsss...
....SssssS....
"""
HEAD_SIDE = """
....hhhhhh....
..hhHHHHhhhh..
.hhHHHHHHhhhh.
dhHHHHhhhhhhh.
dhHHhhhhhhhhhh
dhHhhhhhhhshhh
dhhhhhhhssshh.
dhhhssShsssss.
ddhhssSsssess.
ddhhhSssssesss
.ddhhsssssssS.
..dhSsssssss..
....SSssss....
"""
HEAD_BACK = """
....hhhhhh....
..hhHHHHhhhh..
.hhHHHHHHhhhd.
.hHHHHhhHhhhd.
hhHHhhhhhHhhdd
hhHhhhhhhhhhdd
hhhhhhhhhhhhdd
dhhhhdhhhhhhdd
dhhhhhhhhdhhdd
.hhhdhhhhhhdd.
.ddhhhdhhhddd.
..dddhddhddd..
....SSSSSS....
"""
BODY_FRONT = """
..tTTsSstt..
.tTTTTttttu.
tTTTttttttuu
tuTTttttttuu
.uTTtttttuu.
..Ttttttuu..
..Ttttttuu..
..bbbggbbb..
..Tttttttu..
.TTtttttuuu.
.Ttttuttuuu.
"""
BODY_SIDE = """
...tTTTtt...
..tTTTtttt..
..TTTtttttu.
..TTttttttu.
..Ttttttttu.
..Ttttttuu..
..Ttttttuu..
..bbbbbbgb..
..Tttttttu..
..Tttttttuu.
.TTtttttuuu.
"""
BODY_BACK = """
...tTTttt...
.tTTTTttttu.
tTTTttttttuu
uuTTttttttuu
.uTTtttttuu.
..Ttttttuu..
..Ttttttuu..
..bbbbbbbb..
..Tttttttu..
.TTttuttuuu.
.Ttttuttuuu.
"""


def stamp(img, art, x, y):
    for j, row in enumerate(art.strip("\n").split("\n")):
        for i, c in enumerate(row):
            if c in COLORS and 0 <= x + i < F and 0 <= y + j < F:
                img.putpixel((x + i, y + j), COLORS[c] + (255,))


def rect(img, x, y, w, h, c):
    stamp(img, "\n".join([c * w] * h), x, y)


def leg(img, x, foot, toe=0, far=False):
    """Bare leg and boot; `foot` is the lowest row, `toe` shifts the tip of the boot."""
    rect(img, x, 29, 3, foot - 32, "S" if far else "s")
    rect(img, x + 2, 29, 1, foot - 32, "S")
    rect(img, x, foot - 3, 3, 4, "n" if far else "B")
    rect(img, x + 2, foot - 3, 1, 4, "n")
    if toe:
        rect(img, x + 3, foot - 1, 1, 2, "n")


def outline(img):
    src = img.copy()
    for y in range(F):
        for x in range(F):
            if src.getpixel((x, y))[3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if 0 <= x + dx < F and 0 <= y + dy < F and src.getpixel((x + dx, y + dy))[3]:
                    img.putpixel((x, y), OUTLINE)
                    break


def pixel(img, cx, cy):
    """The last pixel (5x5) with a stepped glow behind everything already drawn."""
    glow = Image.new("RGBA", (F, F))
    for y in range(F):
        for x in range(F):
            r = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            alpha = 120 if r < 4.3 else 60 if r < 5.6 else 26 if r < 6.8 else 0
            if alpha:
                glow.putpixel((x, y), GLOW + (alpha,))
    glow.alpha_composite(img)
    rect(glow, cx - 2, cy - 2, 5, 5, "P")
    rect(glow, cx - 2, cy + 2, 5, 1, "p")
    rect(glow, cx + 2, cy - 2, 1, 5, "p")
    return glow


def front(step, back=False):
    img = Image.new("RGBA", (F, F))
    dy = 1 if step else 0
    leg(img, 16, 36 if step < 0 else 38)
    leg(img, 21, 36 if step > 0 else 38)
    # the free arm swings, the other one carries the pixel
    free, side = (26, -1) if back else (13, 1)
    rect(img, free - 1, 19 + dy, 2, 6 - (step > 0), "s")
    rect(img, free, 19 + dy, 1, 6 - (step > 0), "S")
    stamp(img, BODY_BACK if back else BODY_FRONT, 14, 18 + dy)
    rect(img, free - 1, 19 + dy, 2, 3, "u" if back else "t")
    for i, c in enumerate("ttsss"):  # raised arm
        x = 25 + i if side > 0 else 14 - i
        rect(img, x, 20 + dy - i // 2, 1, 2, c)
    stamp(img, HEAD_BACK if back else HEAD_FRONT, 13, 6 + dy)
    outline(img)
    return pixel(img, 31 if side > 0 else 8, 14 + dy)


def right(step):
    img = Image.new("RGBA", (F, F))
    dy = 1 if step else 0
    if step:
        leg(img, 14, 37 if step < 0 else 38, 1, step > 0)
        leg(img, 22, 38 if step < 0 else 37, 1, step < 0)
    else:
        leg(img, 19, 38, 1, True)
        leg(img, 17, 38, 1)
    stamp(img, BODY_SIDE, 14, 18 + dy)
    rect(img, 18, 20 + dy, 5, 3, "T")  # sleeve and forearm, reaching forward
    rect(img, 18, 22 + dy, 5, 1, "u")
    rect(img, 23, 20 + dy, 6, 2, "s")
    rect(img, 23, 22 + dy, 4, 1, "S")
    rect(img, 29, 19 + dy, 2, 2, "s")
    stamp(img, HEAD_SIDE, 13, 6 + dy)
    outline(img)
    return pixel(img, 31, 14 + dy)


def main():
    sheet = Image.new("RGBA", (F * 3, F * 4))
    for col, step in enumerate((-1, 0, 1)):
        side = right(step)
        rows = (front(step), side.transpose(Image.Transpose.FLIP_LEFT_RIGHT), side, front(step, True))
        for row, img in enumerate(rows):
            sheet.paste(img, (col * F, row * F))
    sheet.save(OUT)


if __name__ == "__main__":
    main()
