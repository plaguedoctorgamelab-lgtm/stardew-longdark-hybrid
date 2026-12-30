"""Bakes where forage can appear, and the possible places of the magical
ingredients. Called by tools/bake_region.py after the land is baked, so the
spots are fixed with the land: a save only chooses which of them are active.

Reads the forage table (data/content/forage.json) for ordinary forage, and the
spoiler table (data/content/spoiler_magic.json) for the magical ingredients'
places. Writes forage.json beside world.json:

  {"spots": {forage id: [[x, y], ...]},   # ground forage, fixed tiles
   "magic": {forage id: [[x, y], ...]}}   # possible places, about ten each

A spot is an open, reachable tile with nothing on it, on one of its row's
grounds, and beside what its row asks for. Only a share of the tiles that fit
are kept (bake_share), so the file stays small.
"""
import json
import os
import random
import zlib
from collections import deque

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FORAGE = os.path.join(ROOT, "data", "content", "forage.json")
MAGIC = os.path.join(ROOT, "data", "content", "spoiler_magic.json")
TUNING = os.path.join(ROOT, "data", "tuning", "tuning.json")
REGION_SITES = os.path.join(ROOT, "data", "content", "region_sites.json")
JOB_SPOTS = os.path.join(ROOT, "data", "content", "job_spots.json")

N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
NEAR_TRAIL = 3


def _rng(seed, name):
    return random.Random(zlib.crc32(("%d:%s" % (seed, name)).encode("utf-8")))


def reachable(R, start):
    """Every open tile a walker can reach from start. The walls between
    areas (tracker #167) are walked through: the areas behind them open in
    time, and their forage and magic places are baked now."""
    walls = getattr(R, "wall_tiles", set())
    seen = set()
    sx, sy = int(start[0]), int(start[1])
    if not R.inside(sx, sy) or R.solid[sy][sx]:
        return seen
    seen.add((sx, sy))
    q = deque([(sx, sy)])
    while q:
        x, y = q.popleft()
        for dx, dy in N4:
            nx, ny = x + dx, y + dy
            if (nx, ny) in seen or not R.inside(nx, ny) or (R.solid[ny][nx] and (nx, ny) not in walls):
                continue
            seen.add((nx, ny))
            q.append((nx, ny))
    return seen


def _fits(R, x, y, rule):
    if R.ground[y][x] not in rule["grounds"]:
        return False
    within = int(rule.get("within", 1))
    want_g = rule.get("beside_ground", [])
    want_o = rule.get("beside_object", [])
    if not want_g and not want_o:
        return True
    for dy in range(-within, within + 1):
        for dx in range(-within, within + 1):
            nx, ny = x + dx, y + dy
            if (dx or dy) and R.inside(nx, ny):
                if R.ground[ny][nx] in want_g or R.objects.get((nx, ny)) in want_o:
                    return True
    return False


def _foot_of_tree(R, x, y, tiles):
    """Whether a tree stands within so many tiles, and none so close in front
    (below) that its crown would hide what grows here. 0: neither matters."""
    if not tiles:
        return True

    def tree(nx, ny):
        return str(R.objects.get((nx, ny), "")).startswith("tree")

    if any(tree(x + dx, y + dy) for dy in range(1, 4) for dx in (-1, 0, 1)):
        return False
    return any(tree(x + dx, y + dy) for dy in range(-tiles, tiles + 1) for dx in range(-tiles, tiles + 1))


def _open_tiles(R, reach):
    """Open, reachable tiles with nothing on them, in a fixed order."""
    covered = set()
    for (x, y) in R.objects:
        covered.add((x, y))
    return sorted(t for t in reach if t not in covered)


def _site_pieces(want, drawing=False):
    """Tiles the Region Development sites put things on (see bake), of the
    sites and spots whose row want() takes."""
    out = []
    if not os.path.exists(REGION_SITES):
        return out
    with open(REGION_SITES, encoding="utf-8") as f:
        sites = json.load(f)["rows"]
    with open(JOB_SPOTS, encoding="utf-8") as f:
        spots = {r["id"]: r for r in json.load(f)["rows"]}
    for r in sites:
        if not r.get("spot") or not want(r):
            continue
        sx, sy = int(r["spot"][0]), int(r["spot"][1])
        out.append((sx, sy))
        na = r.get("notice_at", [-3, -2])
        out.append((sx + int(na[0]), sy + int(na[1])))
        for pr in r.get("props", []):
            at = pr.get("at")
            if at:
                out.append((sx + int(at[0]), sy + int(at[1])))
            # Ground a picture covers (the Star Tarn's water).
            b = pr.get("block")
            if b:
                for yy in range(int(b[3])):
                    for xx in range(int(b[2])):
                        out.append((sx + int(b[0]) + xx, sy + int(b[1]) + yy))
    for r in spots.values():
        # The region sites' own pieces and gates (Lantern Meadows, the Hollowpine Woods).
        if not want(r) or r.get("where") != "outdoor" or not isinstance(r["pos"], list):
            continue
        x0, y0 = int(r["pos"][0]), int(r["pos"][1])
        w, h = (r.get("size") or [1, 1])
        # A piece moved since games began still takes its old turn in the draw.
        if drawing and "_drawn_at" in r:
            (x0, y0), (w, h) = r["_drawn_at"], (1, 1)
        for yy in range(y0, y0 + int(h)):
            for xx in range(x0, x0 + int(w)):
                out.append((xx, yy))
    return out


def bake(R, seed, start, draw=None, later={}):
    """draw: region.json's forage_draw. The draw walks the open tiles in order,
    so one tile more or less would move every spot after it, in games already
    under way; it names the tiles to leave out and the ones still to count. later: the
    regions laid after the draw, whose rows (marked with each one's tag) it
    must not know about."""
    draw = draw or {}
    skip = {tuple(t) for t in draw.get("skip", [])}
    spend = {tuple(t) for t in draw.get("spend", [])}
    with open(FORAGE, encoding="utf-8") as f:
        forage = json.load(f)["rows"]
    with open(MAGIC, encoding="utf-8") as f:
        magic = json.load(f)["rows"]
    with open(TUNING, encoding="utf-8") as f:
        places = int(json.load(f)["magic"]["places_per_ingredient"])
    reach = reachable(R, start)
    tiles = sorted((set(_open_tiles(R, reach)) - skip) | spend)
    # Structures' doors and their fronts stay clear.
    keep_clear = set()
    for s in R.structures:
        dx, dy = s["door"]
        for oy in range(0, 3):
            for ox in range(-1, 2):
                keep_clear.add((dx + ox, dy + oy))
    # The station's living wing (left) and second room (right) are made solid
    # by the game, not the bake: keep forage off them (0.11.3, a wild onion
    # landed on the wing).
    for s in R.structures:
        if s["id"] == "ranger_station":
            x0, y0 = s["pos"]
            w, h = s["size"]
            for y in range(y0 - 1, y0 + h + 1):
                for x in range(x0 - 8, x0 + w + 8):
                    keep_clear.add((x, y))
    # Hidden finds keep their surroundings clear too, so X beside one looks
    # at it rather than gathering (0.10.48).
    for p in R.extra.get("finds", {}).values():
        for oy in range(-2, 3):
            for ox in range(-2, 3):
                keep_clear.add((int(p[0]) + ox, int(p[1]) + oy))
    # The Region Development sites' own pieces keep clear too: the spot, its
    # notice post, its props (the Hum Stones) and its job spots (the hide),
    # so forage never sits on something solid (0.10.53).
    def drawn_with(r):
        return bool(r.get("_rg") or r.get("_hw") or r.get("spot")) and not any(cfg["tag"] in r for cfg in later.values())

    for p in _site_pieces(drawn_with, True):
        for oy in range(-1, 2):
            for ox in range(-1, 2):
                keep_clear.add((p[0] + ox, p[1] + oy))
    # Tiles within NEAR_TRAIL of a trail: casual walks pass these.
    near = set()
    for y in range(R.H):
        row = R.ground[y]
        for x in range(R.W):
            if row[x] == "trail":
                for dy in range(-NEAR_TRAIL, NEAR_TRAIL + 1):
                    for dx in range(-NEAR_TRAIL, NEAR_TRAIL + 1):
                        near.add((x + dx, y + dy))
    out = {"note": "Baked by tools/bake_forage.py (from tools/bake_world.py). Do not edit by hand. spots: where each ground forage can appear; a save activates a share of them each season. magic: the possible places of each magical ingredient (SPOILERS); a save uses some of them.",
           "spots": {}, "magic": {}}
    for row in forage:
        if row.get("source", "ground") != "ground" or row.get("magic"):
            continue
        rng = _rng(seed, "forage:" + row["id"])
        share = float(row["bake_share"])
        trail_share = float(row.get("near_trail_share", share))
        got = []
        for (x, y) in tiles:
            if (x, y) in keep_clear:
                continue
            roll = rng.random()
            if (x, y) in spend:
                continue
            if roll < (trail_share if (x, y) in near else share) and any(_fits(R, x, y, rule) for rule in row["where"]) \
                    and _foot_of_tree(R, x, y, int(row.get("tree_tiles", 0))):
                got.append([x, y])
        out["spots"][row["id"]] = got
    for row in magic:
        rng = _rng(seed, "magic:" + row["id"])
        was = {tuple(t) for t in draw.get("magic_was", {}).get(row["id"], [])}
        fits = [t for t in tiles if t in was or (t not in keep_clear and t not in spend and _fits(R, t[0], t[1], row["rule"]))]
        rng.shuffle(fits)
        gap = float(row["min_spacing"])
        chosen = []
        for (x, y) in fits:
            if (x, y) in was:
                continue
            if all((x - a) ** 2 + (y - b) ** 2 >= gap * gap for a, b in chosen):
                chosen.append((x, y))
                if len(chosen) >= places:
                    break
        if len(chosen) < places:
            R.problems.append("magic %s: only %d places fit (want %d)" % (row["id"], len(chosen), places))
        out["magic"][row["id"]] = [list(t) for t in sorted(chosen)]
    return out


def trim(R, out, touched, region, tag):
    """Drops the spots a later region's land or pieces have covered. A magic
    place lost is a problem: move the land, or a save could be left short."""
    clear = {(x + dx, y + dy) for (x, y) in _site_pieces(lambda r: tag in r)
             for dy in (-1, 0, 1) for dx in (-1, 0, 1)}

    with open(FORAGE, encoding="utf-8") as f:
        rules = {r["id"]: r.get("where", []) for r in json.load(f)["rows"]}
    with open(MAGIC, encoding="utf-8") as f:
        rules.update({r["id"]: r.get("where", []) for r in json.load(f)["rows"]})

    def stands(kind, p):
        x, y = p
        return (x, y) not in clear and ((x, y) not in touched or (
            not R.solid[y][x] and (x, y) not in R.objects and any(_fits(R, x, y, rule) for rule in rules[kind])))

    for kind, places in out["spots"].items():
        places[:] = [p for p in places if stands(kind, p)]
    for mid, places in out["magic"].items():
        if not all(stands(mid, p) for p in places):
            R.problems.append("magic %s: a place is covered by %s" % (mid, region))


def write(out, out_dir):
    with open(os.path.join(out_dir, "forage.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(out, f, separators=(",", ":"), sort_keys=True)
        f.write("\n")
