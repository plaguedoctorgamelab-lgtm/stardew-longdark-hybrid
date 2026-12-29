"""Region Development Spec, Stage 0: lines laid over the baked rings.

- The Old Fire Road: an old road from the station yard north along the west
  fence to the railway. Fallen trunks and brush lie across it; the ones on
  its first stretch are L6's job (trail_job_points "fire_road_first"), the
  rest wait for Hollowpine Woods ("fire_road_rest").
- The Northern Line's railbed: one tile of old ties across the north of the
  park and on over the far bank, with a cleared shoulder either side. It
  stops at the river: the trestle (N5) is built in Area 3.

- Hollowpine Woods (0.11.0): sites may stand a building (a structure row's
  footprint, its door on the site's spot); "roads" are whole old trails with
  brush across them to clear (trail_job_points "road_<id>"); the walls keep
  "gaps" open where a gate will stand (the Rail Gate, the Station Road gate).

Called by bake_region.py after ring three. Positions are tile coordinates.
"""
import json
import os

import bake_world as bw
from ring_two import disc, line_tiles

KEEP_GROUNDS = {"trail", "boards", "deep_water", "shallows", "lake", "rock", "cart_trail"}
CLEARABLE = ("tree_", "boulder", "thicket", "bush", "brush", "wild_rose")


def _in_structure(R, t):
    for s in R.structures:
        x0, y0 = s["pos"]
        w, h = s["size"]
        if x0 - 1 <= t[0] <= x0 + w and y0 - 1 <= t[1] <= y0 + h:
            return True
    return False


def _clearable(kind):
    return any(kind.startswith(c) for c in CLEARABLE) and kind not in ("tree_tamarack_find",)


def _set(R, t, ground, ring_one):
    x, y = t
    if R.ground[y][x] != ground:
        R.ground[y][x] = ground
        if ring_one(x, y):
            R.edits.append((x, y))


def _in_poly(x, y, poly):
    inside = False
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            inside = not inside
        j = i
    return inside


def _lay_area_walls(R, C, road, protected, touched, ring_one):
    """Rock along every border between the walled areas (tracker #167).

    A tile is wall when a tile of another walled area lies within
    half_width (plus a little noise, so the band wanders) of it: at least two
    tiles thick, so nothing slips through on a diagonal. The fire road and the
    notice posts are left alone; the fire road's gate shuts its cut.
    """
    cfg = C.get("area_walls")
    if not cfg:
        return
    # The six regions and their shapes, from their content table (O1).
    with open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "content", "park_regions.json"), encoding="utf-8") as f:
        areas = json.load(f)["rows"]
    walled = set(cfg["areas"])
    # Borders with the far bank, walled too: they run down the river, so it is
    # mostly shallows made deep, and nobody walks round the end of a wall.
    pairs = {frozenset(p) for p in cfg.get("far_pairs", [])}

    def walls_off(a, b):
        return a != b and ((a in walled and b in walled) or frozenset((a, b)) in pairs)

    polys = [(a["id"], a["shape"]) for a in areas]
    cache = {}

    def area(t):
        if t not in cache:
            cache[t] = ""
            for aid, poly in polys:
                if _in_poly(t[0] + 0.5, t[1] + 0.5, poly):
                    cache[t] = aid
                    break
        return cache[t]

    noise = bw.Noise(cfg["seed"], 9)
    hw, wob = cfg["half_width"], cfg["wobble"]
    reach = int(hw + wob) + 1
    # A gate's gap: one row of tiles kept open through the band (0.11.0).
    gaps = {}
    for gp in cfg.get("gaps", []):
        for t in gp["tiles"]:
            gaps[(int(t[0]), int(t[1]))] = gp["ground"]
    keep = set(road) | set(protected) | set(gaps)
    cand = set()
    for aid, poly in polys:
        if aid not in walled and not any(aid in p for p in pairs):
            continue
        for i in range(len(poly)):
            (ax, ay), (bx, by) = poly[i], poly[(i + 1) % len(poly)]
            n = int(max(abs(bx - ax), abs(by - ay)) * 2) + 1
            for k in range(n + 1):
                px, py = ax + (bx - ax) * k / n, ay + (by - ay) * k / n
                for t in disc(px, py, reach + 1):
                    cand.add(t)
    walls = []
    for t in sorted(cand):
        if not R.inside(*t) or t in keep or _in_structure(R, t):
            continue
        a = area(t)
        if a not in walled and not any(a in p for p in pairs):
            continue
        r = hw + wob * noise.at(t[0], t[1])
        ri = int(r) + 1
        wall = False
        for dy in range(-ri, ri + 1):
            for dx in range(-ri, ri + 1):
                if dx * dx + dy * dy > r * r:
                    continue
                b = area((t[0] + dx, t[1] + dy))
                if walls_off(a, b):
                    wall = True
                    break
            if wall:
                break
        if not wall:
            continue
        g = R.ground[t[1]][t[0]]
        if g in ("deep_water", "lake", "rock"):
            continue
        R.objects.pop(t, None)
        _set(R, t, "deep_water" if g == "shallows" else "rock", ring_one)
        touched.add(t)
        walls.append(t)
    # The noise can leave a pocket of open ground shut inside the band: fill
    # it, or forage (a lodestone beside rock) lands where no one can stand.
    wallset = set(walls)

    def open_tile(t):
        return R.inside(*t) and t not in wallset and not R.solid[t[1]][t[0]] \
            and R.ground[t[1]][t[0]] not in bw.SOLID_GROUNDS

    seen = set()
    for t in sorted(cand):
        if t in seen or not open_tile(t):
            continue
        comp, q, escapes = [t], [t], False
        seen.add(t)
        while q:
            x, y = q.pop()
            for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                u = (x + d[0], y + d[1])
                if u in seen or not open_tile(u):
                    continue
                if u not in cand:
                    escapes = True
                    continue
                seen.add(u)
                comp.append(u)
                q.append(u)
        if escapes or any(u in keep for u in comp):
            continue
        for u in comp:
            R.objects.pop(u, None)
            g = R.ground[u[1]][u[0]]
            _set(R, u, "deep_water" if g == "shallows" else "rock", ring_one)
            touched.add(u)
            walls.append(u)
    for t, gr in gaps.items():
        if R.inside(*t):
            R.objects.pop(t, None)
            _set(R, t, gr, ring_one)
            touched.add(t)
    R.extra["area_walls"] = {"tiles": len(walls), "gaps": sorted([list(t) for t in gaps])}
    R.wall_tiles = set(walls)


def _lay_sites(R, cfgs, touched, ring_one):
    """A spot (a landmark), a clearing and a notice post for each site.
    Returns the notice posts' tiles."""
    pts_out = R.extra.setdefault("trail_job_points", {})
    notice_tiles = []
    with open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "content", "structures.json"),
              encoding="utf-8") as f:
        structures = {r["id"]: r for r in json.load(f)["rows"]}
    for sid, cfg in cfgs.items():
        if sid == "note":
            continue
        cx, cy = cfg["c"]
        for t in disc(cx + 0.5, cy + 0.5, cfg.get("clear", 5)):
            if not R.inside(*t) or _in_structure(R, t):
                continue
            g = R.ground[t[1]][t[0]]
            if g in KEEP_GROUNDS or g == "railbed":
                continue
            k = R.objects.get(t, "")
            if k and _clearable(k):
                R.objects.pop(t)
            if g in ("forest_floor", "tall_grass"):
                _set(R, t, "grass", ring_one)
            touched.add(t)
        pts_out["site_" + sid] = [cx, cy]
        R.landmarks[sid] = [cx + 0.5, cy + 0.5]
        if "structure" in cfg:
            # A building, as ring three stands them: its door on the spot.
            row = structures[cfg["structure"]]
            fw, fh = row["footprint"]
            door = row["door"]
            x0, y0 = cx - door[0], cy - door[1]
            for yy in range(y0, y0 + fh):
                for xx in range(x0, x0 + fw):
                    R.objects.pop((xx, yy), None)
                    if R.ground[yy][xx] in ("forest_floor", "tall_grass", "railbed"):
                        _set(R, (xx, yy), "grass", ring_one)
                    touched.add((xx, yy))
            R.structures.append({"id": cfg["structure"], "pos": [x0, y0], "size": [fw, fh], "door": [x0 + door[0], y0 + door[1]]})
            for xx in range(cx - 1, cx + 2):
                R.objects.pop((xx, cy + 1), None)
        # The site's notice post: up and to the left of the spot, on the
        # nearest dry, open tile (never in the water).
        best = None
        for r in range(0, 5):
            for dy in range(-r, r + 1):
                for dx in range(-r, r + 1):
                    t = (cx - 3 + dx, cy - 2 + dy)
                    if best is None and R.inside(*t) and R.ground[t[1]][t[0]] in ("grass", "forest_floor", "trail") \
                            and not _in_structure(R, t) and (R.objects.get(t, "") == "" or _clearable(R.objects[t])):
                        best = t
            if best is not None:
                break
        R.objects.pop(best, None)
        notice_tiles.append(best)
        pts_out["notice_" + sid] = [best[0], best[1]]
    return notice_tiles


def _lay_site_trails(R, stc, protected, touched, ring_one):
    """Old trails to sites, with gaps to dig (tracker #165)."""
    for sid, cfg in stc.items():
        if not isinstance(cfg, dict):
            continue
        spts = bw.resample(bw.catmull_rom([tuple(p) for p in cfg["points"]]), 0.5)
        skip = set()
        gaps = []
        for (a, b) in cfg.get("wet", []):
            skip.update(range(int(a * len(spts)), int(b * len(spts))))
        for (a, b) in cfg.get("gaps", []):
            i0, i1 = int(a * len(spts)), int(b * len(spts))
            skip.update(range(i0, i1))
            gaps.append([[int(spts[i0][0]), int(spts[i0][1])], [int(spts[i1][0]), int(spts[i1][1])]])
        laid = 0
        for i, (px, py) in enumerate(spts):
            if i in skip:
                continue
            for t in disc(px, py, stc.get("radius", 0.9)):
                if not R.inside(*t) or _in_structure(R, t) or t in protected:
                    continue
                if R.ground[t[1]][t[0]] in ("deep_water", "shallows", "lake", "rock", "railbed"):
                    continue
                k = R.objects.get(t, "")
                if k and not _clearable(k):
                    continue
                R.objects.pop(t, None)
                _set(R, t, "trail", ring_one)
                touched.add(t)
                laid += 1
        R.extra.setdefault("site_trails", {})[sid] = {"tiles": laid, "gaps": gaps}
        # Wet stretches: left as they are now, and laid with boards in play,
        # one job spot each (<wet_name>_0 and on).
        for n, (a, b) in enumerate(cfg.get("wet", [])):
            wet = set()
            for (px, py) in spts[int(a * len(spts)):int(b * len(spts))]:
                wet.update(t for t in disc(px, py, stc.get("radius", 0.9)) if R.ground[t[1]][t[0]] != "trail")
            for t in wet:
                if _clearable(R.objects.get(t, "")):
                    R.objects.pop(t)
            touched |= wet
            R.extra["%s_%d" % (cfg["wet_name"], n)] = [[x, y, "boards"] for x, y in sorted(wet)]


def _lay_roads(R, rds, protected, touched, ring_one):
    """Old roads, whole but with brush across them to clear (0.11.0)."""
    pts_out = R.extra.setdefault("trail_job_points", {})
    for rid, cfg in rds.items():
        if not isinstance(cfg, dict):
            continue
        rpts = bw.resample(bw.catmull_rom([tuple(p) for p in cfg["points"]]), 0.5)
        laid = 0
        for (px, py) in rpts:
            for t in disc(px, py, cfg.get("radius", 0.9)):
                if not R.inside(*t) or _in_structure(R, t) or t in protected:
                    continue
                if R.ground[t[1]][t[0]] in ("deep_water", "shallows", "lake", "rock", "railbed"):
                    continue
                k = R.objects.get(t, "")
                if k and not _clearable(k):
                    continue
                R.objects.pop(t, None)
                _set(R, t, "trail", ring_one)
                touched.add(t)
                laid += 1
        brush = []
        for frac in cfg.get("brush", []):
            i = min(len(rpts) - 1, int(frac * len(rpts)))
            px, py = rpts[i]
            for t in disc(px, py, cfg.get("radius", 0.9) + 0.6):
                if R.inside(*t) and R.ground[t[1]][t[0]] == "trail" and t not in R.objects and not _in_structure(R, t):
                    R.objects[t] = "brush"
                    touched.add(t)
                    brush.append(list(t))
        pts_out["road_" + rid] = brush
        R.extra.setdefault("roads", {})[rid] = {"tiles": laid, "brush": len(brush)}


def _settle(R, otypes, notice_tiles, touched, ring_one):
    """What a change to the land needs after it: ring one's list, which tiles
    are solid, and which chunks to bake."""
    # Ring one keeps a list of every tile changed there (its check allows only those).
    listed = set(R.edits)
    for t in sorted(touched):
        if ring_one(*t) and t not in listed:
            R.edits.append(t)
            listed.add(t)

    # --- solidity, for every tile touched ---------------------------------------------------------
    for t in touched:
        x, y = t
        R.solid[y][x] = R.ground[y][x] in bw.SOLID_GROUNDS
    for t in list(touched):
        kind = R.objects.get(t)
        if kind is None:
            continue
        ot = otypes[kind]
        if ot["solid"]:
            w, h = ot["size"]
            for yy in range(t[1], t[1] + h):
                for xx in range(t[0], t[0] + w):
                    if R.inside(xx, yy):
                        R.solid[yy][xx] = True
    # A notice post is solid, so nothing else (forage) lands on it.
    for (x, y) in notice_tiles:
        R.solid[y][x] = True
    # The walls reach the park's far edges: mark only the chunks they touch,
    # not the box round them (that would bake empty rock chunks).
    walls = getattr(R, "wall_tiles", set())
    xs = [t[0] for t in touched if t not in walls]
    ys = [t[1] for t in touched if t not in walls]
    if xs:
        R.mark_baked_rect(min(xs), min(ys), max(xs) + 1, max(ys) + 1)
    for (x, y) in walls:
        R.mark_baked_rect(x, y, x + 1, y + 1)


def bake(R, G, otypes, r1_rect):
    C = G.get("lines")
    if not C:
        return
    rx0, ry0, rx1, ry1 = r1_rect

    def ring_one(x, y):
        return rx0 <= x < rx1 and ry0 <= y < ry1

    touched = set()
    pts_out = R.extra.setdefault("trail_job_points", {})

    # --- the railbed ---------------------------------------------------------------------------
    ra = C["railway"]
    rail = []
    for part in ra["parts"]:
        pts = bw.resample(bw.catmull_rom([tuple(p) for p in part]), 0.5)
        for (px, py) in pts:
            for t in disc(px, py, ra["shoulder"]):
                if not R.inside(*t) or _in_structure(R, t):
                    continue
                k = R.objects.get(t, "")
                if k and _clearable(k):
                    R.objects.pop(t)
                    touched.add(t)
        for t in line_tiles(pts):
            if not R.inside(*t) or _in_structure(R, t):
                continue
            if R.ground[t[1]][t[0]] in KEEP_GROUNDS:
                continue
            k = R.objects.get(t, "")
            if k and not _clearable(k):
                continue
            R.objects.pop(t, None)
            _set(R, t, "railbed", ring_one)
            touched.add(t)
            rail.append(list(t))
    R.extra["railbed"] = {"tiles": len(rail), "west": rail[0] if rail else None, "east": rail[-1] if rail else None}

    # --- the Old Fire Road ----------------------------------------------------------------------
    fr = C["fire_road"]
    pts = bw.resample(bw.catmull_rom([tuple(p) for p in fr["points"]]), 0.5)
    road = []
    for (px, py) in pts:
        for t in disc(px, py, fr["radius"]):
            if not R.inside(*t) or _in_structure(R, t):
                continue
            g = R.ground[t[1]][t[0]]
            # The road cuts through rock: the ridge north of the gate is
            # solid rock right across the park (tracker #164).
            if g in ("deep_water", "lake", "railbed"):
                continue
            k = R.objects.get(t, "")
            if k and not _clearable(k):
                continue
            R.objects.pop(t, None)
            if g != "shallows":
                _set(R, t, "trail", ring_one)
            touched.add(t)
            if t not in road:
                road.append(t)

    def trunk_at(frac):
        i = min(len(pts) - 1, int(frac * len(pts)))
        px, py = pts[i]
        tx, ty = int(px) - 1, int(py)
        for xx in range(tx, tx + 3):
            R.objects.pop((xx, ty), None)
            touched.add((xx, ty))
        R.objects[(tx, ty)] = "fallen_trunk"
        out = [[tx, ty]]
        # Brush beside it, so the whole width is blocked.
        for step in (-1, 1):
            x = tx - 1 if step < 0 else tx + 3
            while R.ground[ty][x] == "trail" and (x, ty) not in R.objects:
                R.objects[(x, ty)] = "brush"
                touched.add((x, ty))
                out.append([x, ty])
                x += step
        return out

    def brush_at(frac):
        i = min(len(pts) - 1, int(frac * len(pts)))
        px, py = pts[i]
        out = []
        for t in disc(px, py, fr["radius"] + 0.2):
            if R.inside(*t) and R.ground[t[1]][t[0]] == "trail" and t not in R.objects:
                R.objects[t] = "brush"
                touched.add(t)
                out.append(list(t))
        return out

    first, rest = [], []
    for f in fr["trunks_first"]:
        first += trunk_at(f)
    for f in fr["brush_first"]:
        first += brush_at(f)
    for f in fr["trunks_rest"]:
        rest += trunk_at(f)
    pts_out["fire_road_first"] = first
    pts_out["fire_road_rest"] = rest
    gate = min(pts, key=lambda p: abs(p[1] - fr["gate_y"]))
    pts_out["fire_road_gate"] = [int(gate[0]), int(gate[1])]
    R.landmarks["fire_road_gate"] = [int(gate[0]) + 0.5, int(gate[1]) + 0.5]
    R.extra["fire_road"] = {"tiles": len(road), "north": [int(pts[-1][0]), int(pts[-1][1])]}

    notice_tiles = _lay_sites(R, C.get("sites", {}), touched, ring_one)

    # --- Site Jobs Rework (0.11.3): gravel along the rails, the Halt's platform and railcar -------
    # Tracker #171: a gravel bed each side of the railbed, all along the line:
    # two tiles above the track and two below (Mark, 16 Dec).
    rail_tiles = {tuple(t) for t in rail}
    for (x, y) in sorted(rail_tiles):
        for d in [(dx, dy) for dy in range(-2, 3) for dx in range(-2, 3) if (dx, dy) != (0, 0)]:
            t = (x + d[0], y + d[1])
            if t in rail_tiles or not R.inside(*t) or _in_structure(R, t):
                continue
            if R.ground[t[1]][t[0]] not in ("forest_floor", "tall_grass", "grass"):
                continue
            k = R.objects.get(t, "")
            if k and not _clearable(k):
                continue
            R.objects.pop(t, None)
            _set(R, t, "gravel", ring_one)
            touched.add(t)
    halt = next((s for s in R.structures if s["id"] == "hollowpine_halt"), None)
    if halt is not None and rail_tiles:
        x0, y0 = halt["pos"]
        w, h = halt["size"]
        # The platform: boards from the building's back wall up to the rails.
        for xx in range(x0 - 3, x0 + w + 3):
            col = [t for t in rail_tiles if t[0] == xx and t[1] < y0]
            if not col:
                continue
            top = max(t[1] for t in col)
            for yy in range(top + 1, y0):
                t = (xx, yy)
                if R.ground[yy][xx] in ("deep_water", "lake", "rock"):
                    continue
                R.objects.pop(t, None)
                _set(R, t, "boards", ring_one)
                touched.add(t)
        # The railcar stands on the rails beside the platform's east end.
        cx = x0 + w + 2
        best = min(rail_tiles, key=lambda t: (t[0] - cx) ** 2 + (t[1] - y0) ** 2)
        pts_out["railcar"] = [best[0], best[1]]

    # --- wild roses beside the meadow trail (winter rose hips) -------------------------------------
    for t in C.get("meadow_bushes", {}).get("tiles", []):
        t = (int(t[0]), int(t[1]))
        if R.inside(*t) and R.ground[t[1]][t[0]] == "grass" and t not in R.objects and not _in_structure(R, t):
            R.objects[t] = "wild_rose"
            touched.add(t)

    protected = set(tuple(t) for t in notice_tiles)
    _lay_site_trails(R, C.get("site_trails", {}), protected, touched, ring_one)
    _lay_roads(R, C.get("roads", {}), protected, touched, ring_one)

    # --- walls between areas (tracker #167) -------------------------------------------------------
    _lay_area_walls(R, C, road, protected, touched, ring_one)

    _settle(R, otypes, notice_tiles, touched, ring_one)


def bake_later(R, cfg, otypes, r1_rect):
    """The land of a region built after games began (M3 piece 2): laid over the
    finished bake and its forage, so nothing in the other regions moves.
    pools: water in an ellipse, with a rock face round its far side. ridges:
    rock along a line, never over the railway; keep_x leaves a way through (a
    creek, closed by a job spot in the game). heaps: an object on named tiles.
    crossings: a gap over water, laid once its spot in the game is built. One
    with a path is water let down: a trail on those rows, and mud either side.
    deepen: a creek made too deep to wade, in a box of tiles.
    rejoins: a trail that cuts the railway, laid as rails the same way.
    landings: named pairs of points the game reads (a ferry's two banks).
    sites, site_trails and roads are as in bake(). Returns the tiles touched."""
    rx0, ry0, rx1, ry1 = r1_rect

    def ring_one(x, y):
        return rx0 <= x < rx1 and ry0 <= y < ry1

    touched = set()
    pts_out = R.extra.setdefault("trail_job_points", {})
    noise = bw.Noise(cfg["seed"], 5)

    def lay(t, ground):
        if not R.inside(*t) or _in_structure(R, t):
            return
        if R.ground[t[1]][t[0]] in ("railbed", "gravel", "boards", "deep_water"):
            return
        k = R.objects.get(t, "")
        if k and not _clearable(k):
            return
        R.objects.pop(t, None)
        _set(R, t, ground, ring_one)
        touched.add(t)

    for pool in cfg.get("pools", []):
        cx, cy = pool["c"]
        rx, ry, face = pool["rx"], pool["ry"], pool["face"]
        for t in disc(cx, cy, max(rx, ry) + face + 2):
            dx, dy = t[0] + 0.5 - cx, t[1] + 0.5 - cy
            d = (dx * dx / (rx * rx) + dy * dy / (ry * ry)) ** 0.5
            out = (d - 1.0) * min(rx, ry)      # tiles past the water's edge
            if out <= 0:
                lay(t, "shallows" if out > -1.5 and dy > 0 else "deep_water")
            elif out <= face + noise.at(*t) and dy <= pool["open_from"]:
                lay(t, "rock")
    for deep in cfg.get("deepen", []):
        for y in range(deep["y"][0], deep["y"][1] + 1):
            for x in range(deep["x"][0], deep["x"][1] + 1):
                if R.ground[y][x] == "shallows":
                    lay((x, y), "deep_water")
    for ridge in cfg.get("ridges", []):
        for (px, py) in bw.resample(bw.catmull_rom([tuple(p) for p in ridge["points"]]), 0.5):
            for t in disc(px, py, ridge["radius"] + ridge["wobble"] * noise.at(int(px), int(py))):
                if not any(a <= t[0] <= b for a, b in [ridge.get("keep_x", (1, 0))]):
                    lay(t, "rock")
    for lid, (x, y) in cfg.get("landmarks", {}).items():
        # Only a mark on the map: the place itself is built with its region.
        R.landmarks[lid] = [x + 0.5, y + 0.5]
    notice_tiles = _lay_sites(R, cfg.get("sites", {}), touched, ring_one)
    protected = set(tuple(t) for t in notice_tiles)
    _lay_site_trails(R, cfg.get("site_trails", {}), protected, touched, ring_one)
    _lay_roads(R, cfg.get("roads", {}), protected, touched, ring_one)
    for name, h in cfg.get("heaps", {}).items():
        for t in h["tiles"]:
            R.objects[tuple(t)] = h["object"]
            touched.add(tuple(t))
        pts_out[name] = [list(t) for t in h["tiles"]]
    for name, c in cfg.get("crossings", {}).items():
        # A gap to be bridged in play: [x, y, what it's laid with]. Its banks
        # are cleared now, so the deck meets the line.
        gap = []
        if "path" in c:
            # Water let down in play: a trail comes up out of it, and mud.
            for y in range(c["y"][0], c["y"][1] + 1):
                for x in range(c["x"][0], c["x"][1] + 1):
                    if R.ground[y][x] == "deep_water":
                        gap.append([x, y, "trail" if c["path"][0] <= y <= c["path"][1] else c["mud"]])
            R.extra[name] = gap
            continue
        for y in range(c["y"][0], c["y"][1] + 1):
            for x in range(c["x"][0], c["x"][1] + 1):
                if R.ground[y][x] not in ("deep_water", "shallows"):
                    lay((x, y), "gravel")
                gap.append([x, y, "railbed" if y == c.get("rail") else "boards"])
        R.extra[name] = gap
    for name, c in cfg.get("rejoins", {}).items():
        (ax, ay), (bx, by) = c["from"], c["to"]
        gap = []
        for x in range(ax, bx + 1):
            rail = round(ay + (by - ay) * (x - ax) / (bx - ax))
            for y in range(rail - 2, rail + 3):
                if y == rail or R.ground[y][x] == "trail":
                    gap.append([x, y, "railbed" if y == rail else "gravel"])
        R.extra[name] = gap
    for name, ends in cfg.get("landings", {}).items():
        R.extra[name] = ends
        for (x, y) in ends:
            for t in disc(x + 0.5, y + 0.5, 1.6):
                if R.ground[t[1]][t[0]] in ("grass", "forest_floor", "tall_grass"):
                    lay(t, "trail")
    _settle(R, otypes, notice_tiles, touched, ring_one)
    return touched | protected


# --- the railway rework (0.11.93) -----------------------------------------------------------------

def _smooth(t):
    return t * t * (3.0 - 2.0 * t)


def rail_line(ra):
    """The railway's pieces, west to east: [first x, end x, the middle's row
    at the first, and at the end]. Each part is level from its start but for
    the places it curves, up (-1) or down (1)."""
    out = []
    for part in ra["parts"]:
        x, mid = part["from"], part["mid"]
        for cx, way in part["curves"]:
            if cx > x:
                out.append([x, cx, mid, mid])
            x, was = cx + ra["curve_long"], mid
            mid += way * ra["curve_rise"]
            out.append([cx, x, was, mid])
        if part["to"] > x:
            out.append([x, part["to"], mid, mid])
    return out


def rail_rows(line):
    """The rows under the track at each column: [first, last]. The rails lie
    0.45 of a tile either side of the middle."""
    out = {}
    for x0, x1, m0, m1 in line:
        for x in range(x0, x1):
            ends = [m0 + (m1 - m0) * _smooth((x + d - x0) / float(x1 - x0)) for d in (0, 1)]
            out[x] = [int(min(ends) - 0.55), int(max(ends) + 0.55 - 0.0001)]
    return out


def move_rails(R, ra, otypes, r1_rect):
    """Lays the railway where it runs now, over the finished bake (its old bed
    was baked first, so no tree, forage or trail anywhere else moves): the old
    bed goes back to the ground beside it, the track is two tiles tall on
    gravel with one tile of it either side, a trail that came to the old bed
    is carried on to the new one, and the gate's gap in the rock moves with it.
    Returns the tiles touched."""
    rx0, ry0, rx1, ry1 = r1_rect

    def ring_one(x, y):
        return rx0 <= x < rx1 and ry0 <= y < ry1

    line = rail_line(ra)
    rows = rail_rows(line)
    touched = set()
    old = {}
    for y in range(ra["within"][0], ra["within"][1]):
        for x in range(R.W):
            if R.ground[y][x] in ("railbed", "gravel"):
                old.setdefault(x, []).append(y)

    def lay(t, ground):
        R.objects.pop(t, None)
        _set(R, t, ground, ring_one)
        touched.add(t)

    # Older saves were made on the old bed: its first and last row, column by
    # column, from "from" (SaveSystem's step to version 10 reads it).
    a, b = min(old), max(old)
    R.extra["rail_was"] = {"from": a, "rows": [[min(old[x]), max(old[x])] if x in old else [] for x in range(a, b + 1)]}
    # The old bed: whatever lies just outside it, and rock at the gate.
    for x, ys in old.items():
        top, low = min(ys), max(ys)
        for y in ys:
            if R.objects.get((x, y)) == "rockfall":
                continue        # it lies across the new line too
            near = R.ground[top - 1][x] if y - top <= low - y else R.ground[low + 1][x]
            lay((x, y), near if near in ("grass", "tall_grass", "forest_floor", "rock") else "forest_floor")
    for (x0, y0, x1, y1) in ra["rock"]:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                lay((x, y), "rock")
    # The track, and its gravel.
    gaps = [range(a, b + 1) for a, b in ra["cut"]]
    for x, (first, last) in rows.items():
        for y in range(first - 1, last + 2):
            t = (x, y)
            if _in_structure(R, t):
                R.problems.append("the railway runs into a building at %d, %d" % t)
                continue
            on = first <= y <= last
            g = R.ground[y][x]
            if g == "trail" and not on or g == "boards" and not on or g in ("deep_water", "shallows", "lake"):
                continue
            if g == "rock" and not on and R.objects.get(t) != "rockfall":
                continue
            if g == "trail" and any(x in c for c in gaps):
                continue
            k = R.objects.get(t, "")
            if k and not _clearable(k) and k != "rockfall":
                R.problems.append("a %s stands on the railway at %d, %d" % ((k,) + t))
            if k == "rockfall":
                _set(R, t, "railbed" if on else "gravel", ring_one)
                touched.add(t)
                continue
            lay(t, "railbed" if on and not any(x in c for c in gaps) else "gravel")
    # The trails that came to the old bed.
    for x, ys in old.items():
        if x not in rows:
            continue
        top, low = min(ys), max(ys)
        for way, edge, to in ((1, top, rows[x][0] - 1), (-1, low, rows[x][1] + 1)):
            on = [y for y in range(edge - 2 * way, to, way) if R.ground[y][x] == "trail"]
            for y in range(on[-1] + way if on else to, to, way):
                if R.ground[y][x] in ("forest_floor", "grass", "tall_grass") and not _in_structure(R, (x, y)):
                    lay((x, y), "trail")
    # What the game reads.
    R.extra["rail_line"] = line
    R.extra["rail_rows"] = {"from": min(rows), "rows": [list(rows[x]) if x in rows else [] for x in range(min(rows), max(rows) + 1)]}
    R.extra["railbed"] = {"tiles": sum(b - a + 1 for a, b in rows.values()), "west": [line[0][0], line[0][2]], "east": [line[-1][1], line[-1][3]]}
    x, _y = R.extra["trail_job_points"]["railcar"]
    R.extra["trail_job_points"]["railcar"] = [x, rows[x][1]]
    for name, c in ra["crossings"].items():
        gap = []
        for x in range(c["x"][0], c["x"][1] + 1):
            first, last = rows.get(x, c.get("rail"))
            for y in range(first - 1, last + 2):
                on = first <= y <= last
                if R.ground[y][x] in ("forest_floor", "grass", "tall_grass") and c["beside"] == "boards":
                    lay((x, y), "gravel")      # the banks, so the deck meets the line
                if on or c["beside"] == "boards" or R.ground[y][x] == "trail":
                    gap.append([x, y, "railbed" if on else c["beside"]])
        R.extra[name] = gap
    _settle(R, otypes, [], touched, ring_one)
    return touched
