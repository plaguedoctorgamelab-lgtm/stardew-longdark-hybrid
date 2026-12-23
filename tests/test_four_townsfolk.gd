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


## The four's favors a new ranger can be asked in spring, each asked the way
## play asks it (the board or a talk), done, and paid once.
func test_their_spring_favors_finish(t: TestCase) -> void:
	var s := TestCase.new_session(11)
	s.town_open = true
	var asked := {}
	for r: Dictionary in s.content.rows("town_favors"):
		if bool(r.get("retired", false)) or not (str(r["from"]) in FOUR) or str(r["appears"]).contains("season:") and not str(r["appears"]).contains("season:spring"):
			continue
		var who := str(r["from"])
		s.town.met[who] = true
		s.debug.set_hearts(who, 2)
		if str(r["appears"]).contains("site_open") or str(r["appears"]).contains("hearts:%s:6" % who):
			continue   # Sol's sketch waits for the pond, the walks for 6 hearts
		t.check(s.conditions.test(str(r["appears"])), "%s can come up in spring" % r["id"])
		asked[who] = int(asked.get(who, 0)) + 1
	for who: String in ["wren", "marge", "bev"]:
		t.check(asked.has(who), "%s has a favor a new ranger can reach" % who)
	t.check(s.jobs.add("marge_bank_rope", "board"), "Marge's rope is taken")
	s.backpack.add("rope", 2)
	var before := s.town.points("marge")
	var want := s.jobs.wants("marge", "rope")
	t.check(not want.is_empty(), "she'll take the rope")
	s.talking._hand_over("marge", "rope", want)
	s.jobs.update(true)
	t.check(s.jobs.is_done("marge_bank_rope"), "done")
	t.equal(s.backpack.count("rope"), 0, "both coils handed over")
	t.check(s.town.points("marge") > before, "and Marge is glad")


## Every scene up to 6 hearts, on the real player: it starts in its place and
## hours, runs to its end by every choice, and isn't offered again.
func test_their_scenes_play_to_the_end(t: TestCase) -> void:
	for who in FOUR:
		for pick in 2:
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
				t.check(s.life.ready(id), "%s is next" % id)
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
							player.pick(pick)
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
