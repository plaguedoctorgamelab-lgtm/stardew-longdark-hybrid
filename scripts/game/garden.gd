class_name Garden
extends RefCounted
## Phase 4b, step 14: the small garden behind the station (Phase 4 Spec, The
## garden). Six by six tiles, fenced, with a gate.
##
## The shovel turns a plot tile into soil; seeds from the outfitters are
## planted by hand (C); the watering can waters a tile, and rain waters
## everything. A crop grows one day for each morning after a day it was
## watered, and is picked with X when ripe; some regrow. A crop never dies:
## unwatered, it just waits. When the season turns, ripe crops are picked into
## the station chest (Mark, 25 Dec) and the rest wither gently (X clears them). In winter the garden rests under snow.
## Small on purpose: Strange Ranger is not a farming game.

var _s: WeakRef
var content: ContentDB
var tuning: Tuning
var origin: Vector2i             # the plot's top-left tile in the park
var size: Vector2i
var gate: Vector2i               # the gate, in the fence's ring
var tiles: Dictionary = {}       # Vector2i -> {crop, grown, watered, ripe_at, withered}
var picked_ever: Dictionary = {} # crop id -> true, for the dishes' ideas


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	var st: Dictionary = session.world.structure_placement("ranger_station")
	var off: Array = tuning.value("garden.offset")
	var sz: Array = tuning.value("garden.size")
	size = Vector2i(int(sz[0]), int(sz[1]))
	origin = Vector2i(int(st["pos"][0]) + int(off[0]), int(st["pos"][1]) + int(off[1]))
	var gt: Array = tuning.value("garden.gate")
	gate = origin + Vector2i(int(gt[0]), int(gt[1]))
	for t in fence_tiles():
		if t != gate:
			session.world.set_blocked(t, true)


func s() -> GameSession:
	return _s.get_ref()


func in_plot(t: Vector2i) -> bool:
	return Rect2i(origin, size).has_point(t)


## How far a point is from the fence round the plot; 0 inside it.
func distance_to(p: Vector2) -> float:
	var near := Vector2(clampf(p.x, origin.x - 1.0, origin.x + size.x + 1.0), clampf(p.y, origin.y - 1.0, origin.y + size.y + 1.0))
	return near.distance_to(p)


## The fence's ring of tiles round the plot, gate included.
func fence_tiles() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in range(origin.x - 1, origin.x + size.x + 1):
		out.append(Vector2i(x, origin.y - 1))
		out.append(Vector2i(x, origin.y + size.y))
	for y in range(origin.y, origin.y + size.y):
		out.append(Vector2i(origin.x - 1, y))
		out.append(Vector2i(origin.x + size.x, y))
	return out


func winter() -> bool:
	return s().clock.season_name() == "winter"


func crop(id: String) -> Dictionary:
	return content.row("crops", id)


func crop_for_seed(item: String) -> String:
	for r: Dictionary in content.rows("crops"):
		if str(r["seed"]) == item:
			return str(r["id"])
	return ""


## The tile the ranger faces, if it's in the plot (or under them).
func faced() -> Vector2i:
	var g := s()
	var t := g.place.park_tile() + g.facing_vector()
	if in_plot(t):
		return t
	if in_plot(g.place.park_tile()):
		return g.place.park_tile()
	return Vector2i(-1, -1)


# --- working the plot -----------------------------------------------------------

func dig(t: Vector2i) -> String:
	if not in_plot(t):
		return ""
	if winter():
		return "garden_winter"
	if tiles.has(t):
		var d: Dictionary = tiles[t]
		if bool(d.get("withered", false)):
			tiles[t] = _soil()
			return "garden_cleared"
		return "garden_occupied" if str(d["crop"]) != "" else ""
	tiles[t] = _soil()
	return "garden_dug"


func _soil() -> Dictionary:
	return {"crop": "", "grown": 0, "watered": -9999, "ripe_at": 0, "withered": false}


func plant(t: Vector2i, seed_item: String) -> String:
	var g := s()
	var cid := crop_for_seed(seed_item)
	if cid == "" or not in_plot(t):
		return ""
	if winter():
		return "garden_winter"
	if not tiles.has(t):
		return "garden_needs_soil"
	var d: Dictionary = tiles[t]
	if str(d["crop"]) != "" or bool(d["withered"]):
		return "garden_occupied"
	if str(crop(cid)["season"]) != g.clock.season_name():
		return "garden_wrong_season"
	if not g.backpack.remove(seed_item, 1):
		return ""
	d["crop"] = cid
	d["grown"] = 0
	d["ripe_at"] = int(crop(cid)["days"])
	return "garden_planted" if int(d["ripe_at"]) <= days_left() else "garden_planted_late"


## Mornings left in the season: the most days a crop can still grow.
func days_left() -> int:
	return s().clock.days_per_season() - s().clock.day


## A few days before the season ends, and on its last day: what is planted
## won't last past it (tracker #223). "" on other days, or with nothing in.
func season_warning() -> String:
	if not (tuning.value("garden.warn_days_left") as Array).any(func(n: Variant) -> bool: return int(n) == days_left()):
		return ""
	if not tiles.values().any(func(d: Dictionary) -> bool: return str(d["crop"]) != "" and not bool(d["withered"])):
		return ""
	var season := content.text("season_" + s().clock.season_name())
	return content.text("garden_season_ends" if days_left() > 0 else "garden_season_last", {"season": season, "n": days_left()})


func water(t: Vector2i) -> String:
	if not in_plot(t) or not tiles.has(t):
		return "garden_needs_soil"
	if winter():
		return "garden_winter"
	var d: Dictionary = tiles[t]
	var today := s().clock.absolute_day()
	if int(d["watered"]) == today:
		return "garden_already_watered"
	d["watered"] = today
	return "garden_watered"


func watered_today(t: Vector2i) -> bool:
	return tiles.has(t) and int(tiles[t]["watered"]) == s().clock.absolute_day()


func ripe(t: Vector2i) -> bool:
	if not tiles.has(t):
		return false
	var d: Dictionary = tiles[t]
	return str(d["crop"]) != "" and not bool(d["withered"]) and int(d["grown"]) >= int(d["ripe_at"])


## X on a ripe crop: picks it (a regrowing one starts again from its
## regrowing picture). Returns the item picked, or "".
func pick(t: Vector2i) -> String:
	var g := s()
	if not ripe(t):
		return ""
	if g.backpack.room_for(_item_at(t)) < 1:
		g.tell(content.text("shop_no_room"))
		return ""
	return _pick_into(g.backpack, t)


func _item_at(t: Vector2i) -> String:
	return str(crop(str(tiles[t]["crop"]))["item"])


## Picks a ripe crop into a store that has room for it.
func _pick_into(store: Inventory, t: Vector2i) -> String:
	var g := s()
	var d: Dictionary = tiles[t]
	var c := crop(str(d["crop"]))
	var item := str(c["item"])
	store.add(item, 1)
	if int(c["regrow"]) > 0:
		d["ripe_at"] = int(d["grown"]) + int(c["regrow"])
		d["regrowing"] = true
	else:
		tiles[t] = _soil()
	var first := not picked_ever.has(str(c["id"]))
	picked_ever[str(c["id"])] = true
	if first:
		for r: Dictionary in content.rows("recipes"):
			if str(r.get("learned", "")) == "garden" and (r["inputs"] as Dictionary).has(item) and not g.crafting.recipes_known.has(str(r["id"])):
				g.crafting.learn_recipe(str(r["id"]))
	return item


## The season turned on a ripe crop: into the station chest, or the backpack
## when the chest is full. Says where it went, for the morning's line.
func _bring_in(t: Vector2i) -> void:
	var g := s()
	var item := _item_at(t)
	var chest: Inventory = g.structures.chests[Home.STATION]
	var where := "garden_brought_chest" if chest.room_for(item) > 0 else ("garden_brought_pack" if g.backpack.room_for(item) > 0 else "garden_brought_none")
	if where != "garden_brought_none":
		_pick_into(chest if where == "garden_brought_chest" else g.backpack, t)
	if not _brought.has(where):
		_brought[where] = {}
	_brought[where][item] = int(_brought[where].get(item, 0)) + 1


## The garden's lines for the morning: thirsty crops, the season's end coming,
## and what was brought in when it came.
func morning_lines() -> PackedStringArray:
	var out := PackedStringArray()
	if thirsty:
		# How to water, and where to get a can if there's none (tracker #125).
		out.append(content.text("garden_thirsty") + " " + content.text("garden_how_water" if s().hands.owns_item("watering_can") else "garden_get_can"))
	if season_warning() != "":
		out.append(season_warning())
	for where: String in _brought:
		var items := PackedStringArray()
		for item: String in _brought[where]:
			items.append(content.text("msg_picked_part", {"n": _brought[where][item], "item": content.item_name(item).to_lower()}))
		out.append(content.text(where, {"items": ", ".join(items)}))
	return out


## Each morning: crops watered yesterday (or rained on) grow a day; when the
## season turns, the old season's ripe crops are brought in and the rest wither.
var thirsty: bool = false   # 0.10.7: crops went unwatered yesterday (a morning word)
var _brought: Dictionary = {}   # this morning only: text id -> {item: count}


func morning(rained: bool) -> void:
	var g := s()
	var yesterday := g.clock.absolute_day() - 1
	var season := g.clock.season_name()
	thirsty = false
	_brought = {}
	for t: Vector2i in tiles:
		var d: Dictionary = tiles[t]
		if str(d["crop"]) == "" or bool(d["withered"]):
			continue
		if str(crop(str(d["crop"]))["season"]) != season:
			if ripe(t):
				_bring_in(t)
			# A crop that is picked once leaves bare soil, with nothing to wither.
			tiles[t]["withered"] = str(tiles[t]["crop"]) != ""
			continue
		if rained or int(d["watered"]) == yesterday:
			d["grown"] = int(d["grown"]) + 1
		elif int(d["grown"]) < int(d["ripe_at"]):
			thirsty = true


## Grows every crop a day, as if watered (debug).
func grow_all() -> void:
	for t: Vector2i in tiles:
		var d: Dictionary = tiles[t]
		if str(d["crop"]) != "" and not bool(d["withered"]):
			d["grown"] = int(d["grown"]) + 1


## The picture for a tile's soil and crop: [soil, crop or ""].
func pictures(t: Vector2i) -> Array[String]:
	if winter():
		return ["garden_soil_snow" if tiles.has(t) else "", ""]
	if not tiles.has(t):
		return ["", ""]
	var d: Dictionary = tiles[t]
	var soil := "garden_soil_wet" if watered_today(t) or s().town._rainy() else "garden_soil_dry"
	if bool(d["withered"]):
		return [soil, "crop_withered"]
	if str(d["crop"]) == "":
		return [soil, ""]
	var c := crop(str(d["crop"]))
	if bool(d.get("regrowing", false)) and not ripe(t) and str(c["regrow_sprite"]) != "":
		return [soil, str(c["regrow_sprite"])]
	var stages: Array = c["stages"]
	var total := maxi(1, int(c["days"]))
	var i := 3 if ripe(t) else clampi(int(float(d["grown"]) / total * 3.0), 0, 2)
	return [soil, str(stages[i])]


## What X says about a tile that isn't ripe.
func status_text(t: Vector2i) -> String:
	if not tiles.has(t):
		return ""
	var d: Dictionary = tiles[t]
	if str(d["crop"]) == "" or bool(d["withered"]):
		return ""
	var nm := content.item_name(str(crop(str(d["crop"]))["item"])).to_lower()
	var left := int(d["ripe_at"]) - int(d["grown"])
	if not watered_today(t):
		return content.text("garden_not_ready", {"item": nm, "n": left}) + " " + content.text("garden_dry") + " " + content.text("garden_how_water" if s().hands.owns_item("watering_can") else "garden_get_can")
	return content.text("garden_not_ready", {"item": nm, "n": left})


# --- saving ---------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var out := []
	for t: Vector2i in tiles:
		var d: Dictionary = tiles[t]
		out.append([t.x, t.y, str(d["crop"]), int(d["grown"]), int(d["watered"]), int(d["ripe_at"]), bool(d["withered"]), bool(d.get("regrowing", false))])
	return {"tiles": out, "picked": picked_ever.keys()}


func from_dict(d: Dictionary) -> void:
	tiles = {}
	for e: Variant in d["tiles"]:
		var a: Array = e
		tiles[Vector2i(int(a[0]), int(a[1]))] = {"crop": str(a[2]), "grown": int(a[3]), "watered": int(a[4]), "ripe_at": int(a[5]), "withered": bool(a[6]), "regrowing": bool(a[7])}
	picked_ever = {}
	for k: Variant in d["picked"]:
		picked_ever[str(k)] = true


func new_game() -> void:
	tiles = {}
	picked_ever = {}
