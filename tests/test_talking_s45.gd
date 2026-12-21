extends RefCounted
## Talking and Favors spec, stages 4 and 5: slow time, the 26 favors, and
## the weird.


func _town(s: GameSession) -> void:
	s.town_open = true
	s.talking.welcomed = true
	for r: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(r["id"])] = true
	s.visit.enter_town()


func _weekday(s: GameSession, wd: int, minute: int) -> void:
	while s.clock.weekday() != wd:
		s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.clock.minute = minute
	s.town.place_everyone()


func _hearts(s: GameSession, p: String, h: int) -> void:
	s.town.friendship[p] = s.tuning.integer("friendship.points_per_heart") * h


# --- Spend time with -------------------------------------------------------------------


## O4a a1: "Got a minute?" from talk is retired (T5); a Spend time scene
## (a company favor's) still goes deeper at their best setting.
func test_deeper_at_their_best_setting(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_weekday(s, 1, 700)
	s.clock.minute = 1290
	s.visit.enter_town_room("casa_luna")
	t.check(s.talking.at_best("rosa"), "after the dinner rush at Casa Luna is her best setting")
	s.talking.start("rosa", "spend")
	var plain := 1 + (1 if s.town.hearts("rosa") >= 3 else 0)
	t.equal(int(s.talking.scene["depth"]), plain + 1, "a step deeper there")


# --- invitations and park trips ----------------------------------------------------------


func test_park_trips(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.sites_open_start(7272)
	_town(s)
	_hearts(s, "pip", 6)
	_hearts(s, "marge", 6)
	_weekday(s, 0, 600)
	# O4a a1: trips are no longer offered from talk (T5); a booked trip
	# (a company favor's, or one from an older save) still plays.
	s.ledger.book("pip", "park_trip", s.clock.absolute_day(), "", 600, "forest_edge")
	s.visit.leave_town()
	t.equal(str(s.talking.trip.get("person", "")), "pip", "the trip starts at the gate")
	s.clock.minute = s.tuning.integer("slow.pip_home_by")
	var said := s.talking.update_trip()
	t.check(said.contains("Grandma"), "Pip is home before dusk: %s" % said)
	t.check(s.talking.trip.is_empty(), "the trip ends")


# --- postcards and the Hour ----------------------------------------------------------------

func test_postcards(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.talking.give_card("kettle_pond")
	t.equal(s.backpack.count("pc_kettle_pond"), 1, "a site gives its postcard")
	var before := s.town.points("sol")
	# Sending is parked (D12, O4c c1); a card an older save had posted still arrives.
	s.talking.outgoing.append({"person": "sol", "card": "pc_kettle_pond", "day": s.clock.absolute_day()})
	s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.talking.plans_morning()
	t.equal(s.talking.pinned["sol"], ["pc_kettle_pond"], "pinned up next morning")
	t.equal(s.town.points("sol"), before, "for no friendship")
	t.check(s.talking.card_line("sol") != "", "and Sol mentions it")
	for i in 10:
		s.talking._deliver("gus", "pc_outlook")
	t.equal((s.talking.pinned["gus"] as Array).size(), s.tuning.integer("slow.cards_pinned"), "at most eight pinned")
	t.equal(int(s.talking.in_drawer["gus"]), 2, "the oldest go in a drawer")


func test_the_humdrum_hour(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_weekday(s, s.tuning.integer("slow.hour_weekday"), 1150)
	t.check(s.talking.hour_on(), "Friday at seven: the Hour is on")
	var lines := s.talking.hour_lines()
	t.check(lines[0].contains("Hour"), "Wren opens the show")
	t.check(lines[lines.size() - 1].contains("Night, Humdrum"), "and signs off")
	s.talking.stories["st_pond"] = 0
	s.talking.call_in("st_pond")
	t.check(s.talking.has_news("gus"), "a call-in: the whole town hears at once")
	s.clock.minute = 1210
	t.check(not s.talking.hour_on(), "eight o'clock: it's over")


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
					s.talking._hand_over(str(stp["person"]), str(stp["item"]), want)
			"talk_to":
				s.talking.favor_talk(str(stp["person"]), str(stp.get("topic", "q_how")))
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
		s.debug.sites_open_start(7272)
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
	s.debug.sites_open_start(7272)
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
	s.talking.favor_talk("bev", "weathervane")
	s.talking.favor_talk("pip", "weathervane")
	s.talking.favor_talk("gus", "weathervane")
	s.favors._join_lost("lyle_weathervane")
	if s.favors.lost.has("lyle_weathervane"):
		s.favors.pick_lost("lyle_weathervane")
	s.jobs.update(true)
	var want := s.jobs.wants("lyle", "weathervane")
	s.talking._hand_over("lyle", "weathervane", want)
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
