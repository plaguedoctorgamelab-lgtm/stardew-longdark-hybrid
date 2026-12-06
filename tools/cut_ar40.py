"""Cuts Mark's Art Request 40 sheets (First Days) into game pictures,
straight into art/final/ (and a copy in art/placeholder/).

Mark's sheets, as sent (6 December 2026):
  raw_ar40_1  G3: the carving card, wood curls, the park sign (and snowy)
  raw_ar40_2  G1: the downed pine in four stages, the root plate, sawdust,
              the faint path (on white)
  raw_ar40_3  G2: the wood box at four levels, the kindling basket,
              kindling, the good board
  raw_ar40_4  G4: storm branches, storm leaves, the leaf scatter
  raw_ar40_5  G5 (sealed): night one's trace, close up
  raw_ar40_6  G5 (sealed): night one's picture
  raw_ar40_7  G5 (sealed): night one's glow, four frames (on white)

Boxes are drawn round each piece by hand; each is trimmed to what is drawn
inside it (specks of a neighbour's glow left out). The downed pine's four
stages share one scale and stand on their left end, so the root plate
stays put as the tree is cut.

The park sign is drawn twice more by the cutter, from the blank one: with
carved letters in its band (the name is too small to read on the map; X
on the sign says it) and with the letters grown full of moss.

Run: python -I tools/cut_ar40.py
"""
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402
import cut_ar33 as K  # noqa: E402
from pngio import read_png, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "art", "raw")
FINAL = os.path.join(ROOT, "art", "final")
ACUT = 200
ICON = 32
MADE = []


def sheet(n, cut=ACUT, white=False):
    s = C.Sheet(os.path.join(RAW, "raw_ar40_%d.png" % n))
    if white:
        C.clear_background(s)
    for k in range(3, len(s.px), 4):
        if s.px[k] < cut:
            s.px[k] = 0
    return s


def main_box(s, box):
    """What is drawn in the box, leaving out blobs under 2% of the biggest."""
    x0, y0, x1, y1 = box
    seen = set()
    blobs = []
    for sy in range(y0, y1):
        for sx in range(x0, x1):
            if (sx, sy) in seen or not s.opaque(sx, sy):
                continue
            q = [(sx, sy)]
            seen.add((sx, sy))
            n, bx0, by0, bx1, by1 = 0, sx, sy, sx, sy
            while q:
                x, y = q.pop()
                n += 1
                bx0, by0, bx1, by1 = min(bx0, x), min(by0, y), max(bx1, x), max(by1, y)
                for xx, yy in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if x0 <= xx < x1 and y0 <= yy < y1 and (xx, yy) not in seen and s.opaque(xx, yy):
                        seen.add((xx, yy))
                        q.append((xx, yy))
            blobs.append((n, bx0, by0, bx1 + 1, by1 + 1))
    big = max(b[0] for b in blobs)
    keep = [b for b in blobs if b[0] >= big * 0.02]
    return [min(b[1] for b in keep), min(b[2] for b in keep), max(b[3] for b in keep), max(b[4] for b in keep)]


def piece(s, box, name, w, h):
    C.cut_piece(s, main_box(s, box), name, w, h)
    MADE.append(name)


def same_scale(s, items, w, h):
    boxes = [main_box(s, b) for _n, b in items]
    scale = min(min(w / (b[2] - b[0]), h / (b[3] - b[1])) for b in boxes)
    for (name, _b), box in zip(items, boxes):
        px = bytearray(w * h * 4)
        C.shrink(s, box, scale, w, h, px, 0, 0, w)
        C.save(name, w, h, px)
        MADE.append(name)


def strip(s, name, boxes, w, h):
    C.cut_frames(s, [main_box(s, b) for b in boxes], name, w, h)
    MADE.append(name)


def picture(s, box, name, w, h):
    K.fill(s, box, name, w, h)
    MADE.append(name)


# --- G1: the downed tree ----------------------------------------------------------------------------

def do_tree():
    s = sheet(2, white=True)
    # Four stages, one scale, each standing on the frame's bottom left: the
    # boxes share their left and right edges so the root plate never moves.
    stages = [[15, 10, 1165, 275], [15, 278, 1165, 522], [15, 528, 1165, 722], [15, 728, 1165, 884]]
    tops = [main_box(s, b) for b in stages]
    w, h = 80, 32
    scale = w / (1165 - 15)
    for k, (b, t) in enumerate(zip(stages, tops)):
        px = bytearray(w * h * 4)
        C.shrink(s, [15, t[1], 1165, t[3]], scale, w, h, px, 0, 0, w)
        C.save("obj_downed_pine_%d" % k, w, h, px)
        MADE.append("obj_downed_pine_%d" % k)
    piece(s, [1240, 25, 1705, 430], "obj_root_plate", 32, 32)
    strip(s, "fx_sawdust", [[1245, 515, 1385, 605], [1405, 465, 1550, 605], [1565, 460, 1710, 605]], 16, 16)
    for k, b in enumerate([[1196, 687, 1318, 806], [1342, 687, 1463, 806], [1487, 687, 1608, 806], [1632, 687, 1753, 806]]):
        picture(s, b, "ground_faint_path_%d" % k, 16, 16)
        trodden_only("ground_faint_path_%d" % k)


def trodden_only(name):
    """The path tiles come drawn on Mark's grass, which isn't the game's
    grass: keep only the trodden earth and bent stems (anything not green),
    so the path lies over whatever ground it crosses."""
    path = os.path.join(FINAL, name + ".png")
    w, h, px = read_png(path)
    px = bytearray(px)
    for i in range(0, len(px), 4):
        r, g, b = px[i], px[i + 1], px[i + 2]
        if g > r + 8 and g >= b:
            px[i + 3] = 0
        else:
            px[i + 3] = 200
    write_png(path, w, h, bytes(px))


# --- G2: wood in storage, and the board ---------------------------------------------------------------

def do_storage():
    s = sheet(3)
    same_scale(s, [("furniture_wood_box_%d" % k, b) for k, b in enumerate(
        [[12, 70, 425, 440], [465, 70, 875, 440], [910, 70, 1320, 440], [1350, 60, 1760, 440]])], 16, 16)
    same_scale(s, [("furniture_kindling_basket", [40, 590, 395, 845]), ("furniture_kindling_basket_full", [485, 550, 845, 845])], 16, 16)
    piece(s, [910, 550, 1280, 845], "item_kindling", ICON, ICON)
    piece(s, [1300, 640, 1770, 790], "item_good_board", ICON, ICON)


# --- G3: the park sign ----------------------------------------------------------------------------------

def do_sign():
    s = sheet(1)
    piece(s, [75, 15, 1300, 375], "ui_carve_board", 160, 48)
    strip(s, "fx_wood_curls", [[1340, 35, 1445, 105], [1455, 20, 1550, 105], [1585, 15, 1695, 105]], 16, 16)
    same_scale(s, [("obj_park_sign_blank", [70, 385, 860, 880]), ("obj_park_sign_blank_snow", [895, 375, 1700, 880])], 48, 32)
    # The pack icon: the sign itself, small (Mark's sheet drew it on a
    # backpack, which read as the backpack).
    piece(s, [70, 385, 860, 880], "item_park_sign", ICON, ICON)
    for base in ("obj_park_sign_blank", "obj_park_sign_blank_snow"):
        carve(base, base.replace("_blank", ""), False)
        carve(base, base.replace("_blank", "") + "_moss", True)


def carve(src, name, moss):
    """Carved letters in the sign's plain band: short strokes in two rows,
    like words; with moss, green with a few sprouts."""
    path = os.path.join(FINAL, src + ".png")
    w, h, px = read_png(path)
    px = bytearray(px)
    # The band, as cut (both signs share the layout): left of the shield,
    # between its moulded edges.
    x0, x1, y0, y1 = 6, 31, 14, 19
    dark = (92, 54, 30) if not moss else (74, 132, 46)
    light = (124, 196, 76)
    rows = [y0 + 1, y1 - 1]
    words = [[4, 3, 5], [3, 6, 2, 3]]
    for r, y in enumerate(rows):
        x = x0 + 2 + r
        for n in words[r % 2]:
            for k in range(n):
                if x + k > x1 - 2:
                    break
                i = (y * w + x + k) * 4
                px[i:i + 4] = bytes((*dark, 255))
                if y + 1 < h:
                    j = ((y + 1) * w + x + k) * 4
                    lip = (150, 96, 54) if not moss else (98, 160, 58)
                    px[j:j + 4] = bytes((*lip, 255))
                if moss and (x + k) % 3 == 0 and y > 0:
                    j = ((y - 1) * w + x + k) * 4
                    px[j:j + 4] = bytes((*light, 255))
            x += n + 2
    write_png(os.path.join(FINAL, name + ".png"), w, h, bytes(px))
    print("wrote", name, w, h)
    MADE.append(name)


# --- G4: the storm mess -----------------------------------------------------------------------------------

def do_storm():
    s = sheet(4)
    piece(s, [20, 50, 735, 425], "obj_storm_branch_a", 32, 16)
    piece(s, [760, 55, 1400, 425], "obj_storm_branch_b", 32, 16)
    piece(s, [1415, 185, 1760, 425], "obj_storm_branch_c", 16, 16)
    piece(s, [15, 590, 805, 840], "obj_storm_leaves", 32, 16)
    strip(s, "fx_leaf_scatter", [[830, 695, 1140, 840], [1145, 605, 1450, 840], [1460, 555, 1770, 840]], 16, 16)


# --- G5: night one (sealed) ----------------------------------------------------------------------------------

def do_night():
    s = sheet(6, 1)
    picture(s, [0, 0, s.w, s.h], "vig_first_night", 240, 135)
    s = sheet(5)
    piece(s, [140, 15, 1180, 1195], "lens_park_sign_moss", 96, 88)
    glow()


def glow():
    """Four glow frames, 6 x 6, in the shape and colours of Mark's loop
    (a soft plus, grey-green when dim, near white at its brightest). His
    sheet is pale glow on white, which can't be lifted off cleanly at this
    size, so the frames are drawn here to match it."""
    shape = ["..##..", ".####.", "######", "######", ".####.", "..##.."]
    ring = (128, 168, 120)
    inner = (178, 226, 150)
    core = (236, 252, 214)
    bright = [0.5, 0.78, 1.0, 0.78]
    fw = 6
    out = bytearray(fw * 4 * fw * 4)
    for f, b in enumerate(bright):
        for y, row in enumerate(shape):
            for x, ch in enumerate(row):
                if ch != "#":
                    continue
                edge = row[x - 1:x].strip("#") != "" or x == 0 or x == fw - 1 or y in (0, fw - 1) or shape[y - 1][x] == "." or shape[min(fw - 1, y + 1)][x] == "."
                mid = 2 <= x <= 3 and 2 <= y <= 3
                col, a = (core, 255) if mid else ((ring, 120) if edge else (inner, 210))
                o = (y * fw * 4 + f * fw + x) * 4
                out[o:o + 4] = bytes((*col, int(a * b)))
    write_png(os.path.join(FINAL, "fx_first_night_glow.png"), fw * 4, fw, bytes(out))
    print("wrote fx_first_night_glow")
    MADE.append("fx_first_night_glow")


def main():
    for step in (do_tree, do_storage, do_sign, do_storm, do_night):
        step()
    hold = os.path.join(ROOT, "art", "placeholder")
    for name in MADE:
        shutil.copyfile(os.path.join(FINAL, name + ".png"), os.path.join(hold, name + ".png"))
    print("cut %d pictures" % len(MADE))


if __name__ == "__main__":
    main()
