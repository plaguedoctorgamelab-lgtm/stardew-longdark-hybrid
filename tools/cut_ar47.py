"""Cuts Mark's Art Request 47 sheets (the park in spring, 23 December 2026)
into game pictures, straight into art/final/.

raw_ar47_ground.png      six cart trail tiles and four faint path tiles
raw_ar47_high_water.png  the drowned post, the drift and the reeds
raw_ar47_trees.png       six green trees, for spring and summer

The cart trail's ruts run top to bottom; ground_cart_trail_across* are the
same tiles turned, for a road that runs left to right. The faint paths come on
Mark's grass: only the bare earth is kept, so the path lies on any ground.

Run: python -I tools/cut_ar47.py
"""
import os
import shutil
import sys
from collections import Counter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402
import cut_ar33 as K  # noqa: E402
from pngio import read_png, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MADE = []


def sheet(name):
    return C.Sheet(os.path.join(ROOT, "art", "raw", "raw_ar47_%s.png" % name))


def path(name):
    return os.path.join(C.FINAL, name + ".png")


def turned(name, to):
    w, h, px = read_png(path(name))[:3]
    out = bytearray(len(px))
    for y in range(h):
        for x in range(w):
            i, j = (y * w + x) * 4, (x * w + y) * 4
            out[j:j + 4] = px[i:i + 4]
    write_png(path(to), w, h, bytes(out))
    MADE.append(to)


def earth_only(name):
    w, h, px = read_png(path(name))[:3]
    px = bytearray(px)
    for i in range(0, len(px), 4):
        if px[i + 1] >= px[i]:   # greener than red: Mark's grass
            px[i:i + 4] = b"\0\0\0\0"
    write_png(path(name), w, h, bytes(px))


def main_colour(px):
    return Counter(tuple(px[i:i + 3]) for i in range(0, len(px), 4) if px[i + 3]).most_common(1)[0][0]


def on_our_trail(name):
    """The sheet's earth is a little more orange than the game's trail: its
    colours move by the difference, so the ruts lie on the same ground."""
    ours = main_colour(read_png(path("ground_trail"))[2])
    w, h, px = read_png(path(name))[:3]
    theirs = main_colour(read_png(path("ground_cart_trail"))[2]) if name != "ground_cart_trail" else main_colour(px)
    px = bytearray(px)
    for i in range(0, len(px), 4):
        r, g, b = px[i:i + 3]
        if r >= g >= b and r - b > 20:   # earth, not a stone or the tuft
            px[i:i + 3] = bytes(max(0, min(255, px[i + k] + ours[k] - theirs[k])) for k in range(3))
    write_png(path(name), w, h, bytes(px))


def on_our_water(name):
    """The sheet's water in the game's deep water colours."""
    ours = Counter()
    px = read_png(path("ground_deep_water"))[2]
    for i in range(0, len(px), 4):
        ours[tuple(px[i:i + 3])] += 1
    water, glint = [c for c, _n in ours.most_common(2)]
    w, h, px = read_png(path(name))[:3]
    px = bytearray(px)
    for i in range(0, len(px), 4):
        if px[i + 3] and px[i + 2] > px[i] + 60:
            px[i:i + 3] = bytes(glint if px[i] > 90 else water)
    write_png(path(name), w, h, bytes(px))


def do_ground():
    s = sheet("ground")
    n = 0
    for y in (49, 375):
        for x in (281, 628, 975):
            end = "" if n == 0 else "_alt_%d" % n
            K.fill(s, [x + 1, y + 1, x + 279, y + 279], "ground_cart_trail" + end, 16, 16)
            MADE.append("ground_cart_trail" + end)
            n += 1
    ends = [""] + ["_alt_%d" % k for k in range(1, 6)]
    for end in reversed(ends):   # the plain one last: the others are measured by it
        on_our_trail("ground_cart_trail" + end)
        turned("ground_cart_trail" + end, "ground_cart_trail_across" + end)
    for k, x in enumerate((174, 481, 788, 1094)):
        name = "ground_faint_path_%d" % k
        K.fill(s, [x + 1, 701, x + 266, 966], name, 16, 16)
        earth_only(name)
        MADE.append(name)


def do_high_water():
    s = sheet("high_water")
    for name, box, w, h in (("obj_high_water", [155, 64, 588, 651], 32, 32), ("obj_flood_drift", [755, 391, 1543, 581], 32, 16), ("obj_flood_reeds", [1741, 339, 2023, 583], 16, 16)):
        C.cut_piece(s, box, name, w, h)
        on_our_water(name)
        MADE.append(name)


def do_trees():
    s = sheet("trees")
    boxes = [[36, 146, 392, 588], [429, 146, 755, 588], [826, 130, 1048, 588], [1149, 127, 1377, 588], [1445, 153, 1747, 588], [1819, 132, 2136, 588]]
    names = ["maple", "maple_alt_1", "aspen", "aspen_alt_1", "birch", "birch_alt_1"]
    for name, b in zip(names, boxes):
        for y in range(b[1], b[3]):
            for x in range(b[0], b[2]):
                r, g, bl, a = s.rgba(x, y)
                # The green screen's fringe, and its dark see-through halo.
                if a < 250 or (g > 200 and r < 60 and bl < 60):
                    s.clear(x, y)
        C.cut_piece(s, K.drawn(s, b), "obj_tree_%s_green" % name, 32, 48)
        MADE.append("obj_tree_%s_green" % name)


def main():
    do_ground()
    do_high_water()
    do_trees()
    for name in MADE:
        shutil.copyfile(path(name), os.path.join(ROOT, "art", "placeholder", name + ".png"))
    print("cut %d pictures" % len(MADE))


if __name__ == "__main__":
    main()
