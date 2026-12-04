"""Ranger bake-off: the comparison image, the walking GIF and the numbers.

A = art/final/ranger.png (the game's ranger today, never changed here)
B = B/ranger.png (grid-finding cleanup of the raw ChatGPT sheet)
C = C/ranger.png (drawn by the lab)
Writes compare.png, walk.gif, compare_walk_frames/ and measures.json.
Run: python make_compare.py
"""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from imgutil import Pic, palette, ROOT
from gifio import write_gif
sys.path.insert(0, os.path.join(ROOT, "tools"))
from art_cleanup import find_strays  # noqa: E402

FINAL = os.path.join(ROOT, "art", "final")
VERSIONS = [("A", "CURRENT", os.path.join(FINAL, "ranger.png")),
            ("B", "GRID CLEANUP", os.path.join(HERE, "B", "ranger.png")),
            ("C", "DRAWN BY CLAUDE", os.path.join(HERE, "C", "ranger.png"))]
DAY = (1.0, 1.0, 1.0)
NIGHT = (0.16, 0.2, 0.42)   # data/tuning/tuning.json light.night_tint
BG = (232, 232, 226, 255)
INK = (40, 36, 48, 255)

# A 3x5 font for labels.
FONT = {
    "A": "010101111101101", "B": "110101110101110", "C": "011100100100011", "D": "110101101101110",
    "E": "111100110100111", "F": "111100110100100", "G": "011100101101011", "H": "101101111101101",
    "I": "111010010010111", "J": "001001001101010", "K": "101101110101101", "L": "100100100100111",
    "M": "101111111101101", "N": "110101101101101", "O": "010101101101010", "P": "110101110100100",
    "R": "110101110101101", "S": "011100010001110", "T": "111010010010010", "U": "101101101101111",
    "W": "101101111111101", "X": "101101010101101", "Y": "101101010010010", "Z": "111001010100111",
    "0": "111101101101111", "1": "010110010010111", "2": "110001010100111", "3": "110001010001110",
    "4": "101101111001001", "5": "111100110001110", "6": "011100110101010", "7": "111001010010010",
    "8": "010101010101010", "9": "010101011001110", " ": "000000000000000", ":": "000010000010000",
    "-": "000000111000000", ".": "000000000000010", "/": "001001010100100", "(": "010100100100010",
    ")": "010001001001010", ",": "000000000010100",
}


def text(pic, s, x, y, k=2, c=INK):
    for ch in s.upper():
        g = FONT.get(ch, FONT[" "])
        for i, bit in enumerate(g):
            if bit == "1":
                pic.fill(c, x + (i % 3) * k, y + (i // 3) * k, k, k)
        x += 4 * k


def tint(p, t):
    return Pic(p.w, p.h, [(int(c[0] * t[0]), int(c[1] * t[1]), int(c[2] * t[2]), c[3]) for c in p.px])


def frame(sheet, d, i):
    return sheet.crop(i * 16, d * 32, 16, 32)


def scene(ranger):
    """80x64 of the forest: grass, the station's corner, a pine, the ranger."""
    s = Pic(80, 64)
    grass = Pic.load(os.path.join(FINAL, "ground_grass.png"))
    alt = Pic.load(os.path.join(FINAL, "ground_grass_alt_1.png"))
    for ty in range(0, 64, 16):
        for tx in range(0, 80, 16):
            s.paste(alt if (tx // 16 + ty // 16) % 3 == 0 else grass, tx, ty, over=False)
    station = Pic.load(os.path.join(FINAL, "building_station.png"))
    s.paste(station, -110, -50)
    s.paste(Pic.load(os.path.join(FINAL, "obj_tree_pine.png")), 52, 10)
    s.paste(ranger, 34, 28)
    return s


def measures(sheet):
    pal = set(palette())
    m = {"size_ok": (sheet.w, sheet.h) == (64, 128)}
    cols, off, strays, feet, frames_ok, widths = set(), 0, 0, [], True, []
    wob = {}
    for d, name in enumerate(("down", "right", "up", "left")):
        tops, mids = [], []
        for i in range(4):
            f = frame(sheet, d, i)
            solid = [(x, y) for y in range(32) for x in range(16) if f.get(x, y)[3]]
            for x, y in solid:
                c = f.get(x, y)[:3]
                cols.add(c)
                off += c not in pal
            if any(0 < f.get(x, y)[3] < 255 for y in range(32) for x in range(16)):
                frames_ok = False
            strays += len(find_strays(16, 32, f.px))
            feet.append(max(y for _, y in solid))
            widths.append(max(x for x, _ in solid) - min(x for x, _ in solid) + 1)
            tops.append(min(y for _, y in solid))
            head = [x for x, y in solid if y < min(y for _, y in solid) + 4]
            mids.append((min(head) + max(head)) / 2)
        wob[name] = {"hat_top_moves": max(tops) - min(tops), "hat_middle_moves": max(mids) - min(mids)}
    m.update(colours=len(cols), off_palette=off, strays=strays, feet_rows=sorted(set(feet)),
             widest=max(widths), hard_alpha=frames_ok, wobble=wob)
    return m


def main():
    sheets = [(k, label, Pic.load(p)) for k, label, p in VERSIONS]
    colw, pad = 336, 16
    W, H = pad + 3 * colw, 1424
    out = Pic(W, H)
    out.fill(BG)
    text(out, "RANGER BAKE-OFF  4 DEC 2026", pad, 12, 4)
    for n, (k, label, sh) in enumerate(sheets):
        x0, y = pad + n * colw, 52
        text(out, k + "  " + label, x0, y, 3)
        y += 26
        f = frame(sh, 0, 0)
        text(out, "STANDING, GAME SIZE AND X4", x0, y)
        y += 14
        out.paste(f, x0, y)
        out.paste(f.scale(4), x0 + 28, y)
        y += 136
        text(out, "FULL SHEET, GAME SIZE AND X4", x0, y)
        y += 14
        out.paste(sh, x0, y)
        out.paste(sh.scale(4), x0 + 72, y)
        y += 520
        sc = scene(f)
        text(out, "FOREST, MIDDAY (X4)", x0, y)
        y += 14
        out.paste(sc.scale(4), x0, y)
        y += 266
        text(out, "FOREST, NIGHT TINT (X4)", x0, y)
        y += 14
        out.paste(tint(sc, NIGHT).scale(4), x0, y)
        y += 266
        text(out, "FOREST AT GAME SIZE: MIDDAY, NIGHT", x0, y)
        y += 14
        out.paste(sc, x0, y)
        out.paste(tint(sc, NIGHT), x0 + 88, y)
    out.save(os.path.join(HERE, "compare.png"))

    # Walking: each version's four directions, x4, side by side.
    frames = []
    for i in range(4):
        g = Pic(3 * 88 + 8, 46)
        g.fill(BG)
        for n, (k, _, sh) in enumerate(sheets):
            text(g, k, n * 88 + 6, 2, 1)
            for d in range(4):
                g.paste(frame(sh, d, i), n * 88 + 6 + d * 20, 10)
        frames.append(g.scale(4))
    write_gif(os.path.join(HERE, "walk.gif"), frames, 18)

    data = {k: measures(sh) for k, _, sh in sheets}
    today = Pic.load(os.path.join(HERE, "work", "today_cleanup", "ranger.png"))
    data["today_cleanup_of_B_source"] = measures(today)
    with open(os.path.join(HERE, "measures.json"), "w", encoding="utf-8", newline="\n") as fh:
        json.dump(data, fh, indent=1)
    print(json.dumps(data, indent=1))


if __name__ == "__main__":
    main()
