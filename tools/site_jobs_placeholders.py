"""Stand-in pictures for the Site Jobs Rework (0.11.3), until Mark's sheets
come: the railcar (in pieces and built), the supply crate, the gravel along
the rails, and the three new pieces. Written to art/placeholder/; a finished
picture of the same name in art/final/ wins with no other change.

    python -I tools/site_jobs_placeholders.py
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pngio import read_png, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FINAL = os.path.join(ROOT, "art", "final")
OUT = os.path.join(ROOT, "art", "placeholder")

INK = (52, 38, 30)
WOOD = (150, 104, 62)
WOOD_D = (112, 76, 44)
IRON = (84, 86, 92)
IRON_L = (130, 132, 140)
GLASS = (190, 225, 240)
GLOW = (250, 240, 170)


class Im:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.p = bytearray(w * h * 4)

    def px(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            i = (y * self.w + x) * 4
            self.p[i:i + 4] = bytes(c) + (b"" if len(c) == 4 else b"\xff")

    def rect(self, x0, y0, x1, y1, c, edge=None):
        for y in range(y0, y1):
            for x in range(x0, x1):
                on_edge = edge is not None and (x in (x0, x1 - 1) or y in (y0, y1 - 1))
                self.px(x, y, edge if on_edge else c)

    def disc(self, cx, cy, r, c, edge=None):
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                d = (x - cx) ** 2 + (y - cy) ** 2
                if d <= r * r:
                    self.px(x, y, edge if edge is not None and d > (r - 1) * (r - 1) else c)

    def save(self, name):
        write_png(os.path.join(OUT, name + ".png"), self.w, self.h, bytes(self.p))


def gravel(seed):
    im = Im(16, 16)
    rnd = random.Random(seed)
    for y in range(16):
        for x in range(16):
            v = rnd.randint(-14, 14)
            im.px(x, y, (138 + v, 130 + v, 118 + v))
    for _ in range(10):
        x, y = rnd.randrange(16), rnd.randrange(16)
        im.px(x, y, (98, 92, 84))
        im.px(x + 1, y, (170, 164, 150))
    return im


def railcar(built):
    im = Im(32, 24)
    # The deck on two wheel pairs.
    im.rect(2, 10, 30, 15, WOOD if built else WOOD_D, INK)
    for wx in (7, 24):
        im.disc(wx, 18, 4, IRON, INK)
        im.px(wx, 18, IRON_L)
    if built:
        # The pump lever's frame and the lamp on the front.
        im.rect(14, 3, 18, 10, IRON, INK)
        im.rect(8, 2, 24, 4, IRON_L, INK)
        im.disc(29, 8, 2, GLOW, INK)
    else:
        # Loose boards and a missing lever: a frame waiting for its pieces.
        im.rect(4, 6, 12, 8, WOOD, INK)
    return im


def crate():
    im = Im(16, 16)
    im.rect(1, 4, 15, 15, WOOD, INK)
    im.rect(1, 4, 15, 6, WOOD_D, INK)
    for x in (5, 10):
        for y in range(6, 15):
            im.px(x, y, WOOD_D)
    return im


def decking():
    im = Im(32, 32)
    for k in range(4):
        im.rect(4, 6 + k * 5, 28, 10 + k * 5, (176, 112, 70) if k % 2 else (160, 98, 58), INK)
    return im


def lever():
    im = Im(32, 32)
    for k in range(20):
        im.rect(8 + k, 24 - k, 10 + k, 26 - k, IRON, None)
    im.disc(9, 25, 3, IRON_L, INK)
    im.rect(25, 4, 30, 8, WOOD, INK)
    return im


def lamp_glass():
    im = Im(32, 32)
    im.disc(16, 16, 11, GLASS, INK)
    im.disc(13, 13, 3, GLOW)
    im.px(20, 20, (255, 255, 255))
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    made = []
    jobs = [("ground_gravel", gravel(1)), ("ground_gravel_alt_1", gravel(2)), ("ground_gravel_alt_2", gravel(3)),
            ("obj_railcar_frame", railcar(False)), ("vehicle_railcar", railcar(True)), ("obj_supply_crate", crate()),
            ("item_cedar_decking", decking()), ("item_pump_lever", lever()), ("item_lamp_glass", lamp_glass())]
    for name, im in jobs:
        # Kept even once the final picture is in: every picture has a stand-in.
        im.save(name)
        made.append(name)
    print("site jobs placeholders: " + ", ".join(made))


if __name__ == "__main__":
    main()
