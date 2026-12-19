extends RefCounted
## O3a piece a4 (docs/O3 Split GameSession Spec.md; D3): heart events say
## what they ask for in one condition ("when"), read by session.conditions,
## instead of fields read one by one.

const OLD_FIELDS := ["weather", "day", "dating", "season", "day_from", "day_to", "romancing", "needs_flag"]


func test_the_field_checks_are_gone(t: TestCase) -> void:
	var code := FileAccess.get_file_as_string("res://scripts/town/heart_events.gd")
	t.check(not code.contains("func conditions_ok("), "heart_events.conditions_ok is gone")
	var s := TestCase.new_session()
	for r: Dictionary in s.content.rows("spoiler_heart_events"):
		for f: String in OLD_FIELDS:
			t.check(not r.has(f), "%s: no %s field (it is in when)" % [r["id"], f])


## A festival-day event breaks in only at a festival, and asks for one.
func test_festival_events_ask_for_a_festival(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n := 0
	for r: Dictionary in s.content.rows("spoiler_heart_events"):
		var marked := bool(r.get("festival_day", false))
		var asks := (" " + str(r.get("when", "")) + " ").contains(" festival_day ")
		t.equal(asks, marked, "%s: asks for a festival day exactly when it is a festival event" % r["id"])
		if marked:
			n += 1
	t.check(n >= 1, "there is a festival-day event")


## The heads the events use read what the old fields read.
func test_the_new_heads(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.clock.season = 0
	s.clock.day = 5
	t.check(s.conditions.test("season_day_from:5") and not s.conditions.test("season_day_from:6"), "season_day_from")
	t.check(s.conditions.test("season_day_to:5") and not s.conditions.test("season_day_to:4"), "season_day_to")
	t.check(s.conditions.test("weekday:" + s.town.weekday()), "weekday")
	for i in s.weather.today.size():
		s.weather.today[i] = "rain"
	t.check(s.conditions.test("wet"), "rain is wet")
	for i in s.weather.today.size():
		s.weather.today[i] = "clear"
	t.check(s.conditions.test("not:wet"), "clear is not wet")
	t.check(not s.conditions.test("dating:mira"), "not dating yet")
	s.life.dating["mira"] = true
	t.check(s.conditions.test("dating:mira") and s.conditions.test("romancing:mira"), "dating, and so romancing")
	t.check(not s.conditions.test("heart_flag:archive"), "a flag not opened")
	s.life.flags["archive"] = true
	t.check(s.conditions.test("heart_flag:archive"), "a flag opened")
