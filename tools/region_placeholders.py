"""Stand-in pictures for the Region Development Spec's phase one (Art
Request 43), until Mark's sheets come. Written to art/placeholder/; a
finished picture of the same name in art/final/ wins with no other change.

    python -I tools/region_placeholders.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pngio import read_png, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FINAL = os.path.join(ROOT, "art", "final")
OUT = os.path.join(ROOT, "art", "placeholder")


def load(name):
    w, h, px = read_png(os.path.join(FINAL, name + ".png"))[:3]
    return [w, h, bytearray(px)]


def blank(w, h):
    return [w, h, bytearray(w * h * 4)]


def save(name, im):
    write_png(os.path.join(OUT, name + ".png"), im[0], im[1], bytes(im[2]))


def px(im, x, y, c):
    w, h, p = im
    if 0 <= x < w and 0 <= y < h:
        i = (y * w + x) * 4
        p[i:i + 4] = bytes(c) + (b"" if len(c) == 4 else b"\xff")


def get(im, x, y):
    w, h, p = im
    i = (y * w + x) * 4
    return tuple(p[i:i + 4])


def tint(im, f):
    w, h, p = im
    out = bytearray(p)
    for i in range(0, len(p), 4):
        if p[i + 3]:
            r, g, b = f(p[i], p[i + 1], p[i + 2])
            out[i:i + 3] = bytes((max(0, min(255, int(r))), max(0, min(255, int(g))), max(0, min(255, int(b)))))
    return [w, h, out]


def paste(dst, src, ox, oy):
    for y in range(src[1]):
        for x in range(src[0]):
            c = get(src, x, y)
            if c[3]:
                px(dst, ox + x, oy + y, c)


def railbed(variant):
    im = load("ground_cart_trail" if variant == 0 else "ground_cart_trail_alt_%d" % variant)
    tie = (92, 62, 40)
    tie_dark = (60, 40, 28)
    rail = (150, 150, 158)
    for x0 in (1, 6, 11) if variant != 2 else (2, 7, 12):
        if variant == 1 and x0 == 6:
            continue   # a tie rotted away
        for y in range(2, 14):
            for x in range(x0, x0 + 3):
                px(im, x, y, tie if x < x0 + 2 else tie_dark)
    for y in (5, 10):
        for x in range(16):
            px(im, x, y, rail)
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    made = []
    for v in range(3):
        save("ground_railbed" if v == 0 else "ground_railbed_alt_%d" % v, railbed(v))
        made.append("ground_railbed%d" % v)
    # A tamarack: a spruce gone soft and yellow-green.
    save("obj_tree_tamarack", tint(load("obj_tree_spruce"), lambda r, g, b: (r * 1.15 + 18, g * 1.08 + 10, b * 0.7)))
    # The site notice: the camp notice board.
    save("obj_site_notice", load("obj_camp_notice_board"))
    save("obj_supply_drop", load("obj_kit_crates"))
    # The terrace wall: a row of grey stones.
    tw = blank(48, 16)
    for x in range(48):
        for y in range(6, 16):
            c = (140, 138, 130) if (x // 6 + y // 4) % 2 else (118, 116, 110)
            if y == 6 or x % 6 == 0 or y % 4 == 2:
                c = (70, 68, 64)
            px(tw, x, y, c)
        for y in range(3, 6):
            px(tw, x, y, (92, 160, 70))
    save("obj_terrace_wall", tw)
    save("obj_anglers_sign", load("obj_park_sign"))
    # The bird blind: the lean-to, broken (darker) and built.
    save("obj_bird_blind", tint(load("obj_lean_to"), lambda r, g, b: (r * 0.7, g * 0.7, b * 0.7)))
    save("obj_bird_blind_built", load("obj_lean_to"))
    save("vig_bird_blind", load("vig_birdwatch"))
    # The Hum Stones: tooth stones, blue at night.
    for i in range(5):
        save("obj_hum_stone_%d" % i, load("obj_tooth_stone"))
        save("obj_hum_stone_glow_%d" % i, tint(load("obj_tooth_stone_glow"), lambda r, g, b: (r * 0.5, g * 0.8, b * 1.3 + 40)))
    # The fire road gate: a yellow pipe gate, chained shut or swung open.
    for name, open_ in (("obj_fire_road_gate", False), ("obj_fire_road_gate_open", True)):
        g = blank(48, 32)
        post = (90, 90, 96)
        for y in range(8, 32):
            for x in (2, 3, 44, 45):
                px(g, x, y, post)
        if not open_:
            for y in (12, 13, 20, 21):
                for x in range(4, 44):
                    px(g, x, y, (226, 186, 40) if y % 2 == 0 else (170, 136, 30))
            for y in range(10, 24):
                px(g, 24, y, (226, 186, 40))
            for y in range(14, 22):
                for x in range(21, 28):
                    px(g, x, y, (120, 80, 50) if (x + y) % 2 else (90, 60, 40))
        else:
            for y in range(8, 30):
                for x in (5, 6):
                    px(g, x, y, (226, 186, 40))
        save(name, g)
    save("item_gate_key", load("item_town_key"))
    print("wrote %d stand-ins to art/placeholder" % (len(made) + 20))


if __name__ == "__main__":
    main()
