"""Two finishing touches made from Mark's own art (0.11.93), straight into art/final/.

- Tracker #238: the great hollow tree was drawn on its sheet (Art Request 28,
  G3) with its top cut off by the row above. A crown of the game's own maple
  crowns goes over the cut, on both its pictures.
- Tracker #228: the Closed today sign's board with its words painted out, for
  a day off when the staff keep the park open.

Run: python -I tools/finish_01193_art.py   (then Godot's --import)
Run once: it draws on the pictures cut_ar28.py made.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402
from pngio import read_png, write_png  # noqa: E402

# Crowns: (left, top) of a maple picture, back rows first.
CROWNS = [(32, 14), (18, 22), (46, 22), (4, 34), (60, 34), (20, 36), (46, 36), (33, 30), (-4, 48), (68, 48), (12, 50), (52, 50), (32, 47)]
DROP = 6             # how far down the whole crown sits, over the cut
CROWN_TALL = 30     # rows of a maple that are leaf, not trunk


def _open(name):
    w, h, px = read_png(os.path.join(C.FINAL, name + ".png"))[:3]
    return w, h, bytearray(px)


def crown(name):
    w, h, px = _open(name)
    leaves = [_open("obj_tree_maple_green"), _open("obj_tree_maple_alt_1_green")]
    for k, (ox, oy) in enumerate(CROWNS):
        lw, _lh, lp = leaves[k % 2]
        for y in range(CROWN_TALL):
            for x in range(lw):
                i = (y * lw + x) * 4
                tx, ty = ox + x, oy + y + DROP
                if lp[i + 3] and 0 <= tx < w and 0 <= ty < h:
                    j = (ty * w + tx) * 4
                    px[j:j + 4] = bytes((int(lp[i] * 0.82), int(lp[i + 1] * 0.86), int(lp[i + 2] * 0.9), 255))   # as dark as his leaves
    write_png(os.path.join(C.FINAL, name + ".png"), w, h, bytes(px))


# How far in from each side the leaves stop, row by row from SIDE_FROM: the
# crown is as wide as the picture there, and was cut off straight.
SIDE_FROM = 66
SIDES = [1, 1, 2, 3, 2, 1, 1, 2, 3, 4, 5, 4, 3, 3, 4, 5, 6, 5, 4, 4]


def round_sides(name):
    w, h, px = _open(name)
    for k, inset in enumerate(SIDES):
        for i in range(inset + 1):
            for x in (i, w - 1 - i):
                j = ((SIDE_FROM + k) * w + x) * 4
                r, g, b, a = px[j:j + 4]
                if a and g >= r * 0.8:       # leaves, not bark
                    px[j:j + 4] = bytes(4) if i < inset else bytes((r * 6 // 10, g * 6 // 10, b * 6 // 10, a))
    write_png(os.path.join(C.FINAL, name + ".png"), w, h, bytes(px))


def blank_board():
    w, h, px = _open("obj_sign_closed_today")
    # Inside the board, dark letters take the colour of the wood beside them.
    for y in range(15, 26):
        last = None
        for x in range(8, w - 8):
            i = (y * w + x) * 4
            c = tuple(px[i:i + 4])
            if c[3] and sum(c[:3]) > 330:
                last = c
            elif c[3] and last:
                px[i:i + 4] = bytes(last)
    write_png(os.path.join(C.FINAL, "obj_sign_day_off.png"), w, h, bytes(px))


if __name__ == "__main__":
    for n in ("building_hollow_giant_broken", "building_hollow_giant_repaired"):
        crown(n)
        round_sides(n)
    blank_board()
