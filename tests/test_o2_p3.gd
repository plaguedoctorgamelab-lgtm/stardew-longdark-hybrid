extends RefCounted
## O2 piece p3 (D4): Place holds where the ranger is, and everyone asks it.
## The nine old fields are gone; the version 2 save still opens and is still
## written; the map's view comes from the registry.

const OLD: Array[String] = ["location", "outdoor_pos", "interior_pos", "town_pos", "in_town", "town_inside", "facing", "door_in"]


func test_the_old_fields_are_gone(t: TestCase) -> void:
	var s := TestCase.new_session()
	for f: String in OLD:
		t.check(not f in s, "the session has no %s" % f)
	t.check(not "riding" in s.vehicles, "vehicles no longer hold what is ridden")
	t.check(not "_near_place" in s.travel, "nor trail travel where the ranger is")


## Place's questions, in the four kinds of place. In a building the ranger is
## at its door as the park sees it; in a shop, in front of it on the street.
func test_the_questions(t: TestCase) -> void:
	var s := TestCase.new_session()
	var p := s.place
	TestCase.put(s, s.world.spawn("station"))
	t.equal([p.building(), p.in_building(), p.town_room(), p.in_town_room()], ["", false, "", false], "in the park")
	t.equal(p.park_pos(), p.pos(), "the park spot is the spot")
	TestCase.put(s, {"map": Home.STATION})
	t.equal([p.building(), p.in_building(), p.in_town(), p.town_room()], [Home.STATION, true, false, ""], "in the station")
	t.equal(p.park_pos(), s.door_front(Home.STATION), "at its door, as the park sees it")
	TestCase.put(s, {"map": Place.TOWN})
	t.equal([p.building(), p.in_town(), p.town_room()], ["", true, ""], "in town")
	t.equal([p.park_pos(), p.street_pos()], [s.visit.gate_front(), p.pos()], "at the gate, as the park sees it")
	TestCase.put(s, {"map": "percolator"})
	t.equal([p.building(), p.in_building(), p.in_town(), p.town_room(), p.in_town_room()], ["", false, true, "percolator", true], "in a shop")
	t.equal([p.park_pos(), p.street_pos()], [s.visit.gate_front(), s.visit.door_spot("percolator")], "at the gate, and at the shop's door")


## A version 2 save, in each kind of place: the ranger is where they were.
func test_a_save_keeps_the_place(t: TestCase) -> void:
	for at: String in [Place.PARK, Home.STATION, Place.TOWN, "percolator"]:
		var s := TestCase.new_session()
		TestCase.put(s, {"map": at, "facing": GameSession.FACING_LEFT})
		var r: Dictionary = s.to_dict()["ranger"]
		for k: String in OLD.slice(0, 7):
			t.check(r.has(k), "the version 2 block still has %s" % k)
		var s2 := TestCase.new_session()
		s2.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
		var a := s.place.here()
		var b := s2.place.here()
		t.equal([b["map"], b["facing"]], [a["map"], a["facing"]], "%s: the same map, facing the same way" % at)
		t.check((a["pos"] as Vector2).distance_to(b["pos"]) < 0.01, "%s: the same spot" % at)
		t.check(s.place.park_pos().distance_to(s2.place.park_pos()) < 0.01, "%s: the same park spot" % at)


## 0.10.29 (tracker #142): both in town and in a park bed; the bed wins.
func test_an_old_muddled_save(t: TestCase) -> void:
	var s := TestCase.new_session()
	TestCase.put(s, {"map": Home.STATION})
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	d["ranger"]["in_town"] = true
	d["ranger"]["town_inside"] = "percolator"
	s.from_dict(d)
	t.equal(s.place.map_id(), Home.STATION, "in the bed's building")


## In at the side door when that is the one in reach.
func test_the_side_door(t: TestCase) -> void:
	var s := TestCase.new_session()
	TestCase.put(s, s.side_door_front(Home.STATION))
	s.enter_building(Home.STATION)
	t.equal(s.place.pos(), s.place.layout(Home.STATION).entries["side"], "in at the side")
	TestCase.put(s, s.door_front(Home.STATION))
	s.enter_building(Home.STATION)
	t.equal(s.place.pos(), s.place.layout(Home.STATION).entries["main"], "in at the front")
