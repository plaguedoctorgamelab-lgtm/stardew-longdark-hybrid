"""Stand-in night pictures (0.11.73, tracker #217): the campfire and the
window under a gray sky, made from Mark's own two starry ones, until he draws
them. Written to art/placeholder/; a finished picture of the same name in
art/final/ wins with no other change.

    python tools/night_placeholders.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from region_placeholders import get, load, px, save  # noqa: E402

TOP, LOW = (52, 58, 78), (88, 96, 116)


def cloud(x, y, bottom):
    k = min(1.0, y / bottom)
    band = math.sin(x / 23.0 + y / 5.0) + math.sin(x / 11.0 - y / 7.0)
    step = 6 if band > 0.7 else (-5 if band < -0.8 else 0)
    return tuple(int(a + (b - a) * (int(k * 6) / 6.0)) + step for a, b in zip(TOP, LOW))


def blue(c, least):
    return c[2] >= least and c[2] > c[0] + 24 and c[2] > c[1] + 16


def star(c):
    return min(c[:3]) > 110 and c[2] >= max(c[:3]) - 12


def camp_sky(im, x, y):
    c = get(im, x, y)
    if y < 52 and not (y > 47 and x > 172):   # clear of the highest peak
        return y > 1 and (blue(c, 80 if y < 46 else 140) or star(c))
    if star(c) and y < 58 and x < 130:
        return True
    return y < 66 and 0xa8 <= c[2] <= 0xd8 and c[0] < 0x78 and c[1] < 0x88


def window_sky(im, x, y):
    c = get(im, x, y)
    return 56 <= x < 184 and 14 <= y < 101 and (blue(c, 70) or star(c))


def gray(src, name, is_sky, bottom, snow=False):
    im = load(src)
    sky = {(x, y) for y in range(bottom) for x in range(im[0]) if is_sky(im, x, y)}
    # A speck of star or haze left inside the sky goes with it.
    for _ in range(3):
        sky |= {(x, y) for y in range(1, bottom - 1) for x in range(1, im[0] - 1) if (x, y) not in sky and get(im, x, y)[2] > 80
                and sum(((x + i, y + j) in sky) for i in (-1, 0, 1) for j in (-1, 0, 1)) >= 5 and y < 56}
    for y in range(im[1]):
        for x in range(im[0]):
            if (x, y) in sky:
                px(im, x, y, cloud(x, y, bottom))
            elif snow and y > 66 and not (40 < x < 96 and y < 100):   # the ranger stays dry
                c = get(im, x, y)
                if c[1] > c[0] and c[1] > c[2] + 14:   # grass, under snow
                    m = sum(c[:3]) // 3
                    px(im, x, y, tuple(min(255, m + a) for a in (76, 88, 112)))
    save(name, im)


if __name__ == "__main__":
    gray("vig_campfire", "vig_camp_gray", camp_sky, 66)
    gray("vig_campfire", "vig_camp_snow", camp_sky, 66, True)
    gray("vig_night_clear", "vig_night_gray", window_sky, 101)
