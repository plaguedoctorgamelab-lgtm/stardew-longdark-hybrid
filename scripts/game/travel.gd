class_name TrailTravel
extends RefCounted
## Trail travel (O3b piece b4, from GameSession): walking the trail somewhere
## in one go, between the station and the places the ranger has been.

## The ranger walked the trail somewhere in one go.
signal traveled

var _s: WeakRef
## The game, held weakly as Park and Vehicles hold it, so it can be freed.
var g: GameSession:
	get:
		return null if _s == null else _s.get_ref()
var content: ContentDB
var tuning: Tuning
var world: WorldData
var visits: Dictionary = {}          # travel place id -> times the ranger has arrived there
var _near_place: String = ""         # the travel place the ranger is at now, if any
var _traveling: bool = false


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	world = session.world


## The places trail travel can reach: the station and every site found.
## {id: door point}.
func travel_places() -> Dictionary:
	var out := {"ranger_station": g.door_front("ranger_station")}
	for r: Dictionary in content.rows("sites"):
		if g.jobs.travel_open.has(r["id"]):
			out[r["id"]] = g.sites.site_door(r["id"])
	if g.jobs.travel_open.has("bridge"):
		out["bridge"] = world.spawn("bridge")
	return out


func travel_name(id: String) -> String:
	if id == "ranger_station":
		return content.text("ui_place_station")
	if id == "bridge":
		return content.text("ui_place_bridge_end")
	if not content.has("sites", id):
		return id
	return content.text(content.row("sites", id)["name"])


## Counts an arrival each time the ranger comes to a place after being well
## away from it.
func _watch_visits() -> void:
	var places := travel_places()
	if _near_place != "" and places.has(_near_place) and g.outdoor_pos.distance_to(places[_near_place]) > tuning.num("travel.leave_radius_tiles"):
		_near_place = ""
	for id: String in places:
		if id != _near_place and g.outdoor_pos.distance_to(places[id]) <= tuning.num("travel.arrive_radius_tiles"):
			_near_place = id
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
	return steps


## The trail tile under or right beside the ranger, or (-1, -1).
func _trail_start() -> Vector2i:
	var grounds: Array = tuning.value("sites.reach_grounds")
	var here := g.ranger_tile()
	for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if grounds.has(world.ground_at(here + d)) and not world.is_solid(here + d):
			return here + d
	return Vector2i(-1, -1)


func travel_minutes_per_tile() -> float:
	var game_min_per_sec := tuning.num("time.minutes_per_step") / tuning.num("time.real_seconds_per_step")
	return game_min_per_sec / tuning.num("movement.trail_speed_tiles") * tuning.num("travel.time_mult")


## Where the ranger can walk the trail to from here, in one go:
## [{id, label, minutes}]. Only from the trail, outdoors, to places arrived at
## often enough and joined to here by trail. Empty when none.
func travel_options() -> Array:
	var out := []
	if g.is_indoors() or g.surveys.survey_steps_left > 0 or not bool(tuning.value("travel.enabled")):
		return out
	var start := _trail_start()
	if start.x < 0:
		return out
	var steps := _trail_steps_from(start)
	var places := travel_places()
	for id: String in places:
		if g.outdoor_pos.distance_to(places[id]) <= tuning.num("travel.arrive_radius_tiles"):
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
	out = g.sites._travel_short_list(out, places)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["minutes"]) < int(b["minutes"]))
	return out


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
	if g.wellbeing.turns_back(g.outdoor_pos, travel_places()[id]):
		g.tell(g.wellbeing.pick("day_off", "turn_back"))
		return false
	g.outdoor_pos = travel_places()[id]
	g.facing = GameSession.FACING_DOWN
	_near_place = id
	_traveling = true
	g.pass_minutes(int(opt["minutes"]))
	_traveling = false
	g._update_trace()
	traveled.emit()
	g.tell(content.text("msg_traveled", {"name": travel_name(id)}))
	g.rest._check_collapse()
	return true


## The places visited, from a save ({} for a new game): the station always
## counts as visited enough.
func visits_from_dict(d: Dictionary) -> void:
	visits = {"ranger_station": tuning.integer("travel.visits_needed")}
	for k: String in d:
		visits[k] = maxi(int(visits.get(k, 0)), int(d[k]))
	_near_place = ""


## The places visited, for a save.
func visits_to_dict() -> Dictionary:
	return visits.duplicate()


## The ranger went somewhere along the trail (or by a wisp lantern).
func mark_traveled() -> void:
	traveled.emit()
