class_name TrailTravel
extends RefCounted
## Trail travel (O3b piece b4, from GameSession): walking the trail somewhere
## in one go, between the station and the places the ranger has been.

## The ranger walked the trail somewhere in one go.

var _s: WeakRef
## The game, held weakly as Park and Vehicles hold it, so it can be freed.
var g: GameSession:
	get:
		return null if _s == null else _s.get_ref()
var content: ContentDB
var tuning: Tuning
var world: WorldData
var visits: Dictionary = {}          # travel place id -> times the ranger has arrived there
var _traveling: bool = false


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	world = session.world


## The places trail travel can reach: the station and every site opened, in
## the order they were opened.
## {id: door point}.
func travel_places() -> Dictionary:
	var out := {"ranger_station": g.door_front("ranger_station")}
	for id: String in g.sites.open_in_reach():
		out[id] = g.sites.site_door(id)
	return out


func travel_name(id: String) -> String:
	if id == "ranger_station":
		return content.text("ui_place_station")
	if not content.has("sites", id):
		return id
	return content.text(content.row("sites", id)["name"])


## Counts an arrival each time the ranger comes to a place after being well
## away from it.
func _watch_visits() -> void:
	var places := travel_places()
	if g.place.at != "" and places.has(g.place.at) and g.place.park_pos().distance_to(places[g.place.at]) > tuning.num("travel.leave_radius_tiles"):
		g.place.come_to("")
	for id: String in places:
		if id != g.place.at and g.place.park_pos().distance_to(places[id]) <= tuning.num("travel.arrive_radius_tiles"):
			g.place.come_to(id)
			visits[id] = int(visits.get(id, 0)) + 1
			break


## The ground a trail search sees: a badgers' digging is still the trail, a
## hole to fill and not a break that cuts every site past it off (tracker #163).
func trail_ground_at(t: Vector2i) -> String:
	var gnd := world.ground_at(t)
	if gnd == "dug_earth" and g.park.diggings.has(t):
		return "trail"
	return gnd


## Steps along trail, boardwalk and short fords from tile a to every trail
## tile it joins: {tile: steps}. The same ground site_reached walks on.
func _trail_steps_from(a: Vector2i) -> Dictionary:
	var grounds: Array = tuning.value("sites.reach_grounds")
	var ford_max := tuning.integer("sites.ford_max_tiles")
	var steps := {a: 0}
	var run := {a: 0}
	var queue: Array[Vector2i] = [a]
	var head := 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while head < queue.size():
		var t := queue[head]
		head += 1
		for d in dirs:
			var n := t + d
			if steps.has(n) or world.is_solid(n):
				continue
			var gnd := trail_ground_at(n)
			var r := 0
			if gnd == "shallows":
				r = int(run[t]) + 1
				if r > ford_max:
					continue
			elif not grounds.has(gnd):
				continue
			steps[n] = int(steps[t]) + 1
			run[n] = r
			queue.append(n)
		var over := g.vehicles.ferry_over(t)
		if over.x >= 0 and not steps.has(over):
			steps[over] = int(steps[t]) + absi(over.y - t.y)
			run[over] = 0
			queue.append(over)
	return steps


## The trail tiles a walk can start from, the nearest first: the one under or
## right beside the ranger, or, at a place the map brings the ranger to, every
## one the place could be joined by. One of them may be a cut-off scrap.
func _trail_starts() -> Array[Vector2i]:
	var grounds: Array = tuning.value("sites.reach_grounds")
	var here := g.place.park_tile()
	for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if grounds.has(world.ground_at(here + d)) and not world.is_solid(here + d):
			return [here + d]
	var out: Array[Vector2i] = []
	var r := tuning.integer("sites.spot_reach_tiles")
	var places := travel_places()
	for id: String in places:
		var door := Vector2i(places[id])
		if Vector2(here).distance_to(Vector2(door)) > r:
			continue
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var t := door + Vector2i(dx, dy)
				if Vector2(t).distance_to(Vector2(door)) <= r and grounds.has(world.ground_at(t)) and not world.is_solid(t):
					out.append(t)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.distance_squared_to(here) < b.distance_squared_to(here))
	return out


func travel_minutes_per_tile() -> float:
	var game_min_per_sec := tuning.num("time.minutes_per_step") / tuning.num("time.real_seconds_per_step")
	return game_min_per_sec / tuning.num("movement.trail_speed_tiles") * tuning.num("travel.time_mult")


## Where the ranger can walk the trail to from here, in one go:
## [{id, label, minutes}]. Only from the trail, outdoors, to places arrived at
## often enough and joined to here by trail. Empty when none.
func travel_options() -> Array:
	var out := []
	if g.place.in_building() or g.place.in_town() or g.surveys.survey_steps_left > 0 or not bool(tuning.value("travel.enabled")):
		return out
	var walked := {}
	for start in _trail_starts():
		if walked.has(start):
			continue
		var steps := _trail_steps_from(start)
		walked.merge(steps)
		out = _joined_by(steps)
		if not out.is_empty():
			break
	out = g.sites._travel_short_list(out)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["minutes"]) < int(b["minutes"]))
	return out


## The places those steps of trail come to: [{id, label, minutes}].
func _joined_by(steps: Dictionary) -> Array:
	var out := []
	var places := travel_places()
	for id: String in places:
		if g.place.park_pos().distance_to(places[id]) <= tuning.num("travel.arrive_radius_tiles"):
			continue
		# Trail travel reaches a place when trail comes within a few tiles of
		# its door, as a site counts as joined (tracker #15).
		var door := Vector2i(places[id])
		var best := -1
		var r := tuning.integer("sites.spot_reach_tiles")
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var t := door + Vector2i(dx, dy)
				if steps.has(t) and Vector2(t).distance_to(Vector2(door)) <= r and (best < 0 or int(steps[t]) < best):
					best = int(steps[t])
		if best < 0:
			continue
		var minutes := roundi(best * travel_minutes_per_tile())
		out.append({"id": id, "label": content.text("ui_travel_to", {"name": travel_name(id), "time": content.text("ui_hours_minutes", {"h": minutes / 60, "m": minutes % 60})}), "minutes": minutes})
	return out


## The places in pages, as the map shows them: first the station and the
## nearest few, by the time the walk takes (tuning travel.shown_nearest); the
## rest wait behind "more", as many to a page.
func in_pages(opts: Array) -> Array:
	var home := opts.filter(func(o: Dictionary) -> bool: return o["id"] == Home.STATION)
	var rest := opts.filter(func(o: Dictionary) -> bool: return o["id"] != Home.STATION)
	var near := tuning.integer("travel.shown_nearest")
	var pages := [home + rest.slice(0, near)]
	for i in range(near, rest.size(), near + 1):
		pages.append(rest.slice(i, i + near + 1))
	return pages


## Walks the trail to a place in one go: the time passes and the walk tires
## the ranger as walking does; the way is not seen again.
func travel_to(id: String) -> bool:
	var opt := {}
	for o: Dictionary in travel_options():
		if o["id"] == id:
			opt = o
	if opt.is_empty():
		g.tell(content.text("msg_travel_cant"))
		return false
	if g.wellbeing.turns_back(g.place.park_pos(), travel_places()[id]):
		g.tell(g.wellbeing.pick("day_off", "turn_back"))
		return false
	g.place.come_to(id)
	g.place.travel({"map": Place.PARK, "pos": travel_places()[id], "facing": GameSession.FACING_DOWN}, "trail")
	_traveling = true
	g.pass_minutes(int(opt["minutes"]))
	_traveling = false
	g.tell(content.text("msg_traveled", {"name": travel_name(id)}))
	g.rest._check_collapse()
	return true


## The station always counts as visited enough.
func new_game() -> void:
	visits = {"ranger_station": tuning.integer("travel.visits_needed")}


## The places visited, from a save.
func from_dict(d: Dictionary) -> void:
	visits = (d["visits"] as Dictionary).duplicate()


## The places visited, for a save.
func to_dict() -> Dictionary:
	return {"visits": visits.duplicate()}
