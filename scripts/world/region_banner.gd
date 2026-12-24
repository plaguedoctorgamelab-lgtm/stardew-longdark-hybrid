class_name RegionBanner
extends RefCounted
## The sign that shows on walking into a region, at most once an hour of game
## time for each, and on walking into town (One Game Spec, g2). The regions
## themselves (their order, shapes and what opens them) belong to
## scripts/game/regions.gd.

const TOWN := "humdrum"                  # the town's sign: region_humdrum in the text table

var _s: WeakRef
var content: ContentDB
var current: String = ""                 # the region the ranger is in
var _banner_at: Dictionary = {}          # region -> absolute minute its banner last showed
var _in_town: bool = false               # as of the last look
var _looked: bool = false                # whether there was one since loading


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content


func s() -> GameSession:
	return _s.get_ref()


## The six regions, in order.
func names() -> Array[String]:
	return s().regions.region_ids()


## The region a world position is in.
func region_at(pos: Vector2) -> String:
	return s().regions.region_at(pos)


## Where a region's emblem goes on the map: the middle of its land.
func center(region: String) -> Vector2:
	return s().regions.region_center(region)


func name_of(region: String) -> String:
	return content.text("region_" + region)


## Each step outdoors: the region now, and its banner when newly walked into.
## Returns the region to announce, or "".
func update() -> String:
	var g := s()
	if g.place.in_building():
		return ""
	var entered: bool = g.place.in_town() and not _in_town and _looked
	_in_town = g.place.in_town()
	_looked = true
	if _in_town:
		return _due(TOWN) if entered else ""
	var a := region_at(g.place.park_pos())
	if a == current:
		return ""
	var was := current
	current = a
	if was == "":
		return ""          # the first look round after loading: no banner
	return _due(a)


## The sign's name, unless it showed within the last while; then "".
func _due(a: String) -> String:
	var g := s()
	var now := g.message_minute()
	if _banner_at.has(a) and now - int(_banner_at[a]) < g.tuning.integer("map.region_sign_minutes"):
		return ""
	_banner_at[a] = now
	return a


func to_dict() -> Dictionary:
	return {"current": current}


## No region entered yet.
func new_game() -> void:
	current = ""
	_banner_at = {}
	_looked = false


func from_dict(d: Dictionary) -> void:
	current = str(d["current"])
	_banner_at = {}
	_looked = false
