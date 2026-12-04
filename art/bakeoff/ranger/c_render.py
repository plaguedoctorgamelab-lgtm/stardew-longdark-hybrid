"""Version C: turns text grids into PNGs and checks them.

A grid is 32 lines of 16 letters, one letter per palette colour (see KEY);
"." is see-through. Run: python c_render.py GRID.txt OUT_STEM
writes OUT_STEM.png (16x32), OUT_STEM_x8.png (enlarged 8 times beside a
grass tile, on grass and at night) and prints the automatic checks.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from imgutil import Pic, palette, ROOT

KEY = {
    "D": (93, 62, 48),     # dark brown: outline of hat, hair, trousers, boots, pack
    "b": (157, 102, 62),   # mid brown: hair, boots, pack, skin edge
    "h": (199, 144, 95),   # tan shade: hat shade, pack light, skin shadow
    "H": (232, 182, 116),  # tan: hat
    "W": (246, 224, 180),  # cream: hat top light, skin light
    "s": (225, 189, 142),  # skin
    "E": (26, 22, 32),     # eyes
    "g": (40, 97, 67),     # dark olive green: shirt outline
    "n": (56, 142, 76),    # shirt shade
    "o": (129, 159, 69),   # olive: shirt
    "O": (150, 214, 96),   # olive light
    "T": (182, 162, 110),  # khaki: trousers
    "Y": (255, 224, 102),  # gold: badge, buckle glint
}
PAL = set(palette())
assert all(c in PAL for c in KEY.values()), "a key colour is not in the palette"


def parse(text):
    rows = [r for r in text.splitlines() if r.strip() and not r.startswith("#")]
    return rows


def to_pic(rows):
    assert len(rows) == 32, "grid has %d rows" % len(rows)
    p = Pic(16, 32)
    for y, r in enumerate(rows):
        assert len(r) == 16, "row %d has %d letters: %r" % (y, len(r), r)
        for x, ch in enumerate(r):
            if ch != ".":
                p.set(x, y, KEY[ch] + (255,))
    return p


def checks(p):
    out = []
    solid = [(x, y) for y in range(p.h) for x in range(p.w) if p.get(x, y)[3]]
    out.append(("size 16x32", (p.w, p.h) == (16, 32)))
    out.append(("palette only", all(p.get(x, y)[:3] in PAL for x, y in solid)))
    out.append(("feet on row 31", max(y for _, y in solid) == 31))
    out.append(("inside 16 wide (1px margin kept free on one side)", min(x for x, _ in solid) >= 0 and max(x for x, _ in solid) <= 15))
    # outline: every solid pixel on the figure's edge is a dark shade
    dark = {KEY[k] for k in "DbgE"}
    edge = [(x, y) for x, y in solid if any(not (0 <= x + dx < 16 and 0 <= y + dy < 32) or not p.get(x + dx, y + dy)[3] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
    bad = [(x, y) for x, y in edge if p.get(x, y)[:3] not in dark]
    out.append(("outline dark (%d light edge pixels)" % len(bad), not bad))
    out.append(("no pure black", all(p.get(x, y)[:3] != (0, 0, 0) for x, y in solid)))
    return out


def tint(p, t):
    return Pic(p.w, p.h, [(int(c[0] * t[0]), int(c[1] * t[1]), int(c[2] * t[2]), c[3]) for c in p.px])


def preview(p, path):
    """8x view: the frame on grey, then on grass, then on grass at night."""
    grass = Pic.load(os.path.join(ROOT, "art", "final", "ground_grass.png"))
    tile = Pic(32, 32)
    for ty in range(0, 32, grass.h):
        for tx in range(0, 32, grass.w):
            tile.paste(grass, tx, ty, over=False)
    canvas = Pic(32 * 3 + 16, 32)
    canvas.fill((120, 120, 140, 255), 0, 0, 32, 32)
    canvas.paste(p, 8, 0)
    canvas.paste(tile, 32 + 8, 0, over=False)
    canvas.paste(p, 32 + 8 + 8, 0)
    night = Pic(32, 32)
    night.paste(tile, 0, 0, over=False)
    night.paste(p, 8, 0)
    canvas.paste(tint(night, (0.16, 0.2, 0.42)), 32 * 2 + 16, 0, over=False)
    canvas.fill((255, 255, 255, 255), 32, 0, 1, 32)
    big = canvas.scale(8)
    # 1:1 copies in the corner so the game size is visible too
    big.paste(canvas, 2, 2, over=False)
    big.save(path)


if __name__ == "__main__":
    rows = parse(open(sys.argv[1], encoding="utf-8").read())
    p = to_pic(rows)
    p.save(sys.argv[2] + ".png")
    preview(p, sys.argv[2] + "_x8.png")
    for name, ok in checks(p):
        print("%-55s %s" % (name, "ok" if ok else "FAIL"))
