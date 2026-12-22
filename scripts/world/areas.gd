class_name Areas
extends RefCounted
## Since the Region Development Spec (0.10.48) the park has six areas, in
## order, with their shapes in park_areas (scripts/game/regions.gd): Lantern
## Meadows (with Kettle Pond and Static Tower), the Hollowpine Woods, the
## Northern Line, River and Swamp, Skull Lake North and Skull Lake South.
## Before that, three (Improvements Spec, section 1):
## - Lantern Meadows: ring one, the entrance, the gate and the station's
##   meadows out to the forest edge, the outlook and the old cabin;
## - the Hollowpine Woods: ring two, the huge first forest out to the Dusk
##   River;
## - Skull Lake Country: ring three, the far bank.
## Their borders are the rings' own, from the world data. Walking into one
## shows its banner, at most once an hour of game time for each.

const NAMES: Array[String] = ["lantern_meadows", "hollowpine_woods", "skull_lake_country"]

var _s: WeakRef
var content: ContentDB
var current: String = ""                 # the area the ranger is in
var _banner_at: Dictionary = {}          # area -> absolute minute its banner last showed
var _r1: Rect2i
var _far_x: float = INF


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	var o := session.world.ring_one_offset()
	var sz: Array = session.world.meta.get("ring_one_size", [384, 256])
	_r1 = Rect2i(o, Vector2i(int(sz[0]), int(sz[1])))
	var box: Array = session.world.meta.get("far_bank_box", [])
	if not box.is_empty():
		_far_x = float(box[0]) + 24.0


func s() -> GameSession:
	return _s.get_ref()


## The six areas, in order.
func names() -> Array[String]:
	var g := s()
	if g != null and g.regions != null and not g.regions.area_ids().is_empty():
		return g.regions.area_ids()
	return NAMES


## The area a world position is in.
func area_at(pos: Vector2) -> String:
	var g := s()
	if g != null and g.regions != null and not g.regions.area_ids().is_empty():
		return g.regions.area_at(pos)
	if _r1.has_point(Vector2i(floori(pos.x), floori(pos.y))):
		return "lantern_meadows"
	if pos.x >= _far_x:
		return "skull_lake_country"
	return "hollowpine_woods"


## Where an area's emblem goes on the map: the middle of its land.
func center(area: String) -> Vector2:
	var g := s()
	if g.regions != null and g.regions.area_center(area) != Vector2.INF:
		return g.regions.area_center(area)
	match area:
		"lantern_meadows":
			return Vector2(_r1.get_center())
		"skull_lake_country":
			return g.world.landmark_pos("skull_lake") + Vector2(0, -150)
		_:
			return g.world.landmark_pos("static_tower") + Vector2(0, -60)


func name_of(area: String) -> String:
	return content.text("area_" + area)


## Each step outdoors: the area now, and its banner when newly walked into.
## Returns the area to announce, or "".
func update() -> String:
	var g := s()
	if g.place.in_building() or g.place.in_town():
		return ""
	var a := area_at(g.place.park_pos())
	if a == current:
		return ""
	var was := current
	current = a
	if was == "":
		return ""          # the first look round after loading: no banner
	var now := g.clock.absolute_day() * 1440 + g.clock.minute
	if _banner_at.has(a) and now - int(_banner_at[a]) < 60:
		return ""
	_banner_at[a] = now
	return a


func to_dict() -> Dictionary:
	return {"current": current}


## No area entered yet.
func new_game() -> void:
	current = ""
	_banner_at = {}


func from_dict(d: Dictionary) -> void:
	current = str(d["current"])
	_banner_at = {}
