"""Cuts Mark's Art Request 45 sheet (the railcar and the supply crates) into
game pictures, straight into art/final/.

Mark's sheet, as sent (16 December 2026):
  art/raw/raw_ar45.png   one sheet, see-through behind the pieces, no labels:
                         row 1 the railcar in pieces and mended; row 2 the
                         crate and three gravel looks; row 3 the three pieces

Each box is round one piece; the piece is trimmed and fitted into its game
size standing on the bottom middle (cut_ar44's way). The two railcars share
one scale. Gravel tiles are the square at the top of what's drawn, as the
railbed's were. Item icons are 32 x 32 like every other item.

Run: python -I tools/cut_ar45.py   (then Godot's --import)
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402
import cut_ar43 as A  # noqa: E402
import cut_ar44 as B  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "art", "raw", "raw_ar45.png")


def main():
    s = C.Sheet(RAW)
    B.same_scale(s, [("obj_railcar_frame", [40, 180, 700, 490]), ("vehicle_railcar", [750, 20, 1410, 490])], 32, 24)
    B.piece(s, [40, 510, 380, 795], "obj_supply_crate", 16, 16)
    for k, (x0, x1) in enumerate(((424, 700), (768, 1048), (1112, 1400))):
        A.tile(s, [x0, 510, x1, 795], "ground_gravel" + ("" if k == 0 else "_alt_%d" % k))
    for name, x0, x1 in (("item_cedar_decking", 55, 475), ("item_pump_lever", 515, 1045), ("item_lamp_glass", 1115, 1340)):
        B.piece(s, [x0, 840, x1, 1060], name, 32, 32)
    for n in A.MADE:
        A.defringe(n)
    print("AR45: %d pictures" % len(A.MADE))


if __name__ == "__main__":
    main()
