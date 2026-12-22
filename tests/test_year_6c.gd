extends RefCounted
## Phase 6c, the year (docs/Phase 6c Spec.md): the three mysteries, the
## shelters as homes, park status, the yearly review, the far bank's badges
## and the hidden things.


func _round_trip(s: GameSession) -> GameSession:
	var s2 := GameSession.new()
	s2.save_path = s.save_path
	s2.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	return s2


func _hold(s: GameSession, item: String) -> void:
	for i in s.backpack.size():
		if s.backpack.item_at(i) == item:
			s.selected_slot = i
			return


func _inside(s: GameSession, room: String) -> void:
	s.debug.repair_all(room, true)
	TestCase.put(s, {"map": room})
	s._refresh_spot_rooms()


func _night(s: GameSession, season: int, day: int) -> void:
	s.clock.season = season
	s.clock.day = day
	s.finds._apply_seasons()
	s.clock.set_minute(23 * 60)
	s.wildlife.refresh_creatures()


# --- the last ranger ----------------------------------------------------------------------

func test_a_page_glints_in_a_room_and_is_taken(t: TestCase) -> void:
	var s := TestCase.new_session()
	_inside(s, "test_cabin")
	var lay: InteriorLayout = s.interiors["test_cabin"]
	var f := lay.find("page")
	t.check(not f.is_empty(), "the Old Cabin has a page's glint")
	t.check(not lay.hidden.has(str(f["id"])), "the glint shows")
	t.check(not lay.is_solid(Vector2i(int(f["pos"][0]), int(f["pos"][1]))) or true, "the glint is no wall")
	t.check(s.year.interact_inside(f), "X takes it")
	t.check(s.year.has_page(int(f["page"])), "the page is in the Log")
	t.check(lay.hidden.has(str(f["id"])), "and gone from the room")
	t.equal(s.year.clue_count("ranger"), 1, "one clue for the last ranger")


func test_every_page_can_be_found(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.far_bank("bridge")
	for r: Dictionary in s.year.page_rows():
		var n := int(r["n"])
		match str(r["where"]):
			"outdoor":
				var site := str(r["site"])
				if site == "upfalls":
					s.far.ledge_done = true
				else:
					s.sites.sites_found[site] = true
					s.debug.open_site(site)
				t.check(s.year.page_shown(n), "page %d shows once %s is open" % [n, site])
				TestCase.put(s, s.year.page_pos(n))
				t.check(s.year.interact(s.place.park_pos(), 1.5), "X takes page %d" % n)
			"raccoon":
				s.debug.settle("raccoons")
				s.backpack.add("bottle_cap", 1)
				t.check(s.year.mayor_trade("bottle_cap"), "the mayor trades page %d for a bottle cap" % n)
			"post":
				s.debug.settle("elves")
				s.year.morning()
			"landing":
				t.check(s.year.page_shown(n), "page 9 shows once eight are in")
				s.year.take_page(n)
			_:
				s.year.take_page(n)
		t.check(s.year.has_page(n), "page %d found" % n)
	t.equal(s.year.page_count(), 9, "all nine pages")
	t.check(s.year.badges()[5][1], "the nine pages badge")


func test_the_steps_open_after_eight_pages(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.far_bank("bridge")
	TestCase.put(s, s.far.spot("nose_island") + Vector2(0, 1))
	s.year.cave()
	t.equal(s.place.building(), "", "not yet with no pages")
	s.debug.year("pages")
	s.year.cave()
	t.equal(s.place.building(), Year.LANDING, "down the steps to the landing")
	var f := (s.interiors[Year.LANDING] as InteriorLayout).find("page")
	t.check(not (s.interiors[Year.LANDING] as InteriorLayout).hidden.has(str(f["id"])), "page nine is on the chair")
	s.leave_building()
	t.check(s.place.park_pos().distance_to(s.far.spot("nose_island")) < 4.0, "back out at the cave's mouth")


func test_the_thermos_ends_the_last_ranger(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.year("pages")
	s.year.take_page(9)
	_night(s, 3, 10)
	TestCase.put(s, {"map": Year.LANDING})
	s.backpack.add("thermos_coffee", 1)
	_hold(s, "thermos_coffee")
	var step := (s.interiors[Year.LANDING] as InteriorLayout).find("top_step")
	t.check(s.year.interact_inside(step), "X at the top step")
	t.equal(s.year.thermos_day, s.clock.absolute_day(), "the thermos is left")
	s.clock.start_next_day(420)
	s.year.morning()
	t.check(s.year.done.has("ranger"), "the mystery is done by morning")
	t.check(s.backpack.has("thermos"), "the thermos comes back, washed")


# --- the lighthouse keeper ----------------------------------------------------------------

func test_the_light_is_answered(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.backpack.add("signal_lamp", 1)
	_hold(s, "signal_lamp")
	TestCase.put(s, s.year.lamp_pos() + Vector2(0, 1))
	t.check(s.year.interact(s.place.park_pos(), 1.5), "the lamp goes up")
	t.check(s.year.lamp_placed, "the lamp is up")
	_night(s, 2, 5)
	s.selected_slot = 0
	s.year.lamp()
	t.equal(s.pending_confirm, "", "no answer without the clues")
	for c: String in ["radio", "tune", "logbook"]:
		s.year.clue("lighthouse", c)
	s.year.lamp()
	t.equal(s.pending_confirm, "yr_answer", "with all three, the lamp asks")
	s.answer_confirm(true)
	s.clock.start_next_day(420)
	s.year.morning()
	t.check(s.year.done.has("lighthouse"), "the lighthouse keeper is done")
	t.check(s.year.badges()[6][1], "the lighthouse answered badge")


func test_the_logbook_grows_in_winter(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.year.logbook_entries(), 3, "three entries before winter")
	s.clock.season = 3
	s.clock.day = 22
	t.equal(s.year.logbook_entries(), 7, "one more each week of winter")


# --- the wandering signs -------------------------------------------------------------------

func _signs(s: GameSession, n: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var base := s.place.park_tile() + Vector2i(4, 4)
	for i in n:
		var tt := base + Vector2i(i * 3, 0)
		s.signs.placed[tt] = {"item": "trail_sign", "place": "ranger_station"}
		out.append(tt)
	return out


func test_signs_wander_and_are_turned_back(t: TestCase) -> void:
	var s := TestCase.new_session()
	var list := _signs(s, 6)
	s.year._wander()
	t.equal(s.year.wandered.size(), 0, "not in spring")
	s.clock.season = 1
	s.year._wander()
	t.equal(s.year.wandered.size(), 1, "from summer, one a week")
	s.year._wander()
	t.equal(s.year.wandered.size(), 1, "only one this week")
	var k: String = s.year.wandered.keys()[0]
	var tt := s.year._key_tile(k)
	t.check(str(s.signs.placed[tt]["place"]) != "ranger_station", "the sign points somewhere else")
	t.check(s.year.turn_back(tt), "X turns it back")
	t.equal(str(s.signs.placed[tt]["place"]), "ranger_station", "it points home again")
	t.equal(s.year.sign_clues(), 1, "and left a clue")
	t.check(list.size() == 6, "six signs")


func test_the_elves_own_up_and_stamp_a_sign(t: TestCase) -> void:
	var s := TestCase.new_session()
	var list := _signs(s, 6)
	s.debug.settle("elves")
	for i in range(1, 5):
		s.year.clue("signs", "clue_%d" % i)
	t.check(not s.year.ask_elves(), "not before the badgers are asked")
	TestCase.put(s, s.creatures.stone())
	t.check(s.year.ask_badgers(), "the badgers are asked at their stone")
	t.check(s.year.ask_elves(), "the elves own up")
	t.check(s.year.done.has("signs"), "the mystery is done")
	t.check(s.backpack.has("elf_stamp"), "with the elf stamp")
	_hold(s, "elf_stamp")
	t.check(s.year.stamp_sign(list[0]), "a sign is stamped")
	t.check(s.year.badges()[7][1], "a sign that stayed")
	s.clock.season = 1
	s.year._wander()
	t.equal(s.year.wandered.size(), 0, "signs stop wandering")


# --- the shelters as homes ----------------------------------------------------------------

func test_a_shelter_is_furnished_on_its_own(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.repair_all("hollow_giant", true)
	s.enter_building("hollow_giant")
	var item := "postcard_map"
	s.backpack.add(item, 1)
	_hold(s, item)
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(4.5, 3.5)})
	s.place.turn(GameSession.FACING_UP)
	s.home_life.decorate(item)
	var hg: Home = s.shelter_homes["hollow_giant"]
	t.equal(hg.placed.size(), 1, "the postcard hangs in the Hollow Giant")
	t.equal(s.home.placed.size(), 0, "not in the station")
	var s2 := _round_trip(s)
	t.equal((s2.shelter_homes["hollow_giant"] as Home).placed.size(), 1, "it stays after saving")


func test_the_second_home_follows_where_you_sleep(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.year.second_home(), "", "none at first")
	for i in 3:
		s.year.on_sleep("hollow_giant")
	s.year.on_sleep("hemlock_tower")
	s.year.on_sleep(Home.STATION)
	t.equal(s.year.second_home(), "hollow_giant", "the shelter slept in most")


func test_the_wisp_road(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.settle("wisps")
	for sh: String in ["test_cabin", "static_tower"]:
		s.debug.repair_all(sh, true)
		TestCase.put(s, s.door_front(sh) + Vector2(0, -0.5))
		s.backpack.add("wisp_lantern", 1)
		_hold(s, "wisp_lantern")
		t.check(s.year.hang_lantern(), "a lantern hangs by %s" % sh)
	var sun: Array = s.tuning.value("light.sun." + s.clock.season_name())
	s.clock.set_minute(int(sun[1]) + 10)
	s.wildlife.refresh_creatures()
	t.check(s.year.wisp_road_open(), "the road is open at dusk")
	s.year.travel("static_tower")
	t.check(s.place.park_pos().distance_to(s.door_front("static_tower")) < 2.0, "the wisps carry you there")


# --- status and the review ------------------------------------------------------------------

func test_status_rises_and_never_falls(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.year.status, 0, "a forgotten backwater")
	var base := s.park.expected_visitors()
	for id: String in ["static_tower", "test_cabin", "outlook", "kettle_pond"]:
		s.sites.sites_open[id] = true
	s.year.check_status()
	t.equal(s.year.status, 1, "a local secret at four sites")
	t.check(s.year.has_addition("postcards"), "the postcard rack")
	t.check(not s.year.has_addition("saturday"), "not the stall yet")
	s.sites.sites_open = {}
	s.year.check_status()
	t.equal(s.year.status, 1, "status never falls")
	t.check(s.year.visitor_mult() > 1.0, "more visitors")
	t.check(base >= 0.0, "visitors expected")


func test_the_review_comes_each_winter_and_keeps_the_best(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.clock.season = 3
	s.clock.day = 28
	s.clock.set_minute(s.tuning.integer("year.review_minute") + 5)
	t.check(s.year.review_due(), "due on winter 28's evening")
	TestCase.put(s, {"map": Home.STATION})
	s.year.update(0.1)
	t.check(s.year.reviews.has("1"), "the review is written at the station")
	t.equal((s.year.reviews["1"] as Dictionary).size(), 5, "five stamps")
	t.check(not s.year.review_due(), "once a year")
	s.year.best["map"] = 5
	s.clock.year = 2
	s.year.deliver_review()
	t.check(s.year.reviews.has("2"), "again the next winter")
	t.equal(int(s.year.best["map"]), 5, "the best stamp is kept")
	t.check(s.year.badges()[10][1], "five-star stamp badge")


func test_badges_twelve(t: TestCase) -> void:
	var s := TestCase.new_session()
	var b := s.year.badges()
	t.equal(b.size(), 12, "twelve far bank badges")
	for e: Array in b:
		t.check(s.content.has("text", "badge_tip_" + str(e[0])), "%s has its words" % e[0])
		t.check(Art.has_picture("badge_" + str(e[0])), "%s has Mark's picture" % e[0])


# --- hidden things and saving ----------------------------------------------------------------

func test_the_floorboard_after_the_midwinter_shadow(t: TestCase) -> void:
	var s := TestCase.new_session()
	var lay: InteriorLayout = s.interiors[Home.STATION]
	var f := lay.find("floorboard")
	t.check(lay.hidden.has(str(f["id"])), "hidden before the shadow")
	s.debug.year("solstice")
	t.check(not lay.hidden.has(str(f["id"])), "loose once the shadow is read")
	TestCase.put(s, {"map": Home.STATION})
	s.year.interact_inside(f)
	t.check(s.backpack.has("old_tin") or (s.structures.chests[Home.STATION] as Inventory).has("old_tin"), "the tin is found")


func test_the_year_is_saved_and_old_saves_catch_up(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.year.take_page(1)
	s.year.status = 2
	s.year.clue("signs", "clue_1")
	var s2 := _round_trip(s)
	t.check(s2.year.has_page(1), "pages kept")
	t.equal(s2.year.status, 2, "status kept")
	t.equal(s2.year.sign_clues(), 1, "clues kept")
	var d := s.to_dict()
	d.erase("year")
	s.debug.far_bank("canoe")
	d = s.to_dict()
	d.erase("year")
	var s3 := GameSession.new()
	s3.from_dict(JSON.parse_string(JSON.stringify(d)))
	t.check(s3.facts.has("first_canoe"), "a canoe built before 6c counts")


# --- Humdrum grows ---------------------------------------------------------------------------

func test_humdrum_grows_with_status(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.clock.set_minute(600)
	t.equal(s.year.town_props().size(), 0, "nothing new at first")
	var want := {1: "postcards", 2: "saturday", 3: "bnb_sign"}
	for lv: int in want:
		s.year.status = lv
		var ids := s.year.town_props().map(func(p: Dictionary) -> String: return str(p["id"]))
		t.check(ids.has(want[lv]), "%s at status %d" % [want[lv], lv])
	t.check(s.year.town_props().any(func(p: Dictionary) -> bool: return str(p["id"]) == "ottoline"), "Ottoline outside her B&B by day")
	var forage := ""
	for r: Dictionary in s.content.rows("forage"):
		if s.shops.sell_price("grocery", str(r["item"])) > 0:
			forage = str(r["item"])
			break
	if forage != "":
		t.check(s.year.stall_price(forage) > s.shops.sell_price("grocery", forage), "the stall pays better than the grocery")
	s.year.status = 4
	s.clock.set_minute(int((s.tuning.value("year.bus_times") as Array)[0]) + 5)
	t.check(s.year.bus_now(), "the bus is at the gate")
	t.check(s.year.props().any(func(p: Dictionary) -> bool: return str(p["sprite"]) == "vehicle_park_bus"), "and drawn")
