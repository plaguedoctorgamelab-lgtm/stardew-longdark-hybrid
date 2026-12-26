extends RefCounted
## 0.11.0, the Hollowpine Woods (Region Development, Stage 2; docs/Hollowpine
## Woods Spec.md). Each test names the spec's acceptance line it proves.

const SITES: Array[String] = ["charcoal_kiln", "cedar_knob", "sap_camp", "star_tarn", "hollowpine_halt"]


func _start_done(s: GameSession) -> void:
	if not s.jobs.known.has("station_shipshape"):
		s.jobs.add("station_shipshape", "given")
	s.jobs.known["station_shipshape"]["finished"] = true


func _done(s: GameSession, job: String) -> void:
	if not s.jobs.known.has(job):
		s.jobs.add(job, "given")
	s.jobs.known[job]["finished"] = true


## A night when the Star Tarn shows: clear, 11 pm, not at full moon.
func _star_night(s: GameSession) -> void:
	for d in range(1, 29):
		if not s.creatures.is_full_moon_day(d):
			s.clock.day = d
			break
	s.clock.minute = 23 * 60
	s.debug.force_weather("clear")


## Acceptance 13, 14: the sites stand in the woods, open ground at each.
func test_the_five_sites_are_in_the_woods(t: TestCase) -> void:
	var s := TestCase.new_session()
	for id: String in SITES:
		var p := Vector2i(s.sites.site_door(id))
		t.check(s.world.in_bounds(p), "%s is on the map" % id)
		t.check(not s.world.is_solid(p), "%s can be stood at" % id)
		t.equal(s.regions.region_strict(Vector2(p) + Vector2(0.5, 0.5)), "hollowpine_woods", "%s is in the Hollowpine Woods" % id)
		var np := s.regions.notice_pos(id)
		t.check(not s.world.is_solid(Vector2i(floori(np.x), floori(np.y + 0.6))), "%s: the notice post can be read from below" % id)
	t.equal(s.content.row("park_regions", "northern_line")["opens_when"], "spot_done:rail_gate", "the Halt's Rail Gate opens the next region")


## Acceptance 4: a found site's job joins from its notice post.
func test_a_found_site_brings_its_job(t: TestCase) -> void:
	var s := TestCase.new_session()
	_start_done(s)
	_done(s, "rg_fire_road")
	for id: String in ["charcoal_kiln", "cedar_knob", "sap_camp", "star_tarn"]:
		s.sites.sites_found[id] = true
	s.jobs.update(true)
	for id: String in ["charcoal_kiln", "cedar_knob", "sap_camp", "star_tarn"]:
		t.check(s.jobs.known.has("open_" + id), "found: open_%s is on the clipboard" % id)
	for id: String in ["hw_kiln_track", "hw_fire_road_rest"]:
		t.check(s.jobs.known.has(id) or s.jobs.offers.any(func(o: Dictionary) -> bool: return str(o["id"]) == id),
				"the fire road open: the Chief has %s" % id)


## Acceptance 6: the kiln gives the bridge irons; Mend the bridge waits for them.
func test_the_kiln_gives_the_bridge_irons(t: TestCase) -> void:
	var s := TestCase.new_session()
	_start_done(s)
	_done(s, "find_bridge")
	_done(s, "rg_fire_road")
	s.jobs.update(true)
	t.check(not s.jobs.known.has("mend_bridge"), "the bridge found and the road open: still no mending")
	s.jobs.add("open_charcoal_kiln", "given")
	s.jobs._finish("open_charcoal_kiln")
	t.check(s.backpack.has("bridge_irons"), "the kiln's job gave the bridge irons")
	s.jobs.update(true)
	t.check(not s.jobs.known.has("mend_bridge"), "the Northern Line closed: not yet")
	s.jobs.spots_done["rail_gate"] = true
	s.jobs.refresh_spots()
	s.jobs.update(true)
	t.check(s.jobs.known.has("mend_bridge"), "the kiln done and the line open: Mend the bridge comes in")
	t.equal(int((s.jobs.spot_row("bridge_mend")["needs"] as Dictionary).get("bridge_irons", 0)), 1, "and it takes the irons")


## Acceptance 7: a save that mended the bridge keeps it mended.
func test_an_old_mended_bridge_stays_mended(t: TestCase) -> void:
	var s := TestCase.new_session()
	_done(s, "find_bridge")
	_done(s, "mend_bridge")
	s.jobs.spots_done["bridge_mend"] = true
	var s2 := TestCase.new_session()
	s2.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.check(s2.jobs.is_done("mend_bridge"), "still mended after a load")
	t.check(s2.jobs.spots_done.has("bridge_mend"), "the bridge itself still mended")


## Acceptance 8 (as built): Cedar Knob's radio needs its aerial; then any
## tower's radio reports in what's been finished.
func test_cedar_knob_and_report_in(t: TestCase) -> void:
	var s := TestCase.new_session()
	var msgs := []
	s.message.connect(func(x: String) -> void: msgs.append(x))
	t.check(not s.regions.radio("static_tower"), "before Cedar Knob: the old radio as it was")
	t.check(s.regions.radio("cedar_knob"), "Cedar Knob's radio, no aerial")
	t.equal(str(msgs[-1]), s.content.text("hw_radio_hiss"), "it hisses")
	s.jobs.add("open_cedar_knob", "given")
	s.backpack.add("aerial_wire", 1)
	s.regions.radio("cedar_knob")
	t.check(s.jobs.spots_done.has("cedar_radio"), "the wire strung: the Chief answers")
	t.check(not s.backpack.has("aerial_wire"), "the wire's on the mast")
	t.check(s.regions.report_day >= 0, "reporting in starts today")
	s.jobs._finish("open_cedar_knob")
	t.check(s.jobs.unlocks.has("report_in"), "the job done: Report in")
	t.check(s.regions.radio("hemlock_tower"), "any tower's radio offers it")
	var said := s.regions.report_in()
	t.check(said.contains(s.content.text(str(s.content.row("jobs", "open_cedar_knob")["name"]))), "the report names what was finished")
	t.equal(s.regions.report_in(), s.content.text("hw_report_none"), "and only once")
	t.check(not s.regions.radio("test_cabin"), "a cabin has no tower radio")


## Acceptance 9, 10: the Sap Camp opens in any season; Sugaring Off comes in
## spring; the boil gives two jars of syrup.
func test_sugaring_off(t: TestCase) -> void:
	var s := TestCase.new_session()
	var open_row := s.content.row("jobs", "open_sap_camp")
	t.equal(str(open_row["season"]), "until_done", "the camp's job keeps through every season")
	t.check(not str(open_row["appears"]).contains("season"), "and it waits for no season")
	t.check(not str(s.content.row("jobs", "open_hollowpine_halt")["appears"]).contains("sugaring"), "the Halt never waits for syrup")
	s.visit.leave_town()
	_start_done(s)
	s.sites.sites_open["sap_camp"] = true
	for k in 4:
		s.jobs.spots_done["sap_maple_%d" % k] = true
	s.jobs.spots_done["sap_shack"] = true
	s.clock.season = 1
	s.jobs._appear(true)
	t.check(not s.jobs.known.has("sugaring_off"), "not in summer")
	s.clock.season = 0
	s.clock.day = 3
	s.jobs._appear(true)
	t.check(s.jobs.known.has("sugaring_off"), "spring: Sugaring Off")
	for k in 4:
		TestCase.put(s, s.jobs.spot_pos("sap_maple_%d" % k) + Vector2(0, 1))
		t.check(s.regions.interact(s.place.park_pos(), 1.2), "X at tapped maple %d" % k)
	t.equal(s.backpack.count("sap_bucket"), 4, "a bucket from each maple")
	TestCase.put(s, s.jobs.spot_pos("sap_maple_0") + Vector2(0, 1))
	s.regions.interact(s.place.park_pos(), 1.2)
	t.equal(s.backpack.count("sap_bucket"), 4, "one a day from each")
	s.backpack.add("firewood", 6)
	TestCase.put(s, s.jobs.spot_pos("sap_shack") + Vector2(0, 1))
	var before := s.clock.minute
	s.regions.interact(s.place.park_pos(), 1.2)
	t.equal(s.backpack.count("maple_syrup"), 2, "two jars of syrup")
	t.equal(s.backpack.count("sap_bucket"), 0, "the sap boiled")
	t.equal(s.backpack.count("firewood"), 0, "the firewood burned")
	t.check(s.clock.minute - before >= 180 or s.clock.minute < before, "three hours")
	t.check(s.regions.busy("sap_shack"), "the shack steams today")
	s.jobs.update(true)
	t.check(s.jobs.is_done("sugaring_off"), "Sugaring Off done")
	s.clock.day = 20
	s.regions.sap_days.clear()
	TestCase.put(s, s.jobs.spot_pos("sap_maple_1") + Vector2(0, 1))
	s.regions.interact(s.place.park_pos(), 1.2)
	t.equal(s.backpack.count("sap_bucket"), 0, "the sap's stopped after the first two weeks")


## Acceptance 11: the star chart, a page a clear night.
func test_the_star_chart(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	_start_done(s)
	s.sites.sites_found["star_tarn"] = true
	s.map.mark_landmark("star_tarn")
	s.jobs.update(true)
	t.check(s.jobs.known.has("open_star_tarn"), "the tarn's job")
	TestCase.put(s, s.regions.spot("star_tarn") + Vector2(0, 0.6))
	s.clock.minute = 12 * 60
	s.regions._copy_stars()
	t.equal(s.far.fact("star_chart"), 0, "nothing by day")
	_star_night(s)
	s.debug.force_weather("rain")
	s.regions._copy_stars()
	t.equal(s.far.fact("star_chart"), 0, "nothing under cloud")
	_star_night(s)
	t.check(s.regions.stars_showing(), "a clear night: the stars show")
	s.regions._copy_stars()
	t.equal(s.far.fact("star_chart"), 1, "a page")
	s.regions._copy_stars()
	t.equal(s.far.fact("star_chart"), 1, "one a night")
	for d in 4:
		s.regions.tarn_night = -99
		_star_night(s)
		s.regions._copy_stars()
	t.equal(s.far.fact("star_chart"), 5, "five pages")
	t.check(s.far.site_settled("star_tarn"), "the chart whole: the tarn's settled")
	t.check(s.backpack.has("tarn_chart"), "the chart in the pack")
	for d in range(1, 29):
		if s.creatures.is_full_moon_day(d):
			s.clock.day = d
			t.check(not s.regions.stars_showing(), "the full moon washes them out")
			break


## Acceptance 12: the Halt waits for the other four; the Rail Gate opens the line.
func test_the_halt_opens_the_northern_line(t: TestCase) -> void:
	var s := TestCase.new_session()
	_start_done(s)
	_done(s, "rg_fire_road")
	s.sites.sites_found["hollowpine_halt"] = true
	s.jobs.update(true)
	# M3 (Mark, 25 Dec): found, its job still waits for the other four sites.
	t.check(not s.jobs.known.has("open_hollowpine_halt"), "found: not yet")
	for id: String in SITES:
		if id != "hollowpine_halt":
			s.sites.sites_open[id] = true
	s.jobs.update(true)
	t.check(s.jobs.known.has("open_hollowpine_halt"), "the other four open: the Halt's job")
	t.check(not s.regions.is_open("northern_line"), "the line not open yet")
	var g := Vector2i(s.jobs.spot_tile("rail_gate"))
	t.check(s.world.is_solid(g), "the Rail Gate shuts the railbed")
	s.visit.leave_town()
	TestCase.put(s, s.jobs.spot_pos("rail_gate") + Vector2(-1, 0))
	t.equal(s.jobs.work_spot("rail_gate"), "", "no key: it stays locked")
	s.jobs.work_spot("halt_key")
	t.check(s.backpack.has("line_key"), "the key from behind the ticket window")
	s.jobs.work_spot("rail_gate")
	t.check(s.jobs.spots_done.has("rail_gate"), "unlocked")
	t.check(not s.world.is_solid(g), "open")
	t.check(s.regions.is_open("northern_line"), "the Northern Line is open")


## Acceptance 3: the Station Road gate opens only from the woods.
func test_the_station_road_gate_is_one_way(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	var g := Vector2i(s.jobs.spot_tile("station_road_gate"))
	t.check(s.world.is_solid(g), "shut, it fills the gap in the rocks")
	TestCase.put(s, s.jobs.spot_pos("station_road_gate") + Vector2(1.2, 0))
	t.equal(s.jobs.work_spot("station_road_gate"), "", "from the meadows: bolted on the other side")
	t.check(not s.jobs.spots_done.has("station_road_gate"), "still shut")
	s.sites.sites_open["hollowpine_halt"] = true   # the bolt waits for the last place (M3)
	TestCase.put(s, s.jobs.spot_pos("station_road_gate") + Vector2(-1.2, 0))
	s.jobs.work_spot("station_road_gate")
	t.check(s.jobs.spots_done.has("station_road_gate"), "from the woods: it opens")
	t.check(not s.world.is_solid(g), "and the way through is clear")


## Acceptance 13: Cedar Knob and the Halt are beds, with a way to the door.
func test_the_tower_and_the_halt_are_beds(t: TestCase) -> void:
	var s := TestCase.new_session()
	for id: String in ["cedar_knob", "hollowpine_halt"]:
		var r := s.content.row("structures", id)
		t.check(bool(r["has_bed"]), id + " has a bed")
		var kinds := {}
		for f: Dictionary in r["interior"]["furniture"]:
			kinds[str(f["kind"])] = true
		for k: String in ["bed", "exit", "stove", "chest", "note_board"]:
			t.check(kinds.has(k), "%s has its %s" % [id, k])
		t.check(id in Year.SHELTERS, id + " is a shelter (supply drops, the note board's notes)")
	t.equal(str(s.content.row("structures", "cedar_knob")["kind"]), "tower", "Cedar Knob is a fire tower")


## Acceptance 15: every AR44 picture is in the game.
func test_every_ar44_picture_is_in(t: TestCase) -> void:
	for n: String in ["obj_charcoal_kiln", "obj_charcoal_kiln_shored", "obj_history_sign", "building_tower3_broken", "building_tower3_repaired",
			"building_sugar_shack_broken", "building_sugar_shack_repaired", "building_sugar_shack_boiling", "obj_sugar_maple",
			"obj_sugar_maple_autumn", "obj_sugar_maple_bare", "obj_sugar_maple_tapped", "obj_star_tarn", "obj_star_tarn_night",
			"building_halt_broken", "building_halt_repaired", "obj_rail_gate", "obj_rail_gate_open", "obj_wood_gate", "obj_wood_gate_open",
			"int_halt_timetable", "int_ticket_window", "int_halt_bench", "int_tower_radio_set", "int_tower_radio_set_on",
			"item_maple_syrup", "item_sap_bucket", "item_bridge_irons", "item_aerial_wire", "item_tarn_chart", "item_line_key",
			"vig_sugaring_off", "vig_star_tarn"]:
		t.check(Art.has_picture(n), n + " is in")


## The review: Sugaring Off comes back the next spring once it's done.
func test_sugaring_off_comes_back_each_spring(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.jobs.add("sugaring_off", "given")
	s.jobs.known["sugaring_off"]["finished"] = true
	s.clock.season = 0
	s.jobs._season_turn()
	t.check(not s.jobs.known.has("sugaring_off") or not bool(s.jobs.known["sugaring_off"]["finished"]), "spring again: the finished one is cleared")
	s.sites.sites_open["sap_camp"] = true
	s.jobs._appear(true)
	t.check(s.jobs.is_active("sugaring_off"), "and the Chief sends it again")
