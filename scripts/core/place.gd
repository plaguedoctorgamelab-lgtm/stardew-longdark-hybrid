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
## O2 piece p1: Place reads the session's position fields and moves through
## the session's own move functions. In p2 every move comes here; in p3 the
## fields go and Place holds the ranger's place itself.

## Every move, once: where from, where to, and how ("walk", "door", "gate",
## "warp", ...). Each place is {map, pos, facing, riding}.
signal place_changed(from: Dictionary, to: Dictionary, via: String)

const PARK := "park"
const TOWN := "town"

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

## Moves the ranger to `to` ({map, and optionally pos, door, facing}) by
## `via`, from anywhere: out of the room or town they're in, then in. A spot
## that can't be stood on becomes the map's spawn. Announces once; false
## (and nothing announced, nothing moved) for a map that isn't one or a
## building that is still shut.
func travel(to: Dictionary, via: String = "walk") -> bool:
	var map := str(to.get("map", ""))
	if not maps.has(map):
		push_warning("Place: no map %s" % map)
		return false
	var target := str(maps[map]["kind"])
	if target == "room" and map != map_id() and not g.structures.is_open(map):
		g.enter_building(map)   # says what is still to do, and refuses
		return false
	var from := here()
	var door := str(to.get("door", "main"))
	_leave_for(map, target, door)
	_enter(map, target, door)
	if to.has("pos"):
		_put(map, to["pos"])
	if to.has("facing"):
		g.facing = int(to["facing"])
	place_changed.emit(from, here(), via)
	return true


## Out of wherever the ranger is, as far as the way to `map` needs.
func _leave_for(map: String, target: String, door: String) -> void:
	if map == map_id():
		return
	match kind():
		"room":
			g.leave_building(door if target == "park" else "main")
		"town_room":
			g.visit.leave_town_room()
	if kind() == "town" and not target in ["town", "town_room"]:
		g.visit.leave_town()


## In, from the park or the town's street.
func _enter(map: String, target: String, door: String) -> void:
	if map == map_id():
		return
	match target:
		"room":
			g.enter_building(map, door)
		"town":
			g.visit.enter_town()
		"town_room":
			g.visit.enter_town()
			g.visit.enter_town_room(map)


## Puts the ranger at a spot on the map they're now on, or at its spawn when
## the spot can't be stood on.
func _put(map: String, p: Vector2) -> void:
	var at: Vector2 = p if walkable(map, p) else maps[map]["spawn"]
	match str(maps[map]["kind"]):
		"park":
			g.outdoor_pos = at
		"town":
			g.town_pos = at
		_:
			g.interior_pos = at
