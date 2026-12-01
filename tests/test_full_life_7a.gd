extends RefCounted
## Phase 7a, A full life, stage one (docs/Phase 7 Spec.md): the two ways to
## play, Body, Mind and Heart over a rolling week, the face and check-in,
## sleep and meals, the week and its day off, the bright and stormy sides.
## The rest of the suite runs in both ways to play (run_tests.py --mode full).


func _full(seed_value: int = 12345) -> GameSession:
	var s := TestCase.new_session(seed_value)
	s.wellbeing.new_game("full")
	s.wellbeing.sign_in("full", 6, 0)
	return s


func _job(seed_value: int = 12345) -> GameSession:
	var s := TestCase.new_session(seed_value)
	s.wellbeing.new_game("job")
	return s


## One day lived and slept: facts for today, then bed at a time, then the
## next morning (the day closes and the threads are worked out).
func _live(s: GameSession, meals: int, steps: int, contacts: Array, bed_minute: int = 1320, place: String = "own") -> void:
	var wb := s.wellbeing
	var slots := ["breakfast", "lunch", "supper"]
	for i in meals:
		wb.today["meals"][slots[i]] = true
	wb.today["steps"] = steps
	for p: String in contacts:
		wb.on_contact(p)
	s.clock.set_minute(bed_minute)
	wb.on_sleep(place)
	s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))


func _well(s: GameSession, friend: String = "wren") -> void:
	_live(s, 3, 20, [friend])


func _round_trip(s: GameSession) -> GameSession:
	var s2 := GameSession.new()
	s2.save_path = s.save_path
	s2.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	return s2


# --- the two ways to play ------------------------------------------------------------------

func test_just_the_job_has_none_of_it(t: TestCase) -> void:
	var s := _job()
	var wb := s.wellbeing
	t.check(not wb.is_full(), "Just the job")
	for i in 10:
		_live(s, 0, 0, [], 1500)
	t.check(not wb.is_day_off(), "no day off, ever")
	t.check(not wb.weekly_due, "no weekly page")
	t.equal(wb.energy_mult(), 1.0, "the energy cap as it was")
	t.equal(wb.work_mult(), 1.0, "work takes as long as it did")
	t.equal(s.needs.max_energy(), s.tuning.num("energy.max"), "the tuned energy cap")
	t.check(wb.morning_lines.is_empty(), "no morning lines")
	t.check(wb.days.is_empty(), "no days counted")


func test_existing_tuning_is_unchanged(t: TestCase) -> void:
	var s := _job()
	t.equal(s.tuning.num("energy.max"), 270.0, "energy.max")
	t.equal(s.tuning.num("time.day_start_minute"), 360.0, "day start")
	t.equal(s.tuning.num("energy.walk_per_step"), 1.0, "walk cost")


func test_an_old_save_loads_in_just_the_job(t: TestCase) -> void:
	var s := _full()
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	d.erase("wellbeing")
	var s2 := GameSession.new()
	s2.from_dict(d)
	t.equal(s2.wellbeing.mode, "job", "a save from before Phase 7 plays Just the job")
	t.equal(s2.needs.cap_mult, 1.0, "with today's energy")


func test_a_full_life_survives_saving(t: TestCase) -> void:
	var s := _full()
	_well(s)
	_well(s)
	var s2 := _round_trip(s)
	t.equal(s2.wellbeing.mode, "full", "the way to play")
	t.equal(s2.wellbeing.days.size(), s.wellbeing.days.size(), "the days")
	t.equal(s2.wellbeing.off_day, s.wellbeing.off_day, "the day off")
	t.equal(s2.wellbeing.face, s.wellbeing.face, "the face")


func test_switching_waits_for_the_next_week(t: TestCase) -> void:
	var s := _job()
	var wb := s.wellbeing
	s.clock.start_next_day()   # Tuesday
	wb.choose_mode("full")
	t.equal(wb.mode, "job", "still Just the job mid-week")
	t.equal(wb.mode_shown(), "full", "with A full life to come")
	while s.clock.weekday() != 0:
		s.clock.start_next_day()
	t.equal(wb.mode, "full", "A full life from Monday")
	t.equal(wb.face, "content", "switching on starts at content")
	t.check(wb.weekly_due, "the weekly page says so")
	t.check(wb.switched_on, "Starting this week: a full life")


func test_the_sign_in_sheet_sets_the_way_to_play(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.wellbeing.sign_in("full", 2, 1)
	t.check(s.wellbeing.is_full(), "A full life")
	t.equal(s.wellbeing.off_day, s.wellbeing.week_start + 2, "Wednesday off")
	t.equal(s.wellbeing.favorite_season, 1, "summer")


# --- the threads -----------------------------------------------------------------------------

func test_no_numbers_in_any_line(t: TestCase) -> void:
	var s := _full()
	var re := RegEx.new()
	re.compile("[0-9%]")
	for r: Dictionary in s.content.rows("wellbeing_lines"):
		t.check(re.search(str(r["text"])) == null, "no digits: %s" % r["id"])
	for r: Dictionary in s.content.rows("text"):
		if str(r["id"]).begins_with("wb_"):
			t.check(re.search(str(r["text"])) == null, "no digits: %s" % r["id"])
	for i in 9:
		_live(s, i % 4, i * 3, ["wren"] if i % 2 == 0 else [])
	var c := s.wellbeing.checkin()
	for th: String in Wellbeing.THREADS:
		for l: String in c[th]["lines"]:
			t.check(re.search(l) == null, "check-in line: " + l)
	for l: String in s.wellbeing.look_back():
		t.check(re.search(l) == null, "look back: " + l)


func test_one_bad_day_moves_the_face_one_step_at_most(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	for good in [0.4, 0.6, 1.0]:
		wb.days = []
		for i in 6:
			wb.days.append({"abs": i, "score": {"body": good, "mind": good, "heart": good}, "f": {}})
		wb._compute({})
		var before := Wellbeing.FACES.find(wb.face)
		wb.days.append({"abs": 6, "score": {"body": -1.0, "mind": -1.0, "heart": -1.0}, "f": {}})
		wb.days.pop_front()
		wb._compute({})
		t.check(before - Wellbeing.FACES.find(wb.face) <= 1, "after six days at %.1f, one bad day drops one step at most" % good)


func test_an_untended_ranger_settles_to_fair(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	wb.values = {"body": 0.9, "mind": 0.9, "heart": 0.9}
	# Needs met and nothing more: two meals, a fair night, a few people a
	# week, the day off taken.
	for i in 21:
		_live(s, 2, 10, ["wren"] if i % 2 == 0 else [], 1380)
	for th: String in Wellbeing.THREADS:
		t.check(Wellbeing.SKIES.find(wb.sky_of(th)) >= Wellbeing.SKIES.find("fair"), "%s settles to fair or above (%s)" % [th, wb.sky_of(th)])
		t.check(wb.sky_of(th) != "clear" or th == "mind", "%s isn't held bright untended" % th)
	t.check(Wellbeing.FACES.find(wb.face) >= Wellbeing.FACES.find("content"), "the face settles to content (%s)" % wb.face)


func test_skipping_a_pleasure_never_lowers_a_thread(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	var base := {"meals": {"breakfast": true, "lunch": true}, "late_lunch": false, "steps": 10, "chilled": 0, "contacts": {"wren": 1}, "friend_meal": "", "festival": "", "worked": 0.0, "nature": 0.0, "nature_place": "", "town_steps": 0, "regular": false}
	var sleep := {"place": "own", "hours": 8.0}
	var plain := wb._score_day(base, sleep, false, false, false)
	var more := base.duplicate(true)
	more["nature"] = 120.0
	more["friend_meal"] = "wren"
	more["festival"] = "midsummer"
	more["contacts"] = {"wren": 2, "rosa": 1}
	var lifted := wb._score_day(more, sleep, false, false, false)
	for th: String in Wellbeing.THREADS:
		t.check(float(plain[th]) >= 0.0, "needs met, no pleasures: %s not below fair" % th)
		t.check(float(lifted[th]) >= float(plain[th]), "pleasures only lift %s" % th)


func test_neglected_needs_pull_below_fair(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	for i in 7:
		_live(s, 0, 2, [], 1530)
	t.check(Wellbeing.SKIES.find(wb.sky_of("body")) < Wellbeing.SKIES.find("fair"), "skipped meals and late nights cloud Body (%s)" % wb.sky_of("body"))
	t.check(Wellbeing.FACES.find(wb.face) < Wellbeing.FACES.find("content"), "the face drops (%s)" % wb.face)


func test_the_face_changes_only_on_waking_and_at_one(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	var f := wb.face
	var v: Dictionary = wb.values.duplicate()
	wb.on_contact("wren")
	wb.on_festival("lantern_night")
	wb.today["friend_meal"] = "wren"
	wb.today["meals"]["lunch"] = true
	s.clock.set_minute(700)
	s.pass_minutes(30)
	t.equal(wb.values, v, "nothing ticks up during the morning")
	t.equal(wb.face, f, "nor the face")
	s.clock.set_minute(770)
	s.pass_minutes(10)
	t.check(float(wb.values["heart"]) > float(v["heart"]), "at one o'clock today's good things count")


func test_bright_is_larger_than_stormy(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	t.check(wb.w("bright_energy") > -wb.w("stormy_energy"), "Body: the lift beats the cost")
	t.check(wb.w("bright_work") > wb.w("stormy_work"), "Mind: the lift beats the cost")
	wb.debug_set_thread("body", 0.9)
	t.near(s.needs.max_energy(), 270.0 * 1.1, 0.01, "Body bright: more energy")
	wb.debug_set_thread("body", -0.9)
	t.near(s.needs.max_energy(), 270.0 * 0.95, 0.01, "Body stormy: a little less")
	wb.debug_set_thread("mind", 0.9)
	t.check(wb.work_mult() < 1.0, "Mind bright: work goes quicker")
	wb.debug_set_thread("mind", -0.9)
	t.check(wb.work_mult() > 1.0, "Mind stormy: a little slower")


func test_work_time_follows_mind_without_losing_minutes(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	wb.debug_set_thread("mind", 0.9)
	var total := 0
	for i in 30:
		total += wb.work_minutes(30)
	t.check(total < 900 and total >= 800, "thirty half-hour jobs take about a tenth less (%d minutes)" % total)
	wb.debug_set_thread("mind", 0.0)
	wb.work_carry = 0.0
	t.equal(wb.work_minutes(30), 30, "fair: as it was")


func test_fresh_focus_after_a_day_off(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	while s.clock.weekday() != 6:
		_well(s)
	t.check(wb.is_day_off(), "Sunday is the day off")
	_well(s)
	t.check(wb.fresh_left > 0.0, "fresh focus on Monday")
	t.check(wb.work_mult() < 1.0, "the first work goes quicker")
	wb.on_work(120.0)
	t.equal(wb.fresh_left, 0.0, "for the first couple of hours")


# --- sleep, meals, collapse --------------------------------------------------------------------

func test_sleep_counts_length_place_and_regularity(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	for i in 4:
		_live(s, 2, 10, ["wren"], 1320)
	t.check(bool(wb.days[-1]["f"]["regular"]), "the same bedtime most nights is regular")
	_live(s, 2, 10, [], 1530)
	t.check(not bool(wb.days[-1]["f"]["regular"]), "a late night isn't")
	t.check(float(wb.days[-1]["score"]["body"]) < float(wb.days[-2]["score"]["body"]), "and Body notices")
	_live(s, 2, 10, [], 1320, "bedroll_poor")
	t.equal(str(wb.days[-1]["f"]["sleep_place"]), "bedroll_poor", "where the ranger slept")


func test_meals_are_not_snacks_and_buffs_only_in_just_the_job(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	s.clock.set_minute(420)
	s.backpack.add("apple")
	s.eat("apple")
	t.check((wb.today["meals"] as Dictionary).is_empty(), "an apple is a snack")
	s.backpack.add("oat_porridge")
	s.eat("oat_porridge")
	t.check((wb.today["meals"] as Dictionary).has("breakfast"), "porridge is breakfast")
	t.equal(wb.walk_mult(), 1.0, "no buff in A full life")
	var j := _job()
	j.clock.set_minute(420)
	j.backpack.add("oat_porridge")
	j.eat("oat_porridge")
	t.check(j.wellbeing.walk_mult() < 1.0, "Just the job: well fed")


func test_a_packed_lunch_is_a_real_meal(t: TestCase) -> void:
	var s := _full()
	t.check(s.recipes_known.has("packed_lunch"), "known from the start")
	s.backpack.add("sandwich")
	s.backpack.add("apple")
	t.check(s.craft("packed_lunch"), "packed")
	s.clock.set_minute(12 * 60)
	t.check(s.eat("packed_lunch"), "eaten out on the trail")
	t.check((s.wellbeing.today["meals"] as Dictionary).has("lunch"), "it counts as lunch")


func test_a_missed_meal_never_causes_collapse(t: TestCase) -> void:
	var s := _full()
	var e := s.needs.energy
	for i in 3:
		_live(s, 0, 0, [], 1320)
	t.equal(s.needs.energy, s.needs.max_energy(), "a night's sleep refills as ever")
	t.check(s.collapse_count == 0, "no collapse from skipped meals")
	t.check(e > 0.0, "energy as before")


func test_collapse_counts_as_poor_sleep_and_costs_the_same(t: TestCase) -> void:
	var s := _full()
	var j := _job()
	for g: GameSession in [s, j]:
		g.park.money.wallet = 200
		g.needs.set_values(0.0, g.needs.warmth)
		g._check_collapse()
	t.equal(s.park.money.wallet, j.park.money.wallet, "the rescue costs the same in both ways to play")
	t.check(bool(s.wellbeing.days[-1]["f"]["collapsed"]), "it counts as a poor night")
	t.check(float(s.wellbeing.days[-1]["score"]["body"]) < 0.0, "Body feels it")


# --- the week and the day off ---------------------------------------------------------------

func test_the_day_off_closes_the_clipboard_and_the_park(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	while s.clock.weekday() != 6:
		s.clock.start_next_day()
	t.check(wb.is_day_off(), "Sunday, the usual day off")
	t.check(wb.park_closed(), "no staff: the park is closed")
	t.check(s.park.schedule.is_empty(), "no visitors are coming")
	var counts := {}
	for k: String in s.jobs.order:
		counts[k] = (s.jobs.known[k]["counts"] as Dictionary).duplicate()
	s.jobs.event("talk", {"person": "wren"})
	s.jobs.event("help", {"place": "general_store", "n": 30})
	for k: String in s.jobs.order:
		t.equal(s.jobs.known[k]["counts"], counts.get(k, {}), "no job moves on a day off: " + k)
	s.clock.start_next_day()
	t.check(not wb.is_day_off(), "Monday is a working day")


func test_with_staff_the_park_stays_open(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	s.park.staff.append({"person": "x", "role": "custodian", "assigned": [], "off": false, "from": 0})
	while s.clock.weekday() != 6:
		s.clock.start_next_day()
	t.check(wb.is_day_off(), "the day off")
	t.check(not wb.park_closed(), "staff cover the park")
	t.check(wb.covered(), "covered")
	var says := false
	for l: String in wb.morning_lines:
		says = says or l in ["A note on the table: \"We've got this, enjoy your day.\"", "Staff left a note: \"Park's covered. Go do nothing.\"", "A note under the mug: \"Day off, boss. We mean it.\"", "The staff have it in hand. Today's yours."]
	t.check(says, "a note from the staff")


func test_the_ranger_stays_near_home_on_a_day_off(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	while s.clock.weekday() != 6:
		s.clock.start_next_day()
	s.location = ""
	var home := s.door_front(Home.STATION)
	t.check(not wb.turns_back(home, home + Vector2(5, 0)), "the station's grounds are open")
	var edge := home + Vector2(wb.w("home_radius_tiles") - 0.5, 0)
	t.check(wb.turns_back(edge, edge + Vector2(1, 0)), "the park beyond is closed to the ranger")
	# Waking out in the park: the way home is open, the way on is not.
	var far := home + Vector2(80, 0)
	t.check(not wb.turns_back(far, far - Vector2(1, 0)), "walking home is fine")
	t.check(wb.turns_back(far, far + Vector2(1, 0)), "walking on isn't")
	s.outdoor_pos = far
	t.check(wb.work_refusal() != "", "and no work on the way")
	s.outdoor_pos = home
	t.equal(wb.work_refusal(), "", "pottering at home is fine")


func test_a_festival_week_offers_the_festival_day_and_the_day_after(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	# Lantern Night, spring 20: a Saturday.
	while s.clock.day < 15:
		s.clock.start_next_day()
	var fest := wb.festival_this_week()
	t.equal(str(fest.get("id", "")), "lantern_night", "this week's festival")
	var opts := wb.week_options()
	var days: Array = []
	for o: Array in opts:
		days.append(int(o[0]))
	var fd := int(fest["abs"]) - wb.week_start
	t.check(days.has(fd), "the festival day")
	t.check(days.has(fd + 1) or fd == 6, "the day after")
	t.check(days.has(wb.usual_day_off), "or the usual day")


func test_the_weekly_page_comes_from_week_two(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	for i in 6:
		_well(s)
		t.check(not wb.weekly_due, "not in the first week")
	_well(s)
	t.equal(s.clock.weekday(), 0, "Monday")
	t.check(wb.weekly_due, "the weekly page on week two's first morning")
	var q := wb.weekly_quote()
	t.check(not q.is_empty(), "a quote")
	t.check(Art.has_picture(wb.weekly_picture()), "and its picture")
	t.check(not wb.look_back().is_empty(), "and a look back")
	wb.use_quote(str(q["id"]))
	wb.weekly_done("Swim more")
	t.check(not wb.weekly_due, "done in one go")
	t.equal(wb.intention, "Swim more", "the week's intention")


func test_choosing_a_day_off_on_the_weekly_page(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	for i in 7:
		_well(s)
	t.check(wb.choose_day_off(3), "Thursday this week")
	t.equal(wb.off_day, wb.week_start + 3, "chosen")
	for i in 7:
		_well(s)
	t.equal(wb.off_day, wb.week_start + 3, "last week's choice is pre-filled")


func test_quotes_never_repeat_within_a_year(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	var seen := {}
	for wk in 16:
		wb.week_start = wk * 7
		s.clock.season = wk / 4
		var q := wb.weekly_quote()
		t.check(not q.is_empty(), "a quote for week %d" % wk)
		t.check(not seen.has(str(q["id"])), "never twice: " + str(q["id"]))
		seen[str(q["id"])] = true
		wb.use_quote(str(q["id"]))


func test_no_common_line_repeats_in_two_weeks(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	var shown := {}
	for i in 14:
		_well(s, "wren" if i % 3 else "rosa")
		for l: String in wb.morning_lines:
			# Notices (a letter has come, something's on the porch) aren't lines.
			if l in [s.content.text("msg_letter"), s.content.text("pt_letter_home"), s.content.text("pt_porch_gift")]:
				continue
			t.check(not shown.has(l), "repeated within two weeks: " + l)
			shown[l] = true


func test_check_in_reads_like_a_journal(t: TestCase) -> void:
	var s := _full()
	for i in 8:
		_live(s, 1, 4, [], 1500)
	var c := s.wellbeing.checkin()
	for th: String in Wellbeing.THREADS:
		t.check(not (c[th]["lines"] as Array).is_empty(), "a line for %s" % th)
		t.check(Art.has_picture("sky_thread_" + str(c[th]["sky"])), "a sky for %s" % th)
	t.check(str(c["trend"]) != "", "which way things are heading")
	t.check(str(c["ahead"]) != "", "a look ahead when slipping")


func test_no_job_has_a_hard_deadline(t: TestCase) -> void:
	var s := _job()
	for table: String in ["jobs", "job_templates", "town_favors"]:
		for r: Dictionary in s.content.rows(table):
			for k: String in ["deadline", "due", "expires", "fail_after"]:
				t.check(not r.has(k), "%s %s has no %s" % [table, r["id"], k])


func test_the_art_is_in(t: TestCase) -> void:
	for f: String in Wellbeing.FACES:
		t.check(Art.has_picture("face_ranger_" + f), "face " + f)
	for k: String in Wellbeing.SKIES:
		t.check(Art.has_picture("sky_thread_" + k), "sky " + k)
	for th: String in Wellbeing.THREADS:
		t.check(Art.has_picture("thread_" + th), "mark " + th)
	for p: String in ["journal_page", "stamp_day_off", "obj_sign_closed_today", "item_packed_lunch"]:
		t.check(Art.has_picture(p), p)
