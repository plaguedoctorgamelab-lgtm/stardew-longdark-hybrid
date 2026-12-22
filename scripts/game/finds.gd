class_name Finds
extends RefCounted
## Hidden things (O3c piece c1, from GameSession): noticing finds, and the
## objects that are away for the season.

## Phase 6a: the season changed the land in many places at once.
signal land_season_changed

var _s: WeakRef
## The game, held weakly as Park and Vehicles hold it, so it can be freed.
var g: GameSession:
	get:
		return null if _s == null else _s.get_ref()
var content: ContentDB
var tuning: Tuning
var world: WorldData
var finds_found: Dictionary = {}
var seasonal_hidden: Dictionary = {}


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	world = session.world


## Notices a hidden thing. The first time, its text is shown as a note and it
## is recorded; any gift it holds is given once.
func discover(find_id: String) -> bool:
	if not content.has("spoiler_finds", find_id):
		return false
	var row := content.row("spoiler_finds", find_id)
	var text := content.text(row["text"])
	if finds_found.has(find_id):
		g.tell(text)
		return false
	finds_found[find_id] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([g.seed_value, find_id])
	for gnd: Dictionary in row.get("gives", []):
		var n := rng.randi_range(int(gnd["min"]), int(gnd["max"]))
		if n > 0:
			var left := g.backpack.add(gnd["item"], n)
			if left > 0:
				g.tell(content.text("msg_backpack_full"))
	g.show_note(text)
	return true


## Hidden things noticed by being in the right place at the right time.
func _watch_for_finds() -> void:
	if g.place.in_building():
		return
	for row: Dictionary in content.rows("spoiler_finds"):
		if not row.has("when") or finds_found.has(row["id"]):
			continue
		var w: Dictionary = row["when"]
		if g.clock.minute < int(w["from"]) or g.clock.minute >= int(w["to"]):
			continue
		if g.current_weather() != str(w["weather"]):
			continue
		if g.place.park_pos().distance_to(world.landmark_pos(w["landmark"])) <= float(w["within"]):
			discover(row["id"])


## Whether a hidden thing's moment is happening now, for drawing it.
func find_moment_now(find_id: String) -> bool:
	var w: Dictionary = content.row("spoiler_finds", find_id).get("when", {})
	if w.is_empty():
		return false
	return g.clock.minute >= int(w["from"]) and g.clock.minute < int(w["to"]) and g.current_weather() == str(w["weather"])


## Some things are only there in some seasons.
func _apply_seasons() -> void:
	# Phase 6a: the melt, low water, the ice and the snowed-in trails.
	if g.vehicles != null and g.vehicles.apply_land():
		land_season_changed.emit()
	var season := g.clock.season_name()
	var spots: Dictionary = world.meta.get("finds", {})
	for row: Dictionary in content.rows("spoiler_finds"):
		if not row.has("absent_in") or not spots.has(row["id"]):
			continue
		var p: Array = spots[row["id"]]
		var t := Vector2i(int(p[0]), int(p[1]))
		var away := (row["absent_in"] as Array).has(season)
		if away == seasonal_hidden.has(t):
			continue
		var size: Array = world.object_type(world.object_at(t))["size"]
		for dy in int(size[1]):
			for dx in int(size[0]):
				world.set_cleared(t + Vector2i(dx, dy), away)
		if away:
			seasonal_hidden[t] = true
		else:
			seasonal_hidden.erase(t)
		g.land_changed_at(t)


func _hidden_near(pos: Vector2) -> bool:
	for t: Vector2i in seasonal_hidden:
		var size: Array = world.object_type(world.object_at(t))["size"]
		var r := Rect2(Vector2(t), Vector2(float(size[0]), float(size[1])))
		if r.grow(0.01).has_point(pos):
			return true
	return false


## Where this save's berry patch grows: one of a few spots, by the save's seed.
func berry_spot() -> Vector2i:
	var spots: Array = world.meta.get("berry_spots", [])
	if spots.is_empty():
		return Vector2i(-1, -1)
	var p: Array = spots[posmod(hash([g.seed_value, "berries"]), spots.size())]
	return Vector2i(int(p[0]), int(p[1]))


## Nothing noticed.
func new_game() -> void:
	finds_found = {}


## The finds noticed, from a save.
func from_dict(d: Dictionary) -> void:
	finds_found = {}
	for id: Variant in d["found"]:
		finds_found[str(id)] = true


## A find noticed for good.
func mark_found(id: String) -> void:
	finds_found[id] = true


## The finds noticed, for a save.
func to_dict() -> Dictionary:
	return {"found": finds_found.keys()}
