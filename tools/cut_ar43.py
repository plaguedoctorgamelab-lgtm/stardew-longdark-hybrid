"""Cuts Mark's Art Request 43 sheet (Region Development, phase one) into game
pictures, straight into art/final/.

Mark's sheet, as sent (10 December 2026), one picture with both sheets on a
cream background, a written label under each piece:
  art/raw/raw_ar43.png   G1: the groundwork (top), G2: Lantern Meadows (below)

Each region below is a hand-placed box round a piece, above its label; the
cream paper is flooded out from the box's edge, then the piece is trimmed to
what is drawn and fitted into its game size standing on the bottom middle.
Pieces that swap for each other share one scale (the tamarack's three
looks, the blind's two, the gate's two, the ten Hum Stones). The railbed
tiles are square-cornered and fill their 16 x 16. The vignette is cropped to
16:9 round its middle. Item icons are 32 x 32 like every other item.

Run: python -I tools/cut_ar43.py   (then Godot's --import)
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402
import cut_ar33 as K  # noqa: E402
from pngio import read_png, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "art", "raw", "raw_ar43.png")
MADE = []


def sheet():
    return C.Sheet(RAW)


def cleared(s, box, pockets=False):
    K.clear_cream(s, box)
    if pockets:
        # Paper shut inside the piece (under the blind's stilts, between the
        # gate's bars) is cleared too.
        x0, y0, x1, y1 = box
        bg = s.rgba(5, 5)
        for y in range(y0, y1):
            for x in range(x0, x1):
                r, g, b, a = s.rgba(x, y)
                if a and abs(r - bg[0]) + abs(g - bg[1]) + abs(b - bg[2]) <= 30:
                    s.clear(x, y)
    return K.drawn(s, box)


def defringe(name):
    """Drops light, grey pixels on a piece's edge: the cream paper's fringe."""
    path = os.path.join(C.FINAL, name + ".png")
    w, h, px = read_png(path)[:3]
    px = bytearray(px)
    drop = []
    for y in range(h):
        for x in range(w):
            i = (y * w + x) * 4
            r, g, b, a = px[i:i + 4]
            if not a or min(r, g, b) < 175 or max(r, g, b) - min(r, g, b) > 45:
                continue
            for xx, yy in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if not (0 <= xx < w and 0 <= yy < h) or px[(yy * w + xx) * 4 + 3] == 0:
                    drop.append(i)
                    break
    for i in drop:
        px[i:i + 4] = b"\0\0\0\0"
    write_png(path, w, h, bytes(px))


def piece(s, box, name, w, h):
    C.cut_piece(s, cleared(s, box), name, w, h)
    MADE.append(name)


def same_scale(s, items, w, h, pockets=False):
    boxes = [cleared(s, b, pockets) for _n, b in items]
    scale = min(min(w / (b[2] - b[0]), h / (b[3] - b[1])) for b in boxes)
    for (name, _b), box in zip(items, boxes):
        px = bytearray(w * h * 4)
        C.shrink(s, box, scale, w, h, px, 0, 0, w)
        C.save(name, w, h, px)
        MADE.append(name)


def tile(s, box, name):
    b = cleared(s, box)
    # The tile itself is the square at the top of what is drawn (tufts of
    # grass hang over its foot on the sheet).
    side = min(b[2] - b[0], b[3] - b[1])
    K.fill(s, [b[0], b[1], b[0] + side, b[1] + side], name, 16, 16)
    MADE.append(name)


# --- G1: the groundwork -------------------------------------------------------------------------

def do_g1(s):
    piece(s, [30, 110, 150, 310], "obj_site_notice", 16, 32)
    piece(s, [160, 100, 365, 310], "int_supply_locker", 32, 32)
    piece(s, [368, 160, 572, 310], "obj_supply_drop", 32, 16)
    for k, x in enumerate([588, 686, 783]):
        tile(s, [x, 200, x + 96, 312], "ground_railbed" + ("" if k == 0 else "_alt_%d" % k))
    for k, x in enumerate([910, 1012]):
        tile(s, [x, 175, x + 104, 312], "ground_railbed_overgrown" + ("" if k == 0 else "_alt_%d" % k))
    same_scale(s, [("obj_tree_tamarack", [1138, 62, 1272, 312]), ("obj_tree_tamarack_gold", [1272, 62, 1394, 312]),
                   ("obj_tree_tamarack_bare", [1394, 62, 1512, 312])], 32, 48, True)


# --- G2: Lantern Meadows ------------------------------------------------------------------------

def do_g2(s):
    piece(s, [10, 580, 324, 700], "obj_terrace_wall", 48, 16)
    piece(s, [322, 488, 528, 698], "obj_anglers_sign", 32, 32)
    same_scale(s, [("obj_bird_blind", [538, 478, 756, 700]), ("obj_bird_blind_built", [756, 474, 984, 700])], 48, 48, True)
    # The vignette: the framed picture, cropped to 16:9 round its middle.
    v = [1004, 468, 1514, 708]
    cw = (v[3] - v[1]) * 16 // 9
    x0 = (v[0] + v[2] - cw) // 2
    K.fill(s, [x0, v[1], x0 + cw, v[3]], "vig_bird_blind", 240, 135)
    MADE.append("vig_bird_blind")
    stones = [("obj_hum_stone_%d" % k, [x0, 770, x1, 930]) for k, (x0, x1) in enumerate(
        [(14, 100), (100, 174), (174, 243), (243, 312), (312, 402)])]
    glows = [("obj_hum_stone_glow_%d" % k, [x0, 768, x1, 930]) for k, (x0, x1) in enumerate(
        [(418, 503), (503, 575), (575, 646), (646, 717), (717, 805)])]
    same_scale(s, stones + glows, 16, 32)
    same_scale(s, [("obj_fire_road_gate", [822, 785, 1108, 930]), ("obj_fire_road_gate_open", [1108, 785, 1382, 930])], 48, 32, True)
    piece(s, [1388, 780, 1530, 928], "item_gate_key", 32, 32)


def main():
    s = sheet()
    do_g1(s)
    do_g2(s)
    for n in MADE:
        if not n.startswith(("vig_", "ground_")):
            defringe(n)
    print("AR43: %d pictures" % len(MADE))


if __name__ == "__main__":
    main()
