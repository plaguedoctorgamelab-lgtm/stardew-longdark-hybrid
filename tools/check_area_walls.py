"""Checks the walls between regions (0.10.54, tracker #167) on the baked world.

Walks the baked tiles from the station door, four ways, the way the ranger
can (baked solid tiles block; in winter the lake bears weight):

1. With the fire road's gate shut, no tile of the Hollowpine Woods, the
   Northern Line or River and Swamp is reached, summer or winter. The ice is
   the game's: the lake and its shore. The river never freezes, but for a
   crossing the game lays only once both its banks are open.
2. With the gate open, the Hollowpine Woods are reached, and still not the
   Northern Line or River and Swamp (summer).
3. With the gate shut, everything Lantern Meadows' jobs use is reached: its
   landmarks, site spots, notice posts, job spots and job points.
4. From the far bank's landing, every far-bank landmark is still reached.
5. (0.11.0) Every gate that blocks counts as shut until it's opened. The
   Station Road gate shut, nothing of the Hollowpine Woods is reached from
   the meadows; open (and the fire road shut), the woods are. The Rail Gate
   shut, nothing of the Northern Line is reached from the woods; open, the
   railbed east of it is.
7. (0.11.64) The fallen tree by the logging camp gone, the Northern Line is
   reached from the meadows; the high water keeps River and Swamp shut.
8. (0.11.81) From the far bank the Northern Line is not reached, summer or
   winter; the river's summer ford and winter crossing do join the two (the
   game lays them once both are open). (0.11.84) Nor is Skull Lake South, with
   the log jam in its creek. With the Rail Gate open, everything
   the Northern Line uses is reached.
9. (0.11.94) The water let down, River and Swamp is reached from the meadows,
   with everything it uses once its boards are laid; and nothing past its
   far gates is.
6. (0.11.0) With the fire road open, everything the Hollowpine Woods' jobs
   use is reached: its landmarks, site spots, notice posts and job spots.

Run: python -I tools/check_area_walls.py
"""
import json
import os
import sys
from collections import deque

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)

WORLD = os.path.join(ROOT, "data", "world")
# The six regions and their shapes live in their content table (O1: the table, not a script).
with open(os.path.join(ROOT, "data", "content", "park_regions.json"), encoding="utf-8") as _f:
    AREAS = json.load(_f)["rows"]
WATER = {"deep_water", "lake", "shallows"}
SHUT = ["hollowpine_woods", "northern_line", "river_and_swamp", "skull_lake_south"]
NEAR = 3


def in_poly(x, y, poly):
    inside = False
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            inside = not inside
        j = i
    return inside


def area(x, y):
    for a in AREAS:
        if in_poly(x + 0.5, y + 0.5, a["shape"]):
            return a["id"]
    return ""


def load():
    with open(os.path.join(WORLD, "world.json"), encoding="utf-8") as f:
        w = json.load(f)
    cs, codes = w["chunk_size"], w["ground_codes"]
    solid, ground = {}, {}
    for name in os.listdir(os.path.join(WORLD, "chunks")):
        with open(os.path.join(WORLD, "chunks", name), encoding="utf-8") as f:
            c = json.load(f)
        ox, oy = c["cx"] * cs, c["cy"] * cs
        for y, row in enumerate(c["solid"]):
            grow = c["ground"][y]
            for x, ch in enumerate(row):
                solid[(ox + x, oy + y)] = ch == "1"
                ground[(ox + x, oy + y)] = codes[grow[x]]
    return w, solid, ground


def walk(start, solid, ground, shut, ice, cleared):
    """ice: the tiles that bear weight today, besides the open ground."""
    def blocked(t):
        if t in shut or t not in solid:
            return True
        if t in cleared:
            return ground[t] in ("rock", "deep_water", "lake")
        if t in ice:
            return False
        return solid[t]

    seen = {start}
    q = deque([start])
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            t = (x + dx, y + dy)
            if t not in seen and not blocked(t):
                seen.add(t)
                q.append(t)
    return seen


def near(seen, p, r=NEAR):
    x, y = int(p[0]), int(p[1])
    return any((x + dx, y + dy) in seen for dy in range(-r, r + 1) for dx in range(-r, r + 1))


def reach_of(ground, p):
    """A landmark out on the water (a pond's middle) counts from its shore."""
    return 16 if ground.get((int(p[0]), int(p[1]))) in WATER else NEAR


def main():
    w, solid, ground = load()
    fails = []
    sea = {k: {tuple(p) for p in v} for k, v in w["seasonal"].items() if k != "note"}
    ice = {t for t, g in ground.items() if g == "lake"} | sea["lake_shore"]
    tjp = w["trail_job_points"]
    # The fire road's first stretch is the meadows' last job: count it cleared.
    cleared = {tuple(p) for p in tjp["fire_road_first"]}
    with open(os.path.join(ROOT, "data", "content", "job_spots.json"), encoding="utf-8") as f:
        spots = {r["id"]: r for r in json.load(f)["rows"]}
    # Brush across the Hollowpine roads, and the fire road's rest: cleared
    # by the area's easy fixes, so counted cleared here.
    for k in ("fire_road_rest", "road_kiln_track", "road_station_road"):
        cleared |= {tuple(p) for p in tjp.get(k, [])}

    def tiles(sid):
        r = spots[sid]
        return {(r["pos"][0] + dx, r["pos"][1] + dy) for dx in range(r["size"][0]) for dy in range(r["size"][1])}
    gates = {k: tiles(k) for k, r in spots.items() if r.get("blocks")}
    for k in ("fire_road_gate", "rail_gate", "station_road_gate", "line_tree", "high_water", "high_water_dropping", "creek_jam", "river_boom", "lick_gate"):
        if k not in gates:
            fails.append("the %s does not block" % k)
            gates[k] = set()

    def shut_but(*opened):
        out = set()
        for k, t in gates.items():
            if k not in opened:
                out |= t
        return out
    gate = shut_but()
    start = tuple(int(v) for v in w["spawns"]["station"])

    shut_summer = walk(start, solid, ground, gate, (), cleared)
    got = sorted({area(*t) for t in shut_summer} & set(SHUT))
    if got:
        fails.append("gate shut: reached %s" % got)
    got = sorted({area(*t) for t in walk(start, solid, ground, gate, ice, cleared)} & set(SHUT))
    if got:
        fails.append("gate shut (winter): reached %s" % got)
    opened = walk(start, solid, ground, shut_but("fire_road_gate"), (), cleared)
    got = {area(*t) for t in opened}
    if "hollowpine_woods" not in got:
        fails.append("gate open: the Hollowpine Woods are not reached")
    for a in ("northern_line", "river_and_swamp"):
        if a in got:
            fails.append("gate open: reached " + a)

    # Everything the meadows use, reached with the gate shut.
    need = {}
    for k, v in w["landmarks"].items():
        need["landmark " + k] = v
    for k, v in tjp.items():
        if isinstance(v, list) and v and isinstance(v[0], list):
            for i, p in enumerate(v):
                need["point %s %d" % (k, i)] = p
        elif isinstance(v, list) and len(v) == 2:
            need["point " + k] = v
    for k, r in spots.items():
        if r.get("where") == "outdoor" and isinstance(r.get("pos"), list):
            need["spot " + k] = r["pos"]
    for k, p in need.items():
        if area(int(p[0]), int(p[1])) == "lantern_meadows" and not near(shut_summer, p, reach_of(ground, p)) \
                and not k.startswith("point fire_road") and k not in ("spot fire_road_gate", "spot line_tree", "spot high_water", "spot high_water_dropping"):
            fails.append("not reached with the gate shut: %s %s" % (k, p))

    # The Station Road gate: open (the fire road shut), the woods are reached
    # from the meadows.
    sr = {area(*t) for t in walk(start, solid, ground, shut_but("station_road_gate"), (), cleared)}
    if "hollowpine_woods" not in sr:
        fails.append("Station Road gate open: the Hollowpine Woods are not reached from the meadows")
    if "northern_line" in sr:
        fails.append("Station Road gate open: reached northern_line")
    # The Rail Gate: open, the railbed east of it is reached.
    rg = walk(start, solid, ground, shut_but("fire_road_gate", "rail_gate"), (), cleared)
    if "northern_line" not in {area(*t) for t in rg}:
        fails.append("Rail Gate open: the Northern Line is not reached")
    if "river_and_swamp" in {area(*t) for t in rg}:
        fails.append("Rail Gate open: reached river_and_swamp")

    # The fallen tree by the logging camp gone (the Northern Line open): the
    # old way north is clear, and leads nowhere else that is shut.
    lt = {area(*t) for t in walk(start, solid, ground, shut_but("line_tree"), (), cleared)}
    if "northern_line" not in lt:
        fails.append("the fallen tree gone: the Northern Line is not reached from the meadows")
    if "river_and_swamp" in lt or "hollowpine_woods" in lt:
        fails.append("the fallen tree gone: reached %s" % sorted(lt & {"river_and_swamp", "hollowpine_woods"}))

    # Everything the Hollowpine Woods use, reached with the fire road open.
    for k, p in need.items():
        if area(int(p[0]), int(p[1])) == "hollowpine_woods" and not near(opened, p, reach_of(ground, p)) \
                and k not in ("spot rail_gate", "spot station_road_gate"):
            fails.append("Hollowpine: not reached with the fire road open: %s %s" % (k, p))

    # Everything the Northern Line uses, reached with the Rail Gate open.
    for k, p in need.items():
        if area(int(p[0]), int(p[1])) == "northern_line" and not near(rg, p, reach_of(ground, p)):
            fails.append("Northern Line: not reached with the Rail Gate open: %s %s" % (k, p))

    # The water let down (River and Swamp open): in from the meadows, and with
    # its boards and river crossing laid, to everything it uses and no farther.
    laid = [tuple(v[:2]) for k in ("low_water", "board_gap_0", "board_gap_1", "board_gap_2", "lick_gap") for v in w[k]]
    sw = walk(start, solid, ground, shut_but("high_water", "high_water_dropping"), set(laid), cleared)
    got = {area(*t) for t in sw}
    if "river_and_swamp" not in got:
        fails.append("the water let down: River and Swamp is not reached from the meadows")
    # (By its landmarks, but the old bridge, whose near end is in the meadows.)
    for k, v in w["landmarks"].items():
        if area(int(v[0]), int(v[1])) in ("northern_line", "skull_lake_north", "skull_lake_south") and near(sw, v) and not near(shut_summer, v):
            fails.append("the water let down: reached past its far gates: %s" % k)
    for k, p in need.items():
        if area(int(p[0]), int(p[1])) == "river_and_swamp" and not near(sw, p, reach_of(ground, p)):
            fails.append("River and Swamp: not reached with the water let down: %s %s" % (k, p))

    # The far bank: every landmark there still reached from the landing.
    # Islands are reached on the ice (or by canoe): summer or winter will do,
    # but the Upfalls are reached on foot in summer.
    landing = tuple(int(v) for v in w["spawns"]["landing"])
    far = walk(landing, solid, ground, gate, (), cleared)
    far_ice = walk(landing, solid, ground, gate, ice, cleared)
    for when, seen in (("", far), (" (winter)", far_ice)):
        if "northern_line" in {area(*t) for t in seen}:
            fails.append("the far bank%s: reached the Northern Line over the river" % when)
        if "skull_lake_south" in {area(*t) for t in seen}:
            fails.append("the far bank%s: reached Skull Lake South" % when)
        if "river_and_swamp" in {area(*t) for t in seen}:
            fails.append("the far bank%s: reached River and Swamp" % when)
    for when, way in (("summer ford", sea["summer_ford"]), ("ice crossing", sea["ice_crossing"])):
        if "northern_line" not in {area(*t) for t in walk(landing, solid, ground, gate, way, cleared)}:
            fails.append("the river's %s does not join its two banks" % when)
    for k, v in w["landmarks"].items():
        r = reach_of(ground, v)
        if k == "upfalls" and not near(far, v, r):
            fails.append("the Upfalls are not reached from the landing in summer")
        elif area(int(v[0]), int(v[1])) == "skull_lake_north" and not near(far, v, r) and not near(far_ice, v, r):
            fails.append("far bank landmark not reached from the landing: %s" % k)

    # No forage or magic place shut in where nobody can stand beside it.
    with open(os.path.join(WORLD, "forage.json"), encoding="utf-8") as f:
        fo = json.load(f)
    for kind, places in list(fo["spots"].items()) + list(fo["magic"].items()):
        for p in places:
            x, y = p
            if all(solid.get((x + dx, y + dy), True) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                fails.append("%s at %s is shut in" % (kind, p))
    for f in fails:
        print("area walls FAILED:", f)
    if not fails:
        print("area walls: OK (%d tiles of wall; %d tiles reached from the station with the gate shut)"
              % (w.get("area_walls", {}).get("tiles", 0), len(shut_summer)))
    return 0 if not fails else 1


if __name__ == "__main__":
    sys.exit(main())
