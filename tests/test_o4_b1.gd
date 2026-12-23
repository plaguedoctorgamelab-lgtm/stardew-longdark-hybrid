extends RefCounted
## O4b piece b1 (O4 One Conversation Pipeline Spec): who is here. One reader
## of where each person is (Town's one answer), one "plan here now" check,
## one nearest-person finder, one wave, and the shop hours shown read from
## the same answer as "is it open".


func _session() -> GameSession:
	var s := TestCase.new_session()
	s.new_game()
	s.visit.enter_town()
	return s


## Every keeper's shop, with the minutes of today it is open: from the one
## answer, the same reader as the open sign.
func _shops(s: GameSession) -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in s.content.rows("places"):
		if not (r.get("keepers", []) as Array).is_empty() and s.content.has("town_places", str(r["id"])):
			out.append(str(r["id"]))
	return out


## The acceptance line: a week of hours, clear and stormy. Whenever a shop's
## door shows today's hours, now is inside them exactly when it is open.
func test_hours_shown_match_the_open_sign(t: TestCase) -> void:
	var s := _session()
	var bad: Array[String] = []
	for weather: String in ["clear", "storm"]:
		for d in 7:
			s.weather.today = [weather, weather, weather] as Array[String]
			s.town.changed()
			for place: String in _shops(s):
				for m in range(0, 1440, 30):
					s.debug.set_time(m)
					var open := s.town.is_open(place)
					var hours := s.town.hours(place, s.town.weekday())
					var within := not hours.is_empty() and m >= int(hours[0]) and m < int(hours[1])
					# Open: inside the hours shown. Shut: outside them, or the
					# keeper is out for a while (a gap), which the door says.
					if open and not within:
						bad.append("%s %s %s %s open, hours %s" % [weather, s.town.weekday(), place, GameClock.time_of(m), hours])
					if not open and within and not s.town.out_for_now(place, m):
						bad.append("%s %s %s %s shut, hours %s" % [weather, s.town.weekday(), place, GameClock.time_of(m), hours])
			s.debug.skip_day()
	t.check(bad.is_empty(), "%d times the hours shown didn't match the sign, e.g. %s" % [bad.size(), bad.slice(0, 6)])


## The door's line says the hours the one answer gives today.
func test_door_says_todays_hours(t: TestCase) -> void:
	var s := _session()
	s.weather.today = ["storm", "storm", "storm"] as Array[String]
	s.town.changed()
	for place: String in _shops(s):
		var hours := s.town.hours(place, s.town.weekday())
		if hours.is_empty():
			continue
		var words := s.content.text("town_hours", {"open": GameClock.time_of(int(hours[0])), "close": GameClock.time_of(int(hours[1]))})
		t.check(s.visit.place_line(place).contains(words), "%s's door says today's hours %s: %s" % [place, words, s.visit.place_line(place)])


## Only Town reads a person's day: TownCheck and the Ledger keep no reader
## of their own.
func test_one_reader(t: TestCase) -> void:
	for pair: Array in [["res://scripts/town/town_check.gd", "func stop_at("], ["res://scripts/town/town_check.gd", "func _stops("],
			["res://scripts/town/town_check.gd", "func open_at("], ["res://scripts/town/ledger.gd", "r.get(\"keepers\""]]:
		t.check(not FileAccess.get_file_as_string(str(pair[0])).contains(str(pair[1])), "%s has no %s" % pair)


## One "plan here now" check: the Ledger's plan_at; plan_holding, plan_here
## and meet_now read it and keep no window of their own.
func test_one_plan_check(t: TestCase) -> void:
	var src := FileAccess.get_file_as_string("res://scripts/town/ledger.gd") + FileAccess.get_file_as_string("res://scripts/town/town.gd")
	t.check(src.contains("func plan_at("), "the one check exists")
	t.check(not src.contains("func plan_holding("), "plan_holding is gone")
	t.equal(src.count("town_engine.plan_early"), 2, "plan_early is read by the one window and next_meet_day's 'still today' only (%d)" % src.count("town_engine.plan_early"))
	var s := _session()
	var pl := s.ledger.book("hester", "favor:hester_delivery", s.clock.absolute_day(), Bookshop.FLAT, 1170)
	pl["favor"] = "hester_delivery"
	for m in [1130, 1139, 1140, 1200, 1259, 1260]:
		var held: bool = m >= 1140 and m < 1260
		t.equal(not s.ledger.plan_at(m, "hester").is_empty(), held, "plan_at holds Hester from 30 minutes before to the end, at %d" % m)
		t.equal(s.town.plan_here(Bookshop.FLAT, m), held, "plan_here agrees at %d" % m)
		t.equal(str(s.town.answer("hester", m)["place"]) == Bookshop.FLAT, held or str(s.town.routine_stop("hester", m)[1]) == Bookshop.FLAT, "where she is agrees at %d" % m)


## One finder: Town's person_near finds people outdoors and in a room, and
## the wave uses it; Shops keeps no finder of its own.
func test_one_finder(t: TestCase) -> void:
	t.check(not FileAccess.get_file_as_string("res://scripts/town/shops.gd").contains("func person_near("), "Shops has no finder")
	t.check(not FileAccess.get_file_as_string("res://scripts/town/welcome.gd").contains("for p: String in g.town.people"), "the wave walks no list of its own")
	var s := TestCase.new_session()
	s.from_dict(TestCase.upgraded(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_143.json"))))
	s.debug.set_time(15 * 60)
	if not s.place.in_town():
		s.visit.enter_town()
	s.visit.enter_town_room(Bookshop.PLACE)
	s.town.place_everyone()
	var at: Vector2 = s.shops.people_in(Bookshop.PLACE)["hester"]
	TestCase.put(s, {"map": s.place.map_id(), "pos": at + Vector2(0, 1)})
	t.equal(s.visit.town_person_in_reach(), "hester", "in the room, the finder finds Hester")


## One wave: the park visitors' wave is the wave's own (in the Talk owner
## since O4b b3 folded meeting people in), and there is no second one.
func test_one_wave(t: TestCase) -> void:
	var src := ""
	for f: String in ["talking", "welcome", "visitor_talk"]:
		src += FileAccess.get_file_as_string("res://scripts/town/%s.gd" % f)
	t.check(not src.contains("func wave_visitors("), "no second wave")
	t.equal(src.count("func wave()"), 1, "one wave")
	t.equal(src.count("func wave_back("), 1, "the wave waves to visitors")
