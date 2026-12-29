"""Cuts Mark's Art Request 51 sheet (the railway) into game pictures,
straight into art/final/.

Mark's sheets, as sent (28 December 2026), the same pieces drawn twice:
  art/raw/raw_ar51_railway_1.png   softer outlines: the one used, it reads best small
  art/raw/raw_ar51_railway_2.png   dark one-pixel outlines

The track must leave each side of a piece at the same height, so a piece is
fitted by the middles of its two rails (RAILS, the guide's lines), not by
what is drawn round them, and cut across a whole number of sleepers, so the
next one carries on. The curve is bent onto the line the railcar follows:
a smooth S, four tiles up over eight (Vehicles.rail_y has the same one).

Run: python -I tools/cut_ar51.py [1|2]   (then Godot's --import)
"""
import os
import sys
from collections import Counter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAILS = (9.0, 23.0)     # the middles of the two rails, down a 32-pixel piece
SUB = 5                 # looks this many times each way inside a game pixel


def fit(s, w, h, where, name, solid=0.5):
    """Each game pixel takes the commonest colour of what it covers;
    where(x, y) says which spot of the sheet a spot of the piece is."""
    px = bytearray(w * h * 4)
    for ty in range(h):
        for tx in range(w):
            c, n = Counter(), 0
            for j in range(SUB):
                for i in range(SUB):
                    sx, sy = where(tx + (i + 0.5) / SUB, ty + (j + 0.5) / SUB)
                    sx, sy = int(sx), int(sy)
                    if 0 <= sx < s.w and 0 <= sy < s.h and s.opaque(sx, sy):
                        r, g, b, _a = s.rgba(sx, sy)
                        c[(r & 0xF0, g & 0xF0, b & 0xF0)] += 1
                        n += 1
            if n >= SUB * SUB * solid:
                r, g, b = c.most_common(1)[0][0]
                k = (ty * w + tx) * 4
                px[k:k + 4] = bytes((r | 8, g | 8, b | 8, 255))
    C.save(name, w, h, px)


def track(s, x0, x1, top, low, name):
    """A straight piece: x0 to x1 across it, its rails' middles at top and low."""
    k = (low - top) / (RAILS[1] - RAILS[0])
    fit(s, 32, 32, lambda x, y: (x0 + x * (x1 - x0) / 32.0, top + (y - RAILS[0]) * k), name)


def rail_middles(s, x0, x1, top, low):
    """The middle of the two rails at each column of the drawn curve,
    followed from its left end."""
    def steel(x, y):
        r, g, b, a = s.rgba(x, y)
        return a > 128 and min(r, g, b) > 120 and b > r + 6

    out = {}
    at = [top, low]
    for x in range(x0, x1):
        for k in (0, 1):
            ys = [y for y in range(int(at[k]) - 9, int(at[k]) + 10) if steel(x, y)]
            if len(ys) >= 4:
                at[k] += max(-2.0, min(2.0, sum(ys) / len(ys) - at[k]))
        out[x] = (at[0] + at[1]) / 2.0
    return out


def smooth(t):
    return t * t * (3.0 - 2.0 * t)


def curve(s, x0, x1, top, low, name):
    mid = rail_middles(s, x0, x1, top, low)
    k = (low - top) / (RAILS[1] - RAILS[0])

    def where(x, y):
        sx = min(x1 - 1, x0 + x * (x1 - x0) / 128.0)
        off = y - (80.0 - 64.0 * smooth(x / 128.0))
        return (sx, mid[int(sx)] + off * k) if abs(off) < 17.5 else (-1, -1)   # nothing of its neighbours on the sheet
    fit(s, 128, 96, where, name)


def main():
    pick = sys.argv[1] if len(sys.argv) > 1 else "1"
    s = C.Sheet(os.path.join(ROOT, "art", "raw", "raw_ar51_railway_%s.png" % pick))
    for name, x0 in (("track_straight", 64), ("track_straight_alt_1", 370), ("track_straight_alt_2", 662),
                     ("track_overgrown", 953), ("track_overgrown_alt_1", 1250)):
        track(s, x0, x0 + 205, 90.5, 186.5, name)
    curve(s, 68, 822, 516.0, 575.0, "track_curve")
    track(s, 901, 1150, 387.5, 477.5, "track_bridge")
    track(s, 1272, 1480, 387.5, 479.5, "track_end")
    for k, x0 in enumerate((354, 592, 829)):
        fit(s, 16, 16, lambda x, y, x0=x0: (x0 + x * 7.1, 646 + y * 7.0), "ground_gravel" + ("" if k == 0 else "_alt_%d" % k), 0.0)
    # The four looks side by side, wheels on the bottom edge.
    mids = (213, 581, 949, 1322)
    fit(s, 192, 32, lambda x, y: (mids[int(x // 48)] + (x % 48 - 24) * 6.8, 1012 + (y - 32) * 6.8), "vehicle_railcar")


if __name__ == "__main__":
    main()
