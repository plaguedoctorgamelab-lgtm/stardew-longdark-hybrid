"""Cuts Mark's Art Request 33 sheets (Phase 7, A full life) into game pictures.

Stage one (7a) uses K1 (the ranger's face, the thread skies and marks, the
journal page, the Day off stamp, the Closed today sign) and K2 (the twelve
weekly page pictures). K3 to K5 wait for stages two and three.

Mark's sheets have a cream background and a written label under each piece;
the boxes below are placed by hand round each picture, above its label.
Pieces keep Mark's shape where it differs from the request (the skies are
drawn twice as wide as tall, so they are cut 64 x 32).

Run: python -I tools/cut_ar33.py <folder with raw_ar33_K1_face.png and raw_ar33_K2_weekly.png>
"""
import os
import sys
from collections import deque

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402


def load(folder, name):
    return C.Sheet(os.path.join(folder, name))


def clear_cream(s, box, tol=26):
    """Clears the cream paper flooded in from the box's edge."""
    x0, y0, x1, y1 = box
    bg = s.rgba(x0, y0)
    seen = set()
    q = deque([(x, y0) for x in range(x0, x1)] + [(x, y1 - 1) for x in range(x0, x1)] + [(x0, y) for y in range(y0, y1)] + [(x1 - 1, y) for y in range(y0, y1)])
    while q:
        x, y = q.popleft()
        if (x, y) in seen or not (x0 <= x < x1 and y0 <= y < y1):
            continue
        seen.add((x, y))
        r, g, b, a = s.rgba(x, y)
        if a >= 128 and abs(r - bg[0]) + abs(g - bg[1]) + abs(b - bg[2]) > tol:
            continue
        s.clear(x, y)
        q.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))


def keep_disc(s, cx, cy, r):
    for y in range(max(0, cy - r - 4), min(s.h, cy + r + 5)):
        for x in range(max(0, cx - r - 4), min(s.w, cx + r + 5)):
            if (x - cx) ** 2 + (y - cy) ** 2 > r * r:
                s.clear(x, y)


def drawn(s, box):
    x0, y0, x1, y1 = box
    xs, ys = [], []
    for y in range(y0, y1):
        for x in range(x0, x1):
            if s.opaque(x, y):
                xs.append(x)
                ys.append(y)
    return [min(xs), min(ys), max(xs) + 1, max(ys) + 1]


def fill(s, box, name, w, h):
    """The box stretched to fill w x h exactly (for square-cornered pictures)."""
    px = bytearray(w * h * 4)
    x0, y0, x1, y1 = box
    sx, sy = (x1 - x0) / w, (y1 - y0) / h
    from collections import Counter
    for ty in range(h):
        for tx in range(w):
            c = Counter()
            for y in range(int(y0 + ty * sy), max(int(y0 + ty * sy) + 1, int(y0 + (ty + 1) * sy))):
                for x in range(int(x0 + tx * sx), max(int(x0 + tx * sx) + 1, int(x0 + (tx + 1) * sx))):
                    if s.opaque(x, y):
                        r, g, b, _a = s.rgba(x, y)
                        c[(r & 0xF8, g & 0xF8, b & 0xF8)] += 1
            if c:
                col = c.most_common(1)[0][0]
                i = (ty * w + tx) * 4
                px[i:i + 4] = bytes((col[0] | 4, col[1] | 4, col[2] | 4, 255))
    C.save(name, w, h, px)


def piece(s, box, name, w, h):
    clear_cream(s, box)
    C.cut_piece(s, drawn(s, box), name, w, h)


# --- K1: the face and the check-in page ---------------------------------------------------

FACES = ["bright", "content", "okay", "tired", "low"]
FACE_X = [186, 476, 768, 1058, 1350]
SKIES = ["clear", "fair", "cloudy", "drizzly", "stormy"]
SKY_BOX = [[46, 356, 312, 486], [347, 356, 609, 486], [641, 356, 899, 486], [931, 356, 1191, 486], [1226, 356, 1486, 486]]


def do_K1(folder):
    s = load(folder, "raw_ar33_K1_face.png")
    for name, cx in zip(FACES, FACE_X):
        # Only the round frame: the sparkle and the sleepy z's stay out.
        keep_disc(s, cx, 173, 116)
        piece(s, [cx - 122, 52, cx + 122, 294], "face_ranger_" + name, 32, 32)
    for name, b in zip(SKIES, SKY_BOX):
        fill(s, b, "sky_thread_" + name, 64, 32)
    piece(s, [34, 560, 160, 680], "thread_body", 16, 16)
    piece(s, [34, 698, 160, 818], "thread_mind", 16, 16)
    piece(s, [34, 836, 162, 955], "thread_heart", 16, 16)
    b = [322, 558, 1068, 962]
    clear_cream(s, b)
    d = drawn(s, b)
    C.cut_piece(s, d, "journal_page", 320, round(320 * (d[3] - d[1]) / (d[2] - d[0])))
    piece(s, [1128, 552, 1478, 642], "stamp_day_off", 96, 24)
    piece(s, [1096, 708, 1520, 935], "obj_sign_closed_today", 72, 38)


# --- K2: the weekly page's pictures ---------------------------------------------------------

COLS = [[16, 361], [392, 736], [768, 1112]]
ROWS = [[48, 310], [383, 652], [724, 990], [1064, 1330]]
SEASONS = ["spring", "summer", "autumn", "winter"]


def do_K2(folder):
    s = load(folder, "raw_ar33_K2_weekly.png")
    for r, season in enumerate(SEASONS):
        for c in range(3):
            x0, x1 = COLS[c]
            y0, y1 = ROWS[r]
            # The same 3:2 shape as the page's frame, from the picture's middle.
            h = round((x1 - x0) / 1.5)
            top = y0 + ((y1 - y0) - h) // 2
            fill(s, [x0, top, x1, top + h], "week_%s_%d" % (season, c + 1), 96, 64)


# --- K5: things to hold (only what stage one uses so far) ---------------------------------

def do_K5(folder):
    s = load(folder, "raw_ar33_K5_things.png")
    piece(s, [18, 218, 256, 396], "item_packed_lunch", 16, 16)


def main():
    folder = sys.argv[1]
    do_K1(folder)
    do_K2(folder)
    do_K5(folder)


if __name__ == "__main__":
    main()
