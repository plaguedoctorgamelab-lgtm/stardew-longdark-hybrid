extends RefCounted
## O2 piece p2 (D4): every way to move the ranger goes through Place, and
## each move is announced exactly once (place_changed; a walking step,
## stepped). No other script writes where the ranger is (check_rules.py,
## place_fields), and the follow-up jobs listen instead of being called.

var _heard: Array = []
var _steps: Array = []


func _session() -> GameSession:
	var s := TestCase.new_session()
	_heard = []
	_steps = []
	s.place.place_changed.connect(func(from: Dictionary, to: Dictionary, via: String) -> void: _heard.append([from, to, via]))
	s.place.stepped.connect(func(to: Vector2) -> void: _steps.append(to))
	return s


## One move: `go` runs, and exactly one announcement says how and where to.
func _one(t: TestCase, s: GameSession, what: String, via: String, map: String, go: Callable) -> void:
	_heard = []
	go.call()
	t.equal(_heard.size(), 1, "%s: one announcement" % what)
	if _heard.size() != 1:
		return
	t.equal(str(_heard[0][2]), via, "%s: by %s" % [what, via])
	t.equal(str((_heard[0][1] as Dictionary)["map"]), map, "%s: to %s" % [what, map])
	t.equal((_heard[0][1] as Dictionary)["pos"], s.place.pos(), "%s: and that is where the ranger is" % what)


func test_doors_and_the_gate(t: TestCase) -> void:
	var s := _session()
	s.town_open = true
	s.talking.welcome.welcomed = true
	_one(t, s, "in at a door", "door", Home.STATION, func() -> void: s.enter_building(Home.STATION))
	_one(t, s, "out at a door", "door", Place.PARK, func() -> void: s.leave_building())
	t.equal(s.place.park_pos(), s.door_front(Home.STATION), "in front of the door")
	_one(t, s, "through the gate", "gate", Place.TOWN, func() -> void: s.visit.enter_town())
	t.check(not s.town.people.is_empty(), "everyone is in their place on arrival")
	_one(t, s, "into a town room", "door", "percolator", func() -> void: s.visit.enter_town_room("percolator"))
	_one(t, s, "out of a town room", "door", Place.TOWN, func() -> void: s.visit.leave_town_room())
	_one(t, s, "back through the gate", "gate", Place.PARK, func() -> void: s.visit.leave_town())
	t.equal(s.place.park_pos(), s.visit.gate_front(), "at the park side of the gate")


## Walking: each step is announced once, on every kind of map, and is not an
## arrival; walking out of a door is.
func test_walking(t: TestCase) -> void:
	var s := _session()
	s.move(Vector2.RIGHT, 0.05)
	t.equal([_steps.size(), _heard.size()], [1, 0], "a step in the park")
	s.enter_building(Home.STATION)
	_steps = []
	_heard = []
	s.move(Vector2.UP, 0.05)
	t.equal([_steps.size(), _heard.size()], [1, 0], "a step in a park room")
	s.visit.enter_town()
	_steps = []
	_heard = []
	s.move(Vector2.LEFT, 0.05)
	t.equal([_steps.size(), _heard.size()], [1, 0], "a step in town")
	s.visit.enter_town_room("percolator")
	_steps = []
	_heard = []
	s.move(Vector2.UP, 0.05)
	t.equal([_steps.size(), _heard.size()], [1, 0], "a step in a town room")
	t.equal(_steps[0], s.place.pos(), "to where the ranger now stands")


func test_carried_to_bed(t: TestCase) -> void:
	var s := _session()
	_one(t, s, "passing out in the park", "rescue", Home.STATION, func() -> void: s.rest.collapse())
	s.leave_building()
	s.visit.enter_town()
	_one(t, s, "passing out in town", "rescue", Home.STATION, func() -> void: s.rest.collapse())
	t.check(not s.place.in_town() and s.place.town_room() == "", "out of town")


func test_waking_at_camp(t: TestCase) -> void:
	var s := _session()
	var bed := s.place.park_tile() + Vector2i(1, 1)
	s.camping.from_dict({"camp": {"bed": [bed.x, bed.y], "fire": [bed.x + 1, bed.y], "fire_minutes": 0, "ember": false}})
	_one(t, s, "waking at camp", "camp", Place.PARK, func() -> void: s.camping.camp_sleep())
	t.equal(s.place.park_pos(), Vector2(bed) + Vector2(0.5, 0.5), "by the bedroll")


func test_trail_travel(t: TestCase) -> void:
	var s := _session()
	ParkHelpers.open_route(s, "cabin")
	s.sites.sites_found["old_cabin"] = true
	s.jobs.travel_open["old_cabin"] = true
	TestCase.put(s, s.door_front(Home.STATION))
	_one(t, s, "trail travel", "trail", Place.PARK, func() -> void: s.travel.travel_to("old_cabin"))
	t.equal(s.place.park_pos(), s.sites.site_door("old_cabin"), "at the cabin")


## Travel somewhere the canoe can't go: on foot, to the place asked for, with
## the canoe left where it was.
func test_trail_travel_from_the_canoe(t: TestCase) -> void:
	var s := _session()
	s.jobs.unlocks["canoe"] = true
	s.vehicles.place_new()
	s.vehicles.board("canoe")
	var left := s.vehicles.canoe_pos
	var to := s.door_front(Home.STATION)
	_one(t, s, "out of the canoe", "trail", Place.PARK, func() -> void: s.place.travel({"map": Place.PARK, "pos": to}, "trail"))
	s.vehicles.update()
	t.equal([s.place.park_pos(), s.place.riding, s.vehicles.canoe_pos], [to, "", left], "there on foot, the canoe where it was")


## Every place the trails, the wisps and the doors lead to can be stood on,
## so the spot check never sends the ranger elsewhere.
func test_known_spots_can_be_stood_on(t: TestCase) -> void:
	var s := _session()
	for r: Dictionary in s.content.rows("sites"):
		s.jobs.travel_open[r["id"]] = true
	s.jobs.travel_open["bridge"] = true
	var places := s.travel.travel_places()
	for id: String in places:
		t.check(s.place.walkable(Place.PARK, places[id]), "the trail's end at %s" % id)
	for id: String in Year.SHELTERS + [Home.STATION]:
		t.check(s.place.walkable(Place.PARK, s.year.wisp_spot(id)), "the wisps' end at %s" % id)
	t.check(s.place.walkable(Place.PARK, s.visit.gate_front()), "the gate")


func test_vehicles(t: TestCase) -> void:
	var s := _session()
	for kind: String in ["canoe", "cart", "railcar"]:
		s.jobs.unlocks[kind] = true
		s.vehicles.place_new()
		var at: Vector2 = s.vehicles.get(kind + "_pos")
		if at == Vector2.INF:
			s.vehicles.set(kind + "_pos", s.vehicles._point(kind))
			at = s.vehicles.get(kind + "_pos")
		_one(t, s, "boarding the " + kind, kind, Place.PARK, func() -> void: s.vehicles.board(kind))
		t.equal(s.place.park_pos(), at, "in the %s where it lies" % kind)
		t.equal([(_heard[0][0] as Dictionary)["riding"], (_heard[0][1] as Dictionary)["riding"]], ["", kind], "the announcement says what is ridden")
		s.vehicles.leave()
		t.equal(s.place.riding, "", "out of the %s" % kind)
		t.equal(_heard.size(), 2, "stepping out of the %s: one more" % kind)
		t.equal((_heard[-1][1] as Dictionary)["riding"], "", "on foot again")


## A cart left where the ground has since closed (a ford the melt floods) is
## got into where it lies, not from the station.
func test_a_vehicle_on_closed_ground(t: TestCase) -> void:
	var s := _session()
	s.jobs.unlocks["cart"] = true
	s.vehicles.place_new()
	var at: Vector2 = s.vehicles.cart_pos
	s.world.set_blocked(Vector2i(at), true)
	s.vehicles.board("cart")
	t.equal([s.place.park_pos(), s.place.riding], [at, "cart"], "in the cart where it lies")


func test_lift_and_wisps(t: TestCase) -> void:
	var s := _session()
	s.clock.set_minute(1380)
	s.wildlife.refresh_creatures()
	TestCase.put(s, s.far.spot("upfalls"))
	_one(t, s, "the lift up", "lift", Place.PARK, func() -> void: s.far._lift())
	t.equal(s.place.park_pos(), s.far.ledge_pos() + Vector2(0, 0.4), "on the ledge")
	_one(t, s, "the lift down", "lift", Place.PARK, func() -> void: s.far._lift())
	s.year.wisp_lanterns[Home.STATION] = true
	_one(t, s, "the wisp road", "wisp", Place.PARK, func() -> void: s.year.travel(Home.STATION))
	t.equal(s.place.park_pos(), s.year.wisp_spot(Home.STATION), "by the station's lantern")


## Back a step into the square: a step, not an arrival.
func test_staying_at_a_festival(t: TestCase) -> void:
	var s := _session()
	s.visit.enter_town()
	s.festivals.active = str(s.content.rows("festivals")[0]["id"])
	_heard = []
	s.festivals.stay()
	t.equal([_steps.size(), _heard.size()], [1, 0], "one step")


## The follow-up jobs hear every move: a survey stops, the trail tracker
## starts again, the events log has it.
func test_followups_hear_every_move(t: TestCase) -> void:
	var s := _session()
	TestCase.put(s, s.door_front(Home.STATION))
	s.year.wisp_lanterns[Home.STATION] = true
	s.surveys.survey_steps_left = 3
	s.year.travel(Home.STATION)
	t.equal(s.surveys.survey_steps_left, 0, "a survey stops when the wisps carry the ranger off")
	t.equal(s._last_tile, s.place.park_tile(), "the trail tracker knows the new tile")
	t.equal(str(s.events[-1]["kind"]), "travel", "the events log has it")


## Asking "what if the ranger stood here" moves nobody and tells nobody.
func test_as_if(t: TestCase) -> void:
	var s := _session()
	s.enter_building(Home.STATION)
	var was := s.place.here()
	_heard = []
	var seen: Dictionary = s.place.as_if({"map": Place.TOWN, "pos": Vector2(9, 9)}, func() -> Dictionary: return s.place.here())
	t.equal([seen["map"], seen["pos"]], [Place.TOWN, Vector2(9, 9)], "asked as if in town")
	t.equal(s.place.here(), was, "and back where they were")
	s.guide.x_hint_at(s.place.pos())
	t.equal([_heard.size(), _steps.size()], [0, 0], "nothing announced")


## The old signals are gone: one announcement, one owner.
func test_one_signal(t: TestCase) -> void:
	var s := _session()
	t.check(not s.has_signal("location_changed") and not s.has_signal("town_changed"), "location_changed and town_changed are gone")
