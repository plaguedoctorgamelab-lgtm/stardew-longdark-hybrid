"""Region Development Spec, Stage 0: lines laid over the baked rings.

- The Old Fire Road: an old road from the station yard north along the west
  fence to the railway. Fallen trunks and brush lie across it; the ones on
  its first stretch are L6's job (trail_job_points "fire_road_first"), the
  rest wait for Hollowpine Woods ("fire_road_rest").
- The Northern Line's railbed: one tile of old ties across the north of the
  park and on over the far bank, with a cleared shoulder either side. It
  stops at the river: the trestle (N5) is built in Area 3.

Called by bake_region.py after ring three. Positions are tile coordinates.
"""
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
    R.extra["fire_road"] = {"tiles": len(road), "north": [int(pts[-1][0]), int(pts[-1][1])]}

    # --- the new sites: a spot (a landmark) and a clearing each --------------------------------------
    notice_tiles = []
    for sid, cfg in C.get("sites", {}).items():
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

    # --- wild roses beside the meadow trail (winter rose hips) -------------------------------------
    for t in C.get("meadow_bushes", {}).get("tiles", []):
        t = (int(t[0]), int(t[1]))
        if R.inside(*t) and R.ground[t[1]][t[0]] == "grass" and t not in R.objects and not _in_structure(R, t):
            R.objects[t] = "wild_rose"
            touched.add(t)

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
    xs = [t[0] for t in touched]
    ys = [t[1] for t in touched]
    if xs:
        R.mark_baked_rect(min(xs), min(ys), max(xs) + 1, max(ys) + 1)
