"""Cuts Mark's Art Request 46 sheet (Wren's four faces, 23 December 2026) into
game pictures, straight into art/final/ (and a copy in art/placeholder/).

The sheet is four faces in a row on cream: neutral, happy, sad, surprised.
Each is shrunk to 64 x 64 standing on the bottom edge, taking the most common
colour in each block so its edges stay hard. The cream round her becomes the
one flat cream of Bev's portrait.

Run: python -I tools/cut_ar46.py
"""
import os
import shutil
import sys
from collections import Counter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pngio import read_png, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FACES = ["neutral", "happy", "sad", "surprised"]
SIZE = 64
TOP, BOTTOM = 78, 738          # the bust, and a little air over her hair
BLOCK = (BOTTOM - TOP) / SIZE
CREAM = (254, 236, 202)
NEAR = 40
# A nudge for each face (sheet pixels) that keeps its eyes and mouth clear.
NUDGE = {"neutral": (-3, -4), "happy": (0, 0), "sad": (-1, -5), "surprised": (-2, -5)}


def near(a, b):
    return sum(abs(a[k] - b[k]) for k in range(3)) < NEAR


def main():
    w, h, px = read_png(os.path.join(ROOT, "art", "raw", "raw_ar46_wren_portraits.png"))[:3]
    bw, _, bev = read_png(os.path.join(ROOT, "art", "final", "portrait_bev_neutral.png"))[:3]
    flat = tuple(bev[(4 * bw + 4) * 4:(4 * bw + 4) * 4 + 3])
    cell = w / 4.0
    for n, face in enumerate(FACES):
        x0 = cell * n + (cell - (BOTTOM - TOP)) / 2.0 + NUDGE[face][0]
        top = TOP + NUDGE[face][1]
        grid = []
        for y in range(SIZE):
            for x in range(SIZE):
                seen = {}
                count = Counter()
                for yy in range(int(top + y * BLOCK) + 1, int(top + (y + 1) * BLOCK)):
                    for xx in range(int(x0 + x * BLOCK) + 1, int(x0 + (x + 1) * BLOCK)):
                        c = CREAM
                        if cell * n + 4 <= xx < cell * (n + 1) - 4 and 0 <= xx < w:
                            i = (yy * w + xx) * 4
                            c = tuple(px[i:i + 3])
                        key = tuple(v // 24 for v in c)
                        count[key] += 1
                        seen.setdefault(key, []).append(c)
                best = seen[count.most_common(1)[0][0]]
                grid.append(tuple(sum(c[k] for c in best) // len(best) for k in range(3)))
        # The cream that reaches the edge is the backdrop; her shirt is not.
        todo = [i for i in range(SIZE * SIZE) if i < SIZE or i % SIZE in (0, SIZE - 1)]
        done = set()
        while todo:
            i = todo.pop()
            if i in done or not near(grid[i], CREAM):
                continue
            done.add(i)
            for j, ok in ((i - 1, i % SIZE > 0), (i + 1, i % SIZE < SIZE - 1), (i - SIZE, i >= SIZE), (i + SIZE, i < SIZE * (SIZE - 1))):
                if ok:
                    todo.append(j)
        out = bytearray()
        for i, c in enumerate(grid):
            out += bytes((flat if i in done else c) + (255,))
        name = "portrait_wren_%s.png" % face
        write_png(os.path.join(ROOT, "art", "final", name), SIZE, SIZE, out)
        shutil.copyfile(os.path.join(ROOT, "art", "final", name), os.path.join(ROOT, "art", "placeholder", name))
    print("cut 4 pictures")


if __name__ == "__main__":
    main()
