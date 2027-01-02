class_name TestCase
extends RefCounted
## Collects the results of one test.

var name: String
var failures: Array[String] = []


func _init(test_name: String) -> void:
	name = test_name


func check(condition: bool, what: String) -> bool:
	if not condition:
		failures.append(what)
	return condition


func equal(actual: Variant, expected: Variant, what: String) -> bool:
	if typeof(actual) in [TYPE_FLOAT, TYPE_INT] and typeof(expected) in [TYPE_FLOAT, TYPE_INT]:
		if absf(float(actual) - float(expected)) > 0.0001:
			failures.append("%s: expected %s, got %s" % [what, expected, actual])
			return false
		return true
	if actual != expected:
		failures.append("%s: expected %s, got %s" % [what, expected, actual])
		return false
	return true


func near(actual: float, expected: float, tolerance: float, what: String) -> bool:
	if absf(actual - expected) > tolerance:
		failures.append("%s: expected %.3f within %.3f, got %.3f" % [what, expected, tolerance, actual])
		return false
	return true


## A fresh game with a fixed seed, saving to a test folder.
static func new_session(seed_value: int = 12345) -> GameSession:
	var s := GameSession.new()
	s.save_path = "user://test_saves/slot_test.json"
	s.new_game(seed_value)
	# Older tests expect jobs and favors to join as they come; the Talking
	# and Favors tests turn this off to test Take it or Leave it.
	s.favors.auto_take = true
	s.jobs.auto_take = true
	# Older tests start with Get the Station Shipshape, as before First Days.
	old_opening(s)
	return s


## Turns the First Days opening off and gives the first job it replaced
## (Get the Station Shipshape): the start the older tests are written for.
## Only tests do this; every real game plays First Days.
static func old_opening(s: GameSession) -> void:
	s.first.on = false
	s.jobs.forget(FirstDays.CHAIN)
	s.jobs.add("station_shipshape", "given")
	s.jobs.mark_dirty()


## Puts the ranger somewhere, through Place's one move (O2 p3): `where` is a
## spot in the park, or {map, and optionally pos, door, facing}. A test may
## stand the ranger where a player couldn't walk (in the bushes, by a wall):
## the last step is exact. A building still shut is opened as if for debug.
static func put(s: GameSession, where: Variant) -> void:
	var to: Dictionary = where if where is Dictionary else {"map": Place.PARK, "pos": where}
	var map := str(to["map"])
	if str(s.place.maps[map]["kind"]) == "room" and not s.structures.is_open(map):
		s.debug.repair_all(map, true)
	s.place.travel(to, "test")
	if to.has("pos"):
		s.place.step(to["pos"])


## A new game with the First Days opening (0.10.25): the day-1 chain.
static func new_first_days_session(seed_value: int = 12345) -> GameSession:
	var s := GameSession.new()
	s.save_path = "user://test_saves/slot_test.json"
	s.new_game(seed_value)
	return s


## The railcar driven along the line from x to x with left or right held.
## Whether it got there: it stops short at whatever is in its way.
static func drives(s: GameSession, from: float, to: float) -> bool:
	s.place.ride("")
	s.vehicles.railcar_pos = s.vehicles.on_the_rails(from)
	s.vehicles.board("railcar")
	var way := signf(to - from)
	while (to - s.place.park_pos().x) * way > 0.0:
		var was := s.place.park_pos().x
		s.move(Vector2(way, 0), 0.1)
		s.vehicles.update()
		if is_equal_approx(s.place.park_pos().x, was):
			return false
	return true


## Takes out of an upgraded save what version 13 added, to compare it with an older one.
static func before_v13(o: Dictionary, was: Dictionary) -> void:
	if o["wardrobe"].get("look") == {}:
		o["wardrobe"].erase("look")   # version 15: no look chosen
	for key: String in ["found", "tries"]:
		if o["wildlife"].get(key) == {}:
			o["wildlife"].erase(key)   # and no rocks
	# Version 14 hangs the tools on the belt (test_tools_and_keys looks at that).
	o["backpack"] = was["backpack"]
	o["session"]["selected_slot"] = was["session"]["selected_slot"]
	o["first_days"]["hints"] = was["first_days"]["hints"]
	for key: String in ["told", "gift_day", "pictured"]:
		(o["pet"] as Dictionary).erase(key)
	(o["forage"] as Dictionary).erase("left")
	(o["forage"] as Dictionary).erase("rain")
	(o["home"] as Dictionary).erase("trunks")
	for id: String in o["home_life"]["shelters"]:
		(o["home_life"]["shelters"][id] as Dictionary).erase("trunks")


## A save from a report, brought up to this version as opening its file would.
static func upgraded(d: Dictionary) -> Dictionary:
	SaveSystem.upgrade(d)
	return d


## Holds a thing the ranger has: a tool off the belt, anything else from the pack.
static func hold(s: GameSession, item: String) -> void:
	var peg := s.backpack.peg_of(item)
	if peg >= 0 and s.backpack.item_at(peg) == item:
		s.selected_slot = peg
		return
	for i in s.backpack.size():
		if s.backpack.item_at(i) == item:
			s.selected_slot = i
			return
