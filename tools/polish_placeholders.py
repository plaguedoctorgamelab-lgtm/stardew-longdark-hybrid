"""Stand-in pictures for the Polish Pass (Art Request 48), until Mark's
sheets come. Written to art/placeholder/; a finished picture of the same name
in art/final/ wins with no other change.

    python -I tools/polish_placeholders.py
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from region_placeholders import blank, load, px, save  # noqa: E402

DARK, WOOD, LIGHT, EDGE = (66, 40, 26), (122, 76, 44), (160, 104, 60), (44, 27, 20)
STONE, STONE_D = (142, 140, 134), (98, 96, 94)
SNOW, SNOW_D = (240, 246, 252), (196, 212, 230)


def box(im, x, y, w, h, c):
    for j in range(y, y + h):
        for i in range(x, x + w):
            px(im, i, j, c)


def log_up(im, x, y, w, h):
    box(im, x, y, w, h, WOOD)
    box(im, x, y, 1, h, EDGE)
    box(im, x + w - 1, y, 1, h, EDGE)
    box(im, x + 2, y, 2, h, LIGHT)
    box(im, x + w - 3, y, 2, h, DARK)


def log_across(im, x, y, w, h):
    box(im, x, y, w, h, WOOD)
    box(im, x, y, w, 1, EDGE)
    box(im, x, y + h - 1, w, 1, EDGE)
    box(im, x, y + 1, w, 2, LIGHT)
    box(im, x, y + h - 3, w, 2, DARK)
    for e in (x, x + w - 1):
        box(im, e, y, 1, h, EDGE)


def arch(snow):
    im = blank(96, 80)
    for x in (4, 82):
        log_up(im, x, 14, 10, 60)
        for j in range(68, 80):
            for i in range(x - 3, x + 13):
                edge = j in (68, 79) or i in (x - 3, x + 12)
                px(im, i, j, EDGE if edge else (STONE if (i // 5 + j // 4) % 2 else STONE_D))
    log_across(im, 0, 8, 96, 10)
    for x in (22, 72):   # the chains
        for y in range(18, 24):
            px(im, x + (y % 2), y, (96, 98, 106))
    box(im, 15, 24, 66, 16, EDGE)
    box(im, 16, 25, 64, 14, LIGHT)
    box(im, 16, 37, 64, 2, WOOD)
    for x, y in ((18, 27), (77, 27), (18, 35), (77, 35)):
        px(im, x, y, EDGE)
    # The emblem over the board: a round patch with a needle.
    for j in range(-6, 7):
        for i in range(-6, 7):
            d = i * i + j * j
            if d <= 38:
                px(im, 48 + i, 9 + j, EDGE if d > 26 else (52, 104, 74))
    for k in range(-3, 4):
        px(im, 48, 9 + k, (236, 208, 112))
        px(im, 48 + k, 9, (236, 208, 112))
    if snow:
        box(im, 0, 6, 41, 3, SNOW)
        box(im, 56, 6, 40, 3, SNOW)
        box(im, 15, 23, 66, 2, SNOW)
        for x in (1, 79):
            box(im, x, 67, 16, 3, SNOW)
            box(im, x, 69, 16, 1, SNOW_D)
    return im


WX, WY, WW, WH = 48, 10, 144, 85     # the window (tuning overnight.window, halved)


def night(kind):
    rng = random.Random(48)
    im = blank(240, 135)
    room, seam = ((40, 27, 26), (28, 19, 20)) if kind != "dawn" else ((74, 48, 40), (54, 35, 32))
    for y in range(135):
        box(im, 0, y, 240, 1, seam if y % 14 == 0 else room)
    sky = {"clear": [(14, 20, 48), (20, 29, 64), (28, 40, 80)], "rain": [(22, 28, 40), (30, 37, 50), (38, 46, 60)],
           "snow": [(38, 46, 70), (50, 60, 86), (66, 78, 104)], "dawn": [(104, 112, 168), (214, 142, 150), (250, 196, 142)]}[kind]
    for y in range(WH):
        box(im, WX, WY + y, WW, 1, sky[min(2, y * 3 // WH)])
    if kind == "clear":
        for _ in range(70):
            px(im, WX + rng.randrange(WW), WY + rng.randrange(WH - 25), rng.choice([(255, 255, 255), (200, 212, 255), (255, 236, 190)]))
    for back in (True, False):     # the pines, far then near
        c = {"clear": (22, 40, 52), "rain": (24, 34, 42), "snow": (52, 70, 86), "dawn": (92, 78, 104)}[kind] if back else {"clear": (10, 22, 28), "rain": (14, 21, 27), "snow": (26, 42, 52), "dawn": (44, 44, 62)}[kind]
        x = WX - 6
        while x < WX + WW + 8:
            tall = rng.randrange(20, 34) if back else rng.randrange(28, 48)
            for k in range(tall):
                half = 1 + (k % 9) * 2 // 3 + k // 7
                y = WY + WH - tall + k
                for i in range(x - half, x + half + 1):
                    if WX <= i < WX + WW:
                        px(im, i, y, SNOW_D if kind == "snow" and k % 9 == 8 and not back else c)
            x += rng.randrange(9, 16)
    frame, frame_l = ((78, 50, 34), (100, 66, 44)) if kind != "dawn" else ((126, 82, 54), (160, 108, 70))
    for x, y, w, h in ((WX - 5, WY - 5, WW + 10, 5), (WX - 5, WY + WH, WW + 10, 7), (WX - 5, WY, 5, WH), (WX + WW, WY, 5, WH),
                       (WX + WW // 2 - 2, WY, 4, WH), (WX, WY + WH // 2 - 1, WW, 3)):
        box(im, x, y, w, h, frame)
        box(im, x, y, w, 1, frame_l)
    if kind == "snow":
        box(im, WX, WY + WH - 4, WW, 4, SNOW)
    # A corner of quilt along the foot of the bed.
    a, b, c = ((104, 44, 42), (52, 66, 78), (150, 120, 78)) if kind != "dawn" else ((172, 74, 64), (82, 108, 122), (226, 188, 122))
    for y in range(112, 135):
        for x in range(240):
            if y >= 112 + abs(x - 90) // 16:
                px(im, x, y, (seam if x % 16 == 0 or y % 12 == 0 else [a, b, c][(x // 16 + y // 12) % 3]))
    return im


def main():
    save("obj_park_arch", arch(False))
    save("obj_park_arch_snow", arch(True))
    save("obj_park_arch_lantern", load("obj_camp_lantern_lit"))
    for kind in ("clear", "rain", "snow", "dawn"):
        save("vig_night_" + kind, night(kind))
    print("wrote 7 stand-ins to art/placeholder")


if __name__ == "__main__":
    main()
