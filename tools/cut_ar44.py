"""Cuts Mark's Art Request 44 sheets (the Hollowpine Woods) into game
pictures, straight into art/final/.

Mark's sheets, as sent (15 December 2026):
  art/raw/raw_ar44_h1.png   H1: the places, on white paper, a label over each piece
  art/raw/raw_ar44_h2.png   H2: inside, items and two vignettes, see-through behind
                            the pieces, a cream label under each

Each box below is hand-placed round a piece, clear of its label and its card's
edge; the paper is flooded out from the box's edge (cut_ar43's way), then the
piece is trimmed and fitted into its game size standing on the bottom middle.
Pieces that swap for each other share one scale. Vignettes are cropped to 16:9
round their middle. Item icons are 32 x 32 like every other item.
The sheet's obj_tree_maple and item_star_chart are cut as obj_sugar_maple and
item_tarn_chart: the old names were already in the game.

Run: python -I tools/cut_ar44.py   (then Godot's --import)
"""
import os
import sys
from collections import deque

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402
import cut_ar33 as K  # noqa: E402
import cut_ar43 as A  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW1 = os.path.join(ROOT, "art", "raw", "raw_ar44_h1.png")
RAW2 = os.path.join(ROOT, "art", "raw", "raw_ar44_h2.png")


def paper(c):
    r, g, b, a = c
    return a < 128 or (min(r, g, b) >= 222 and max(r, g, b) - min(r, g, b) <= 22)


def clear_white(s, box, pockets=0):
    """Clears the white paper flooded in from the box's edge. With pockets,
    paper shut inside the piece (between a tower's beams, a gate's bars) is
    cleared too when the patch is at least that many sheet pixels; smaller
    white specks (glints, stars) stay."""
    x0, y0, x1, y1 = box
    seen = set()

    def flood(starts):
        q = deque(starts)
        got = []
        while q:
            x, y = q.popleft()
            if (x, y) in seen or not (x0 <= x < x1 and y0 <= y < y1) or not paper(s.rgba(x, y)):
                continue
            seen.add((x, y))
            got.append((x, y))
            q.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
        return got

    edge = [(x, y0) for x in range(x0, x1)] + [(x, y1 - 1) for x in range(x0, x1)] + \
        [(x0, y) for y in range(y0, y1)] + [(x1 - 1, y) for y in range(y0, y1)]
    for xy in flood(edge):
        s.clear(*xy)
    if pockets:
        for y in range(y0, y1):
            for x in range(x0, x1):
                if (x, y) not in seen and paper(s.rgba(x, y)):
                    got = flood([(x, y)])
                    if len(got) >= pockets:
                        for xy in got:
                            s.clear(*xy)
    return K.drawn(s, box)


def piece(s, box, name, w, h, pockets=0):
    C.cut_piece(s, clear_white(s, box, pockets), name, w, h)
    A.MADE.append(name)


def same_scale(s, items, w, h, pockets=0):
    boxes = [clear_white(s, b, pockets) for _n, b in items]
    scale = min(min(w / (b[2] - b[0]), h / (b[3] - b[1])) for b in boxes)
    for (name, _b), box in zip(items, boxes):
        px = bytearray(w * h * 4)
        C.shrink(s, box, scale, w, h, px, 0, 0, w)
        C.save(name, w, h, px)
        A.MADE.append(name)


def vignette(s, v, name):
    cw = (v[3] - v[1]) * 16 // 9
    if cw <= v[2] - v[0]:
        x0 = (v[0] + v[2] - cw) // 2
        box = [x0, v[1], x0 + cw, v[3]]
    else:
        ch = (v[2] - v[0]) * 9 // 16
        y0 = (v[1] + v[3] - ch) // 2
        box = [v[0], y0, v[2], y0 + ch]
    K.fill(s, box, name, 240, 135)
    A.MADE.append(name)


def do_h1(s):
    same_scale(s, [("obj_charcoal_kiln", [12, 45, 282, 246]), ("obj_charcoal_kiln_shored", [284, 45, 544, 246])], 48, 48)
    piece(s, [556, 45, 812, 246], "obj_history_sign", 32, 32, 40)
    same_scale(s, [("building_tower3_broken", [826, 45, 1166, 494]), ("building_tower3_repaired", [1178, 42, 1530, 494])], 72, 112, 40)
    same_scale(s, [("building_sugar_shack_broken", [10, 286, 270, 492]), ("building_sugar_shack_repaired", [280, 286, 542, 492]),
                     ("building_sugar_shack_boiling", [552, 280, 814, 492])], 64, 64)
    same_scale(s, [("obj_sugar_maple", [12, 534, 202, 748]), ("obj_sugar_maple_autumn", [204, 534, 398, 748]),
                     ("obj_sugar_maple_bare", [400, 534, 576, 748]), ("obj_sugar_maple_tapped", [578, 534, 776, 748])], 32, 48, 40)
    same_scale(s, [("obj_star_tarn", [788, 532, 1150, 754]), ("obj_star_tarn_night", [1152, 532, 1530, 754])], 64, 48)
    same_scale(s, [("building_halt_broken", [8, 796, 362, 1016]), ("building_halt_repaired", [368, 796, 730, 1016])], 96, 80, 40)
    same_scale(s, [("obj_rail_gate", [740, 792, 918, 1016]), ("obj_rail_gate_open", [920, 792, 1092, 1016])], 48, 32, 40)
    same_scale(s, [("obj_wood_gate", [1100, 800, 1312, 1016]), ("obj_wood_gate_open", [1314, 800, 1530, 1016])], 48, 32, 40)


def do_h2(s):
    piece(s, [52, 8, 322, 232], "int_halt_timetable", 32, 32)
    piece(s, [350, 8, 592, 232], "int_ticket_window", 32, 32)
    piece(s, [606, 60, 946, 232], "int_halt_bench", 48, 16)
    same_scale(s, [("int_tower_radio_set", [958, 30, 1222, 232]), ("int_tower_radio_set_on", [1232, 30, 1496, 232])], 32, 32)
    for name, x0, x1 in (("item_maple_syrup", 44, 270), ("item_sap_bucket", 278, 504), ("item_bridge_irons", 510, 756),
                         ("item_aerial_wire", 762, 1010), ("item_tarn_chart", 1016, 1258), ("item_line_key", 1264, 1494)):
        piece(s, [x0, 308, x1, 462], name, 32, 32)
    vignette(s, [40, 532, 752, 936], "vig_sugaring_off")
    vignette(s, [784, 532, 1500, 936], "vig_star_tarn")


# Pictures already in the game before AR44: a cut must never land on one.
TAKEN = ("obj_tree_maple", "item_star_chart")


def main():
    do_h1(C.Sheet(RAW1))
    do_h2(C.Sheet(RAW2))
    assert not set(TAKEN) & set(A.MADE), "AR44 would overwrite an older picture"
    for n in A.MADE:
        if not n.startswith("vig_"):
            A.defringe(n)
    print("AR44: %d pictures" % len(A.MADE))


if __name__ == "__main__":
    main()
