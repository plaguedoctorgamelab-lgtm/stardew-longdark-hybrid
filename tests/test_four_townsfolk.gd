extends RefCounted
## The Four Townsfolk Spec (M2 piece 4): a spring of daily visits to Wren,
## Marge, Bev and Sol doesn't feel repeated.

const FOUR: Array[String] = ["wren", "marge", "bev", "sol"]


## Moves the ranger to wherever someone is, so their shop lines count.
func _visit(s: GameSession, who: String) -> void:
	var at := str(s.town.answer(who).get("place", ""))
	TestCase.put(s, {"map": at if s.content.has("town_interiors", at) else "town"})


func _spring(who: String, seed_value: int) -> Array:
	var s := TestCase.new_session(seed_value)
	var out := []
	for d in s.clock.days_per_season():
		s.clock.minute = 660
		s.weather.check_change(s.clock.minute)
		s.town.changed()
		_visit(s, who)
		s.town.talk(who)
		out.append(str(s.town.last_why["line"]))
		s.clock.start_next_day()
	return out


func test_a_spring_of_daily_visits_never_repeats(t: TestCase) -> void:
	for who in FOUR:
		for seed_value: int in [11, 12, 13, 14, 15]:
			var said := _spring(who, seed_value)
			var seen := {}
			var again := []
			for i in said.size():
				if seen.has(said[i]):
					again.append("day %d: %s" % [i + 1, said[i]])
				seen[said[i]] = true
			t.equal(again, [], "%s, game %d: nothing said twice" % [who, seed_value])


func test_a_line_never_heard_comes_first(t: TestCase) -> void:
	var s := TestCase.new_session(11)
	s.town.met["wren"] = true
	s.clock.day = 12
	s.clock.minute = 660
	TestCase.put(s, {"map": "town"})
	# Everything but one plain line was heard long ago.
	var rows: Array = s.content.rows("dialogue").filter(func(r: Dictionary) -> bool: return str(r["speaker"]) == "wren")
	for r: Dictionary in rows:
		if str(r["id"]) != "wren_17":
			s.ledger.said["line:" + str(r["id"])] = 0
	for r: Dictionary in s.content.rows("spoiler_dialogue"):
		s.ledger.said["line:" + str(r["id"])] = 0
	t.equal(str(s.town.choose_line("wren", false)["id"]), "wren_17", "the one never heard, before the morning lines")


func test_the_day_itself_still_comes_first(t: TestCase) -> void:
	var s := TestCase.new_session(11)
	s.town.met["bev"] = true
	s.festivals.active = "lantern_night"
	s.ledger.said["line:bev_fest_lantern_night"] = 0
	s.clock.day = 20
	t.equal(str(s.town.choose_line("bev", false)["id"]), "bev_fest_lantern_night", "a festival line heard last year still comes on the night")


func test_birthdays_are_mentioned_on_the_day_only(t: TestCase) -> void:
	for who: String in ["bev", "sol"]:
		var s := TestCase.new_session(11)
		s.town.met[who] = true
		s.clock.minute = 660
		var born := int(s.content.row("townsfolk", who)["birthday"]["day"])
		for d in s.clock.days_per_season():
			s.clock.day = d + 1
			s.town.changed()
			_visit(s, who)
			var on_it := bool(s.town.choose_line(who, false).get("birthday", false))
			t.equal(on_it, d + 1 == born, "%s on spring %d" % [who, d + 1])


func test_day_conditions(t: TestCase) -> void:
	var s := TestCase.new_session(11)
	s.clock.day = 18
	var day_of_week := s.town.weekday()
	t.check(s.town.line_fits("sol", {"id": "x", "speaker": "sol", "days": [17, 19]}), "within its days")
	t.check(not s.town.line_fits("sol", {"id": "x", "speaker": "sol", "days": [19, 20]}), "before its days")
	t.check(s.town.line_fits("sol", {"id": "x", "speaker": "sol", "weekday": day_of_week}), "on its weekday")
	s.clock.day = 19
	t.check(not s.town.line_fits("sol", {"id": "x", "speaker": "sol", "weekday": day_of_week}), "not the day after")


func test_a_line_naming_its_day_must_say_so(t: TestCase) -> void:
	t.check(not TownCheck.moment_errors({"id": "x", "text": "It's my birthday. Don't tell anyone."}, {}).is_empty(), "a birthday line needs its condition")
	t.check(TownCheck.moment_errors({"id": "x", "text": "It's my birthday.", "birthday": true}, {}).is_empty(), "and passes with it")
	t.check(not TownCheck.moment_errors({"id": "x", "text": "Lantern Night soon."}, {}).is_empty(), "so does one about Lantern Night")
	t.check(TownCheck.moment_errors({"id": "x", "text": "Lantern Night soon.", "season": "spring", "days": [15, 19]}, {}).is_empty(), "and passes with its days")


## The four's favors a new ranger can be asked in spring, each taken, done
## step by step, and paid once in full.
func test_their_spring_favors_finish(t: TestCase) -> void:
	var done := {}
	for r: Dictionary in TestCase.new_session(11).content.rows("town_favors"):
		var who := str(r["from"])
		var needs := str(r["appears"])
		if bool(r.get("retired", false)) or not (who in FOUR) or needs.contains("season:") and not needs.contains("season:spring"):
			continue
		if needs.contains("site_open") or needs.contains("hearts:%s:6" % who):
			continue   # Sol's sketch waits for the pond, the walks for 6 hearts
		_finish_favor(t, r)
		done[who] = int(done.get(who, 0)) + 1
	for who: String in ["wren", "marge", "bev"]:
		t.check(done.has(who), "%s has a favor a new ranger can reach" % who)


func _finish_favor(t: TestCase, r: Dictionary) -> void:
	var s := TestCase.new_session(11)
	s.town_open = true
	var id := str(r["id"])
	var who := str(r["from"])
	for f: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(f["id"])] = true
	s.debug.set_hearts(who, 2)
	t.check(s.conditions.test(str(r["appears"])), "%s can come up in spring" % id)
	t.check(s.jobs.add(id, "board"), "%s is taken" % id)
	var before := s.town.points(who)
	var money := s.park.money.wallet
	# In order, then again: some steps wait for the others.
	for turn in 2:
		for i in (r["steps"] as Array).size():
			var st: Dictionary = r["steps"][i]
			var p := str(st["person"])
			if s.jobs.is_done(id) or bool(s.jobs.step_checks.check(id, i)["done"]):
				continue
			if str(st["kind"]) == "give_to":
				s.backpack.add(str(st["item"]), int(st["n"]))
				s.talking._hand_over(p, str(st["item"]), s.jobs.pages.wants(p, str(st["item"])))
				t.equal(s.backpack.count(str(st["item"])), 0, "%s: all handed over" % id)
			else:
				s.talking.favor_talk(p, str(st["topic"]))
			s.jobs.update(true)
	t.check(s.jobs.is_done(id), "%s is done" % id)
	var pay := 0
	for w: Dictionary in r["rewards"]:
		pay += int(w["n"]) if str(w["kind"]) == "money" else 0
	t.equal(s.park.money.wallet - money, pay, "%s pays %d coins" % [id, pay])
	t.check(s.town.points(who) > before, "%s: and %s is glad" % [id, who])
	s.jobs.update(true)
	t.equal(s.park.money.wallet - money, pay, "%s: once" % id)


## Walks the ranger to a scene's place.
func _go(s: GameSession, where: String) -> void:
	var id := where.get_slice(":", 1)
	match where.get_slice(":", 0):
		"room":
			TestCase.put(s, {"map": id})
		"town":
			TestCase.put(s, {"map": Place.TOWN, "pos": Vector2(s.town.places[id]) + Vector2(0.5, 1.5)})
		_:
			TestCase.put(s, s.visit.gate_front())


## Every scene up to 6 hearts, on the real player: it starts in its place and
## hours, runs to its end by every choice, and isn't offered again.
func test_their_scenes_play_to_the_end(t: TestCase) -> void:
	for who in FOUR:
		for pick in 3:
			var s := TestCase.new_session(11)
			s.town_open = true
			s.debug.set_hearts(who, 6)
			var stage := Node2D.new()
			var player := ScenePlayer.new()
			player.setup(s)
			var said := []
			player.line.connect(func(_p: String, _m: String, text: String) -> void: said.append(text))
			for r: Dictionary in s.life.events_for(who):
				if int(r["hearts"]) > 6:
					continue
				var id := str(r["id"])
				_go(s, str(r["where"]))
				s.clock.minute = int(r["from"]) - 1
				t.check(s.life.due() != id, "%s waits for its hour" % id)
				s.clock.minute = int(r["from"])
				t.equal(s.life.due(), id, "%s starts in its place and hour" % id)
				s.life.start(id)
				said.clear()
				player.start(id, stage, Vector2(100, 100), GameSession.FACING_DOWN)
				var guard := 0
				while player.active() and guard < 2000:
					guard += 1
					match player.waiting:
						"line":
							player.advance()
						"choice":
							player.pick(mini(pick, player._choice.size() - 1))
						_:
							player._process(0.1)
				t.check(not player.active(), "%s ends (choice %d)" % [id, pick + 1])
				t.check(said.size() >= 2 and not said.has(""), "%s has its lines" % id)
				t.check(not s.life.ready(id), "%s isn't offered again" % id)
			player.free()
			stage.free()


## A scene's choice is asked like any talk: in the talk box, their face and
## last words by it, one answer highlighted, X picks it, and Esc picks nothing.
func test_a_scenes_choice_is_asked_in_the_talk_box(t: TestCase) -> void:
	var s := TestCase.new_session(11)
	var stage := Node2D.new()
	var player := ScenePlayer.new()
	player.setup(s)
	var screen := ChoiceScreen.new()
	screen.setup(s)
	player.choose.connect(func(title: String, options: Array) -> void: screen.open(player.choice_kind(), title, options))
	player.start("he_wren_2", stage, Vector2(100, 100), GameSession.FACING_DOWN)
	while player.waiting != "choice":
		if player.waiting == "line":
			player.advance()
		else:
			player._process(0.1)
	t.equal(screen.person, "wren", "it is Wren's talk box")
	t.check(screen.face.visible and screen.said_label.visible, "their face and their last words are by it")
	t.check(not screen.title_label.text.contains("X:"), "no stray key hint for a title")
	t.check(screen.highlighted_id() != "", "one answer is highlighted")
	player.pick_id("")
	t.equal(player.waiting, "choice", "closing it answers nothing")
	player.pick_id(screen.highlighted_id())
	t.check(player.waiting != "choice", "picking goes on")
	for n: Node in [player, stage, screen]:
		n.free()


## A line set aside for something else (a thank-you, news, a favor) was not
## heard: it is still theirs to say (the review of 0.11.61).
func test_a_line_not_shown_is_not_heard(t: TestCase) -> void:
	var s := TestCase.new_session(11)
	s.town_open = true
	s.town.met["bev"] = true
	s.clock.minute = 660
	s.clock.day = int(s.content.row("townsfolk", "bev")["birthday"]["day"]) + 1
	s.town.changed()
	_visit(s, "bev")
	var spoken := [""]
	s.townsperson_spoke.connect(func(d: Dictionary) -> void: spoken[0] = str(d["text"]))
	s.ledger.owe_thanks("bev")
	s.talking._talk_to("bev")
	t.check(spoken[0] != "", "she says thank you")
	t.check(s.town.talked_day.has("bev") and s.town.points("bev") > 0, "the talk still counts")
	var heard := s.ledger.said.keys().filter(func(k: String) -> bool: return k.begins_with("line:"))
	t.equal(heard, [], "and no line of hers is used up")


## A line about their shop is said in their shop, not in someone else's.
func test_shop_lines_are_said_in_their_own_shop(t: TestCase) -> void:
	var s := TestCase.new_session(11)
	for table: String in ["dialogue", "spoiler_dialogue"]:
		for r: Dictionary in s.content.rows(table):
			if not bool(r.get("at_work", false)):
				continue
			var who := str(r["speaker"])
			var own := 0
			for room: String in s.content.ids("town_interiors"):
				TestCase.put(s, {"map": room})
				if s.town.at_own_work(who):
					own += 1
			t.check(own >= 1 and own < s.content.ids("town_interiors").size(), "%s: %s has a shop to say it in" % [r["id"], who])
	TestCase.put(s, {"map": "casa_luna"})
	t.check(not s.town.line_fits("bev", s.content.row("dialogue", "sp_bev_13")), "Bev's shelf isn't at Casa Luna")


## A scene's choice sits by the words before it, under whoever said them; a
## line of telling is nobody's words.
func test_a_scenes_choice_shows_who_spoke(t: TestCase) -> void:
	for want: Array in [["he_pip_4", "agnes", true], ["he_wren_2", "wren", false], ["he_bev_2", "bev", true]]:
		var s := TestCase.new_session(11)
		var stage := Node2D.new()
		var player := ScenePlayer.new()
		player.setup(s)
		var title := ["-"]
		player.choose.connect(func(n: String, _o: Array) -> void: title[0] = n)
		player.start(str(want[0]), stage, Vector2(100, 100), GameSession.FACING_DOWN)
		while player.waiting != "choice":
			if player.waiting == "line":
				player.advance()
			else:
				player._process(0.1)
		t.equal(player.choice_kind(), "scene:" + str(want[1]), "%s: whose box" % want[0])
		t.equal(title[0], s.shops.first_name(str(want[1])) if want[2] else "", "%s: the name over it" % want[0])
		player.free()
		stage.free()


## On their birthday, that line comes before a favor, thanks or news, once;
## what waited comes after it (Mark, 23 Dec).
func test_the_birthday_line_comes_first_on_the_day(t: TestCase) -> void:
	for on_the_day: bool in [true, false]:
		var s := TestCase.new_session(11)
		s.town_open = true
		s.town.met["bev"] = true
		s.debug.set_hearts("bev", 2)
		s.clock.minute = 660
		s.clock.day = int(s.content.row("townsfolk", "bev")["birthday"]["day"]) + (0 if on_the_day else 1)
		s.town.changed()
		_visit(s, "bev")
		s.ledger.owe_thanks("bev")
		t.equal(s.ledger.top_item("bev")["kind"], "chat" if on_the_day else "favor_ask", "what she says first")
		if not on_the_day:
			continue
		var spoken := [""]
		s.townsperson_spoke.connect(func(d: Dictionary) -> void: spoken[0] = str(d["text"]))
		s.talking._talk_to("bev")
		t.equal(spoken[0], s.content.fill(str(s.content.row("dialogue", "sp_bev_01")["text"])), "she says it's her birthday")
		s.talking.cancel_talk()
		t.equal(s.ledger.top_item("bev")["kind"], "favor_ask", "then the favor that waited, the same day")
		t.check(s.ledger.thanks_due.has("bev"), "and her thanks are still to come")
