extends RefCounted
## Talking and Favors spec, stages 2 and 3: meeting people and talking.


func _town(s: GameSession, meet_all: bool = true) -> void:
	s.town_open = true
	s.talking.welcome.welcomed = true
	if meet_all:
		for r: Dictionary in s.content.rows("townsfolk"):
			s.town.met[str(r["id"])] = true
	s.visit.enter_town()


func _weekday(s: GameSession, minute: int) -> void:
	while s.clock.weekday() != 1:
		s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.clock.minute = minute
	s.town.place_everyone()


# --- stage 2: meeting people --------------------------------------------------------



# test_a_wave_stops_someone_and_they_wait was removed in M0 (fix 2, decision D9): it tested waves giving friendship and people waiting, turned off by the Town Talk Spec; an error stopped it part way, so its later checks never ran.


func test_the_mayors_welcome_and_the_whos_who(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.town_open = true
	var spoke := []
	s.townsperson_spoke.connect(func(talk: Dictionary) -> void: spoke.append(talk))
	s.visit.enter_town()
	t.check(s.talking.welcome.welcomed, "the mayor's welcome happens on the first walk in")
	t.check(not spoke.is_empty() and str(spoke[0]["person"]) == "lyle", "Mayor Pruitt is waiting, and speaks first")
	t.check(str(spoke[0]["text"]).contains("ordinary town"), "the most ordinary town you'll ever have the pleasure of")
	var step := s.talking.welcome.next_intro()
	if s.ranger_name != "":
		t.check(str(step["kind"]).begins_with("intro_name:"), "he asks the ranger's name")
		s.talking.welcome.answer_name("lyle", "ranger")
		step = s.talking.welcome.next_intro()
	# Townsfolk Talk Spec (0.10.36): the meeting ends at the name, with the
	# welcome; his small question waits for a later talk.
	t.check(step.is_empty(), "the meeting ends at the name")
	var reply := s.talking.welcome.finish_meeting("lyle")
	# M0 fix 2: the small question at introductions is off (Town Talk Spec).
	t.check(s.talking.welcome.whos_who, "and the Who's Who joins the notebook")
	t.check(reply.contains("Who's Who"), "said so: %s" % reply)
	var rows := s.talking.welcome.whos_who_rows()
	t.equal(rows.size(), s.content.rows("townsfolk").size(), "a frame for each resident")
	t.check(rows.any(func(r: Dictionary) -> bool: return str(r["id"]) == "lyle" and bool(r["met"]) and str(r["where"]) != ""), "the mayor's frame is filled in, with where he is now")
	t.check(rows.any(func(r: Dictionary) -> bool: return not bool(r["met"]) and str(r["name"]) == ""), "the others are blank")


func test_introductions_give_tokens(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s, false)
	s.favors.cubby_key = false
	s.talking._chat("dot")
	t.equal(str(s.talking.welcome.intro.get("person", "")), "dot", "meeting Dot is an introduction")
	var step := s.talking.welcome.next_intro()
	if str(step.get("kind", "")).begins_with("intro_name:"):
		s.talking.welcome.answer_name("dot", "first")
		step = s.talking.welcome.next_intro()
	s.talking.welcome.finish_meeting("dot")
	t.check(s.favors.cubby_key, "Dot's welcome token is the cubby key")
	for p: String in ["wren", "rosa"]:
		s.talking._chat(p)
		s.talking.welcome.next_intro()
		s.talking.welcome.intro = {"person": p, "step": "answer"}
		var item := str(s.content.row("introductions", p)["token"]["item"])
		var had := s.backpack.count(item)
		s.talking.welcome.finish_meeting(p)
		t.equal(s.backpack.count(item), had + 1, "%s gives a %s" % [p, item])


func test_the_name_chosen_sticks_until_close_friends(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.set_ranger_name("Agatha")
	s.talking.welcome.answer_name("gus", "ranger")
	t.check(not s.talking.uses_first_name("gus"), "Gus calls the ranger Ranger, as chosen")
	s.town.friendship["gus"] = s.tuning.integer("friendship.points_per_heart") * s.tuning.integer("meet.close_friend_hearts")
	t.check(s.talking.uses_first_name("gus"), "close friends always use the first name")


# test_signs_and_coming_over was removed in M0 (fix 2, decision D9): it tested
# people walking over and the basket sign, both turned off by the Town Talk
# Spec, and it had been skipping itself without testing anything.


func test_weather_moods(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_weekday(s, 700)
	s.weather.today.assign(["rain", "rain", "rain"])
	var at_perc := 0
	for p: String in ["marge", "bev", "gus", "lyle", "pip", "agnes"]:
		if s.town.routine_place(p) == "percolator":
			at_perc += 1
	t.check(at_perc >= 2, "on a rainy day people crowd into the Percolator: %d" % at_perc)
	s.weather.today.assign(["storm", "storm", "storm"])
	s.clock.minute = 960
	t.check(not s.town.is_open("gifts"), "a storm closes the shops early")


# --- stage 3: talking ----------------------------------------------------------------------

func test_favor_talk_steps_are_asked_about(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.jobs.add("wren_rumor_run", "board")
	s.talking._chat("bev")
	t.check(not bool(s.jobs.step_checks.check("wren_rumor_run", 0)["done"]), "a chat isn't asking")
	# O4a a1: the favor's question is in the talk row (the Ask list is retired).
	var asks: Array = s.talking.favor_menu_lines("bev").map(func(o: Dictionary) -> String: return str(o["id"]))
	t.check(asks.size() > 0 and asks[0] == "fask:old_bridge", "the favor's question is in the row: %s" % [asks])
	var notes: Array[String] = []
	s.message.connect(func(m: String) -> void: notes.append(m))
	var said := s.talking.favor_talk("bev", "old_bridge")
	t.check(said.contains("'72"), "Bev's own exchange: %s" % said)
	# Dialog Rework: no counts in the talk box; the step ticks as a note.
	t.check(notes.any(func(m: String) -> bool: return m.contains("1 of 4")), "the step ticks on screen")
	t.check(bool(s.jobs.step_checks.check("wren_rumor_run", 0)["done"]), "and counts")
	t.check(s.talking.town_news.circles.has("old_bridge"), "Bev's account goes on the map as a rumor circle")
	s.talking.favor_talk("marge", "old_bridge")
	s.talking.favor_talk("agnes", "old_bridge")
	s.talking.favor_talk("wren", "old_bridge")
	s.jobs.update(true)
	t.check(s.jobs.is_done("wren_rumor_run"), "Bev, Marge and Agnes in any order, then Wren: done")


func test_every_answer_loads(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	for r: Dictionary in s.content.rows("topic_answers"):
		t.check(s.content.has("townsfolk", str(r["person"])) and s.content.has("topics", str(r["topic"])), "%s: a real person and topic" % r["id"])
		if r.has("topic_gives"):
			t.check(s.content.has("topics", str(r["topic_gives"])), "%s gives a real topic" % r["id"])
	for fv: Dictionary in s.content.rows("town_favors"):
		for i in (fv["steps"] as Array).size():
			var stp: Dictionary = fv["steps"][i]
			if str(stp["kind"]) == "talk_to":
				t.check(stp.has("topic"), "%s step %d is asked about" % [fv["id"], i])
				t.check(s.content.rows("topic_answers").any(func(a: Dictionary) -> bool: return str(a.get("favor", "")) == str(fv["id"]) and int(a.get("step", -1)) == i), "%s step %d has its own exchange" % [fv["id"], i])


func test_rumors_narrow(t: TestCase) -> void:
	var least := 6.0
	var a := {"x": 0.0, "y": 0.0, "r": 30.0}
	var b := {"x": 20.0, "y": 0.0, "r": 16.0}
	var o := TownNews.overlap(a, b, least)
	t.check(not o.is_empty(), "two overlapping circles make a third")
	t.check(float(o["r"]) < 16.0 and float(o["r"]) >= least, "smaller, never below the least: %.1f" % float(o["r"]))
	t.check(TownNews.overlap({"x": 0.0, "y": 0.0, "r": 5.0}, {"x": 50.0, "y": 0.0, "r": 5.0}, least).is_empty(), "circles that don't overlap stay apart")
	var tiny := TownNews.overlap({"x": 0.0, "y": 0.0, "r": 8.0}, {"x": 15.5, "y": 0.0, "r": 8.0}, least)
	t.equal(float(tiny["r"]), least, "a sliver of overlap is still at least the least size")
	var s := TestCase.new_session()
	_town(s)
	s.jobs.add("wren_rumor_run", "board")
	s.talking.town_news.add_circle("old_bridge", "bev")
	s.talking.town_news.add_circle("old_bridge", "agnes")
	var at: Vector2 = s.world.landmark_pos("broken_bridge")
	for c: Dictionary in s.talking.town_news.circles["old_bridge"]:
		t.check(Vector2(float(c["x"]), float(c["y"])).distance_to(at) > 0.5, "%s's circle never sits exactly on the place" % c["who"])
	t.check(not s.talking.town_news.map_circles().is_empty(), "the circles are on the map")


func test_the_grapevine_spreads_and_remembers(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.talking.town_news.on_event("site_open:kettle_pond", {"site": "kettle_pond"})
	t.check(s.talking.town_news.has_news("wren"), "Wren hears first, at the Percolator")
	t.check(not s.talking.town_news.has_news("gus"), "Gus hasn't heard yet")
	var bev := s.talking.town_news.news_line("bev")
	t.check(bev.contains("midnight"), "Bev gets it slightly wrong: %s" % bev)
	t.check(not s.talking.town_news.has_news("bev"), "and brings it up only once")
	s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	t.check(s.talking.town_news.has_news("gus"), "a day or two later, everyone's heard")


func test_the_gazette(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.talking.town_news.on_event("site_open:kettle_pond", {"site": "kettle_pond"})
	while s.clock.weekday() != s.tuning.integer("talk.gazette_weekday"):
		s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.talking.morning()
	t.equal(s.talking.town_news.gazettes.size(), 1, "a Gazette on Sunday")
	var text := s.talking.town_news.gazette_text()
	t.check(text.contains("GAZETTE"), "with its masthead")
	t.check(text.to_lower().contains("pond"), "the ranger's deed is in it: %s" % text)


func test_park_visitors_a_hi_and_a_question(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.sites.sites_open["kettle_pond"] = true
	var p := s.park.visitors.spawn("day_hiker", 2)
	t.check(not p.is_empty(), "a party at the gate")
	TestCase.put(s, p["pos"])
	var mood := int(p["mood"])
	var said := s.talking.welcome.wave()   # O4b b1: the one wave
	t.check(said != s.content.text("meet_wave_nobody"), "they wave back: %s" % said)
	t.check(int(p["mood"]) > mood, "and their visit is a little better")
	var a := s.talking.visitors.answer_visitor(p, "vq_swim")
	t.check(a.contains("Kettle Pond"), "a good answer from what the ranger knows: %s" % a)
	var b := s.talking.visitors.answer_visitor(p, "vq_weather")
	t.check(b.contains(s.content.text("vis_not_sure")), "without the forecast, honestly not sure")
	s.talking.visitors.visitors_week = {"waves": 10, "good": 0}
	t.check(s.talking.visitors.chief_line() != "", "a good week: the Chief notices")
