"""Cuts the ranger's looks (Strange addition, piece 1) from Mark's two sheets
(art/raw/raw_ar52_ranger.png, raw_ar53_ranger.png) and today's ranger: two
bodies, five hair styles, the hat on its own, and the waving arm, canoe, cart
and mood faces that go with them, into art/final/.

Heads, shirts and hair follow his drawings. The legs and hands are today's, so
every pair of boots and every coat fits both bodies. Skin and hair are drawn in
the exact colors of SKIN and HAIR below; the game swaps those for the chosen
ones (data/content/ranger_looks.json, RangerSprite.paint).

Run: python -I tools/cut_ranger_looks.py [folder]
"""
import os
import sys
from collections import Counter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pngio import read_png, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FINAL = os.path.join(ROOT, "art", "final")
OUT = sys.argv[1] if len(sys.argv) > 1 else FINAL
# k outline; s t u skin; h i j hair; g G e green; b c d brown; y brass; O P q hat; 1 to 7 the faces' sky, trees and mouth
PAL = dict(k=(26, 22, 32), s=(246, 178, 122), t=(220, 140, 90), u=(168, 92, 62), h=(178, 96, 48), i=(132, 66, 34),
           j=(84, 42, 28), g=(129, 159, 69), G=(88, 116, 52), e=(52, 76, 42), b=(157, 102, 62), c=(93, 62, 48),
           d=(68, 42, 34), w=(244, 236, 220), y=(255, 224, 102), O=(232, 182, 116), P=(199, 144, 95), q=(182, 162, 110))
PAL.update({"1": (120, 186, 244), "2": (232, 240, 244), "3": (150, 206, 248), "4": (36, 92, 60), "5": (84, 136, 62),
            "6": (200, 76, 60), "7": (232, 120, 92)})
# Today's sheets, by exact color.
TODAY = {(0x1a, 0x16, 0x20): "k", (0x5d, 0x3e, 0x30): "c", (0x9d, 0x66, 0x3e): "b", (0xf6, 0xe0, 0xb4): "s",
         (0xe1, 0xbd, 0x8e): "t", (0xc7, 0x90, 0x5f): "t", (0xe8, 0xb6, 0x74): "t", (0xb6, 0xa2, 0x6e): "t",
         (0x81, 0x9f, 0x45): "G", (0x28, 0x61, 0x43): "e", (0xff, 0xe0, 0x66): "y", (0xfd, 0xe6, 0x96): "y"}
BLANK = "." * 16


def load(path):
    w, h, p = read_png(path)[:3]
    return w, h, bytes(p)


def final(name):
    return load(os.path.join(FINAL, name + ".png"))


def raw(name):
    return load(os.path.join(ROOT, "art", "raw", name + ".png"))


def G(s):
    rows = [r.strip() for r in s.strip().split("\n")]
    assert all(len(r) == 16 for r in rows), rows
    return rows


def mir(g):
    return [r[::-1] for r in g]


def over(*gs):
    out = [list(r) for r in gs[0]]
    for g in gs[1:]:
        for y, r in enumerate(g):
            for x, c in enumerate(r):
                if c != ".":
                    out[y][x] = c
    return ["".join(r) for r in out]


def place(g, x0, y0, w=16, h=32):
    out = [["."] * w for _ in range(h)]
    for y, r in enumerate(g):
        for x, c in enumerate(r):
            if c != "." and 0 <= x0 + x < w and 0 <= y0 + y < h:
                out[y0 + y][x0 + x] = c
    return ["".join(r) for r in out]


def clear(g, xs, ys):
    return ["".join("." if y in ys and x in xs else c for x, c in enumerate(r)) for y, r in enumerate(g)]


def near(p, keys):
    return min(keys, key=lambda k: sum((a - b) ** 2 for a, b in zip(PAL[k], p)))


def shrink(im, box, w, h, keys, thr=200):
    """One of Mark's drawings at game size, in the colors `keys`."""
    W, H, d = im
    x0, y0, x1, y1 = box
    kx, ky = (x1 - x0) / w, (y1 - y0) / h
    out = []
    for y in range(h):
        r = ""
        for x in range(w):
            seen, t = Counter(), 0
            for yy in range(int(y0 + y * ky), int(y0 + (y + 1) * ky)):
                for xx in range(int(x0 + x * kx), int(x0 + (x + 1) * kx)):
                    t += 1
                    i = (yy * W + xx) * 4
                    if xx < W and yy < H and d[i + 3] >= thr:
                        seen[near(d[i:i + 3], keys)] += 1
            n = sum(seen.values())
            r += "." if n * 2 < t else ("k" if seen["k"] > n * .45 else max((c for c in seen if c != "k"), key=lambda c: seen[c], default="k"))
        out.append(r)
    return out


def boxes(im, y0, y1, least, thr=200):
    """The separate drawings between two heights of a sheet."""
    W, H, d = im
    seen, out = bytearray(W * H), []
    for s in range(y0 * W, y1 * W):
        if seen[s] or d[s * 4 + 3] < thr:
            continue
        seen[s], st, n = 1, [s], 0
        a, c, b, e = W, H, 0, 0
        while st:
            j = st.pop()
            n += 1
            x, y = j % W, j // W
            a, b, c, e = min(a, x), max(b, x), min(c, y), max(e, y)
            for k, ok in ((j - 1, x > 0), (j + 1, x < W - 1), (j - W, y > y0), (j + W, y < y1 - 1)):
                if ok and not seen[k] and d[k * 4 + 3] >= thr:
                    seen[k] = 1
                    st.append(k)
        if n >= least:
            out.append((a, c, b + 1, e + 1))
    return out


def save(name, frames, cols, w=16, h=32):
    """Frames of letters, or of letters and real colors, as one sheet."""
    W, H = w * cols, h * ((len(frames) + cols - 1) // cols)
    px = bytearray(W * H * 4)
    for n, g in enumerate(frames):
        for y, r in enumerate(g):
            for x, c in enumerate(r):
                if c != ".":
                    i = ((n // cols * h + y) * W + n % cols * w + x) * 4
                    px[i:i + 4] = bytes(PAL[c] if isinstance(c, str) else c[:3]) + b"\xff"
    write_png(os.path.join(OUT, name + ".png"), W, H, px)


def real(im, f, cols, w=16, h=32):
    """A frame of a sheet in its own colors, as rows of cells."""
    W, _, d = im
    X, Y = f % cols * w, f // cols * h
    out = []
    for y in range(h):
        r = []
        for x in range(w):
            i = ((Y + y) * W + X + x) * 4
            r.append(tuple(d[i:i + 3]) if d[i + 3] > 127 else ".")
        out.append(r)
    return out


# --- the heads, shirts and today's hair, by hand from his drawings ---------------------------

HB=dict(f=G(""".....kkkkkk.....
....kssssssk....
...kssssssssk...
...kssssssssk...
...ksskssksstk..
..ktsskssksstk..
...ktssuusstk...
....kttttttk....
.....kkttkk....."""),
s=G("""......kkkkk.....
.....kssssskk...
....ksssssssk...
....ksssssssk...
....ksssssksk...
....ksstsskssk..
....kttsssssk...
.....ktttttk....
......kttk......"""),b=G(""".....kkkkkk.....
....kssssssk....
...kssssssssk...
...kssssssssk...
...kssssssssk...
..ktsssssssstk..
...kttsssssttk..
....kttttttk....
.....kkttkk.....""".replace("...kttsssssttk..","...kttssssttk...")))
HA={k:list(v) for k,v in HB.items()}
HA['f'][3]='...ksddssddsk...';HA['f'][4]='..ktsskssksstk..';HA['f'][6]='...kssuuuussk...';HA['f'][7]='...kttttttttk...'
HA['s'][3]='....kssssddsk...';HA['s'][7]='.....kttttttk...'
HA['b'][4]='..ktsssssssstk..';HA['b'][7]='...kttttttttk...'
TB=dict(f=G("""...kkGGttGGkk...
..kskgGeqGGksk..
..kskgGeqGGksk..
..kskGyeqyGksk..
..ktkGGeqGektk..
..ktkeeeqeektk.."""),b=G("""...kkGGGGGGkk...
..kskgGGGGGksk..
..kskGbbbbGksk..
..kskGbGGbGksk..
..ktkGGGGGektk..
..ktkeeeeeektk.."""),s=G(""".....kgGGGk.....
.....kGssGk.....
.....kkssGk.....
.....kkssek.....
.....kksskk.....
.....kkttkk....."""),w=G(""".....kgGGGk.....
.....kGssGk.....
.....kGkssk.....
.....kGGkssk....
.....kGekksk....
.....keekkk....."""))
TA=dict(f=G("""...kkGGssGGkk...
..kGkgGGGGekGk..
..kGkgGGGyekGk..
..kskGGGGyeksk..
..kskGGGGGeksk..
..ktkddyyddktk.."""),b=G("""...kkGGGGGGkk...
..kGkgGGGGekGk..
..kGkGGGGGekGk..
..kskGGGGGeksk..
..kskGGGGeeksk..
..ktkddddddktk.."""),s=G(""".....kgGGGk.....
.....kgGGGk.....
.....kkGGek.....
.....kkssek.....
.....kksskk.....
.....kdttdk....."""),w=G(""".....kgGGGk.....
.....kgGGGk.....
.....kGkGGk.....
.....kGGkssk....
.....kGekksk....
.....kddkkk....."""))
tf=""".....kkkkkk.....
....khhiihhk....
...khhihhihhk...
..kihiiiiiihik..
..kiiij..jiiik..
..kiij....jiik..
..kij......jik..
..kii......iik..
.kiij......jiik.
.kijk......kjik.
..kk........kk.."""
ts="""......kkkkk.....
.....kihhhik....
....kihhhiiik...
...kihhiiiiik...
...kihiiiij.....
...kiiiij.......
...kiiij........
...kiiij........
..kiiiij........
..kijjik........
...kk.kk........"""
tb=""".....kkkkkk.....
....khhhhhhk....
...khhihhihhk...
..kihiiiiiihik..
..kiiiiiiiiiik..
..kiiiiiiiiiik..
..kiiiiiiiiiik..
..kiiiiiiiiiik..
.kiiijiiiijiiik.
.kijjijiijijjik.
..kkkkjkkjkkkk.."""

HB["f"][4] = "...ksskssk" + "ssk..."
HB["f"][6], HA["f"][6] = "...ktssttsstk...", "...kssstttssk..."


def sheet(name):
    """Today's sheet as frames of letters."""
    im = final(name)
    return [["".join("." if c == "." else TODAY.get(c, "k") for c in r) for r in real(im, f, 4)] for f in range(16)]


def body(heads, shirts, f, legs):
    row, step = divmod(f, 4)
    k = "fsbs"[row]
    h, t = heads[k], shirts["w" if k == "s" and step % 2 else k]
    if row == 3:
        h, t = mir(h), mir(t)
    return [BLANK] * 6 + h + t + legs[f][21:30] + [BLANK] * 2


def styles():
    """The five hair styles: facing down, right and up. Left is right, turned over."""
    im = raw("raw_ar53_ranger")
    found = boxes(im, 400, 740, 300)
    out = {"today": [place(G(x), 0, 5) for x in (tf, ts, tb)]}
    for name, lo, hi in (("short", 0, 400), ("curly", 400, 770), ("long", 770, 1150), ("braid", 1150, 1536)):
        mine = sorted((b for b in found if lo < b[0] < hi), key=lambda b: ((b[1] > 480) + (b[1] > 560) + (b[1] > 640), b[0]))
        f, s, b = (shrink(im, x, round((x[2] - x[0]) / 4), round((x[3] - x[1]) / 4), "khij") for x in (mine[0], mine[4], mine[8]))
        # Kept off the eyes: the fringe is trimmed in front, and the side view sits further back.
        out[name] = [clear(place(f, 8 - (len(f[0]) + 1) // 2, 5), range(5, 11), range(10, 13)),
                     clear(place(s, 13 - len(s[0]), 5), range(9, 16), range(9, 20)),
                     place(b, 8 - (len(b[0]) + 1) // 2, 5)]
    return out


def hat_only(im, f):
    """Today's hat, lifted off the head it was drawn on."""
    g, rows = real(im, f, 4), (10 if f // 4 == 2 else 8)
    return [[c if y < rows or (y == rows and c != ".") or (y == 9 and (x < 4 or x > 11) and TODAY.get(c) == "k") else "."
             for x, c in enumerate(r)] for y, r in enumerate(g)]


def moved(g, dx, dy):
    w, h = len(g[0]), len(g)
    return [[g[y - dy][x - dx] if 0 <= y - dy < h and 0 <= x - dx < w else "." for x in range(w)] for y in range(h)]


ARM = {0: (".kk.", "kssk", "kssk", "kssk", "kssk", "kGGk", ".kk."), 1: (".kk.", "kssk", "kssk", "kssk", "kGk.", ".k..")}


def waving(row, up):
    arm = place(ARM[row % 2], 12 if row % 2 == 0 else 11, (10 if row % 2 == 0 else 13) - up)
    return mir(arm) if row == 3 else arm


def seated():
    """The canoe without the ranger's head, hat and hair, with the skin in the swap colors."""
    im, out = final("ranger_canoe"), []
    for f in range(8):
        g = real(im, f, 2, 32, 32)
        top = {0: 15, 1: 15, 2: 17, 3: 17, 4: 15, 5: 15, 6: 16, 7: 16}[f]
        for y in range(32):
            for x in range(32):
                c = g[y][x]
                if c == ".":
                    continue
                if y < top:
                    g[y][x] = "."
                elif y < 22 and 11 <= x <= 22 and c[0] > 150 and 95 < c[2] < 150 and c[0] - c[2] > 70 and c[1] > 100:
                    g[y][x] = "s" if c[0] > 236 else "t"
        out.append(g)
    return out


CAB = {0: (14, 16, 22, 20), 1: (14, 14, 19, 20), 3: (11, 14, 17, 20)}


def driving():
    """The cart, with the face, hair and hat in its window in the swap colors."""
    im, out = final("vehicle_cart"), []
    for f in range(4):
        g = real(im, f, 1, 32, 32)
        if f in CAB:
            x0, y0, x1, y1 = CAB[f]
            for y in range(y0, y1):
                for x in range(x0, x1):
                    c = g[y][x]
                    if c == "." or c[0] - c[2] < 24:
                        continue
                    hat = y == (16 if f == 0 else 15)
                    if c[0] > 200:
                        g[y][x] = "O" if hat else "s"
                    elif c[0] > 120:
                        g[y][x] = "P" if hat else "t"
                    elif c[0] > 60 and c[0] > c[1] + 14:
                        g[y][x] = "j"
        out.append(g)
    return out


# --- the mood faces, 32 by 32 ----------------------------------------------------------------

MOODS = {
    "bright": {"k": [(14, 15), (13, 16), (15, 16), (19, 15), (18, 16), (20, 16)], "6": [(15, 18), (16, 18), (17, 18), (18, 18), (16, 19), (17, 19)], "7": [(12, 17), (21, 17)]},
    "content": {"k": [(13, 16), (14, 16), (15, 16), (18, 16), (19, 16), (20, 16), (15, 18), (18, 18), (16, 19), (17, 19)], "7": [(12, 17), (21, 17)]},
    "okay": {"k": [(14, 15), (14, 16), (19, 15), (19, 16), (16, 19), (17, 19)]},
    "low": {"k": [(14, 16), (14, 17), (19, 16), (19, 17), (16, 19), (17, 19)], "j": [(13, 14), (14, 13), (19, 13), (20, 14)], "u": [(15, 20), (18, 20)]},
    "tired": {"k": [(13, 16), (14, 16), (15, 16), (18, 16), (19, 16), (20, 16)], "t": [(13, 17), (14, 17), (19, 17), (20, 17)], "j": [(13, 14), (14, 13), (19, 13), (20, 14)], "6": [(16, 19), (17, 19)], "u": [(16, 18), (17, 18)]},
}


def span(g, y, x0, x1, c):
    for x in range(x0, x1 + 1):
        g[y][x] = c


def face(which, mood, art):
    g = [list(r) for r in art]
    # The sky and trees behind, where the head he drew stood.
    for y in range(5, 25):
        for x in range(6, 27):
            if y > 22 and g[y][x] in "stubGck" and 7 < x < 25:
                continue
            g[y][x] = "1" if y < 16 else ("3" if y < 20 else ("4" if x < 10 or x > 23 else "1"))
    # Neck and collar.
    for y, x0, row in ((21, 14, "kttttk"), (22, 13, "kkttttkk"), (23, 11, "kGkuttukGk"), (24, 8, "ksseGbttttbGesstk")):
        for i, c in enumerate(row):
            g[y][x0 + i] = c
    for y, a, b in ((7, 13, 20), (8, 12, 21), (9, 11, 22)):
        span(g, y, a, b, "k")
    span(g, 8, 13, 20, "s")
    span(g, 9, 12, 21, "s")
    for y in range(10, 19):
        span(g, y, 11, 22, "s")
        g[y][10] = g[y][23] = "k"
    wide = 1 if which == "a" else 0
    for y, a, b in ((19, 11, 22), (20, 12 - wide, 21 + wide), (21, 14 - wide, 19 + wide)):
        span(g, y, a, b, "k" if y == 21 else "s")
        g[y][a] = g[y][b] = "k"
    for y in (15, 16, 17):
        g[y][9] = g[y][24] = "t"
        g[y][8] = g[y][25] = "k"
    for x in (9, 24):
        g[14][x] = g[18][x] = "k"
    for c, at in MOODS[mood].items():
        for x, y in at:
            g[y][x] = c
    if which == "a":
        if mood in ("bright", "content", "okay"):
            for x in (13, 14, 15, 18, 19, 20):
                g[13][x] = "d"
        # The first body's shirt has sleeves and a badge.
        for y in range(24, 31):
            for x in range(6, 27):
                if g[y][x] in "stu" and (x < 11 or x > 21):
                    g[y][x] = "G" if y < 28 else g[y][x]
        g[26][20] = g[27][20] = "y"
    return ["".join(r) for r in g]


SIDES = {  # a row's left and right edge
    "today": {5: (13, 20), 6: (11, 22), 7: (10, 23), 8: (9, 24), 9: (8, 25), 17: (7, 26), 20: (6, 27), 21: (6, 27), 22: (7, 26), 23: (8, 25)},
    "short": {5: (13, 20), 6: (11, 22), 7: (10, 23), 8: (9, 24), 9: (8, 25), 13: (9, 24), 15: None},
    "curly": {5: (13, 20), 6: (11, 22), 7: (9, 24), 8: (8, 25), 9: (9, 24), 10: (7, 26), 12: (8, 25), 13: (6, 27), 15: (7, 26), 16: (6, 27), 18: (7, 26), 19: (6, 27), 20: (7, 26), 21: (8, 25)},
    "long": {5: (13, 20), 6: (11, 22), 7: (10, 23), 8: (9, 24), 9: (8, 25), 19: (7, 26), 27: (8, 25)},
    "braid": {5: (13, 20), 6: (11, 22), 7: (10, 23), 8: (9, 24), 9: (8, 25), 13: (9, 24), 15: None},
}
LAST = {"today": 23, "short": 14, "curly": 21, "long": 27, "braid": 14}
FRINGE = {  # how far down the hair comes, from x 11 to 22
    "today": (14, 13, 12, 11, 10, 9, 9, 10, 11, 12, 13, 14),
    "short": (13, 12, 12, 12, 11, 11, 11, 10, 9, 9, 10, 12),
    "curly": (14, 13, 13, 12, 12, 11, 12, 10, 9, 11, 12, 14),
    "long": (15, 13, 11, 10, 9, 8, 8, 9, 10, 11, 13, 15),
    "braid": (12, 10, 9, 9, 10, 10, 11, 11, 12, 12, 12, 13),
}


def face_hair(style):
    filled = set()
    edge = None
    for y in range(5, LAST[style] + 1):
        edge = SIDES[style].get(y, edge)
        if edge is None:
            continue
        for x in range(edge[0], edge[1] + 1):
            side = x <= 10 or x >= 23
            if style == "long" and y > 20 and 12 < x < 21:
                side = False
            if side or (11 <= x <= 22 and y <= FRINGE[style][x - 11]):
                filled.add((x, y))
    g = [["."] * 32 for _ in range(32)]
    for x, y in filled:
        edge_out = any(n not in filled for n in ((x, y - 1), (x - 1 if x < 17 else x + 1, y)))
        low = (x, y + 1) not in filled or (x + 1 if x < 17 else x - 1, y) not in filled
        shine = (y == 8 and 12 <= x <= 20 and x % 4 != 0) or (y == 9 and x in (11, 12, 13, 21, 22)) or (y % 5 == 1 and y > 12 and x in (9, 24))
        g[y][x] = "k" if edge_out else ("j" if low else ("h" if shine else "i"))
    if style == "braid":
        for y in range(15, 29):
            row = ("kihk", "kijk", "kjik", ".kk.")[(y - 15) % 4] if y < 27 else ("kyyk", ".jj.")[y - 27]
            for i, c in enumerate(row):
                if c != ".":
                    g[y][22 + i] = c
    return ["".join(r) for r in g]


def face_hat():
    """Today's hat, from the one mood face that shows all of it, two pixels higher."""
    g = real(final("face_ranger_low"), 0, 1, 32, 32)
    spans = {3: (14, 18), 4: (11, 19), 5: (11, 20), 6: (10, 21), 7: (9, 21), 8: (9, 21), 9: (8, 22), 10: (5, 25), 11: (3, 28), 12: (3, 28), 13: (3, 28), 14: (5, 27)}
    out = [["."] * 32 for _ in range(32)]
    for y, (a, b) in spans.items():
        for x in range(a, b + 1):
            out[y - 2][x] = g[y][x]
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    legs, today = sheet("ranger_nohat"), final("ranger")
    save("ranger_body_a", [body(HA, TA, f, legs) for f in range(16)], 4)
    save("ranger_body_b", [body(HB, TB, f, legs) for f in range(16)], 4)
    for name, (f, s, b) in styles().items():
        save("ranger_hair_" + name, [g for g in (f, s, b, mir(s)) for _ in range(4)], 4)
        save("face_hair_" + name, [face_hair(name)], 1, 32, 32)
    save("ranger_hat", [hat_only(today, f) for f in range(16)], 4)
    # A head stands higher in the new looks than it did hatless, so the toque and the crown are moved to fit it.
    toque, crown = final("ranger_wear_wool_toque"), final("ranger_wear_crown")
    save("ranger_wear_wool_toque_fit", [moved(real(toque, r * 4 if r != 2 else 0, 4), (1, 0, 1, 0)[r], (-3, 0, -3, 0)[r]) for r in range(4) for _ in range(4)], 4)
    save("ranger_wear_crown_fit", [moved(real(crown, r * 4, 4), (-1, 0, 0, 0)[r], 3) for r in range(4) for _ in range(4)], 4)
    save("ranger_arm_wave", [waving(r, up) for r in range(4) for up in (0, 1)], 2)
    save("ranger_canoe_seat", seated(), 2, 32, 32)
    save("vehicle_cart_look", driving(), 1, 32, 32)
    art = raw("raw_ar53_ranger")
    okay = sorted(boxes(art, 740, art[1], 300))[2]
    drawn = shrink(art, okay, 32, 32, "kstuhijGeb1234567")
    for which in "ab":
        save("face_look_" + which, [face(which, m, drawn) for m in MOODS], 5, 32, 32)
    save("face_hat", [face_hat()], 1, 32, 32)


if __name__ == "__main__":
    main()
