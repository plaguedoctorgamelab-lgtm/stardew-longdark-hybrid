"""Small image helpers for the ranger bake-off (standard library only)."""
import os, sys, json
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
from pngio import read_png, write_png  # noqa

class Pic:
    def __init__(self, w, h, px=None):
        self.w, self.h = w, h
        self.px = px if px is not None else [(0, 0, 0, 0)] * (w * h)
    @staticmethod
    def load(path):
        w, h, d = read_png(path)
        return Pic(w, h, [tuple(d[i:i + 4]) for i in range(0, len(d), 4)])
    def get(self, x, y): return self.px[y * self.w + x]
    def set(self, x, y, c): self.px[y * self.w + x] = c
    def crop(self, x, y, w, h):
        return Pic(w, h, [self.get(x + i, y + j) for j in range(h) for i in range(w)])
    def paste(self, o, x, y, over=True):
        for j in range(o.h):
            for i in range(o.w):
                c = o.get(i, j)
                if 0 <= x + i < self.w and 0 <= y + j < self.h and (c[3] or not over):
                    self.set(x + i, y + j, c)
    def scale(self, k):
        return Pic(self.w * k, self.h * k, [self.get(x // k, y // k) for y in range(self.h * k) for x in range(self.w * k)])
    def fill(self, c, x=0, y=0, w=None, h=None):
        w = self.w if w is None else w; h = self.h if h is None else h
        for j in range(y, y + h):
            for i in range(x, x + w):
                self.set(i, j, c)
    def mirror(self):
        return Pic(self.w, self.h, [self.get(self.w - 1 - x, y) for y in range(self.h) for x in range(self.w)])
    def save(self, path):
        b = bytearray()
        for p in self.px: b.extend(p)
        write_png(path, self.w, self.h, b)

def palette():
    with open(os.path.join(ROOT, "art", "palette.json")) as f:
        return [tuple(c) for c in json.load(f)["colors"]]
