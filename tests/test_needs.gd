extends RefCounted
## Warmth: each weather, season and night value changes warmth as tuned;
## indoors and stove values apply; chill doubles energy drain.
## Energy: each action costs its tuned amount; each food restores its amount;
## exhaustion slows walking (see test_movement).
## Collapse: zero energy, zero warmth and 2:00 each cause a collapse; the
## ranger wakes at 10:00 in the nearer valid bed with half energy; the game
## saves.


func _ctx(s: GameSession, weather: String, season: String, night: bool) -> Dictionary:
	return {"indoors": false, "weather": s.weather.row(weather), "season": season, "night": night, "walked": true, "rough": false}


func test_warmth_per_weather_season_night(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n := s.needs
	var tun := s.tuning
	for w: String in s.content.ids("weather_types"):
		for season: String in GameClock.SEASONS:
			for night in [false, true]:
				var expect := float(s.weather.row(w)["warmth"]) + tun.num("warmth.season." + season) + 1.0
				if night:
					expect += tun.num("warmth.night")
				t.equal(n.warmth_delta(_ctx(s, w, season, night)), expect, "%s %s night=%s" % [w, season, night])
	# Spot checks against the spec table.
	t.equal(n.warmth_delta(_ctx(s, "clear", "summer", false)), 4.0, "clear summer day: +2 +1 +1")
	t.equal(n.warmth_delta(_ctx(s, "blizzard", "winter", true)), -11.0, "winter blizzard night: -7 -3 -2 +1")


func test_warmth_applies_each_step_outdoors(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.set_time(12 * 60)
	s.debug.force_weather("rain")
	s.debug.set_needs(200, 60)
	s.clock.advance_step()
	# Spring, rain, day: -2 -1 +1 = -2
	t.equal(s.needs.warmth, 58.0, "one step in spring rain")


func test_indoors_and_stove(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.force_weather("blizzard")
	s.debug.set_needs(200, 30)
	s.enter_building("ranger_station")
	s.clock.advance_step()
	t.equal(s.needs.warmth, 40.0, "indoors +10")
	for st in ["door", "walls", "roof", "window"]:
		s.debug.cabin_step(st, true)
	s.leave_building()
	s.debug.teleport("cabin")
	t.check(s.enter_building("test_cabin"), "entered the repaired cabin")
	s.debug.add_item("firewood", 2)
	t.check(s.hands.feed_stove(), "lit the stove")
	s.debug.set_needs(200, 30)
	s.clock.advance_step()
	t.equal(s.needs.warmth, 55.0, "stove lit +25")
	var burn := s.tuning.integer("warmth.stove_minutes_per_firewood")
	t.equal(int(s.structures.stove_minutes["test_cabin"]), burn - 10, "stove burns down")
	s.pass_minutes(burn)
	t.check(not s.structures.stove_lit("test_cabin"), "stove goes out after its burn time")


func test_hot_soup_warms(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.set_needs(100, 50)
	s.debug.add_item("hot_soup")
	t.check(s.hands.eat("hot_soup"), "ate soup")
	t.equal(s.needs.warmth, 85.0, "hot soup +35 warmth (0.7.0, tracker #32)")
	t.equal(s.needs.energy, 170.0, "hot soup +70 energy")


func test_foods_restore_their_amounts(t: TestCase) -> void:
	var s := TestCase.new_session()
	for f: Dictionary in s.content.rows("foods"):
		# More Food: heat-up meals and cup noodles want a stove or hot water (tests/test_more_food.gd).
		if bool(f.get("heat", false)) or bool(f.get("hot_water", false)):
			continue
		s.debug.set_needs(50, 50)
		s.debug.add_item(f["item"])
		t.check(s.hands.eat(f["item"]), "ate %s" % f["item"])
		t.equal(s.needs.energy, 50.0 + float(f["energy"]), "%s energy" % f["item"])
	var tun := s.tuning
	var expected := {"tin_of_beans": 60, "apple": 25, "sandwich": 50, "hot_soup": 70}
	for id: String in expected:
		t.equal(float(s.content.row("foods", id)["energy"]), float(expected[id]), "%s matches the spec" % id)


func test_walking_energy_per_step(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n := s.needs
	var ctx := _ctx(s, "clear", "spring", false)
	t.equal(n.walk_cost(ctx), 1.0, "walking costs 1 per step")
	ctx["walked"] = false
	t.equal(n.walk_cost(ctx), 0.0, "standing still costs nothing")
	ctx["walked"] = true
	ctx["rough"] = true
	t.equal(n.walk_cost(ctx), 1.5, "rough ground 1.5x")
	ctx["weather"] = s.weather.row("blizzard")
	t.equal(n.walk_cost(ctx), 2.25, "rough ground in a blizzard 1.5x each")
	ctx["rough"] = false
	ctx["weather"] = s.weather.row("clear")
	n.set_values(200, 20)
	t.equal(n.walk_cost(ctx), 2.0, "chilled doubles the drain")


func test_walking_drains_in_play(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.force_weather("overcast")
	s.debug.set_time(12 * 60)
	s.debug.set_needs(200, 100)
	TestCase.put(s, s.world.spawn("station") + Vector2(8, 0))
	for i in 72:
		s.move(Vector2.RIGHT if i % 20 < 10 else Vector2.LEFT, 0.1)
		s.process(0.1)
	t.equal(s.needs.energy, 199.0, "one step of walking cost 1 energy")


func test_action_costs(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.drain(true, false)
	s.debug.set_time(9 * 60)
	s.debug.force_weather("clear")
	# Repair action: 8
	s.debug.teleport("cabin")
	s.map.mark_landmark("test_cabin")
	s.debug.add_item("planks", 2)
	s.debug.add_item("nails", 4)
	s.debug.set_needs(200, 100)
	var res := s.hands.hammer()
	t.check(res.get("ok", false), "hammered")
	t.near(s.needs.energy, 200.0 - 8.0, 0.01, "a repair action costs 8")
	# Survey: 4
	s.debug.set_needs(200, 100)
	s.debug.set_time(9 * 60)
	t.check(s.surveys.start_survey(), "survey started")
	s.pass_minutes(30)
	t.near(s.needs.energy, 196.0, 0.01, "a survey costs 4")
	# Mapping a location: 2
	s.debug.set_needs(200, 100)
	s.debug.teleport("outlook")
	s.surveys.map_location("scenic_outlook")
	t.near(s.needs.energy, 198.0, 0.01, "mapping a location costs 2")


func test_exhausted_and_chilled_flags(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.set_needs(19, 24)
	t.check(s.needs.is_exhausted(), "exhausted below 20")
	t.check(s.needs.is_chilled(), "chilled below 25")
	s.debug.set_needs(20, 25)
	t.check(not s.needs.is_exhausted() and not s.needs.is_chilled(), "not at the thresholds")


func test_blizzard_drains_full_warmth_in_under_two_hours(t: TestCase) -> void:
	# The spec's check: about 77 real seconds (11 steps). By night the drain
	# is -11 a step; by day -9, which empties 100 warmth on the 12th step.
	for start in [21 * 60, 10 * 60]:
		var s := TestCase.new_session()
		s.clock.season = 3
		s.debug.set_time(start)
		s.debug.set_needs(270, 100)
		var steps := 0
		while s.rest.collapse_count == 0 and steps < 50:
			s.weather.today.assign(["blizzard", "blizzard", "blizzard"])
			s.clock.advance_step()
			steps += 1
		var limit := 110 if start > 18 * 60 else 120
		t.check(steps * 10 <= limit, "winter blizzard from %d:00 drained warmth in %d minutes" % [start / 60, steps * 10])


func _collapse_case(t: TestCase, how: String) -> void:
	var s := TestCase.new_session()
	s.debug.set_time(15 * 60)
	s.debug.force_weather("clear")
	s.debug.teleport("fork")
	var saves := s.save_count
	var day := s.clock.day
	match how:
		"energy":
			s.needs.set_values(0.5, 100)
			TestCase.put(s, s.place.park_pos() + Vector2(0, 0))
			s.debug.add_item("planks", 0)
			s.needs.spend(1.0)
			s.clock.advance_step()
		"warmth":
			s.needs.set_values(200, 1)
			s.debug.force_weather("storm")
			s.clock.advance_step()
		"late":
			s.debug.set_time(1550)
			s.clock.advance_step()
	t.equal(s.rest.collapse_count, 1, "%s causes a collapse" % how)
	t.equal(s.clock.day, day + 1, "%s: wakes the next day" % how)
	t.equal(s.clock.minute, 600, "%s: wakes at 10:00" % how)
	t.equal(s.needs.energy, 135.0, "%s: half energy" % how)
	t.equal(s.needs.warmth, 100.0, "%s: full warmth" % how)
	t.equal(s.place.building(), "ranger_station", "%s: wakes in the station bed" % how)
	t.check(s.save_count > saves, "%s: the game saves" % how)


func test_collapse_from_zero_energy(t: TestCase) -> void:
	_collapse_case(t, "energy")


func test_collapse_from_zero_warmth(t: TestCase) -> void:
	_collapse_case(t, "warmth")


func test_collapse_at_two_am(t: TestCase) -> void:
	_collapse_case(t, "late")


func test_collapse_wakes_in_nearer_bed(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.teleport("cabin")
	t.equal(s.rest.nearest_bed(), "ranger_station", "a broken cabin is not a valid bed")
	for st in ["door", "walls", "roof", "window"]:
		s.debug.cabin_step(st, true)
	t.equal(s.rest.nearest_bed(), "test_cabin", "the repaired cabin is nearer")
	s.debug.teleport("fork")
	var fork := s.place.park_pos()
	var to_station := fork.distance_to(s.door_front("ranger_station"))
	var to_cabin := fork.distance_to(s.door_front("test_cabin"))
	t.equal(s.rest.nearest_bed(), "test_cabin" if to_cabin < to_station else "ranger_station", "nearer bed from the fork")
	s.debug.teleport("cabin")
	var texts := []
	s.rest.collapsed.connect(func(text: String) -> void: texts.append(text))
	s.rest.collapse()
	t.equal(s.place.building(), "test_cabin", "woke in the cabin")
	t.equal(texts.size(), 1, "a message says who found the ranger")
	t.check(str(texts[0]).length() > 10, "rescue message has text")


# --- the Polish Pass (M2 piece 8) ------------------------------------------------------

## Acceptance 9: two warnings before passing out, each said once, and again
## only once recovered.
func test_two_warnings_before_the_energy_runs_out(t: TestCase) -> void:
	_two_warnings(t, "energy")


func test_two_warnings_before_the_warmth_runs_out(t: TestCase) -> void:
	_two_warnings(t, "warmth")


func _two_warnings(t: TestCase, which: String) -> void:
	var s := TestCase.new_session()
	var first := s.content.text("msg_warn_%s_1" % which)
	var last := s.content.text("msg_warn_%s_2" % which)
	var said := []
	s.message.connect(func(x: String) -> void:
		if x in [first, last]:
			said.append(x))
	var most := s.needs.max_energy() if which == "energy" else s.needs.max_warmth()
	var add := func(share: float) -> void:
		s.needs.call("add_" + which, most * share)
	s.needs.refill()
	add.call(-0.55)
	t.equal(said, [], "%s at 45%%: nothing yet" % which)
	add.call(-0.25)
	t.equal(said, [first], "low: the first warning")
	add.call(-0.02)
	t.equal(said, [first], "once")
	t.equal(s.needs.warned(which), 1, "and the bar is steady")
	add.call(-0.1)
	t.equal(said, [first, last], "very low: the last warning")
	t.equal(s.needs.warned(which), 2, "and the bar flashes")
	add.call(0.2)
	add.call(-0.2)
	t.equal(said.size(), 2, "a bite to eat isn't recovered: not said again")
	add.call(0.8)
	t.equal(s.needs.warned(which), 0, "recovered")
	add.call(-0.65)
	t.equal(said, [first, last, first], "then said again")
	# A game loaded while low doesn't say it over.
	var s2 := TestCase.new_session()
	s2.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.equal(s2.needs.warned(which), 1, "a loaded game knows it was said")


func test_two_warnings_before_the_day_ends(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	s.debug.drain(false, false)
	s.debug.set_time(23 * 60 + 30)
	var said := []
	s.message.connect(func(x: String) -> void: said.append(x))
	s.pass_minutes(30)
	t.equal(said.count(s.content.text("msg_warn_late_1", {"time": "2:00 am"})), 1, "at midnight")
	s.pass_minutes(50)
	t.equal(said.count(s.content.text("msg_warn_late_2")), 0, "nothing between")
	s.pass_minutes(10)
	t.equal(said.count(s.content.text("msg_warn_late_2")), 1, "at one")
	t.equal(said.count(s.content.text("msg_warn_late_1", {"time": "2:00 am"})), 1, "each once")
	t.equal(s.rest.collapse_count, 0, "all before passing out")


## Acceptance 7: the stove takes wood from the pack, then the wood box, then
## the chest.
func test_the_stove_takes_wood_from_the_wood_box(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.enter_building("ranger_station")
	var box: Inventory = s.structures.chests[FirstDays.WOOD_STORE]
	var chest: Inventory = s.structures.chests["ranger_station"]
	for inv: Inventory in [s.backpack] + s.crafting.stores_in_reach():
		inv.remove("firewood", inv.count("firewood"))
	t.check(not s.hands.feed_stove(), "no wood anywhere: no fire")
	s.backpack.add("firewood", 1)
	box.add("firewood", 1)
	chest.add("firewood", 1)
	t.check(s.hands.feed_stove(), "it lights")
	t.equal([s.backpack.count("firewood"), box.count("firewood"), chest.count("firewood")], [0, 1, 1], "from the pack first")
	s.hands.feed_stove()
	t.equal([box.count("firewood"), chest.count("firewood")], [0, 1], "then the wood box")
	s.hands.feed_stove()
	t.equal(chest.count("firewood"), 0, "then the chest")


## Passing time covers the message plate, so the warning shows on its picture.
func test_a_warning_shows_while_time_passes(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	s.debug.drain(false, false)
	s.debug.set_time(23 * 60 + 50)
	s.pastimes.active = {"id": "sit_while", "left": 60, "done": 0, "since": 0, "place": "", "drift": "", "day": s.clock.absolute_day()}
	t.equal(s.pastimes.tick(), s.content.text("msg_warn_late_1", {"time": "2:00 am"}), "midnight, over the picture")
	t.check(s.pastimes.tick() != s.content.text("msg_warn_late_1", {"time": "2:00 am"}), "once")
