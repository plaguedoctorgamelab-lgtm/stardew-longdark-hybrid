extends RefCounted
## Talking and Favors spec, stages 4 and 5: slow time, the 26 favors, and
## the weird.


func _town(s: GameSession) -> void:
	s.town_open = true
	s.meet.welcomed = true
	for r: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(r["id"])] = true
	s.enter_town()


func _weekday(s: GameSession, wd: int, minute: int) -> void:
	while s.clock.weekday() != wd:
		s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.clock.minute = minute
	s.town.place_everyone()


func _hearts(s: GameSession, p: String, h: int) -> void:
	s.town.friendship[p] = s.tuning.integer("friendship.points_per_heart") * h


# --- Spend time with -------------------------------------------------------------------

func test_spend_time_plays_in_beats(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_weekday(s, 0, 1300)
	var before := s.town.points("teo")
	t.equal(s.slow.ask_time("teo"), "", "Teo is free: the talk begins")
	var b := s.slow.beat()
	t.equal((b["options"] as Array).size(), 4, "listen, ask more, share, or lighten it up")
	var end := ""
	for i in 5:
		end = s.slow.respond("share")
		if end != "":
			break
	t.check(end != "", "it ends with something: %s" % end)
	t.equal(s.town.points("teo") - before, s.tuning.integer("slow.spend_points"), "worth about two chats")
	t.equal(s.slow.ask_time("teo"), s.content.text("st_already", {"name": "Teo"}), "once a person a day")


func test_deeper_at_their_best_setting_and_busy_people_name_a_time(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_weekday(s, 1, 700)
	var said := s.slow.ask_time("rosa")
	t.check(said != "", "Rosa in the lunch rush names a time instead: %s" % said)
	t.equal(s.slow.plans.size(), 1, "and it goes on the calendar")
	s.clock.minute = 1290
	s.enter_town_room("casa_luna")
	t.check(s.slow.at_best("rosa"), "after the dinner rush at Casa Luna is her best setting")
	s.slow.start("rosa", "spend")
	var plain := 1 + (1 if s.town.hearts("rosa") >= 3 else 0)
	t.equal(int(s.slow.scene["depth"]), plain + 1, "a step deeper there")


# --- invitations and park trips ----------------------------------------------------------

func test_invitations_kept_and_missed(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_weekday(s, 0, 600)
	_hearts(s, "wren", 1)
	t.check(s.slow.invite_options("wren").is_empty(), "no invitations before 2 hearts")
	_hearts(s, "wren", 2)
	t.check(s.slow.invite_options("wren").any(func(o: Dictionary) -> bool: return str(o["id"]) == "coffee"), "from 2 hearts, coffee")
	var yes := s.slow.invite("wren", "coffee", 1)
	t.check(yes != "", "she says yes: %s" % yes)
	s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	var lines := s.slow.morning()
	t.check(lines.size() == 1, "a reminder that morning")
	s.clock.minute = 545
	var pl := s.slow.plan_here("wren")
	t.check(not pl.is_empty(), "at the time, the plan is here")
	var pts := s.town.points("wren")
	s.slow.keep(pl)
	while not s.slow.scene.is_empty():
		s.slow.respond("lighten")
	t.check(s.town.points("wren") > pts, "kept: it plays as Spend time")
	# (A creek walk at 17:00 would be moved: Wren works till 18:00. The bench works.)
	s.slow.invite("wren", "bench", 0)
	s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	var p2 := s.town.points("wren")
	s.slow.morning()
	t.check(s.slow.missed_line("wren") != "", "missed: she understands")
	t.equal(s.town.points("wren"), p2, "and no friendship is lost")


func test_park_trips(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug_sites_open_start(7272)
	_town(s)
	_hearts(s, "pip", 6)
	_hearts(s, "marge", 6)
	t.equal(s.slow.trip_sites("pip"), ["forest_edge"], "Pip goes no further than the forest edge")
	t.check(s.slow.invite_options("marge").any(func(o: Dictionary) -> bool: return str(o["id"]).begins_with("park_trip:")), "from 6 hearts, a park trip")
	_weekday(s, 0, 600)
	s.slow.invite("pip", "park_trip:forest_edge", 0)
	s.leave_town()
	t.equal(str(s.slow.trip.get("person", "")), "pip", "the trip starts at the gate")
	s.clock.minute = s.tuning.integer("slow.pip_home_by")
	var said := s.slow.update_trip()
	t.check(said.contains("Grandma"), "Pip is home before dusk: %s" % said)
	t.check(s.slow.trip.is_empty(), "the trip ends")


# --- postcards and the Hour ----------------------------------------------------------------

func test_postcards(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.slow.give_card("kettle_pond")
	t.equal(s.backpack.count("pc_kettle_pond"), 1, "a site gives its postcard")
	var before := s.town.points("sol")
	t.check(s.slow.post("pc_kettle_pond", "sol") != "", "posted through Dot")
	s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.slow.morning()
	t.equal(s.slow.pinned["sol"], ["pc_kettle_pond"], "pinned up next morning")
	t.equal(s.town.points("sol") - before, s.tuning.integer("slow.card_loved"), "loved: Sol longs for the pond")
	t.check(s.slow.card_line("sol") != "", "and Sol mentions it")
	for i in 10:
		s.slow._deliver("gus", "pc_outlook")
	t.equal((s.slow.pinned["gus"] as Array).size(), s.tuning.integer("slow.cards_pinned"), "at most eight pinned")
	t.equal(int(s.slow.in_drawer["gus"]), 2, "the oldest go in a drawer")


func test_the_humdrum_hour(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_weekday(s, s.tuning.integer("slow.hour_weekday"), 1150)
	t.check(s.slow.hour_on(), "Friday at seven: the Hour is on")
	var lines := s.slow.hour_lines()
	t.check(lines[0].contains("Hour"), "Wren opens the show")
	t.check(lines[lines.size() - 1].contains("Night, Humdrum"), "and signs off")
	s.talking.stories["st_pond"] = 0
	s.slow.call_in("st_pond")
	t.check(s.talking.has_news("gus"), "a call-in: the whole town hears at once")
	s.clock.minute = 1210
	t.check(not s.slow.hour_on(), "eight o'clock: it's over")


# --- the 26 favors -----------------------------------------------------------------------------

## Drives every step of a favor the way play would.
func _play(s: GameSession, key: String) -> void:
	var steps: Array = s.jobs.def(key)["steps"]
	for i in steps.size():
		var stp: Dictionary = steps[i]
		match str(stp["kind"]):
			"give_to":
				s.backpack.add(str(stp["item"]), int(stp.get("n", 1)))
				var want := s.jobs.wants(str(stp["person"]), str(stp["item"]))
				if not want.is_empty():
					s._hand_over(str(stp["person"]), str(stp["item"]), want)
			"talk_to":
				s.talking.ask(str(stp["person"]), str(stp.get("topic", "q_how")))
			"find_thing":
				if s.favors.lost.has(key) and not bool(s.favors.lost[key]["found"]):
					s.favors.pick_lost(key)
				else:
					s.backpack.add(str(stp["item"]), 1)
			"collect":
				s.jobs.event("collect", {"place": str(stp["place"])})
				s.backpack.add(str(stp["item"]), 1)
			"spend":
				s.jobs.event("spend", {"person": str(stp["person"]), "kind": "spend"})
			"trip":
				s.jobs.event("spend", {"person": str(stp["person"]), "kind": "trip"})
			"survey":
				s.weather.today.assign(["clear", "clear", "clear"])
				s.clock.minute = 360
				var at := s.jobs._where(key, str(stp["at"]))
				s.jobs.event("survey", {"pos": at})
		s.jobs.update(true)


func test_every_favor_can_be_finished(t: TestCase) -> void:
	for day_off in [false, true]:
		var s := TestCase.new_session()
		s.debug_sites_open_start(7272)
		_town(s)
		if day_off:
			s.wellbeing.mode = "full"
			s.wellbeing.off_day = s.clock.absolute_day()
		var n := 0
		for r: Dictionary in s.content.rows("town_favors"):
			if bool(r.get("retired", false)):
				continue
			var id := str(r["id"])
			if not s.jobs.add(id, "board"):
				continue
			s.favors._join_lost(id)
			# A full pack never stops a favor: it waits and says so.
			_play(s, id)
			t.check(s.jobs.is_done(id), "%s finishes%s" % [id, " on a day off" if day_off else ""])
			t.check(bool(s.jobs.known[id]["paid"]), "%s pays" % id)
			n += 1
		t.equal(n, 28, "all 28 favors played (Hester's two since 0.10.19)")


func test_favor_kinds_and_pip(t: TestCase) -> void:
	var s := TestCase.new_session()
	var kinds := {}
	for r: Dictionary in s.content.rows("town_favors"):
		if not bool(r.get("retired", false)):
			kinds[str(r["kind"])] = int(kinds.get(str(r["kind"]), 0)) + 1
	t.equal(kinds, {"errand": 14, "asking": 7, "company": 7}, "14 errands, 7 asking around, 7 company (Hester's two since 0.10.19)")
	for r: Dictionary in s.content.rows("spend_time"):
		if str(r["id"]) == "pip":
			t.equal(r["trips"], ["forest_edge"], "Pip's park trips stop at the forest edge")


# --- the weird ---------------------------------------------------------------------------------

func test_oddities_become_topics(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	var odd := s.content.rows("spoiler_talk").filter(func(r: Dictionary) -> bool: return str(r["kind"]) == "oddity" and not str(r["id"]).begins_with("hq_"))
	t.equal(odd.size(), 20, "twenty small oddities (Hester's twelve since 0.10.19 are her own)")
	var first: Dictionary = odd[0]
	s.weird.witness(str(first["id"]))
	t.check(s.talking.topics.has(str(first["topic"])), "seeing one adds it as a topic")
	t.check(s.weird.has_odd(str(s.content.rows("topic_answers").filter(func(a: Dictionary) -> bool: return str(a["topic"]) == str(first["topic"]))[0]["person"])), "and someone has a take on it")


func test_strange_sides_at_the_deepest_talks(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	t.equal(s.weird.strange_side("gus", 1), "", "nothing at the shallowest")
	t.check(s.weird.strange_side("gus", 2) != "", "a hint at depth 2")
	t.equal(s.weird.strange_side("gus", 3), "", "the hint only once")
	t.check(s.weird.strange_side("gus", 4) != "", "shown at depth 4")
	t.check(s.talking.topics.has("odd_side_gus"), "and it becomes a topic")
	var sides := s.content.rows("spoiler_talk").filter(func(r: Dictionary) -> bool: return str(r["kind"]) == "side")
	t.equal(sides.size(), 14, "one strange side each (Hester's the fourteenth)")


func test_the_three_mysteries(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug_sites_open_start(7272)
	_town(s)
	for m: String in ["a", "b", "c"]:
		var ps := s.content.rows("spoiler_talk").filter(func(r: Dictionary) -> bool: return str(r["kind"]) == "piece" and str(r["mystery"]) == m and str(r["source"]["kind"]) != "research")
		t.check(ps.size() >= 5 and ps.size() <= 8, "mystery %s has five to eight pieces" % m)
		var by := {}
		for p: Dictionary in ps:
			var src := str((p["source"] as Dictionary).get("person", (p["source"] as Dictionary)["kind"]))
			by[src] = int(by.get(src, 0)) + 1
		t.check(by.values().all(func(v: int) -> bool: return v <= 2), "no single source holds more than two of %s's" % m)
	# The weathervane: start, pieces, the find, the final.
	s.jobs.add("lyle_weathervane", "board")
	s.weird.on_favor("lyle_weathervane")
	t.check(s.weird.started.has("a"), "the mayor's favor starts it")
	_play_vane(s)
	t.check(s.jobs.is_done("lyle_weathervane"), "the favor finishes")
	t.check(s.weird.solved.has("a"), "the weathervane is home")
	t.check((s.structures.chests["ranger_station"] as Inventory).count("copper_fox") == 1, "with a small copper fox for the mantel")


func _play_vane(s: GameSession) -> void:
	for st: Dictionary in s.jobs.def("lyle_weathervane")["steps"]:
		pass
	s.talking.ask("bev", "weathervane")
	s.talking.ask("pip", "weathervane")
	s.talking.ask("gus", "weathervane")
	s.favors._join_lost("lyle_weathervane")
	if s.favors.lost.has("lyle_weathervane"):
		s.favors.pick_lost("lyle_weathervane")
	s.jobs.update(true)
	var want := s.jobs.wants("lyle", "weathervane")
	s._hand_over("lyle", "weathervane", want)
	s.jobs.update(true)


func test_secrets_stay_secret(t: TestCase) -> void:
	var s := TestCase.new_session()
	var sample := FileAccess.get_file_as_string("res://docs/status/talking_sample_lines.md")
	var status := FileAccess.get_file_as_string("res://docs/status/talking_stages_1_5_status.md")
	for r: Dictionary in s.content.rows("spoiler_talk"):
		for f: String in ["text", "reveal", "hint", "note"]:
			if r.has(f) and str(r[f]).length() > 30:
				t.check(not sample.contains(str(r[f]).substr(0, 30)), "the sample sheet doesn't show %s" % r["id"])
				t.check(not status.contains(str(r[f]).substr(0, 30)), "the status notes don't show %s" % r["id"])
	for a: Dictionary in s.content.rows("topic_answers"):
		if bool(a.get("spoiler", false)):
			t.check(not sample.contains(str(a["text"])), "nor the answer %s" % a["id"])
