extends RefCounted
## 0.9.3: the split station (docs/Split Station Spec.md). A living half on
## the left with its own door and chest, an inside wall with a doorway, and
## the station half on the right; the kitchen's range in the woodstove's
## place; the bigger office; the kiosk moved east; old saves rearranged.


func _session() -> GameSession:
	var s := TestCase.new_session()
	s.visit.leave_town()
	return s


func test_one_room_two_halves(t: TestCase) -> void:
	var s := _session()
	var lay: InteriorLayout = s.interiors["ranger_station"]
	t.equal(lay.size, Vector2i(22, 11), "one room, 22 by 11")
	t.check(lay.is_solid(Vector2i(8, 4)), "the inside wall is solid (its gap is rows 5-8 since 0.9.8)")
	t.check(not lay.is_solid(Vector2i(8, 7)), "but its doorway is open")
	t.equal(lay.doors.size(), 2, "two doors out")
	t.equal(lay.door_at(Vector2i(4, 10)), "side", "the living half's door")
	t.equal(lay.door_at(Vector2i(15, 10)), "main", "the station's front door")
	for k: String in ["bed", "stove", "radio", "note_board", "shelf", "staff_board", "catalog", "workbench"]:
		t.check(not lay.find(k).is_empty(), "the %s is there" % k)
	var bed := lay.find("bed")
	t.check(int(bed["pos"][0]) < 8, "the bed is in the living half")
	t.check(int(lay.find("radio")["pos"][0]) > 8, "the radio is in the station half")
	t.check(s.home.way_ok(), "a clear way from both doors to everything")


func test_each_door_leads_into_its_half(t: TestCase) -> void:
	var s := _session()
	var side := s.side_door_tile("ranger_station")
	t.check(side.x >= 0, "the station has a side door outside")
	TestCase.put(s, s.side_door_front("ranger_station") + Vector2(0, -0.5))
	t.equal(s.structure_at_door(s.place.park_pos()), "ranger_station", "the side door is a way in")
	s.enter_building("ranger_station")
	t.check(s.place.pos().x < 8.0, "in through the side door: the living half")
	# Out through the living half's door.
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(4.5, 9.6)})
	for i in 30:
		s.move(Vector2.DOWN, 0.05)
		if not s.place.in_building():
			break
	t.check(not s.place.in_building(), "out through the living half's door")
	t.check(s.place.park_pos().distance_to(s.side_door_front("ranger_station")) < 0.6, "and standing in front of it")
	# The front door, as always.
	TestCase.put(s, s.door_front("ranger_station") + Vector2(0, -0.5))
	t.equal(s.structure_at_door(s.place.park_pos()), "ranger_station", "the front door")
	s.enter_building("ranger_station")
	t.check(s.place.pos().x > 8.0, "in through the front: the station half")


func test_two_chests(t: TestCase) -> void:
	var s := _session()
	t.check(s.structures.chests.has("ranger_station_home"), "the living half has its own chest")
	var home: Inventory = s.structures.chests["ranger_station_home"]
	var station: Inventory = s.structures.chests["ranger_station"]
	t.check(station.count("axe") > 0, "the starting tools are in the station chest")
	t.check(home.is_empty(), "the living chest starts empty")
	home.add("apple", 3)
	var d := s.to_dict()
	var s2 := TestCase.new_session()
	s2.from_dict(JSON.parse_string(JSON.stringify(d)))
	t.equal((s2.structures.chests["ranger_station_home"] as Inventory).count("apple"), 3, "and keeps its things")


func test_the_kitchen_and_the_office(t: TestCase) -> void:
	var s := _session()
	s.park.money.earn(0, "test", 20000)
	s.backpack.add("planks", 300)
	s.backpack.add("window_glass", 10)
	s.backpack.add("roofing", 20)
	s.home.order("shipshape")
	s.debug.finish_upgrade()
	s.home.order("kitchen")
	s.debug.finish_upgrade()
	var lay := s.home.layout()
	t.check(lay.find("stove").is_empty(), "the woodstove makes way")
	var rng := lay.find("range")
	t.equal(Vector2i(int(rng["pos"][0]), int(rng["pos"][1])), Vector2i(1, 8), "for the range, in its corner")
	var pantry := lay.find("pantry")
	t.equal(Vector2i(int(pantry["pos"][0]), int(pantry["pos"][1])), Vector2i(3, 6), "the pantry by the inside wall (moved in 0.10.21)")
	t.check(s.home.way_ok(), "nothing blocked")
	s.home.order("second_room")
	s.debug.finish_upgrade()
	t.equal(s.content.text("home_second_room"), "A bigger office", "the second room is now a bigger office")
	lay = s.home.layout()
	t.check(int(lay.find("reading_chair")["pos"][0]) > 21, "the reading chair in the new part")
	t.check(lay.furniture.any(func(f: Dictionary) -> bool: return str(f["id"]) == "bookcase"), "with a bookcase")
	t.check(s.home.way_ok(), "still nothing blocked")


func test_outside(t: TestCase) -> void:
	var s := _session()
	var p: Dictionary = s.world.structure_placement("ranger_station")
	t.check(s.world.is_solid(Vector2i(int(p["pos"][0]) - 2, int(p["pos"][1]) + 1)), "the living wing stands on the left")
	var kiosk := s.park.pad_center("gate_kiosk")
	t.check(kiosk.x > float(p["pos"][0]) + float(p["size"][0]) + 4.0, "the kiosk is east of the station, past the office")
	t.check(not s.world.is_solid(Vector2i(s.side_door_front("ranger_station"))), "the side door's front is clear")


func test_an_old_save_is_rearranged(t: TestCase) -> void:
	var s := _session()
	var d := s.to_dict()
	var h: Dictionary = d["home"]
	h.erase("layout")
	h["moved"] = {"bed": [9, 5]}
	h["placed"] = [{"id": "placed_1", "item": "deco_stool", "pos": [8, 5]}]
	var s2 := TestCase.new_session()
	s2.from_dict(JSON.parse_string(JSON.stringify(d)))
	t.check(s2.home.rearranged, "an old save is moved to the split station")
	var bed := s2.home.layout().find("bed")
	t.equal(Vector2i(int(bed["pos"][0]), int(bed["pos"][1])), Vector2i(1, 3), "the bed is back in its corner")
	t.equal(s2.home.placed.size(), 1, "the stool is kept")
	t.check(int(s2.home.placed[0]["pos"][0]) != 8, "but moved off the inside wall")
	t.check(s2.home.way_ok(), "and nothing is blocked")
