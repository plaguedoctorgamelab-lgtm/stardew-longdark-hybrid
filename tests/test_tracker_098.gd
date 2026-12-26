extends RefCounted
## 0.9.8: Mark's tracker items #66-#71 from the 0.9.7 play test.


## #66: the station's inside wall has a wide gap, as in the Stardew picture.
func test_wide_doorway(t: TestCase) -> void:
	var s := TestCase.new_session()
	var lay: InteriorLayout = s.interiors["ranger_station"]
	for y in range(5, 9):
		t.check(not lay.is_inner_wall(Vector2i(lay.inner_x, y)), "row %d open" % y)
	t.check(lay.is_inner_wall(Vector2i(lay.inner_x, 4)), "wall above the gap")
	t.check(lay.is_inner_wall(Vector2i(lay.inner_x, 9)), "and below")


## #67: a new animal close by says how to log it, once a day.
func test_animal_nudge(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.set_time(9 * 60)
	s.leave_building()
	s.wildlife.update(0.1)
	t.check(not s.wildlife.animals.is_empty(), "animals out")
	var a: Dictionary = s.wildlife.animals[0]
	TestCase.put(s, Vector2(a["pos"]) + Vector2(3, 0))
	var said: Array[String] = []
	s.message.connect(func(m: String) -> void: said.append(m))
	s.wildlife._nudge()
	t.check(said.size() == 1 and said[0].contains("field guide"), "says how to log it")
	s.wildlife._nudge()
	t.equal(said.size(), 1, "only once")


## #68: the logging camp has no door or post: X at its spot opens it.
func test_bare_site_opens_at_its_spot(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.leave_building()
	s.sites.sites_found["logging_camp"] = true
	TestCase.put(s, s.sites.site_door("logging_camp"))
	var reach := s.tuning.num("world.interact_reach_tiles")
	t.equal(s.hands.bare_site_in_reach(reach), "logging_camp", "still to map: X maps it")
	s.map.mark_landmark("logging_camp")
	t.equal(s.hands.bare_site_in_reach(reach), "", "mapped, not ready: nothing")
	for step in GameSession.SITE_STEPS:
		s.debug.site_step("logging_camp", step, true)
	t.equal(s.hands.bare_site_in_reach(reach), "logging_camp", "ready: X declares it open")
	s.hands.interact()
	t.equal(s.pending_confirm, "open_site", "asks to open it")


## #69: the bridge's mend spot is in hammer reach from the bank, and a
## repair says what it takes and what it used.
func test_bridge_in_reach_and_repairs_say_what(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.jobs.spots_done["rail_gate"] = true          # 0.11.64: it waits for the Northern Line
	s.jobs.refresh_spots()
	var p := s.jobs.spot_pos("bridge_mend")
	t.check(not s.world.is_solid(Vector2i(p)), "the spot stands on the bank")
	s.leave_building()
	TestCase.put(s, p)
	t.equal(s.jobs.spot_in_reach("hammer", s.place.park_pos(), s.tuning.num("clearing.reach_tiles")), "bridge_mend", "hammer reaches it")
	var said: Array[String] = []
	s.message.connect(func(m: String) -> void: said.append(m))
	s.backpack.add("hammer", 1)
	s.backpack.add("nails", 2)
	s.hands.work_job_spot("bridge_mend")
	t.check(not said.is_empty() and said[-1].begins_with("You need ") and said[-1].contains("12 more planks"), "says what it takes")
	s.backpack.add("planks", 12)
	s.backpack.add("nails", 4)
	s.backpack.add("bridge_irons", 1)   # 0.11.0: the kiln's irons
	s.hands.work_job_spot("bridge_mend")
	t.check(s.jobs.spots_done.has("bridge_mend"), "mended")
	t.check(said[-1].contains("You used 12 planks"), "and says what it used")


## #71: a board favor's rewards have their person filled in, so the parcel
## pays when handed over.
func test_parcel_favor_pays(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.town.met["teo"] = true
	var key := s.jobs.draw("fv_parcel", s.jobs.templates._person_blanks("teo", {}))
	for r: Dictionary in s.jobs.def(key)["rewards"]:
		if str(r["kind"]) == "friendship":
			t.equal(str(r["person"]), "teo", "the reward names Teo")
	s.jobs.event("collect", {"place": "town_hall"})
	s.backpack.add("parcel", 1)
	var before := s.town.points("teo")
	s.talking._hand_over("teo", "parcel", s.jobs.pages.wants("teo", "parcel"))
	t.check(s.jobs.is_done(key), "delivered")
	t.check(s.town.points("teo") > before, "and Teo's friendship paid")


## #70: the square's corners hold planters on the cobbles, not grass.
func test_square_corners(t: TestCase) -> void:
	var s := TestCase.new_session()
	for c: Vector2i in [Vector2i(27, 19), Vector2i(42, 19), Vector2i(27, 40), Vector2i(42, 40)]:
		t.equal(s.town.ground_at(c), "c", "cobbles at %s" % c)
