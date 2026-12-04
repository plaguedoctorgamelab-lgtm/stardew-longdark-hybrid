"""Version C: builds all 16 walk frames from the three standing frames.

Only what each pose needs changes: the legs (and on the side view the
hand), so the character cannot drift between frames. Every frame's grid is
saved as text in C/grids/frames/ for hand edits; the sheet is C/ranger.png,
laid out like the game's (rows down, right, up, left; frames stand, left
foot forward, stand, right foot forward). The left row mirrors the right.
Run: python build_c.py
"""
import os
from c_render import parse, to_pic, checks
from imgutil import Pic

HERE = os.path.dirname(os.path.abspath(__file__))
G = os.path.join(HERE, "C", "grids")
BASES = {"down": "down_0_round3.txt", "right": "right_0_round2.txt", "up": "up_0_round1.txt"}


def load(name):
    return parse(open(os.path.join(G, name), encoding="utf-8").read())


def raise_leg(g, side, lift=2):
    """Front/back view: one foot `lift` pixels higher (the leg further from
    the camera in a stride), and the arm on that side swung forward: its
    hand a pixel lower. side "L" = columns 0-7 as we see them."""
    g = [list(r) for r in g]
    cols = range(0, 8) if side == "L" else range(8, 16)
    for y in range(26, 32 - lift):
        for x in cols:
            g[y][x] = g[y + lift][x]
    for y in range(32 - lift, 32):
        for x in cols:
            g[y][x] = "."
    # The hand (rows 22-23, the outer two columns on that side) moves down.
    a, b = (1, 2) if side == "L" else (14, 13)   # outer, inner column
    g[24][a], g[24][b] = g[23][a], g[23][b]
    g[23][a], g[23][b] = g[22][a], g[22][b]
    g[22][a], g[22][b] = "g", "n" if side == "R" else "o"
    return ["".join(r) for r in g]


STRIDE = [
    ".....DTTTThD....",
    ".....DKTDFhD....",
    "....DKhDDFhD....",
    "....DKhD.DFhD...",
    "...DKhD..DFhD...",
    "...DbbD...DbbD..",
    "..DbbbD...DbbbD.",
    "..DDDDD...DDDDD.",
]


def side_step(g, front, back, hand):
    """Side view stride: front leg drawn with colour `front`, back leg with
    `back` (the near leg is khaki T, the far leg its shade h); the hand
    swings to columns `hand`."""
    g = list(g)
    for i, row in enumerate(STRIDE):
        g[24 + i] = row.replace("F", front).replace("K", back)
    h0 = hand[0]
    belt = list("..DDDDDDDDDDD...")
    belt[h0], belt[h0 + 1] = "s", "h"
    g[22] = "".join(belt)
    hips = list("....DTTTTTThD...")
    hips[h0], hips[h0 + 1] = "b", "b"
    g[23] = "".join(hips)
    return g


def frames():
    down, right, up = (load(BASES[k]) for k in ("down", "right", "up"))
    out = {}
    # Facing us: the left foot forward is our right, so our left foot is
    # the far one and sits a pixel higher.
    out["down"] = [down, raise_leg(down, "L"), down, raise_leg(down, "R")]
    # Back to us: the forward foot is the far one.
    out["up"] = [up, raise_leg(up, "L"), up, raise_leg(up, "R")]
    # Facing right we see the right side: the near leg is the right leg.
    out["right"] = [right, side_step(right, "h", "T", (9, 10)), right, side_step(right, "T", "h", (7, 8))]
    return out


def main():
    fr = frames()
    os.makedirs(os.path.join(G, "frames"), exist_ok=True)
    os.makedirs(os.path.join(HERE, "C", "frames"), exist_ok=True)
    sheet = Pic(64, 128)
    problems = []
    for row, d in enumerate(("down", "right", "up", "left")):
        for i in range(4):
            if d == "left":
                pic = to_pic(fr["right"][i]).mirror()
                grid = None
            else:
                pic = to_pic(fr[d][i])
                grid = fr[d][i]
            name = "ranger_%s_%d" % (d, i)
            if grid:
                with open(os.path.join(G, "frames", name + ".txt"), "w", encoding="utf-8", newline="\n") as f:
                    f.write("# %s (built by build_c.py from the standing frames)\n" % name + "\n".join(grid) + "\n")
            pic.save(os.path.join(HERE, "C", "frames", name + ".png"))
            sheet.paste(pic, i * 16, row * 32)
            for check, ok in checks(pic):
                if not ok:
                    problems.append("%s: %s" % (name, check))
    sheet.save(os.path.join(HERE, "C", "ranger.png"))
    print("C sheet written; problems: %s" % (problems or "none"))


if __name__ == "__main__":
    main()
