class_name Place
extends RefCounted
## D4: one Place owns where the ranger is (O2). The map registry lists every
## map the ranger can be on, from the tables that hold them: the park, each
## building (structures), the town, and each town room (town_interiors). No
## list is kept by hand, so a new building or room is a map at once.
##
## Place answers where the ranger is (here, outdoors, in_town, room, tile),
## rightly in town too, and moves the ranger with one travel(place, via) that
## checks the spot can be stood on and announces the move once.
##
## Since O2 piece p2 no other script writes where the ranger is
## (tools/check_rules.py, place_writes): doors, the gate, trails, vehicles,
## the lift, the wisps, camp and rescues call travel; walking calls step.
## What follows from a move listens to place_changed. The position fields
## themselves still sit in the session until p3.

## Every move, once: where from, where to, and how ("walk", "door", "gate",
## "trail", "rescue", ...). Each place is {map, pos, facing, riding}.
signal place_changed(from: Dictionary, to: Dictionary, via: String)
## Each step walked or ridden, on any map: where the ranger now stands.
signal stepped(pos: Vector2)

const PARK := "park"
const TOWN := "town"
## Moves that carry the ranger far: the screen fades up again even when the
## map is the same one.
const CARRIED: Array[String] = ["trail", "wisp", "rescue", "debug"]

var _s: WeakRef
## The game, held weakly as the other owners hold it, so it can be freed.
var g: GameSession:
	get:
		return null if _s == null else _s.get_ref()
var maps: Dictionary = {}   # map id -> {kind, view, spawn, doors}


func _init(session: GameSession) -> void:
	_s = weakref(session)
	build_maps()


## The registry, built once everything it reads is made (the world, the
## building layouts, the town and its rooms).
func build_maps() -> void:
	maps = {}
	_add(PARK, "park", "world", g.world.spawn("station"), {})
	_add(TOWN, "town", "town", g.town.entry, {})
	for id: String in g.interiors:
		var lay: InteriorLayout = g.interiors[id]
		_add(id, "room", "room", lay.entry, lay.entries)
	for id: String in g.shops.rooms:
		var lay: InteriorLayout = g.shops.rooms[id]
		_add(id, "town_room", "room", lay.entry, lay.entries)


func _add(id: String, kind: String, view: String, spawn: Vector2, doors: Dictionary) -> void:
	if maps.has(id):
		push_error("Place: map %s is in two tables" % id)
		return
	maps[id] = {"kind": kind, "view": view, "spawn": spawn, "doors": doors.duplicate()}


func layout(map_id: String) -> InteriorLayout:
	if g.interiors.has(map_id):
		return g.interiors[map_id]
	return g.shops.rooms.get(map_id)


# --- where the ranger is ----------------------------------------------------------

## The ranger's map id: the park, a park building, the town, or a town room.
func map_id() -> String:
	if g.in_town:
		return g.town_inside if g.town_inside != "" else TOWN
	return g.location if g.location != "" else PARK


## Where the ranger stands on their own map.
func pos() -> Vector2:
	match kind():
		"town":
			return g.town_pos
		"room", "town_room":
			return g.interior_pos
	return g.outdoor_pos


func kind() -> String:
	return str(maps.get(map_id(), {}).get("kind", "park"))


func here() -> Dictionary:
	return {"map": map_id(), "pos": pos(), "facing": g.facing, "riding": g.vehicles.riding}


## Out of doors: the park or the town's street.
func outdoors() -> bool:
	return kind() in ["park", "town"]


func in_town() -> bool:
	return kind() in ["town", "town_room"]


## The room the ranger is in (a park building or a town room), or "".
func room() -> String:
	return map_id() if not outdoors() else ""


## The tile the ranger stands on, on their own map.
func tile() -> Vector2i:
	var p := pos()
	return Vector2i(floori(p.x), floori(p.y))


## Whether a spot on a map can be stood on.
func walkable(map: String, p: Vector2) -> bool:
	if not maps.has(map):
		return false
	var t := Vector2i(floori(p.x), floori(p.y))
	match str(maps[map]["kind"]):
		"park":
			return not g.world.is_solid(t)
		"town":
			return not g.town.is_solid(t)
	var lay := layout(map)
	return lay != null and t.x >= 0 and t.y >= 0 and t.x < lay.size.x and t.y < lay.size.y and not lay.is_solid(t)


# --- the one move -----------------------------------------------------------------

## Moves the ranger to `to` ({map, and optionally pos, door, facing, riding})
## by `via`, from anywhere: out of the room or town they're in, then in. A
## spot that can't be stood on becomes the map's spawn. Announces once; false
## (and nothing announced, nothing moved) for a map that isn't one or a
## building that is still shut.
func travel(to: Dictionary, via: String) -> bool:
	var map := str(to.get("map", ""))
	if not maps.has(map):
		push_warning("Place: no map %s" % map)
		return false
	if str(maps[map]["kind"]) == "room" and map != map_id() and not g.structures.is_open(map):
		g.enter_building(map)   # says what is still to do, and refuses
		return false
	var from := here()
	var door := str(to.get("door", "main"))
	if map != map_id():
		_leave_for(map, door)
		_enter(map, door)
	elif to.has("door"):
		_enter(map, door)
	if to.has("riding"):
		g.vehicles.ride(str(to["riding"]))
	if to.has("pos"):
		_put(map, to["pos"])
	if to.has("facing"):
		g.facing = int(to["facing"])
	place_changed.emit(from, here(), via)
	return true


## Out of wherever the ranger is, as far as the way to `map` needs: to the
## front of the door, and out of town to the park side of the gate.
func _leave_for(map: String, door: String) -> void:
	var was := map_id()
	match kind():
		"park":
			g.vehicles.ride("")
		"room":
			var side := map == PARK and door == "side" and g.side_door_tile(was).x >= 0
			g.outdoor_pos = g.side_door_front(was) if side else g.door_front(was)
			g.facing = GameSession.FACING_DOWN
		"town_room":
			g.town_pos = g.visit.door_spot(was)
			g.town_inside = ""
			g.facing = GameSession.FACING_DOWN
	g.location = ""
	if g.in_town and not str(maps[map]["kind"]) in ["town", "town_room"]:
		g.in_town = false
		g.outdoor_pos = g.visit.gate_front()
		g.facing = GameSession.FACING_RIGHT


## In at a door, or through the gate into town.
func _enter(map: String, door: String) -> void:
	var to := str(maps[map]["kind"])
	if to in ["town", "town_room"] and not g.in_town:
		g.in_town = true
		g.town_pos = g.town.entry
		g.facing = GameSession.FACING_LEFT
	if to in ["room", "town_room"]:
		var lay := layout(map)
		if to == "room":
			g.location = map
		else:
			g.town_inside = map
		g.interior_pos = lay.entries.get(door, lay.entry)
		g.facing = GameSession.FACING_UP


## Puts the ranger at a spot on the map they're now on, or at its spawn when
## the spot can't be stood on. A vehicle comes along where it can go, and is
## left behind where it can't.
func _put(map: String, p: Vector2) -> void:
	if g.vehicles.riding != "":
		if not g.vehicles.blocks(Vector2i(floori(p.x), floori(p.y))):
			_stand(p)
			return
		g.vehicles.ride("")
	_stand(p if walkable(map, p) else maps[map]["spawn"])


## Writes the spot on the ranger's own map.
func _stand(p: Vector2) -> void:
	match kind():
		"park":
			g.outdoor_pos = p
		"town":
			g.town_pos = p
		_:
			g.interior_pos = p


# --- walking ----------------------------------------------------------------------

## One step on the ranger's own map, announced as a step, not a move.
func step(p: Vector2) -> void:
	if p == pos():
		return
	_stand(p)
	stepped.emit(p)


func turn(way: int) -> void:
	g.facing = way


# --- asking, not moving -----------------------------------------------------------

## What `ask` answers as if the ranger stood at `at` ({map, and optionally
## pos}). Nobody is moved and nothing is announced.
func as_if(at: Dictionary, ask: Callable) -> Variant:
	var keep := [g.location, g.in_town, g.town_inside, g.outdoor_pos, g.town_pos, g.interior_pos]
	var map := str(at["map"])
	var to := str(maps[map]["kind"])
	g.location = map if to == "room" else ""
	g.in_town = to in ["town", "town_room"]
	g.town_inside = map if to == "town_room" else ""
	if at.has("pos"):
		_stand(at["pos"])
	var said: Variant = ask.call()
	g.location = keep[0]
	g.in_town = keep[1]
	g.town_inside = keep[2]
	g.outdoor_pos = keep[3]
	g.town_pos = keep[4]
	g.interior_pos = keep[5]
	return said


# --- a new game, and a save -------------------------------------------------------

## Not a move: a new game's ranger, outside the station door.
func new_game() -> void:
	g.location = ""
	g.in_town = false
	g.town_inside = ""
	g.town_pos = g.town.entry
	g.facing = GameSession.FACING_DOWN
	back_to_station()


## Not a move: a loaded ranger who can't stay where they were left.
func back_to_station() -> void:
	g.outdoor_pos = g.world.spawn("station")


## The ranger's place from a save's "ranger" block.
func from_dict(r: Dictionary) -> void:
	g.outdoor_pos = _vec(r["outdoor_pos"])
	g.interior_pos = _vec(r["interior_pos"])
	g.location = r["location"]
	g.facing = int(r["facing"])
	g.in_town = bool(r.get("in_town", false))
	g.town_inside = str(r.get("town_inside", ""))
	g.town_pos = _vec(r.get("town_pos", [g.town.entry.x, g.town.entry.y]))
	# 0.10.29 (tracker #142): a save from passing out in town had the ranger
	# both in town and in a park bed; the bed wins.
	if g.location != "":
		g.in_town = false
	if not g.in_town:
		g.town_inside = ""
	# A room's layout can change between versions: never load into a wall.
	if g.interiors.has(g.location):
		var lay: InteriorLayout = g.interiors[g.location]
		g.interior_pos = clear_spot(lay, g.interior_pos if walkable(g.location, g.interior_pos) else lay.entry)


## Once the town and its rooms are loaded: never in a wall there either.
func check_town() -> void:
	if g.in_town and not walkable(TOWN, g.town_pos):
		g.town_pos = g.town.entry
	if not g.shops.has_room(g.town_inside):
		g.town_inside = ""
	elif not walkable(g.town_inside, g.interior_pos):
		g.interior_pos = layout(g.town_inside).entry


## Once the station is furnished as saved: clear of what stands in it.
func check_station() -> void:
	if g.location == Home.STATION and not walkable(Home.STATION, g.interior_pos):
		g.interior_pos = clear_spot(layout(Home.STATION), layout(Home.STATION).entry)


func _vec(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


## The nearest point to p where the ranger's whole body is clear of walls and
## furniture: p itself if it is. Waking beside the tower's bed used to leave
## the ranger half inside the radio, unable to take a step (tracker #5).
func clear_spot(layout: InteriorLayout, p: Vector2) -> Vector2:
	var box_arr: Array = g.tuning.value("movement.ranger_box_tiles")
	var half := Vector2(float(box_arr[0]), float(box_arr[1])) / 2.0
	if not Mover.box_hits(p, half, layout.is_solid):
		return p
	var best := layout.entry
	var best_d := INF
	for y in layout.size.y:
		for x in layout.size.x:
			var c := Vector2(x + 0.5, y + 0.5)
			if Mover.box_hits(c, half, layout.is_solid) or layout.door_at(Vector2i(x, y)) != "":
				continue
			var d := c.distance_squared_to(p)
			if d < best_d:
				best_d = d
				best = c
	return best
