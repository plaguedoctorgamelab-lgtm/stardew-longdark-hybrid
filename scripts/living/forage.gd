class_name Forage
extends RefCounted
## What the forest offers to gather. Ordinary ground forage grows at spots
## fixed when the land was baked (data/world/forage.json); each season the
## save's seed activates a share of them, each morning a free active spot may
## grow its forage, and what is not picked lasts a few days. Berries, rose hips
## and pine resin are picked from bushes and pines. The magical ingredients
## have about ten possible places each, of which a save uses a few.
##
## Nothing is stored about forage that was never picked: whether a spot holds
## something on a day is worked out from the seed, so the whole built world is
## tracked without a daily pass over it. Only picks, digs and wet days are saved.

signal changed

## A patch's mushrooms were picked, one after another: the world shows them come up.
signal patch_picked(tile: Vector2i, n: int)

const SEASONS: Array[String] = ["spring", "summer", "autumn", "winter"]
const PATCH_PICTURES := 5   # obj_mushroom_patch_1 to _5

# O3b b4: the ranger's side of this system reaches the game through g.
var _s: WeakRef
## The game, held weakly as Park and Vehicles hold it, so it can be freed.
var g: GameSession:
	get:
		return null if _s == null else _s.get_ref()
var content: ContentDB
var tuning: Tuning
var world: WorldData
var seed_value: int = 0

var spots: Dictionary = {}          # tile -> ground forage id (fixed by the bake)
var by_chunk: Dictionary = {}       # chunk -> Array of spot tiles
var magic_places: Dictionary = {}   # forage id -> Array[Vector2i], every baked place
var magic_used: Dictionary = {}     # tile -> forage id: this save's places
var object_rows: Dictionary = {}    # object kind -> Array of forage rows picked from it

var picked: Dictionary = {}         # tile -> absolute day last picked (ground and magic)
var obj_picked: Dictionary = {}     # tile -> {forage id: absolute day} (bushes and pines)
var dug: Dictionary = {}            # tile -> true: a buried ingredient dug up for good
var wet_days: Dictionary = {}       # absolute day -> true: it rained that day
var patch_left: Dictionary = {}     # tile -> [mushrooms left, the day the patch grew]: one picked with a full pack
var rain_up: Dictionary = {}        # tile -> the morning a patch came up by the ranger's trail, after rain
var _rain_noted: int = -1           # the day the first patch after rain was pointed out

static var _baked: Dictionary = {}  # world dir -> parsed forage.json


func _init(c: ContentDB, t: Tuning, w: WorldData, session: GameSession = null) -> void:
	_s = null if session == null else weakref(session)
	content = c
	tuning = t
	world = w
	_load_baked()
	for r: Dictionary in content.rows("forage"):
		if str(r.get("source", "ground")) == "object":
			for kind: String in r["objects"]:
				if not object_rows.has(kind):
					object_rows[kind] = []
				(object_rows[kind] as Array).append(r)


func _load_baked() -> void:
	var dir := world._dir
	if not _baked.has(dir):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir + "forage.json"))
		_baked[dir] = parsed if typeof(parsed) == TYPE_DICTIONARY else {"spots": {}, "magic": {}}
	var data: Dictionary = _baked[dir]
	spots.clear()
	by_chunk.clear()
	for id: String in data.get("spots", {}):
		if not content.has("forage", id):
			continue
		for p: Array in data["spots"][id]:
			var t := Vector2i(int(p[0]), int(p[1]))
			if spots.has(t):
				continue
			spots[t] = id
			var c := world.chunk_of(t)
			if not by_chunk.has(c):
				by_chunk[c] = []
			(by_chunk[c] as Array).append(t)
	magic_places.clear()
	for id: String in data.get("magic", {}):
		var list: Array[Vector2i] = []
		for p: Array in data["magic"][id]:
			list.append(Vector2i(int(p[0]), int(p[1])))
		magic_places[id] = list


## A new save: draws which of each ingredient's places this save uses.
func start(new_seed: int) -> void:
	seed_value = new_seed
	picked.clear()
	obj_picked.clear()
	dug.clear()
	wet_days.clear()
	patch_left.clear()
	rain_up.clear()
	_rain_noted = -1
	_choose_magic()
	changed.emit()


func _choose_magic() -> void:
	magic_used.clear()
	var n := tuning.integer("magic.places_per_save")
	for id: String in magic_places:
		var list: Array = (magic_places[id] as Array).duplicate()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([seed_value, "magic", id])
		for i in range(list.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp: Variant = list[i]
			list[i] = list[j]
			list[j] = tmp
		for i in mini(n, list.size()):
			magic_used[list[i]] = id


# --- days and seasons -----------------------------------------------------------

func _dps() -> int:
	return tuning.integer("time.days_per_season")


func season_of(day: int) -> String:
	return SEASONS[(day / _dps()) % 4]


func in_season(r: Dictionary, day: int) -> bool:
	var s := season_of(day)
	if not (r["seasons"] as Array).has(s):
		return false
	var limits: Dictionary = r.get("season_days", {})
	if limits.has(s):
		var d := day % _dps() + 1
		return d >= int(limits[s][0]) and d <= int(limits[s][1])
	return true


func _roll(parts: Array) -> float:
	return float(posmod(hash(parts), 1000000)) / 1000000.0


# --- ground forage ----------------------------------------------------------------

## Whether a spot is one of this season's active spots in this save.
func is_active(t: Vector2i, day: int) -> bool:
	if not spots.has(t):
		return false
	var r := content.row("forage", spots[t])
	if bool(r.get("off_trail", false)) and world.ground_at(t) == "trail":
		return false
	var roll := _season_roll(t, day)
	if roll >= float(r["active_share"]) or not _by_a_tree(t, int(r.get("tree_tiles", 0))):
		return false
	# Loose stones keep their distance: of two close by, one shows.
	var apart := int(r.get("apart_tiles", 0))
	for dy in range(-apart, apart + 1):
		for dx in range(-apart, apart + 1):
			var o := t + Vector2i(dx, dy)
			if o != t and spots.get(o, "") == spots[t] and _season_roll(o, day) < roll:
				return false
	return true


## Whether a tree stands within so many tiles (0: it needn't).
func _by_a_tree(t: Vector2i, tiles: int) -> bool:
	for dy in range(-tiles, tiles + 1):
		for dx in range(-tiles, tiles + 1):
			if world.object_at(t + Vector2i(dx, dy)).begins_with("tree"):
				return true
	return tiles == 0


func _season_roll(t: Vector2i, day: int) -> float:
	return _roll([seed_value, "active", t.x, t.y, day / _dps()])


## Whether new forage grew at the spot on that morning.
func grew_on(t: Vector2i, day: int) -> bool:
	if rain_patch_on(t, day):
		return true
	if not is_active(t, day):
		return false
	var r := content.row("forage", spots[t])
	var ok := in_season(r, day)
	if not ok and r.has("after_weather"):
		ok = wet_days.has(day - 1) and (r.get("rain_seasons", SEASONS) as Array).has(season_of(day))
	if not ok:
		return false
	var chance := float(r["chance"]) * float((r.get("season_chance", {}) as Dictionary).get(season_of(day), 1.0))
	return _roll([seed_value, "grow", t.x, t.y, day]) < chance


## Whether a patch came up here that morning because it had rained and the
## ranger's own trail ran near (Mark, 29 Dec).
func rain_patch_on(t: Vector2i, day: int) -> bool:
	return int(rain_up.get(t, -1)) == day


## The morning after rain: patches come up by the ranger's trails, settled
## then, so digging later in the day neither brings one nor takes one away.
func _raise_rain_patches(day: int) -> void:
	for t: Vector2i in rain_up.keys():
		if int(rain_up[t]) <= day - tuning.integer("forage.lasts_days"):
			rain_up.erase(t)
	if g == null or g.land.dug.is_empty():
		return
	for t: Vector2i in spots:
		if _rain_raises(t, day):
			rain_up[t] = day


func _rain_raises(t: Vector2i, day: int) -> bool:
	var r := content.row("forage", spots[t])
	if not r.has("patch") or not (r["rain_seasons"] as Array).has(season_of(day)) or not _by_a_tree(t, int(r["tree_tiles"])):
		return false
	if _roll([seed_value, "rain", t.x, t.y, day]) >= tuning.num("forage.rain_trail_chance"):
		return false
	var near := tuning.integer("forage.rain_trail_tiles")
	for dy in range(-near, near + 1):
		for dx in range(-near, near + 1):
			if g.land.dug.has(t + Vector2i(dx, dy)):
				return true
	return false


## How many there are to pick at a spot: one, or a patch.
func count_at(t: Vector2i, today: int) -> int:
	var patch: Array = content.row("forage", spots[t]).get("patch", [])
	if patch.is_empty():
		return 1
	var grew := grown_day(t, today)
	if patch_left.has(t) and int(patch_left[t][1]) == grew:
		return int(patch_left[t][0])
	return int(patch[0]) + posmod(hash([seed_value, "patch", t.x, t.y, grew]), int(patch[1]) - int(patch[0]) + 1)


## The picture of what is at a spot now.
func picture_at(t: Vector2i, today: int) -> String:
	var r := content.row("forage", spots[t])
	return "obj_mushroom_patch_%d" % mini(count_at(t, today), PATCH_PICTURES) if r.has("patch") else str(r["sprite"])


## The morning the forage now at the spot grew, or -1 if the spot is empty.
func grown_day(t: Vector2i, today: int) -> int:
	var lasts := tuning.integer("forage.lasts_days")
	for d in range(today, today - lasts, -1):
		if grew_on(t, d):
			return d if d > int(picked.get(t, -1000000)) else -1
	return -1


func has_ground(t: Vector2i, today: int) -> bool:
	return spots.has(t) and grown_day(t, today) >= 0


# --- magical ingredients ---------------------------------------------------------

func magic_at(t: Vector2i) -> String:
	return str(magic_used.get(t, ""))


## Whether a magical ingredient is at its place now. ctx: {night, weather}.
## regrow_mult shortens (or lengthens) the days it takes to come back.
func has_magic(t: Vector2i, today: int, ctx: Dictionary, regrow_mult: float = 1.0) -> bool:
	var id := magic_at(t)
	if id == "":
		return false
	var r := content.row("forage", id)
	if not in_season(r, today):
		return false
	if str(r.get("source", "")) == "buried":
		return not dug.has(t)
	if picked.has(t):
		var days := ceili(tuning.num(str(r["regrow"])) * regrow_mult)
		if today - int(picked[t]) < days:
			return false
	if bool(r.get("night_only", false)) and not bool(ctx.get("night", false)):
		return false
	if r.has("weather") and not (r["weather"] as Array).has(str(ctx.get("weather", ""))):
		return false
	return true


## Like has_magic, but ignoring the hour and weather: whether it would be there
## when its time comes (for the Seeker's sense).
func magic_waiting(t: Vector2i, today: int, regrow_mult: float = 1.0) -> bool:
	return has_magic(t, today, {"night": true, "weather": _any_weather(magic_at(t))}, regrow_mult)


func _any_weather(id: String) -> String:
	if id == "":
		return ""
	var w: Array = content.row("forage", id).get("weather", [""])
	return str(w[0])


# --- bushes and pines -------------------------------------------------------------

## The forage an object of this kind gives today, or {} if none.
func object_row(kind: String, day: int) -> Dictionary:
	for r: Dictionary in object_rows.get(kind, []):
		if in_season(r, day):
			return r
	return {}


func object_ready(t: Vector2i, r: Dictionary, today: int, refresh_days: int) -> bool:
	var got: Dictionary = obj_picked.get(t, {})
	return not got.has(r["id"]) or today - int(got[r["id"]]) >= refresh_days


func mark_object(t: Vector2i, forage_id: String, today: int) -> void:
	if not obj_picked.has(t):
		obj_picked[t] = {}
	obj_picked[t][forage_id] = today
	changed.emit()


func mark_picked(t: Vector2i, today: int) -> void:
	picked[t] = today
	changed.emit()


func mark_dug(t: Vector2i) -> void:
	dug[t] = true
	changed.emit()


func note_wet_day(day: int) -> void:
	wet_days[day] = true
	for d: int in wet_days.keys():
		if d < day - 7:
			wet_days.erase(d)
	_raise_rain_patches(day + 1)


## Everything grows back at once (debug and tests).
func regrow_all() -> void:
	picked.clear()
	obj_picked.clear()
	changed.emit()


## Adds a ground spot of the given kind that holds forage today (debug and tests).
func add_spot(t: Vector2i, forage_id: String) -> void:
	var r := content.row("forage", forage_id)
	if bool(r.get("magic", false)):
		magic_used[t] = forage_id
		picked.erase(t)
		dug.erase(t)
	else:
		spots[t] = forage_id
		var c := world.chunk_of(t)
		if not by_chunk.has(c):
			by_chunk[c] = []
		if not (by_chunk[c] as Array).has(t):
			(by_chunk[c] as Array).append(t)
		picked[t] = -1000000
		forced[t] = true
	changed.emit()


## Spots the debug tools filled: they hold forage until picked.
var forced: Dictionary = {}


func has_ground_now(t: Vector2i, today: int) -> bool:
	if forced.has(t):
		return true
	return has_ground(t, today)


func take_ground(t: Vector2i, today: int) -> void:
	forced.erase(t)
	patch_left.erase(t)
	mark_picked(t, today)


func to_dict() -> Dictionary:
	var objs := []
	for t: Vector2i in obj_picked:
		for id: String in obj_picked[t]:
			objs.append([t.x, t.y, id, obj_picked[t][id]])
	return {
		"picked": picked.keys().filter(func(t: Vector2i) -> bool: return int(picked[t]) > -1000000).map(func(t: Vector2i) -> Array: return [t.x, t.y, picked[t]]),
		"objects": objs,
		"dug": dug.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y]),
		"wet": wet_days.keys(),
		"rain": rain_up.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y, rain_up[t]]),
		"left": patch_left.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y, patch_left[t][0], patch_left[t][1]]),
	}


func from_dict(d: Dictionary) -> void:
	seed_value = g.seed_value
	picked.clear()
	obj_picked.clear()
	dug.clear()
	wet_days.clear()
	forced.clear()
	patch_left.clear()
	rain_up.clear()
	_rain_noted = -1
	_choose_magic()
	for e: Array in d["picked"]:
		picked[Vector2i(int(e[0]), int(e[1]))] = int(e[2])
	for e: Array in d["objects"]:
		var t := Vector2i(int(e[0]), int(e[1]))
		if not obj_picked.has(t):
			obj_picked[t] = {}
		obj_picked[t][str(e[2])] = int(e[3])
	for e: Array in d["dug"]:
		dug[Vector2i(int(e[0]), int(e[1]))] = true
	for v: Variant in d["wet"]:
		wet_days[int(v)] = true
	for e: Array in d["rain"]:
		rain_up[Vector2i(int(e[0]), int(e[1]))] = int(e[2])
	for e: Array in d["left"]:
		patch_left[Vector2i(int(e[0]), int(e[1]))] = [int(e[2]), int(e[3])]
	calm_sensing()


## The forage was loaded: the view redraws it.
func mark_changed() -> void:
	changed.emit()


# --- the ranger's side (O3b piece b4, from GameSession) ---------------------

var _trembling: bool = false
var _sensing: bool = false


func forage_ctx() -> Dictionary:
	return {"night": g.is_night(), "weather": g.current_weather()}


func magic_regrow_mult() -> float:
	return g.skills.value("magic_regrow", 1.0)


## True when a spot shows something to pick: ground forage grown and not yet
## picked, or a magical ingredient there under its own conditions. Buried
## things never show.
func forage_showing(t: Vector2i) -> bool:
	if g.place.in_building():
		return false
	var today := g.clock.absolute_day()
	var id := magic_at(t)
	if id != "":
		if str(content.row("forage", id).get("source", "")) == "buried":
			return false
		return has_magic(t, today, forage_ctx(), magic_regrow_mult())
	return has_ground_now(t, today)


## The showing spot in reach: the one in front, else the nearest; (-1, -1) if none.
func forage_in_reach() -> Vector2i:
	if g.place.in_building():
		return Vector2i(-1, -1)
	var reach := tuning.num("forage.reach_tiles")
	var front := g.place.park_tile() + g.facing_vector()
	if forage_showing(front) and g.place.park_pos().distance_to(Vector2(front) + Vector2(0.5, 0.5)) <= reach + 0.5:
		return front
	var best := Vector2i(-1, -1)
	var best_d := reach
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var t := g.place.park_tile() + Vector2i(dx, dy)
			if not spots.has(t) and magic_at(t) == "":
				continue
			var d := g.place.park_pos().distance_to(Vector2(t) + Vector2(0.5, 0.5))
			if d <= best_d and forage_showing(t):
				best_d = d
				best = t
	return best


## Picks a spot: one of its item, or two on a double pick (Foraging 4 and the
## Gatherer). A magical ingredient is logged as a find the first time.
## The forage under the mouse (p, in tiles) when the ranger can reach it:
## a ground spot or a bush with fruit, within the gathering radius of the
## ranger. (-1, -1) when there is none, or it is too far (tracker #8).
func forage_at(p: Vector2) -> Vector2i:
	if g.place.in_building():
		return Vector2i(-1, -1)
	var t := Vector2i(floori(p.x), floori(p.y))
	if g.place.park_pos().distance_to(Vector2(t) + Vector2(0.5, 0.5)) > tuning.num("forage.pick_radius_tiles"):
		return Vector2i(-1, -1)
	if (spots.has(t) or magic_at(t) != "") and forage_showing(t):
		return t
	if not object_forage_ready(t).is_empty():
		return t
	return Vector2i(-1, -1)


## Picks the forage the mouse clicked on, by the same rules as X: a ground
## spot gathers everything close by, a bush gives its fruit.
func pick_at(t: Vector2i) -> Dictionary:
	if g.pending_confirm != "":
		return {"ok": false}
	if spots.has(t) or magic_at(t) != "":
		return pick_forage_around(t)
	return pick_object(t)


## Picks the spot in reach and every other spot showing within the tuned
## radius, nearest first, told in one line.
func pick_forage_around(first: Vector2i) -> Dictionary:
	var r := tuning.num("forage.pick_radius_tiles")
	var tiles: Array[Vector2i] = [first]
	var reach := ceili(r)
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var t := g.place.park_tile() + Vector2i(dx, dy)
			if t == first or (not spots.has(t) and magic_at(t) == ""):
				continue
			if g.place.park_pos().distance_to(Vector2(t) + Vector2(0.5, 0.5)) <= r and forage_showing(t):
				tiles.append(t)
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if a == first or b == first:
			return a == first and b != first
		return g.place.park_pos().distance_squared_to(Vector2(a)) < g.place.park_pos().distance_squared_to(Vector2(b)))
	if tiles.size() == 1:
		return pick_forage(first)
	var got := {}
	var order: Array[String] = []
	var looked: Array[Array] = []
	var full := false
	for t in tiles:
		var res := pick_forage(t, true)
		if not bool(res["ok"]):
			full = res["reason"] == "full"
			if full:
				break
			continue
		if not got.has(res["item"]):
			order.append(res["item"])
			if spots.has(t):
				looked.append([str(spots[t]), t])   # one look for each kind, however many there were
		got[res["item"]] = int(got.get(res["item"], 0)) + int(res["count"])
		if patch_left.has(t):   # part of a patch didn't fit
			full = true
			break
	if order.is_empty():
		if full:
			g.tell(content.text("msg_backpack_full"))
		return {"ok": false, "reason": "full" if full else "nothing"}
	var parts: PackedStringArray = []
	for item in order:
		parts.append(content.text("msg_picked_part", {"n": got[item], "item": content.item_name(item).to_lower()}))
	g.tell(content.text("msg_picked_many_full" if full else "msg_picked_many", {"list": ", ".join(parts)}))
	for l in looked:
		_looked(l[0], l[1])
	return {"ok": true, "items": got}


func pick_forage(t: Vector2i, quiet: bool = false) -> Dictionary:
	if not forage_showing(t):
		return {"ok": false, "reason": "nothing"}
	var today := g.clock.absolute_day()
	var magic := magic_at(t) != ""
	var id := magic_at(t) if magic else str(spots[t])
	var item: String = content.row("forage", id)["item"]
	var patch: bool = not magic and content.row("forage", id).has("patch")
	var there := 1 if magic else count_at(t, today)
	var n := there
	if not magic and _roll_double(t):
		n += 1
	g.crafting.hold_ideas(true)
	var left := g.backpack.add(item, n)
	g.crafting.hold_ideas(false)
	if left >= n:
		if not quiet:
			g.tell(content.text("msg_backpack_full"))
		return {"ok": false, "reason": "full"}
	if magic:
		mark_picked(t, today)
	elif patch and left > 0:
		patch_left[t] = [mini(left, there), grown_day(t, today)]   # a full pack leaves the rest in the ground
		changed.emit()
	else:
		take_ground(t, today)
	_after_pick(item, n - left, magic, quiet or patch)
	if not quiet:
		_looked(id, t)
	if patch:
		patch_picked.emit(t, n - left)
		if not quiet:
			g.tell(content.text("msg_picked_patch_full" if left > 0 else "msg_picked_patch", {"n": n - left}))
	return {"ok": true, "item": item, "count": n - left}


## Some pickings are also a look for rocks (Strange addition).
func _looked(id: String, t: Vector2i) -> void:
	if content.row("forage", id).has("looks"):
		g.wildlife.turn_up(str(content.row("forage", id)["looks"]), t)


func _roll_double(t: Vector2i) -> bool:
	var chance := g.skills.value("double_pick_chance", 0.0)
	if chance <= 0.0:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([g.seed_value, t, g.clock.absolute_day(), g.clock.minute, "double"])
	return rng.randf() < chance


func _after_pick(item: String, got: int, magic: bool, quiet: bool = false) -> void:
	var name := content.item_name(item).to_lower()
	if not content.row("forage", item).has("patch"):
		g.took_up()   # a patch's come up one by one, each with its own sound
	if quiet:
		pass
	elif magic:
		g.tell(content.text("msg_picked_magic", {"item": name}))
	elif got > 1:
		g.tell(content.text("msg_picked_extra", {"item": name}))
	else:
		g.tell(content.text("msg_picked", {"item": name}))
	g.skills.act("pick_magic" if magic else "pick")
	if magic and not g.finds.finds_found.has(item):
		g.finds.mark_found(item)
		g.show_note(content.text("find_" + item))
	g.crafting._check_ideas()


## Days before a bush or pine gives again, after skills.
func object_refresh_days(r: Dictionary) -> int:
	var key := str(r["refresh"])
	var days := tuning.num(key)
	if key == "forage.bush_refruit_days":
		days = g.skills.value("bush_refruit_days", days)
	return maxi(1, roundi(days))


## What the bush or pine at t gives now, or {} if nothing (out of season,
## picked lately, chopped).
func object_forage_ready(t: Vector2i) -> Dictionary:
	var kind := world.object_at(t)
	if kind == "" or not object_rows.has(kind) or g.land.chopped.has(t) or g.land.cleared.has(t):
		return {}
	var today := g.clock.absolute_day()
	var r := object_row(kind, today)
	if r.is_empty() or not object_ready(t, r, today, object_refresh_days(r)):
		return {}
	return r


## A bush or pine in reach with something to give: the one in front, else the
## nearest; (-1, -1) if none.
func object_forage_in_reach() -> Vector2i:
	if g.place.in_building():
		return Vector2i(-1, -1)
	var reach := tuning.num("forage.reach_tiles") + 0.5
	var front := g.place.park_tile() + g.facing_vector()
	if not object_forage_ready(front).is_empty():
		return front
	var best := Vector2i(-1, -1)
	var best_d := reach
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var t := g.place.park_tile() + Vector2i(dx, dy)
			var d := g.place.park_pos().distance_to(Vector2(t) + Vector2(0.5, 0.5))
			if d <= best_d and not object_forage_ready(t).is_empty():
				best_d = d
				best = t
	return best


## Picks from a bush or pine: berries, rose hips or pine resin.
func pick_object(t: Vector2i) -> Dictionary:
	var r := object_forage_ready(t)
	if r.is_empty():
		return {"ok": false, "reason": "nothing"}
	var item: String = r["item"]
	var n := 2 if _roll_double(t) else 1
	g.crafting.hold_ideas(true)
	var left := g.backpack.add(item, n)
	g.crafting.hold_ideas(false)
	if left >= n:
		g.tell(content.text("msg_backpack_full"))
		return {"ok": false, "reason": "full"}
	mark_object(t, r["id"], g.clock.absolute_day())
	if item == "pine_resin":
		g.took_up()
		g.tell(content.text("msg_resin_taken"))
		g.skills.act("pick")
		g.crafting._check_ideas()
	else:
		_after_pick(item, n - left, false)
	return {"ok": true, "item": item, "count": n - left}


## Digs up the buried ingredient at t, for good.
func dig_up(t: Vector2i) -> Dictionary:
	var item: String = content.row("forage", magic_at(t))["item"]
	g.crafting.hold_ideas(true)
	var left := g.backpack.add(item, 1)
	g.crafting.hold_ideas(false)
	if left > 0:
		g.tell(content.text("msg_backpack_full"))
		return {"ok": false, "reason": "full"}
	mark_dug(t)
	g.needs.spend(tuning.num("trail.energy") * g.skills.energy_for("dig_tile"))
	g.tell(content.text("msg_dug_up", {"item": content.item_name(item).to_lower()}))
	g.skills.act("pick_magic")
	if not g.finds.finds_found.has(item):
		g.finds.mark_found(item)
		g.show_note(content.text("find_" + item))
	g.crafting._check_ideas()
	g.home_life.work_minutes(tuning.integer("trail.minutes"))
	g.rest._check_collapse()
	return {"ok": true, "item": item, "dug_up": true}


## Tiles each dig lays, after skills.
func dig_tiles() -> int:
	return maxi(1, roundi(g.skills.value("dig_tiles", tuning.num("trail.tiles_per_action"))))


## Whether a place of an ingredient that is still there to be found lies
## within r tiles of the ranger (only: just that ingredient).
func _magic_within(r: float, only: String = "") -> bool:
	var today := g.clock.absolute_day()
	for t: Vector2i in magic_used:
		if only != "" and magic_at(t) != only:
			continue
		if g.place.park_pos().distance_to(Vector2(t) + Vector2(0.5, 0.5)) <= r and magic_waiting(t, today, magic_regrow_mult()):
			return true
	return false


## True while the ranger carries the compass near a buried lodestone sliver.
func compass_trembling() -> bool:
	if g.place.in_building() or g.backpack.find_family("compass") < 0:
		return false
	return _magic_within(tuning.num("magic.compass_tremble_tiles"), "lodestone_sliver")


## The first patch met on a morning after rain, by the ranger's own trail, is
## worth a line, once a day.
func _watch_rain_patches() -> void:
	var today := g.clock.absolute_day()
	if _rain_noted == today or not wet_days.has(today - 1):
		return
	var at := g.place.park_pos()
	var near := tuning.num("forage.rain_note_tiles")
	var reach := ceili(near)
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var t := g.place.park_tile() + Vector2i(dx, dy)
			if spots.has(t) and at.distance_to(Vector2(t)) <= near and rain_patch_on(t, today) and forage_showing(t):
				_rain_noted = today
				g.tell(content.text("msg_rain_patch"))
				return


## The compass trembling, and the Seeker's sense, each said once on coming near.
func _watch_magic() -> void:
	if g.place.in_building():
		return
	_watch_rain_patches()
	var tremble := compass_trembling()
	if tremble and not _trembling:
		g.tell(content.text("msg_compass_trembles"))
	_trembling = tremble
	var sense := g.skills.value("sense_magic_tiles", 0.0)
	var sensing := sense > 0.0 and _magic_within(sense)
	if sensing and not _sensing:
		g.tell(content.text("msg_sense_magic"))
	_sensing = sensing


## The tiles the glowcap lantern makes sparkle: finds not yet logged, inside
## its light.
func sparkle_tiles() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if g.place.in_building() or g.refit_of(g.tool_in_pack("lantern")) != "glowcap":
		return out
	var r := g.lantern_radius()
	var finds: Dictionary = world.meta.get("finds", {})
	for id: String in finds:
		if g.finds.finds_found.has(id):
			continue
		var t := Vector2i(int(finds[id][0]), int(finds[id][1]))
		if g.finds.seasonal_hidden.has(t):
			continue
		if g.place.park_pos().distance_to(Vector2(t) + Vector2(0.5, 0.5)) <= r:
			out.append(t)
	var today := g.clock.absolute_day()
	for t: Vector2i in magic_used:
		if g.finds.finds_found.has(magic_at(t)):
			continue
		if g.place.park_pos().distance_to(Vector2(t) + Vector2(0.5, 0.5)) <= r and magic_waiting(t, today, magic_regrow_mult()):
			out.append(t)
	return out


## Nothing sensed: a new game or a load starts with the compass still.
func calm_sensing() -> void:
	_trembling = false
	_sensing = false
