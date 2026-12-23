extends RefCounted
## Tuning batch #190 and #191 (docs/Tuning 190-191 Spec.md): early upkeep
## small and easy; quieter near home, wilder further in.


func _park() -> GameSession:
	var s := TestCase.new_session()
	s.weather.today.assign(["clear", "clear", "clear"])
	s.weather.tomorrow.assign(["clear", "clear", "clear"])
	for id: String in ["old_cabin", "outlook"]:
		ParkHelpers.ready_site(s, id)
	return s


func test_winter_mess_drops_less_litter(t: TestCase) -> void:
	var s := _park()
	var r := s.content.row("jobs", "winter_mess")
	var n := 0
	for a: Dictionary in r["on_add"]:
		if str(a["kind"]) == "litter":
			n = int(a["n"])
	t.equal(n, 8, "Winter's Mess drops 8 litter")
	t.equal(int(r["steps"][0]["n"]), 7, "and asks for 7")
	var before := s.park.litter.size()
	s.jobs.add("winter_mess", "test")
	t.check(s.park.litter.size() - before <= 8, "no more than 8 dropped (%d)" % (s.park.litter.size() - before))
	t.equal(s.tuning.integer("jobs.litter_template_min"), 8, "a litter job comes up at 8 pieces")


func test_first_spring_wears_at_half(t: TestCase) -> void:
	var s := _park()
	t.equal(s.clock.year, 1, "year one")
	t.equal(s.clock.season, 0, "spring")
	t.near(s.park.visitors.wear_share(), 0.5, 0.001, "the first spring wears at half")
	s.debug.build("gate_bathroom")
	s.tuning.set_value("visitors.bathroom_use_share", 1.0)
	s.park.visitors.sim_minute = 480.0
	s.park.visitors.spawn("day_hiker", 2)
	t.equal(float(s.park.pads["gate_bathroom"]["clean"]), 96.0, "two visits, 2 each in the first spring")
	t.near(s.park.visitors.litter_chance(), s.tuning.num("upkeep.litter_chance") * 0.5, 0.0001, "half the litter chance")
	s.clock.season = 1
	t.near(s.park.visitors.wear_share(), 1.0, 0.001, "summer wears as before")
	s.debug.set_clean("gate_bathroom", 100)
	s.park.visitors.spawn("day_hiker", 2)
	t.equal(float(s.park.pads["gate_bathroom"]["clean"]), 92.0, "two visits, 4 each in summer")
	t.near(s.park.visitors.litter_chance(), s.tuning.num("upkeep.litter_chance"), 0.0001, "the full litter chance")
	s.clock.season = 0
	s.clock.year = 2
	t.near(s.park.visitors.wear_share(), 1.0, 0.001, "the second spring wears as before")


func test_homes_quiet_near_the_station(t: TestCase) -> void:
	var s := TestCase.new_session()
	var st: Vector2 = s.world.spawn("station")
	var quiet := s.tuning.num("wildlife.quiet_tiles")
	var wild: Array = s.tuning.value("wildlife.wild_kinds")
	var near := 0
	var all := 0
	var wild_near := []
	for day in 7:
		s.wildlife.morning()
		for k: String in s.wildlife.homes:
			for p: Vector2 in s.wildlife.homes[k]:
				all += 1
				if p.distance_to(st) <= 40.0:
					near += 1
				if wild.has(k) and p.distance_to(st) <= quiet:
					wild_near.append(k)
		s.clock.start_next_day()
	t.check(all >= 182, "no fewer homes than before (%d)" % all)
	t.check(near * 20 <= all, "no more than 5%% within 40 tiles of the station (%d of %d)" % [near, all])
	t.equal(wild_near.size(), 0, "no moose or bear home near the station: %s" % [wild_near])
