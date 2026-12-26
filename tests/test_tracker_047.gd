extends RefCounted
## The tracker items fixed in 0.4.7: #5 waking in the tower, #6 why the ranger
## passed out, #2 and #3 jobs as ordered steps with what to bring first and
## flags where to dig, #4 the workshop (what things are for, hidden until
## learned, a pop-up when learned, the workbench's box), #7 hover tips on the
## Options screen, #8 picking forage with the mouse.


func test_waking_in_any_bed_leaves_room_to_walk(t: TestCase) -> void:
	var s := TestCase.new_session()
	var box_arr: Array = s.tuning.value("movement.ranger_box_tiles")
	var half := Vector2(float(box_arr[0]), float(box_arr[1])) / 2.0
	for r: Dictionary in s.content.rows("structures"):
		if not r.get("has_bed", false):
			continue
		var id: String = r["id"]
		s.debug.repair_all(id, true)   # a rescue only ever picks an open bed
		s.rest._put_in_bed(id)
		t.equal(s.place.building(), id, "%s: in its bed" % id)
		var layout: InteriorLayout = s.interiors[id]
		t.check(not Mover.box_hits(s.place.pos(), half, layout.is_solid), "%s: the ranger wakes clear of furniture" % id)
		var moved := 0
		for d: Vector2 in [Vector2(0.05, 0), Vector2(-0.05, 0), Vector2(0, 0.05), Vector2(0, -0.05)]:
			if Mover.move(s.place.pos(), d, Vector2(float(box_arr[0]), float(box_arr[1])), layout.is_solid) != s.place.pos():
				moved += 1
		t.check(moved >= 1, "%s: a small step moves the ranger (%d ways)" % [id, moved])


func test_passing_out_says_why(t: TestCase) -> void:
	for cause in ["warmth", "energy"]:
		var s := TestCase.new_session()
		var told := [""]
		s.rest.collapsed.connect(func(text: String) -> void: told[0] = text)
		s.needs.set_values(0.0 if cause == "energy" else s.needs.max_energy(), 0.0 if cause == "warmth" else s.needs.max_warmth())
		s.rest._check_collapse()
		t.check(told[0].begins_with(s.content.text("msg_collapse_why_" + cause)), "%s: the note says why" % cause)
		t.check(told[0].contains(s.content.text("msg_collapse_tip_" + cause, {"time": GameClock.time_of(s.tuning.integer("time.day_end_minute"))})), "%s: and what to do next time" % cause)
	t.equal(GameClock.time_of(1560), "2:00 am", "the end of the day reads as the clock shows it")


func test_what_to_bring_comes_first(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.sites.sites_found["static_tower"] = true
	s.jobs.update(true)
	var d := s.jobs.def("open_tower")
	# Site Jobs Rework (0.11.3): no pack or open steps; mapping first, the sign last.
	t.equal(d["steps"][0]["kind"], "map", "mapping comes first")
	t.equal(d["steps"][(d["steps"] as Array).size() - 1]["kind"], "sign", "the sign comes last")
	var need := s.jobs.step_checks.needs("open_tower")
	t.check(need.has("planks") and need.has("roofing"), "it lists the tower's repair materials")
	t.check(need.has("shovel") and need.has("hammer"), "and the tools")


func test_trail_gap_is_flagged_until_dug(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.sites.sites_found["static_tower"] = true
	s.debug.site_step("static_tower", "map", true)
	var gap := s.sites.trail_gap("static_tower")
	t.check(not gap.is_empty(), "the tower is not joined yet: there is a gap")
	t.check((s.sites._reach_cache["station"] as Dictionary).has(gap["a"]), "one flag is on the station's trail")
	s.jobs.update(true)
	t.check(s.guide.trail_gaps().size() >= 1, "the map shows flags for the gaps")
	ParkHelpers.open_route(s, "tower")
	t.check(s.sites.trail_gap("static_tower").is_empty(), "once joined, no gap")
	t.equal(s.guide.trail_gaps().size(), 0, "and no flags")


func test_workshop_hides_unlearned_and_tells_new(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(not s.crafting.recipe_options("anywhere").any(func(o: Dictionary) -> bool: return str(o["id"]).begins_with("#learn:")), "unlearned recipes are hidden")
	t.equal(s.crafting.take_new_recipes_text(), "", "nothing new at the start")
	s.crafting.learn_recipe("boardwalk")
	var text := s.crafting.take_new_recipes_text()
	t.check(text.contains(s.content.text("recipe_boardwalk")) and text.contains(s.content.text("recipe_use_boardwalk")), "a pop-up names the new recipe and what it is for")
	t.equal(s.crafting.take_new_recipes_text(), "", "told once")
	for r: Dictionary in s.content.rows("recipes"):
		t.check(s.content.has("text", "recipe_use_" + str(r["id"])), "%s says what it is for" % r["id"])


func test_workbench_box_takes_what_the_backpack_cannot(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.enter_building("ranger_station")
	t.check(s.crafting.at_workbench(), "at the station's workbench")
	var ids := s.crafting.recipe_options("workbench").map(func(o: Dictionary) -> String: return o["id"])
	t.check(ids.has("#bench_box"), "the workbench offers its box")
	var box := s.crafting.bench_box()
	t.equal(box.size(), s.tuning.integer("storage.bench_slots"), "the box has the tuned slots")
	box.add("planks", 4)
	box.add("nails", 8)
	var others := 0
	for inv: Inventory in s.crafting.stores_in_reach():
		if inv != box:
			others += inv.count("planks")
	t.equal(s.crafting.have("planks"), 4 + others, "what is in the box counts for making")
	# Fill the backpack so a bench can't fit.
	while s.backpack.room_for("stones") > 0:
		s.backpack.add("stones", s.backpack.room_for("stones"))
	t.check(s.crafting.craft("repair_kit"), "made with a full backpack")
	t.equal(box.count("repair_kit"), 1, "it went in the workbench's box")
	s.save_game()
	var s2 := TestCase.new_session()
	s2.save_path = s.save_path
	s2.load_game()
	t.equal((s2.crafting.bench_boxes["ranger_station"] as Inventory).count("repair_kit"), 1, "the box is saved")


func test_hover_tips_follow_the_setting(t: TestCase) -> void:
	var keep: String = Settings.values["hover_tips"]
	Settings._loaded = true
	Settings.values["hover_tips"] = "first_week"
	t.check(Settings.tips_showing(3, 7) and not Settings.tips_showing(8, 7), "first week only")
	Settings.values["hover_tips"] = "always"
	t.check(Settings.tips_showing(40, 7), "always")
	Settings.values["hover_tips"] = "off"
	t.check(not Settings.tips_showing(1, 7), "off")
	Settings.values["hover_tips"] = keep


func test_clicking_forage_in_reach_picks_it(t: TestCase) -> void:
	var s := TestCase.new_session()
	var c := Vector2i(s.world.spawn("station")) + Vector2i(0, 6)
	s.debug.spawn_forage(c, "stones")
	TestCase.put(s, Vector2(c) + Vector2(1.5, 0.5))
	t.equal(s.forage.forage_at(Vector2(c) + Vector2(0.5, 0.5)), c, "the forage under the mouse is in reach")
	t.equal(s.forage.forage_at(Vector2(c) + Vector2(0.5, 9.5)), Vector2i(-1, -1), "empty ground is not")
	var before := s.backpack.count("stones")
	t.check(s.forage.pick_at(c).get("ok", false), "a click picks it")
	t.equal(s.backpack.count("stones"), before + 1, "into the backpack")
	s.debug.spawn_forage(c, "stones")
	TestCase.put(s, Vector2(c) + Vector2(8.5, 0.5))
	t.equal(s.forage.forage_at(Vector2(c) + Vector2(0.5, 0.5)), Vector2i(-1, -1), "too far away to reach")


## An old trail leads to the Trout Pool with two gaps in it: the flags stand at
## the gap to dig next, not on the far bank of the river (0.11.66).
func test_the_flags_follow_the_old_trail(t: TestCase) -> void:
	for site: String in ["trout_pool", "bird_blind"]:
		var s := TestCase.new_session()
		var gaps: Array = s.world.meta["site_trails"][site]["gaps"]
		for i in gaps.size():
			var a := Vector2i(int(gaps[i][0][0]), int(gaps[i][0][1]))
			var b := Vector2i(int(gaps[i][1][0]), int(gaps[i][1][1]))
			var gap := s.sites.trail_gap(site)
			t.equal(gap.get("a"), a, "%s gap %d: the near flag is on the old trail" % [site, i])
			t.equal(gap.get("b"), b, "%s gap %d: the far flag is across the gap" % [site, i])
			ParkHelpers.dig_line(s, a, b)
			if i == 0:
				t.equal(s.sites.trail_gap(site).get("a"), Vector2i(int(gaps[1][0][0]), int(gaps[1][0][1])), "%s: once dug, the flags move on" % site)
		if site == "bird_blind":
			s.debug.clear_obstacle(Vector2i(417, 1115))   # brush lies on the old trail
		# What may be left is the last few tiles to the site itself.
		var last := s.sites.trail_gap(site)
		if not last.is_empty():
			t.check(Vector2(last["a"]).distance_to(Vector2(last["b"])) <= 8.0, "%s: only the last bit is flagged: %s" % [site, last])
			ParkHelpers.dig_line(s, last["a"], last["b"])
		t.check(s.sites.trail_gap(site).is_empty(), "%s: all dug, no flags" % site)
