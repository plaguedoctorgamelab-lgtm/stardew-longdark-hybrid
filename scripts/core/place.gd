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
## Doors, the gate, trails, vehicles, the lift, the wisps, camp and rescues
## call travel; walking calls step. What follows from a move listens to
## place_changed. Nothing else holds where the ranger is or writes it (O2
## piece p3; tools/check_rules.py, place_fields).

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

# The place itself. Spots are in tiles, on the ranger's own map; the point is
# the middle of the feet.
var _map: String = PARK
var _kind: String = "park"
var _pos: Vector2 = Vector2.ZERO
var facing: int = GameSession.FACING_DOWN
var riding: String = ""   # "", "canoe", "cart" or "railcar"
var at: String = ""       # the trail's place the ranger has come to (TrailTravel counts the visits)
# Off the park, where the park has the ranger (a building's door, the gate);
# off the street, where the street has them. Set with the map.
var _park: Vector2 = Vector2.ZERO
var _street: Vector2 = Vector2.ZERO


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
	return _map


## Where the ranger stands on their own map.
func pos() -> Vector2:
	return _pos


func kind() -> String:
	return _kind


func here() -> Dictionary:
	return {"map": _map, "pos": _pos, "facing": facing, "riding": riding}


## What draws the ranger's map: "world", "town" or "room".
func view() -> String:
	return str(maps[_map]["view"])


## Out of doors: the park or the town's street.
func outdoors() -> bool:
	return _kind == "park" or _kind == "town"


func in_town() -> bool:
	return _kind == "town" or _kind == "town_room"


## The room the ranger is in (a park building or a town room), or "".
func room() -> String:
	return "" if outdoors() else _map


## The park building the ranger is in, or "".
func building() -> String:
	return _map if _kind == "room" else ""


func in_building() -> bool:
	return _kind == "room"


## The town room the ranger is in, or "".
func town_room() -> String:
	return _map if _kind == "town_room" else ""


func in_town_room() -> bool:
	return _kind == "town_room"


## Where the park has the ranger: their spot, or the door of the building
## they're in, or the gate while they're in town. So the park's own rules
## (what is near, who comes by) carry on whatever map the ranger is on.
func park_pos() -> Vector2:
	return _pos if _kind == "park" else _park


func park_tile() -> Vector2i:
	var p := park_pos()
	return Vector2i(floori(p.x), floori(p.y))


## Where the town's street has the ranger: their spot, or the front of the
## town room they're in.
func street_pos() -> Vector2:
	return _pos if _kind == "town" else _street


## The tile the ranger stands on, on their own map.
func tile() -> Vector2i:
	return Vector2i(floori(_pos.x), floori(_pos.y))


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
	if map != _map:
		var side := _kind == "room" and map == PARK and door == "side" and g.side_door_tile(_map).x >= 0
		var out := g.side_door_front(_map) if side else park_pos()
		var street := street_pos()
		var was := _kind
		if was == "park":
			ride("")
		_go(map)
		_arrive(was, door, out, street)
	elif to.has("door"):
		_arrive(_kind, door, _pos, _pos)
	if to.has("riding"):
		ride(str(to["riding"]))
	if riding != "" and to.has("riding") and to.has("pos"):
		_pos = to["pos"]   # getting in, where the vehicle lies, whatever is there now
	elif to.has("pos"):
		_put(map, to["pos"])
	if to.has("facing"):
		facing = int(to["facing"])
	place_changed.emit(from, here(), via)
	return true


## On another map, with where the park and the street have the ranger now.
func _go(map: String) -> void:
	_map = map
	_kind = str(maps[map]["kind"])
	if _kind != "park":
		_park = g.door_front(map) if _kind == "room" else g.visit.gate_front()
	if _kind != "town":
		_street = g.visit.door_spot(map) if _kind == "town_room" else g.town.entry


## In at a door, out in front of one (`out` in the park, `street` in town),
## or through the gate.
func _arrive(was: String, door: String, out: Vector2, street: Vector2) -> void:
	match _kind:
		"park":
			_pos = out
			facing = GameSession.FACING_DOWN if was == "room" else GameSession.FACING_RIGHT
		"town":
			_pos = street if was == "town_room" else g.town.entry
			facing = GameSession.FACING_DOWN if was == "town_room" else GameSession.FACING_LEFT
		_:
			var lay := layout(_map)
			_pos = lay.entries.get(door, lay.entry)
			facing = GameSession.FACING_UP


## Puts the ranger at a spot on the map they're now on, or at its spawn when
## the spot can't be stood on. A vehicle comes along where it can go, and is
## left behind where it can't.
func _put(map: String, p: Vector2) -> void:
	if riding != "":
		if not g.vehicles.blocks(Vector2i(floori(p.x), floori(p.y))):
			_pos = p
			return
		ride("")
	_pos = p if walkable(map, p) else maps[map]["spawn"]


# --- walking ----------------------------------------------------------------------

## One step on the ranger's own map, announced as a step, not a move.
func step(p: Vector2) -> void:
	if p == _pos:
		return
	_pos = p
	stepped.emit(p)


func turn(way: int) -> void:
	facing = way


## What the ranger rides from here on ("" on foot).
func ride(kind_of: String) -> void:
	riding = kind_of


## The trail's place the ranger has come to, or "" once well away from it.
func come_to(id: String) -> void:
	at = id


# --- asking, not moving -----------------------------------------------------------

## What `ask` answers as if the ranger stood at `at` ({map, and optionally
## pos}). Nobody is moved and nothing is announced.
func as_if(where: Dictionary, ask: Callable) -> Variant:
	var keep := [_map, _kind, _pos, _park, _street]
	var park := park_pos()
	_go(str(where["map"]))
	_pos = where.get("pos", park if _kind == "park" else maps[_map]["spawn"])
	var said: Variant = ask.call()
	_map = keep[0]
	_kind = keep[1]
	_pos = keep[2]
	_park = keep[3]
	_street = keep[4]
	return said


# --- a new game, and a save -------------------------------------------------------

## Not a move: a new game's ranger, outside the station door.
func new_game() -> void:
	facing = GameSession.FACING_DOWN
	riding = ""
	at = ""
	back_to_station()


## Not a move: a loaded ranger who can't stay where they were left.
func back_to_station() -> void:
	_go(PARK)
	_pos = g.world.spawn("station")


## Version 2's "ranger" block (until O5): a spot for each kind of map.
func to_dict() -> Dictionary:
	var park := park_pos()
	var street := street_pos()
	var inside := _pos if room() != "" else Vector2.ZERO
	return {
		"outdoor_pos": [park.x, park.y],
		"interior_pos": [inside.x, inside.y],
		"location": building(),
		"facing": facing,
		"in_town": in_town(),
		"town_pos": [street.x, street.y],
		"town_inside": town_room(),
	}


## The ranger's place from that block. 0.10.29 (tracker #142): a save from
## passing out in town had the ranger both in town and in a park bed; the bed
## wins.
func from_dict(r: Dictionary) -> void:
	facing = int(r["facing"])
	var inside := _vec(r["interior_pos"])
	var in_room := str(r["location"])
	var shop := str(r.get("town_inside", ""))
	if in_room != "":
		_go(in_room)
		var lay := layout(in_room)
		# A room's layout can change between versions: never load into a wall.
		_pos = clear_spot(lay, inside if walkable(in_room, inside) else lay.entry)
	elif not bool(r.get("in_town", false)):
		_go(PARK)
		_pos = _vec(r["outdoor_pos"])
	elif g.shops.has_room(shop):
		_go(shop)
		_pos = inside
	else:
		_go(TOWN)
		_pos = _vec(r["town_pos"]) if r.has("town_pos") else g.town.entry


## Once the town and its rooms are loaded: never in a wall there either.
func check_town() -> void:
	if in_town() and not walkable(_map, _pos):
		_pos = g.town.entry if _kind == "town" else layout(_map).entry


## Once the station is furnished as saved: clear of what stands in it.
func check_station() -> void:
	if _map == Home.STATION and not walkable(_map, _pos):
		_pos = clear_spot(layout(_map), layout(_map).entry)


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
