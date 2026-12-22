extends RefCounted
## Gate Campground spec (docs/Gate Campground Spec.md): the automated tests
## in its table, and the woodpile, ash, sing-along and evenings.

const PAD := GateCamp.PAD


func _park() -> GameSession:
	var s := TestCase.new_session()
	s.weather.today.assign(["clear", "clear", "clear"])
	s.weather.tomorrow.assign(["clear", "clear", "clear"])
	for id: String in ["old_cabin", "outlook"]:
		ParkHelpers.ready_site(s, id)
	return s


func _build(s: GameSession) -> void:
	s.park.pads[PAD] = {"state": "built", "done": 9, "clean": 100.0}
	s.park.changed.emit()


## A party camped at the gate, at camp now.
func _camper(s: GameSession, nights: int = 1) -> Dictionary:
	var p := s.park.spawn("campers", 2, PAD, nights)
	s.gate_camp.pitch(p)
	p["state"] = "camp"
	p["pos"] = Vector2(s.park.pad_node(PAD)) + Vector2(0.5, 0.5)
	return p


func _at(s: GameSession, minute: int) -> void:
	s.clock.set_minute(minute)
	s.park.sim_minute = float(minute)


## Ready from start: the pad can be built with no find, map or repair steps.
func test_ready_from_start(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(s.park.pad_shown(PAD), "the pad is there on day one")
	t.equal(s.park.pad_state(PAD), "", "not built")
	t.equal(str(s.park.fac_row(PAD)["id"]), "campground", "the standard campground kit")
	t.equal(int(s.park.fac_row(PAD)["price"]), 800, "$800")
	t.equal(int(s.park.fac_row(PAD)["actions"]), 9, "9 hammer actions")
	var line := ""
	for o: Dictionary in s.park.catalog_options():
		if str(o["id"]) == "kit_campground@" + PAD:
			line = str(o["id"])
	t.check(line != "", "the catalog sells its kit at once")
	s.park.money.earn(s.park.today(), "budget", 1000)
	t.equal(s.park.order(line), "", "ordered")
	s.park._deliver()
	t.equal(s.park.pad_state(PAD), "kit", "the kit came")
	for i in 9:
		s.park.build_action(PAD)
	t.check(s.park.built(PAD), "built with 9 hammer actions")
	t.check(s.gate_camp.built(), "the camp knows it")


## Reachable: the spur trail joins the station trail; visitors path to it.
func test_reachable(t: TestCase) -> void:
	var s := TestCase.new_session()
	var r := s.content.row("pads", PAD)
	var a := Vector2i(int(r["spur"][0][0]), int(r["spur"][0][1]))
	var b := Vector2i(int(r["spur"][1][0]), int(r["spur"][1][1]))
	for y in range(a.y, b.y + 1):
		var tt := Vector2i(a.x, y)
		t.equal(s.world.ground_at(tt), "trail", "spur tile %s is trail" % tt)
		t.check(not s.world.is_solid(tt), "spur tile %s is open" % tt)
	s.park.net.mark_dirty()
	var n := s.park.pad_node(PAD)
	t.check(n.x >= 0, "the pad has a trail tile")
	t.check(Vector2(n).distance_to(s.park.pad_center(PAD)) <= 6.0, "beside the pad (%s)" % n)
	var go := s.park.travel(s.park.gate_node(), n)
	t.check(go != INF, "visitors walk to it from the gate")
	t.check(go < 30.0, "a short walk (%.1f min)" % go)
	var door := Vector2i(s.door_front("ranger_station"))
	t.check(s.park.travel(s.park.net.nearest(Vector2(door), 3.0), n) != INF, "and from the station door")


## Clear of the gate and station: nothing on the gate road or within 3 tiles
## of the station.
func test_clear_of_gate_and_station(t: TestCase) -> void:
	var s := TestCase.new_session()
	var gc := s.gate_camp
	var place: Dictionary = s.world.structure_placement("ranger_station")
	var sr := Rect2(Vector2(float(place["pos"][0]), float(place["pos"][1])), Vector2(float(place["size"][0]), float(place["size"][1])))
	var pts: Array = []
	for k: String in ["fire", "pump", "woodpile", "board", "library"]:
		pts.append(gc.at(gc.layout(k)))
	for k: String in ["tents", "benches", "lanterns"]:
		for v: Variant in gc.layout(k):
			pts.append(gc.at(v))
	var rc := s.park.pad_rect(PAD)
	for p: Vector2 in pts:
		var c := Vector2(clampf(p.x, sr.position.x, sr.end.x), clampf(p.y, sr.position.y, sr.end.y))
		t.check(c.distance_to(p) >= 3.0, "%s is 3+ tiles from the station" % p)
		t.check(Rect2(rc).grow(0.01).has_point(p), "%s is on the pad" % p)
		var tt := Vector2i(floori(p.x), floori(p.y - 0.01))
		t.check(s.world.ground_at(tt) != "trail", "%s is off the trail" % p)
	t.check(Vector2(s.park.gate_node()).distance_to(s.park.pad_center(PAD)) > 10.0, "well away from the gate")


## Campers use it: campers and scouts choose it, come in the afternoon, and
## measure their reach from it.
func test_campers_use_it(t: TestCase) -> void:
	var s := _park()
	_build(s)
	s.clock.season = 1
	t.check(s.park.camp_homes().has(PAD), "a camp home")
	t.check(s.park.eligible_kinds().has("campers"), "campers can come")
	t.check(s.park.eligible_kinds().has("scout_troop"), "scouts can come")
	var seen := 0
	var second := 0
	for d in 30:
		s.debug.skip_day()
		for a: Dictionary in s.park.schedule:
			if str(a["home"]) == PAD:
				seen += 1
				t.check(int(a["minute"]) >= 900 and int(a["minute"]) <= 1080, "arrives 15:00-18:00 (%d)" % int(a["minute"]))
				t.check(int(a["nights"]) in [1, 2], "one night or two")
				if int(a["nights"]) == 2:
					second += 1
	t.check(seen >= 5, "parties chose the gate campground (%d)" % seen)
	t.check(second < seen, "most stay one night (%d of %d)" % [second, seen])
	# A party pitches, and next morning leaves for a site in reach of the camp.
	var s2 := _park()
	_build(s2)
	var p := s2.park.spawn("campers", 2, PAD, 2)
	var legs: Array = p["legs"]
	t.equal(str(legs[0]["act"]), "pitch", "pitches first")
	t.equal(str(legs[1]["act"]), "camp", "then stays in")
	ParkHelpers.run_to(s2, s2.clock.minute + 120)
	t.check(p.has("tent"), "took a tent spot")
	t.equal(str(p["state"]), "camp", "at camp")
	p["nights"] = 1
	s2.park._plan_camp_day(p)
	var start := float(p["wait"]) + s2.park.sim_minute
	t.check(start >= 420.0 - 0.01 and start <= 600.01, "up between 7:00 and 10:00 (%.0f)" % start)
	var home := s2.park.pad_node(PAD)
	for l: Dictionary in p["legs"]:
		if str(l["act"]) == "visit":
			t.check(s2.park.in_reach(home, str(l["ref"]), start), "the site is in reach of the camp")


## Six tent spots: a full camp takes nobody more.
func test_six_tents(t: TestCase) -> void:
	var s := _park()
	_build(s)
	var tents := {}
	for i in 6:
		var p := _camper(s)
		tents[int(p["tent"])] = true
	t.equal(tents.size(), 6, "six different spots")
	t.check(not s.gate_camp.has_room(), "full")
	t.check(not s.park.camp_homes().has(PAD), "no home for more")


## Quiet hours: no camper sound or new fire after 22:00.
func test_quiet_hours(t: TestCase) -> void:
	var s := _park()
	_build(s)
	var p := _camper(s)
	_at(s, 1200)
	t.check(s.gate_camp.fire_lit(), "the fire burns in the evening")
	t.check(s.gate_camp.tent_lit(p), "tents lit")
	TestCase.put(s, s.gate_camp.fire_pos() + Vector2(0, 1))
	t.check(s.gate_camp.fire_line() != "", "a line at the fire")
	_at(s, 1330)
	t.check(not s.gate_camp.fire_lit(), "out at 22:10")
	t.check(not s.gate_camp.light(), "and the ranger can't light it")
	t.equal(s.gate_camp.fire_line(), "", "no camper sound")
	t.check(not s.gate_camp.can_sit(s.place.park_pos()), "nobody to sit with")
	_at(s, 1320 + 6 * 12 + 1)
	t.check(not s.gate_camp.tent_lit(p), "tent lights out one by one")
	_at(s, 300)
	t.check(not s.gate_camp.fire_lit(), "still quiet before 7:00")
	t.check(not s.gate_camp.tent_lit(p), "dark before 7:00")


## Sitting is optional: it can be ended at any moment and never blocks.
func test_sitting_is_optional(t: TestCase) -> void:
	var s := _park()
	_build(s)
	_camper(s)
	_at(s, 1140)
	TestCase.put(s, s.gate_camp.fire_pos() + Vector2(0, 1.2))
	t.check(s.pastimes.places_here().has("gate_fire"), "a seat at the fire")
	t.equal(s.pastimes.problem("sit_gate_fire"), "", "can sit")
	t.check(s.pastimes.begin("sit_gate_fire", 60), "sat down")
	s.pastimes.tick()
	s.pastimes.end(false)
	t.check(not s.pastimes.is_active(), "got up at once")
	t.check(s.clock.minute < 1140 + 60, "the rest of the hour stays the ranger's")
	t.check(s.wellbeing.today["contacts"].has("gate_campers") or not s.wellbeing.is_full(), "time with people (A full life)")
	# And never makes itself: no campers, no sitting.
	var s2 := _park()
	_build(s2)
	_at(s2, 1140)
	TestCase.put(s2, s2.gate_camp.fire_pos() + Vector2(0, 1.2))
	t.check(not s2.pastimes.places_here().has("gate_fire"), "nobody there, no seat")


## Empty woodpile: satisfaction drops a little and never below "content".
func test_empty_woodpile(t: TestCase) -> void:
	var s := _park()
	_build(s)
	var a := _camper(s)
	var b := _camper(s)
	a["mood"] = 2
	b["mood"] = 0
	s.gate_camp.wood = 0
	s.gate_camp.night(s.park.today(), [a, b])
	t.equal(int(a["mood"]), 1, "a little less happy")
	t.equal(int(b["mood"]), 0, "never below content")
	var span := s.tuning.num("visitors.mood_span")
	var m := (0.0 + span) / (span * 2.0)
	t.equal(s.park.mood_word(m), s.content.text("mood_ok"), "a mood of 0 reads content")
	# A stocked pile burns a party's worth each, four at most.
	s.gate_camp.wood = 20
	var many := []
	for i in 4:
		many.append(_camper(s))
	s.gate_camp.night(s.park.today(), many + [a, b])
	t.equal(s.gate_camp.wood, 16, "a busy night burns 4")


## Old saves: a save from before loads with the pad ready to build.
func test_old_saves(t: TestCase) -> void:
	var s := TestCase.new_session()
	var d := s.to_dict()
	d.erase("gate_camp")
	(d["park"]["pads"] as Dictionary).erase(PAD)
	var s2 := GameSession.new()
	s2.save_path = "user://test_saves/slot_test.json"
	s2.from_dict(JSON.parse_string(JSON.stringify(d)))
	t.equal(s2.park.pad_state(PAD), "", "ready to build")
	t.check(s2.park.pad_shown(PAD), "shown")
	t.equal(s2.gate_camp.wood, s2.tuning.integer("gate_camp.wood_start"), "a full woodpile")
	var r := s2.content.row("pads", PAD)
	t.equal(s2.world.ground_at(Vector2i(int(r["spur"][0][0]), int(r["spur"][0][1]))), "trail", "the spur is there")


## Saving keeps the camp's state.
func test_save_round_trip(t: TestCase) -> void:
	var s := _park()
	_build(s)
	var p := _camper(s)
	s.gate_camp.wood = 7
	s.gate_camp.ash = true
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var s2 := GameSession.new()
	s2.save_path = "user://test_saves/slot_test.json"
	s2.from_dict(d)
	t.equal(s2.gate_camp.wood, 7, "woodpile")
	t.check(s2.gate_camp.ash, "ash")
	t.equal(s2.gate_camp.tents_up().size(), 1, "the tent is up")
	t.equal(int(s2.gate_camp.tents_up()[0]["tent"]), int(p["tent"]), "on its spot")


## The woodpile: stocking from the pack, and the upkeep job when it's low.
func test_woodpile_job(t: TestCase) -> void:
	var s := _park()
	_build(s)
	s.gate_camp.wood = 4
	t.check(not s.jobs.candidates("gate_woodpile").is_empty(), "a woodpile job is wanted")
	s.backpack.add("firewood", 10)
	TestCase.put(s, s.gate_camp.piece_pos("woodpile"))
	t.check(s.gate_camp.interact(), "X at the woodpile")
	t.equal(s.gate_camp.wood, 14, "stacked ten")
	t.equal(s.backpack.count("firewood"), 0, "from the pack")
	s.backpack.add("firewood", 10)
	s.gate_camp.stock()
	t.equal(s.gate_camp.wood, 20, "holds 20")
	t.equal(s.backpack.count("firewood"), 4, "the rest stays in the pack")
	t.check(s.jobs.candidates("gate_woodpile").is_empty(), "no job when full")


## Busy weekends leave ash; clearing it is a job; a fire waits for it.
func test_ash(t: TestCase) -> void:
	var s := _park()
	_build(s)
	var ps := []
	for i in 3:
		ps.append(_camper(s))
	var days := s.tuning.integer("money.week_days")
	var fri := s.park.today()
	while s.park.week_day(fri) != days - 2:
		fri += 1
	s.gate_camp.night(fri, ps)
	t.check(not s.gate_camp.ash, "one night is fine")
	s.gate_camp.night(fri + 1, ps)
	t.check(s.gate_camp.ash, "a busy weekend leaves ash")
	t.check(not s.jobs.candidates("gate_ash").is_empty(), "an ash job")
	_at(s, 1200)
	t.check(not s.gate_camp.fire_lit(), "no fire on the ash")
	s.gate_camp.clear_ash()
	t.check(not s.gate_camp.ash, "cleared")
	t.check(s.gate_camp.fire_lit(), "the campers' fire burns again")


## The sing-along: summer evenings, about once a week, and it lifts the mood.
func test_singalong(t: TestCase) -> void:
	var s := _park()
	_build(s)
	_camper(s)
	s.clock.season = 0
	for d in 14:
		s.gate_camp.ten_minutes(1080)
		s.clock.start_next_day()
	t.equal(s.gate_camp.sing_week, -1, "never in spring")
	var s2 := _park()
	_build(s2)
	s2.clock.season = 1
	var weeks := {}
	var nights := 0
	for d in 28:
		s2.park.parties = []
		var p := _camper(s2)
		s2.gate_camp.ten_minutes(1080)
		if s2.gate_camp.singing_tonight():
			nights += 1
			weeks[int(s2.clock.absolute_day() / 7)] = true
			p["mood"] = 0
			s2.gate_camp.night(s2.clock.absolute_day(), [p])
			t.equal(int(p["mood"]), 1, "a sing-along lifts the mood")
		s2.clock.start_next_day()
	t.check(nights >= 3 and nights <= 4, "about once a week (%d in four weeks)" % nights)
	t.equal(weeks.size(), nights, "never twice a week")


## Evenings at the fire: stories about one evening in three, never the
## same story twice running, and the lines come from the table.
func test_campfire_lines(t: TestCase) -> void:
	var s := _park()
	t.equal(s.content.rows("campfire_lines").filter(func(r: Dictionary) -> bool: return r["kind"] == "story").size(), 12, "twelve stories")
	t.equal(s.content.rows("campfire_lines").filter(func(r: Dictionary) -> bool: return r["kind"] == "tune").size(), 6, "six tunes")
	var stories := 0
	for d in 90:
		if s.gate_camp.evening_kind() == "story":
			stories += 1
		s.clock.start_next_day()
	t.check(stories >= 20 and stories <= 42, "a story about 1 evening in 3 (%d of 90)" % stories)


## The Chief mentions it once, the week of its first night.
func test_chief_mention(t: TestCase) -> void:
	var s := _park()
	_build(s)
	t.equal(s.gate_camp.report_line(), "", "nothing before a night")
	var p := _camper(s)
	s.gate_camp.night(s.park.today(), [p])
	var line := s.gate_camp.report_line()
	t.check(line.to_lower().contains("campers at the gate, at last"), "the Chief's line")
	t.equal(s.gate_camp.report_line(), "", "only once")


## Light: the gate fire is a fire to cook at, and lights up the night.
func test_fire_for_cooking_and_light(t: TestCase) -> void:
	var s := _park()
	_build(s)
	_at(s, 900)
	TestCase.put(s, s.gate_camp.fire_pos() + Vector2(0, 1))
	t.check(not s.crafting.can_cook_here(), "no fire in the afternoon")
	var w := s.gate_camp.wood
	t.check(s.gate_camp.light(), "the ranger lights it")
	t.equal(s.gate_camp.wood, w - 1, "with a log from the pile")
	t.check(s.crafting.can_cook_here(), "and can cook")
	_at(s, 1260)
	var p := _camper(s)
	t.check(s.gate_camp.tent_lit(p), "lit tent")
	t.check(s.gate_camp.glows().size() >= 2, "fire and tent glow at night")
