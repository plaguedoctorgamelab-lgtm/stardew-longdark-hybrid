"""Cuts Mark's spring story sheet (Art Request 52) into its pictures: the three
who stand about, their portraits, the parts, the thing half built and lit, and
the full-screen picture. Its badge, the prints and the drawing are stand-ins.

Run: python -I tools/cut_spring_story.py [folder]   (into art/final/ unless told)
"""
import os
import sys
from collections import Counter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pngio import read_png, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "art", "final")
W, H, P = read_png(os.path.join(ROOT, "art", "raw", "raw_ar52_spring_story.png"))[:3]

PAPER = bytes(read_png(os.path.join(ROOT, "art", "final", "portrait_bev_neutral.png"))[2][:4])


def paper(x, y):
    k = (y * W + x) * 4
    r, g, b = P[k], P[k + 1], P[k + 2]
    return r > 236 and g > 226 and b > 200


def outside(box, seeds=()):
    """The cream paper reached from the box's edge, or from a seed within."""
    x0, y0, x1, y1 = box
    seen = set()
    todo = [(x, y) for x in range(x0, x1) for y in (y0, y1 - 1)] + [(x, y) for y in range(y0, y1) for x in (x0, x1 - 1)] + list(seeds)
    while todo:
        x, y = todo.pop()
        if (x, y) in seen or not (x0 <= x < x1 and y0 <= y < y1) or not paper(x, y):
            continue
        seen.add((x, y))
        todo += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    return seen


def pockets(box, gone):
    """Paper shut in by pipes and the like; a dial is yellower, and stays."""
    x0, y0, x1, y1 = box
    out = set(gone)
    for y in range(y0, y1):
        for x in range(x0, x1):
            k = (y * W + x) * 4
            if (x, y) not in out and P[k] > 246 and P[k + 1] > 236 and P[k + 2] > 218:
                out.add((x, y))
    return out


def whole(box, gone):
    """Only the biggest piece: a neighbor's stray pixels are cleared too."""
    left = {(x, y) for y in range(box[1], box[3]) for x in range(box[0], box[2])} - gone
    best = set()
    while left:
        piece, todo = set(), [left.pop()]
        while todo:
            x, y = todo.pop()
            piece.add((x, y))
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if q in left:
                    left.discard(q)
                    todo.append(q)
        best = max(best, piece, key=len)
    return {(x, y) for y in range(box[1], box[3]) for x in range(box[0], box[2])} - best


def tight(box, gone):
    """The box without its clear edges."""
    xs = [x for y in range(box[1], box[3]) for x in range(box[0], box[2]) if (x, y) not in gone]
    ys = [y for y in range(box[1], box[3]) if any((x, y) not in gone for x in range(box[0], box[2]))]
    return min(xs), min(ys), max(xs) + 1, max(ys) + 1


def shrink(box, w, h, gone, img, tw, ox=0, oy=0):
    """The commonest color under each new pixel, averaged within its kind."""
    sx, sy = (box[2] - box[0]) / w, (box[3] - box[1]) / h
    for ty in range(h):
        for tx in range(w):
            seen, sums, clear, n = Counter(), {}, 0, 0
            for y in range(int(box[1] + ty * sy), max(int(box[1] + ty * sy) + 1, int(box[1] + (ty + 1) * sy))):
                for x in range(int(box[0] + tx * sx), max(int(box[0] + tx * sx) + 1, int(box[0] + (tx + 1) * sx))):
                    n += 1
                    if (x, y) in gone:
                        clear += 1
                        continue
                    k = (y * W + x) * 4
                    c = tuple(P[k:k + 3])
                    q = tuple(v >> 5 for v in c)
                    seen[q] += 1
                    a = sums.setdefault(q, [0, 0, 0])
                    for i in range(3):
                        a[i] += c[i]
            if seen and clear <= n / 2:
                q, m = seen.most_common(1)[0]
                k = ((oy + ty) * tw + ox + tx) * 4
                img[k:k + 4] = bytes([v // m for v in sums[q]] + [255])


def save(name, w, h, img):
    write_png(os.path.join(OUT, name + ".png"), w, h, img)


def thing(name, box, w, h, seeds=(), trim=True):
    gone = pockets(box, outside(box, seeds))
    b = tight(box, gone) if trim else box
    img = bytearray(w * h * 4)
    shrink(b, w, h, gone, img, w)
    save(name, w, h, img)
    return img


KIDS = {"clover": ((24, 4, 84, 92), (341, 4, 581, 224)), "tamsin": ((20, 362, 82, 446), (583, 4, 789, 224)), "bo": ((20, 712, 82, 796), (790, 4, 980, 231))}


def main():
    for kid, (body, face) in KIDS.items():
        gone = outside(body)
        b = tight(body, gone)
        h = 22
        w = round((b[2] - b[0]) * h / (b[3] - b[1]))
        img = bytearray(16 * 24 * 4)
        shrink(b, w, h, gone, img, 16, (16 - w) // 2, 1)
        save("kid_" + kid, 16, 24, img)
        gone = whole(face, outside(face))
        b = tight(face, gone)
        k = 62 / max(b[2] - b[0], b[3] - b[1])
        w, h = round((b[2] - b[0]) * k), round((b[3] - b[1]) * k)
        img = bytearray(64 * 64 * 4)
        shrink(b, w, h, gone, img, 64, (64 - w) // 2, 64 - h)
        for i in range(0, len(img), 4):   # the paper every portrait has
            if img[i + 3] == 0:
                img[i:i + 4] = PAPER
        save("portrait_kid_%s_neutral" % kid, 64, 64, img)
    thing("obj_portal_ring", (987, 4, 1194, 216), 50, 50, [(1090, 110)])
    thing("obj_portal_box", (1192, 82, 1279, 222), 22, 34)
    thing("obj_portal_coil", (1402, 14, 1530, 112), 24, 18)
    thing("obj_portal_plate", (1374, 138, 1530, 200), 32, 12)
    thing("obj_portal_half", (341, 238, 759, 484), 84, 50, [(570, 380)])
    strip = bytearray(320 * 64 * 4)
    for i, x in enumerate((769, 963, 1157, 1351)):
        box = (x, 276, min(x + 190, W), 434)
        gone = pockets(box, outside(box))
        shrink(tight(box, gone), 80, 64, gone, strip, 320, i * 80, 0)
    save("obj_portal_lit", 320, 64, strip)
    dark = bytearray(strip)   # by day and unlit: its first frame, gray inside
    first = bytearray(80 * 64 * 4)
    for y in range(64):
        for x in range(80):
            k = (y * 320 + x) * 4
            r, g, b, a = dark[k:k + 4]
            if a and g > r + 25 and b > r + 25:
                v = (r + g + b) // 5
                r, g, b = v, v + 6, v + 10
            first[(y * 80 + x) * 4:(y * 80 + x) * 4 + 4] = bytes((r, g, b, a))
    save("obj_portal_still", 80, 64, first)
    pic = bytearray(320 * 180 * 4)
    shrink((470, 495, 1402, 1019), 320, 180, set(), pic, 320)
    save("vig_kid_astronauts", 320, 180, pic)
    # Stand-ins, until Mark's come: the badge (his swirl in a round patch),
    # the small prints and the drawing.
    badge = bytearray(32 * 32 * 4)
    face = bytearray(32 * 32 * 4)
    shrink((1386, 300, 1508, 406), 32, 32, set(), face, 32)
    for y in range(32):
        for x in range(32):
            d = ((x - 15.5) ** 2 + (y - 15.5) ** 2) ** 0.5
            k = (y * 32 + x) * 4
            if d < 12.5:
                badge[k:k + 4] = face[k:k + 4]
            elif d < 14.5:
                badge[k:k + 4] = bytes((222, 158, 65, 255))
            elif d < 15.8:
                badge[k:k + 4] = bytes((52, 30, 32, 255))
    save("badge_spring_story", 32, 32, badge)
    drawn("obj_small_prints", ["................................", "..##..........##..........##....", "..##....##....##....##....##....", "........##..........##..........", "................................"], {"#": (176, 132, 96)})
    drawn("decor_kids_drawing", [
        "kkkkkkkkkkkkkkkkkkkkkkkk", "kppppppppppppppppppppppk", "kpyyppppppppppppppprrppk", "kpyypppppppbbppppprppppk", "kppppppppbbbbbbppprrpppk",
        "kppppppbbbbbbbbbbpprrppk", "kppppppppsssspppppppppgk", "kppppppppskskppppppppggk", "kppppppppssssppppppppggk", "kpppppppgggggggppppppttk",
        "kppppppppggggpppppppppsk", "kprpyplpppggggpppppppppk", "kpspspsppptttpppppppp.pk".replace(".", "p"), "kprpyplppptptpppppppppk".ljust(24, "k"), "kpkpkpkpppkpkppppppppppk",
        "kggggggggggggggggggggggk", "kppppppppppppppppppppppk", "kkkkkkkkkkkkkkkkkkkkkkkk"],
        {"k": (92, 64, 51), "p": (244, 234, 205), "y": (240, 196, 62), "r": (200, 62, 52), "b": (150, 98, 54), "s": (232, 178, 132), "g": (88, 148, 74), "t": (128, 82, 50), "l": (66, 96, 190)})


def drawn(name, rows, colors):
    w = max(len(r) for r in rows)
    img = bytearray(w * len(rows) * 4)
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c in colors:
                img[(y * w + x) * 4:(y * w + x) * 4 + 4] = bytes(colors[c] + (255,))
    save(name, w, len(rows), img)


if __name__ == "__main__":
    main()
