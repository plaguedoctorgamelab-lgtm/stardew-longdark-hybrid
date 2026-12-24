"""Gives the town the park's grass (One Game Spec, g1, 23 December 2026).

The town's grass was lime, (148, 196, 20); the park's is a cool green,
(97, 187, 97). Every town picture that carries the lime is recoloured, shade
for shade, so the drawing and its shading stay as Mark made them.

Mark's originals are kept in art/raw/town_lime/, and the script always starts
from them, so it can be run again. A town picture cut later, new or drawn
again, goes in by running it too: a picture that isn't its original recoloured
is a new one, and becomes the original. (So to change the green itself, copy
the originals back into art/final/ first.)

  growing things and grounds   every yellow-green pixel
  everything else (buildings)  only the lawn's own lime, as a fringe

Run: python -I tools/town_green.py
"""
import glob
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pngio import read_png, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FINAL = os.path.join(ROOT, "art", "final")
KEPT = os.path.join(ROOT, "art", "raw", "town_lime")
PARK = (97, 187, 97)      # the park's grass, ground_grass.png
LIME_G = 200.0            # the lime's own green, on average over the edges

GROWING = ("grass", "edge", "doorstep", "lawn", "tuft", "bush", "hedge", "veg_bed",
           "flower", "picket", "stone_wall", "reeds", "wheelbarrow", "planter",
           "house_mailbox", "paving_crack", "clothesline", "petals", "leaf_pile", "leaves")


def is_lime(r, g, b):
    """The lawn's lime. tests/test_one_game.gd looks for the same."""
    return g >= 140 and b <= 36 and 0.7 <= r / g <= 0.9


def is_yellow_green(r, g, b):
    return g >= r and g - b > 60 and r / g > 0.5


def recoloured(name, px):
    """The picture on the park's green, or None when nothing in it changes."""
    rule = is_yellow_green if name[5:].startswith(GROWING) else is_lime
    out = bytearray(px)
    hit = False
    for i in range(0, len(px), 4):
        r, g, b, a = px[i:i + 4]
        if a and rule(r, g, b):
            s = g / LIME_G
            out[i:i + 3] = bytes(min(255, round(c * s)) for c in PARK)
            hit = True
    return bytes(out) if hit else None


def main():
    os.makedirs(KEPT, exist_ok=True)
    changed = 0
    for path in sorted(glob.glob(os.path.join(FINAL, "town_*.png"))):
        name = os.path.basename(path)
        kept = os.path.join(KEPT, name)
        w, h, now = read_png(path)[:3]
        now = bytes(now)
        if os.path.exists(kept) and recoloured(name, read_png(kept)[2]) == now:
            continue
        out = recoloured(name, now)
        if out is None:
            continue
        shutil.copyfile(path, kept)
        write_png(path, w, h, out)
        changed += 1
    print("%d town pictures put on the park's green" % changed)


if __name__ == "__main__":
    main()
