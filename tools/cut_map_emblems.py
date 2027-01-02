"""Makes the folded map's six region emblems, map_emblem_<region>, from Mark's
map_area_ pictures. The map writes the names itself (docs/Folded Map Spec.md),
so the lettering comes off the four that have it; the two of 1 January 2027
came without.

Run: python -I tools/cut_map_emblems.py
"""
import os
import sys
from collections import Counter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pngio import read_png, write_png  # noqa: E402

FINAL = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "art", "final")


class Pic:
    def __init__(self, name):
        self.w, self.h, p = read_png(os.path.join(FINAL, "map_area_%s.png" % name))[:3]
        self.p = bytearray(p)

    def at(self, x, y):
        i = (y * self.w + x) * 4
        return bytes(self.p[i:i + 4])

    def put(self, x, y, c):
        i = (y * self.w + x) * 4
        self.p[i:i + 4] = c

    def most(self, x0, y0, x1, y1, ok=lambda c: True):
        """The commonest color in a box."""
        return Counter(c for y in range(y0, y1) for x in range(x0, x1) for c in [self.at(x, y)] if c[3] > 99 and ok(c)).most_common(1)[0][0]

    def fill(self, x0, y0, x1, y1, c):
        for y in range(y0, y1):
            for x in range(x0, x1):
                self.put(x, y, c)

    def lower(self, x0, y0, x1, y1, by, back):
        """Moves what is inside the rim of a box down, leaving `back`."""
        for x in range(x0, x1):
            y = y0
            while not light(self.at(x, y)) or self.at(x, y)[3] < 100:
                y += 1
            was = [self.at(x, q) for q in range(y, y1)]
            self.fill(x, y, x + 1, y1, back)
            for i, c in enumerate(was):
                self.put(x, y + i + by, c)

    def save(self, region):
        write_png(os.path.join(FINAL, "map_emblem_%s.png" % region), self.w, self.h, self.p)


def light(c):
    return sum(c[:3]) > 480


def main():
    e = Pic("hollowpine_woods")
    cream = e.most(8, 15, 40, 29, light)
    e.fill(4, 15, 44, 23, cream)
    e.fill(8, 23, 39, 29, cream)
    e.lower(13, 3, 35, 15, 9, cream)
    e.save("hollowpine_woods")

    e = Pic("lantern_meadows")
    cream = e.most(10, 18, 36, 27, light)
    e.fill(8, 17, 41, 28, cream)
    e.fill(17, 28, 35, 30, cream)
    e.lower(11, 3, 38, 17, 7, cream)
    e.save("lantern_meadows")

    e = Pic("northern_line")
    e.fill(7, 9, 58, 14, e.most(10, 14, 54, 15))
    e.save("northern_line")

    e = Pic("skull_lake_country")
    blue = e.most(16, 33, 32, 36)
    cream = e.most(10, 17, 38, 28, light)
    pale = e.most(8, 18, 40, 28, light)
    for y in range(16, 31):
        row = [x for x in range(5, 43) if e.at(x, y) == cream]
        for x in range(row[0], row[-1] + 1) if row else []:
            e.put(x, y, pale if (x * 5 + y * 11) % 37 < 4 and y % 3 == 0 else blue)
    e.save("skull_lake_north")

    for region in ("skull_lake_south", "river_and_swamp"):
        Pic(region).save(region)


if __name__ == "__main__":
    main()
