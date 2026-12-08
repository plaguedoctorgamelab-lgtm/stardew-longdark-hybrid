extends RefCounted
## 0.10.22: the Town Engine Spec. The checks, the one answer, shops opening
## from their keepers, plans that hold and move, walking, and save repair.


func test_the_content_checker_passes(t: TestCase) -> void:
	var s := TestCase.new_session()
	var errs := TownCheck.content_errors(s.content, s.tuning)
	t.equal(errs.size(), 0, "the content checker finds nothing: %s" % [errs.slice(0, 5)])


func test_planted_errors_stop_the_build(t: TestCase) -> void:
	var s := TestCase.new_session()
	var c := s.content
	var cases := {
		"routine to nowhere": func(c: ContentDB) -> void: (c.row("routines", "wren")["days"]["mon"] as Array).append([1300, "nowhere", "out"]),
		"a shop with no keeper": func(c: ContentDB) -> void: c.row("places", "gifts")["keepers"] = [],
		"in a shut shop": func(c: ContentDB) -> void: (c.row("routines", "pip")["days"]["mon"] as Array).append([1430, "library", "out"]),
		"a line about tonight": func(c: ContentDB) -> void: c.rows("dialogue").append({"id": "x_tonight", "speaker": "wren", "text": "Lovely stars tonight."}),
		"a fact that isn't": func(c: ContentDB) -> void: c.rows("dialogue").append({"id": "x_fact", "speaker": "wren", "event": "site:nowhere", "text": "Well."}),
		"no fallbacks": func(c: ContentDB) -> void: c.row("fallback_lines", "gus")["lines"] = [],
	}
	for name: String in cases:
		s = TestCase.new_session()
		c = s.content
		(cases[name] as Callable).call(c)
		t.check(not TownCheck.content_errors(c, s.tuning).is_empty(), "planted: %s is caught" % name)


func test_shops_open_from_their_keepers(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(not s.content.row("town_places", "percolator").has("open"), "no separate hours")
	s.clock.day = 1  # a Monday
	s.weather.today = ["clear", "clear", "clear"] as Array[String]
	s.clock.minute = 600
	s.town.changed()
	t.check(s.town.is_open("percolator"), "the Percolator is open at 10:00")
	t.equal(str(s.town.answer("wren")["place"]), "percolator", "because Wren is in it")
	s.clock.minute = 1200
	s.town.changed()
	t.check(not s.town.is_open("percolator"), "and shut at 20:00")
	t.check(str(s.town.answer("wren")["activity"]) != "work", "with Wren off work")
	t.check(s.town.is_open("moose_beaver"), "Moose & Beaver never closes")
	t.equal(s.shops.keeper("town_hall"), "lyle", "the mayor keeps Town Hall")


func test_two_weeks_with_nobody_in_the_wrong_place(t: TestCase) -> void:
	var s := TestCase.new_session()
	var errs := TownCheck.simulate(s, 7, 30)
	t.equal(errs.size(), 0, "a week in every season and weather: %s" % [errs.slice(0, 5)])


func test_pip_and_forbidden_places(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.clock.season = 3
	s.clock.minute = 1200
	s.town.changed()
	t.check(not s.town.may_be("pip", "square_green", 1200), "Pip isn't out after dusk")
	t.check(not s.town.may_be("pip", "park", 600), "nor ever in the park")
	s.clock.day = 2
	s.clock.minute = 1380
	s.town.changed()
	t.check(not s.town.may_be("gus", "library", 1380), "nobody in a shut shop they don't belong to")


func test_every_invitation_happens_or_is_moved(t: TestCase) -> void:
	var s := TestCase.new_session()
	var errs := TownCheck.check_invitations(s)
	t.equal(errs.size(), 0, "every invitation: %s" % [errs.slice(0, 5)])


func test_a_plan_holds_its_place_open(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.clock.day = 2  # Tuesday
	s.clock.minute = 360
	s.weather.today = ["clear", "clear", "clear"] as Array[String]
	var day := s.clock.absolute_day()
	t.equal(s.ledger.why_not("wren", "supper", day), "", "supper with Wren on a Tuesday works")
	s.ledger.book("wren", "supper", day, "casa_luna", 1110)
	s.clock.minute = 1110
	s.town.changed()
	t.equal(str(s.town.answer("wren")["place"]), "casa_luna", "Wren is at Casa Luna for supper")
	t.check(s.town.is_open("casa_luna"), "and it's open")
	t.equal(str(s.town.answer("rosa")["activity"]), "work", "with Rosa in the kitchen")


func test_a_closed_day_is_never_offered(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.clock.day = 1  # Monday: Casa Luna is closed
	s.clock.minute = 360
	var day := s.clock.absolute_day()
	t.equal(s.ledger.why_not("wren", "supper", day), "closed", "supper on Casa Luna's closed day doesn't work")
	var said := s.slow.invite("wren", "supper", 0)
	t.equal(int(s.ledger.plans[0]["day"]), day + 1, "Wren suggests the next day that does")
	t.check(said.contains("Tuesday") or said.contains("tomorrow") or said.contains("shut"), "in her own voice: %s" % said)
	var opts := s.invite_days("wren", "supper")
	t.check(not opts.any(func(o: Dictionary) -> bool: return str(o["id"]) == "0"), "today isn't on the menu")


func test_a_storm_moves_a_plan_to_the_rangers_face(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.clock.day = 2
	s.clock.minute = 360
	var day := s.clock.absolute_day()
	s.ledger.book("gus", "coffee", day + 3, "percolator", 540)
	s.ledger.book("wren", "supper", day, "casa_luna", 1110)
	s.weather.today = ["storm", "storm", "storm"] as Array[String]
	s.town.changed()
	s.ledger.recheck(true)
	var mv := s.ledger.moving("wren")
	t.check(not mv.is_empty(), "the storm moves Wren's supper")
	t.check(int(mv["offer_day"]) > day, "to another day")
	t.check(s.ledger.move_line(mv).contains("storm"), "and she says why: %s" % s.ledger.move_line(mv))
	var before := s.town.points("wren")
	t.check(s.ledger.answer_move("wren", true) != "", "the ranger takes the new day")
	t.equal(str(s.ledger.plans.filter(func(p: Dictionary) -> bool: return str(p["person"]) == "wren")[0]["state"]), "booked", "booked again")
	t.equal(s.town.points("wren"), before, "no friendship lost")


func test_a_moved_plan_leaves_a_note_in_the_park(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.in_town = false
	s.clock.day = 2
	s.clock.minute = 360
	var letters := s.park.letters.size()
	s.ledger.book("wren", "supper", s.clock.absolute_day(), "casa_luna", 1110)
	s.weather.today = ["storm", "storm", "storm"] as Array[String]
	s.town.changed()
	s.ledger.recheck(true)
	t.equal(s.park.letters.size(), letters + 1, "a note at the station")


func test_off_screen_people_snap_and_stuck_ones_are_moved(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.in_town = true
	s.town_inside = ""
	s.town.place_everyone()
	s.town_pos = Vector2(-100, -100)
	var p: Dictionary = s.town.people["wren"]
	p["goal"] = "nowhere_yet"
	s.town.update(0.01)
	var want := s.town.routine_place("wren")
	t.check((p["pos"] as Vector2).distance_to(Vector2(s.town.places[want]) + Vector2(0.5, 0.5)) < 0.01, "off screen, Wren is simply there")
	# On screen and blocked: one retry, then moved, and reported.
	s.town_pos = p["pos"]
	p["goal"] = "library"
	p["path"] = [Vector2i(p["pos"]) + Vector2i(1, 0)]
	for i in 40:
		s.town._watch_stuck("wren", p, p["pos"], 0.2)
	t.check(s.ledger.guard_log.any(func(e: Dictionary) -> bool: return str(e["kind"]) == "stuck"), "a stuck walker is reported")


func test_the_path_network_keeps_to_the_walks(t: TestCase) -> void:
	var s := TestCase.new_session()
	var a: Vector2i = s.town.places["percolator"]
	var b: Vector2i = s.town.places["library"]
	var path := s.town.path_between(a, b)
	t.check(not path.is_empty(), "there's a way from the Percolator to the library")
	var walks := 0
	for tile: Vector2i in path:
		if s.town.ground_at(tile) in ["c", "p", "g", "b"]:
			walks += 1
	t.check(walks * 2 > path.size(), "mostly along the walks (%d of %d)" % [walks, path.size()])


func test_a_guard_report_is_written(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.town.report("forbidden", "pip", "planted")
	t.check(s.ledger.guard_log.any(func(e: Dictionary) -> bool: return str(e["detail"]) == "planted"), "the planted disagreement is in the report")
	t.check(FileAccess.file_exists("user://guard_report.json"), "written for the lab")


func test_old_saves_keep_their_plans(t: TestCase) -> void:
	var s := TestCase.new_session()
	var d := s.to_dict()
	d.erase("ledger")
	d["slow"]["plans"] = [{"person": "wren", "activity": "coffee", "day": s.clock.absolute_day() + 1, "site": "", "place": "percolator"}]
	var s2 := TestCase.new_session()
	s2.from_dict(d)
	t.equal(s2.ledger.plans.size(), 1, "the old plan is in the ledger")
	t.equal(int(s2.ledger.plans[0]["at"]), 540, "at coffee time")
	t.equal(str(s2.ledger.plans[0]["state"]), "booked", "and booked")


# --- what people say (stage 3) -------------------------------------------------------------

func _talker(s: GameSession) -> Array:
	s.town_open = true
	for r: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(r["id"])] = true
	var spoke: Array = []
	s.townsperson_spoke.connect(func(talk: Dictionary) -> void: spoke.append(talk))
	return spoke


func test_nobody_knows_a_thing_before_it_happens(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(not s.ledger.knows("wren", "event:badger"), "nobody knows of the badger before it's met")
	s.park.met_badger = true
	t.check(not s.ledger.knows("gus", "event:badger"), "not even the day it happens (the grapevine takes a day or two)")
	s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	t.check(s.ledger.knows("gus", "event:badger"), "then they've heard")
	s.ledger.learn("pip", "told:secret", "told", true)
	t.check(s.ledger.knows("pip", "told:secret"), "told in Spend time, Pip knows")
	t.check(not s.ledger.knows("wren", "told:secret"), "and it never spreads")


func test_old_saves_have_heard_everything_that_happened(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.park.met_badger = true
	var d := s.to_dict()
	d.erase("ledger")
	var s2 := TestCase.new_session()
	s2.from_dict(d)
	t.check(s2.ledger.knows("gus", "event:badger"), "an old save: everyone has heard what already happened")


## 0.10.35 (tracker #147): was "one thing per conversation"; now everything
## they have comes out in one talk, most important first, and is told once.
func test_everything_in_one_talk(t: TestCase) -> void:
	var s := TestCase.new_session()
	var spoke := _talker(s)
	s.clock.minute = 600
	s.ledger.enqueue("gus", [{"kind": "news", "text": "News one."}, {"kind": "odd", "text": "Odd two."}])
	s._chat("gus")
	var first := str(spoke[-1]["text"])
	t.check(first.contains("News one.") and first.contains("Odd two."), "both at once: %s" % first)
	t.check(first.find("Odd two.") < first.find("News one."), "the odd thing first")
	t.check(not s.ledger.has_queue("gus"), "nothing left waiting")
	s._chat("gus")
	t.check(not str(spoke[-1]["text"]).contains("News one.") and not str(spoke[-1]["text"]).contains("Odd two."), "nothing told twice")


func test_the_sign_says_what_comes_first(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.tuning.set_value("talk.simple", false)   # the full talk (Simple Talk off)
	var spoke := _talker(s)
	s.clock.minute = 600
	s.ledger.enqueue("bev", [{"kind": "small", "text": "A small thing."}, {"kind": "news", "text": "Big news, Ranger!"}])
	# Townsfolk Talk Spec (0.10.36): only big news raises the "..." sign.
	t.equal(s.meet.sign_of("bev"), "", "small news raises no sign")
	s.town.met["bev"] = true
	s.talking.on_event("site_open:outlook", {"site": "outlook"}, true)
	t.equal(s.meet.sign_of("bev"), "news", "a site opened: \"...\" for her news")
	s._chat("bev")
	var said := str(spoke[-1]["text"])
	t.check(said.contains("Big news, Ranger!"), "her first words are the news: %s" % said)
	t.check(not said.contains(s.content.text(str(s.town.last_why["line"])) if s.content.has("text", str(s.town.last_why["line"])) else "@@"), "no small talk before it")
	s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	for i in 8:
		s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	t.check(not s.ledger.has_queue("bev"), "small news that waited past its week leaves quietly")
	t.check(s.meet.sign_of("bev") != "bubble", "and its sign comes down")


func test_lines_never_name_a_moment_that_isnt(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.content.rows("dialogue").append({"id": "x_tonight", "speaker": "wren", "min_hearts": 0, "text": "Lovely stars tonight."})
	s.content.index["dialogue"]["x_tonight"] = s.content.rows("dialogue")[-1]
	for i in 30:
		var l := s.town.choose_line("wren", false)
		t.check(str(l.get("id", "")) != "x_tonight", "the planted line never plays")
		s.town.heard[str(l.get("id", ""))] = s.clock.absolute_day()
	t.check(s.ledger.guard_log.any(func(e: Dictionary) -> bool: return str(e["kind"]) == "line"), "and it's in the guard report")


func test_every_person_has_fallbacks(t: TestCase) -> void:
	var s := TestCase.new_session()
	for r: Dictionary in s.content.rows("townsfolk"):
		var id := str(r["id"])
		t.check((s.content.row("fallback_lines", id)["lines"] as Array).size() >= 3, "%s has safe small talk" % id)
		t.check(not s.town._fallback_line(id).is_empty(), "%s's fallback is a real line" % id)


func test_the_why_view_and_flag(t: TestCase) -> void:
	var s := TestCase.new_session()
	var spoke := _talker(s)
	s._chat("wren")
	t.equal(str(s.town.last_why["person"]), "wren", "the last line is remembered with who said it")
	t.check(str(s.town.last_why["at"]) != "", "and where they were")
	var st := ReportBox.state_of(s, "test")
	t.check((st["why"] as Dictionary).has("line"), "the F9 flag carries why")
	t.check(s.town.why_text(false).contains("Where everyone is now"), "the Why? view lists everyone's answer")
	t.check(spoke.size() > 0, "and she spoke")


# --- save repair (stage 4) -----------------------------------------------------------------

func test_marks_saves_convert_and_play_cleanly(t: TestCase) -> void:
	var dir := DirAccess.open("res://tests/fixtures")
	var n := 0
	for f: String in dir.get_files():
		if not f.begins_with("save_report_") or not f.ends_with(".json"):
			continue
		var s := TestCase.new_session()
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/" + f))
		s.from_dict(d)
		n += 1
		s.town.place_everyone()
		var errs: Array[String] = []
		TownCheck._check_moment(s, errs)
		t.equal(errs.size(), 0, "%s: everyone at their answer (%s)" % [f, errs.slice(0, 2)])
		s.slow.morning()
		t.check(s.ledger.plans.all(func(p: Dictionary) -> bool: return str(p["state"]) in ["booked", "moving"]), "%s: its plans re-checked" % f)
		var round := TestCase.new_session()
		round.from_dict(s.to_dict())
		t.equal(round.ledger.plans.size(), s.ledger.plans.size(), "%s: and saved again" % f)
	t.check(n >= 10, "Mark's saves (%d)" % n)
