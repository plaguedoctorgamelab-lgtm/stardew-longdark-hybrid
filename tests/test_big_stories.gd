extends RefCounted
## The big story shape (docs/Strange Addition Spec.md, section 3, lines 9 to
## 13 and 15), on two made-up stories. The real ones' rows are spoilers.

const AT := Vector2(190.5, 1330.5)
const JOB := "cj_gord"
const FROM := "season:spring and season_day_from:8"


func _story(id: String) -> Dictionary:
	return {"id": id, "season": "season:spring", "from": FROM, "at": [AT.x, AT.y], "badge": "famous",
		"hint": {"near": 6, "line": "msg_dug"},
		"glimpse": {"when": "time:1080-1230 and dry", "near": 8, "line": "msg_cant_dig", "after": 1,
			"things": [{"sprite": "ranger", "offset": [2, 0]}], "secs": 3},
		"favor": {"near": 4, "after": 1, "line": "msg_dug", "job": JOB},
		"picture": {"when": "time:1140-1560", "near": 4},
		"things": [{"sprite": "obj_register_box", "offset": [0, 0], "when": "story:%s:glimpse" % id}]}


func _table(s: GameSession, table: String, add: Array) -> void:
	s.content.tables[table] = s.content.rows(table) + add
	for r: Dictionary in add:
		if not s.content.index.has(table):
			s.content.index[table] = {}
		s.content.index[table][r["id"]] = r


func _session(ids: Array[String] = ["t_one"]) -> GameSession:
	var s := TestCase.new_session()
	s.jobs.known["station_shipshape"]["finished"] = true
	s.content.tables["spoiler_stories"] = []
	s.content.index["spoiler_stories"] = {}
	s.content.tables["spoiler_dialogue"] = s.content.rows("spoiler_dialogue").filter(func(r: Dictionary) -> bool: return not r.has("when"))
	_table(s, "spoiler_stories", ids.map(_story))
	_table(s, "spoiler_first_scenes", ids.map(func(id: String) -> Dictionary:
		return {"id": "pic_" + id, "when": "story:" + id, "picture": "vig_camp_rain", "line": "msg_dug", "line_at": 1.0, "seconds": 2.0}))
	return s


## The ranger by the story's place, on a day at a time.
func _be(s: GameSession, day: int, minute: int, season: int = 0, year: int = 1, weather: String = "clear") -> void:
	s.clock.set_date(day, season, year)
	s.clock.set_minute(minute)
	s.weather.force_now(minute, weather)
	TestCase.put(s, {"map": Place.PARK, "pos": AT})
	for i in 3:
		s.weird.update_park(1.1)


func _steps(s: GameSession, id: String = "t_one") -> Array:
	return Weird.STORY_STEPS.filter(func(k: String) -> bool: return s.facts.has("story:%s:%s" % [id, k]))


func _said(s: GameSession) -> Array:
	var out := []
	s.message.connect(func(l: String) -> void: out.append(l))
	return out


## 9: the five steps, in order, each once.
func test_the_five_steps_in_order(t: TestCase) -> void:
	var s := _session()
	var said := _said(s)
	_be(s, 7, 1100)
	t.equal(_steps(s), [], "not before its time")
	_be(s, 8, 1100)
	t.equal(_steps(s), ["hint"], "the hint, and no more that day")
	t.equal(said.count(s.content.text("msg_dug")), 1, "said once")
	_be(s, 9, 600)
	t.equal(_steps(s), ["hint"], "nothing by day")
	_be(s, 9, 1100, 0, 1, "rain")
	t.equal(_steps(s), ["hint"], "nothing in the rain")
	_be(s, 9, 1100)
	t.equal(_steps(s), ["hint", "glimpse"], "the glimpse at its time")
	t.check(not s.jobs.known.has(JOB), "nothing asked yet")
	_be(s, 10, 600)
	t.check(s.jobs.is_active(JOB), "the favor, on the clipboard")
	_be(s, 10, 1200)
	t.equal(_steps(s), ["hint", "glimpse"], "no picture until it's done")
	s.jobs.debug_finish(JOB)
	_be(s, 10, 800)
	t.equal(_steps(s), ["hint", "glimpse", "favor"], "done, and waiting for evening")
	t.check(s.first.take_scene().is_empty(), "no picture by day")
	t.check(not _badge(s)[1], "no badge yet")
	_be(s, 10, 1200)
	t.equal(str(s.first.take_scene().get("picture", "")), "vig_camp_rain", "the picture")
	t.check(_badge(s)[1], "and the badge")
	var n := said.size()
	for day in range(11, 20):
		_be(s, day, 1100)
		_be(s, day, 1200)
	t.check(s.first.take_scene().is_empty(), "once only")
	t.equal(said.size(), n, "and nothing more is said")


func _badge(s: GameSession) -> Array:
	return s.year.badges().filter(func(b: Array) -> bool: return b[0] == "famous")[-1]


## 10 and 15: left at any step, or never begun, it goes on in its next season.
func test_it_waits_where_it_was_left(t: TestCase) -> void:
	for left in 5:
		var s := _session()
		var turns: Array[Callable] = [
			func(y: int) -> void: _be(s, 8, 600, 0, y),
			func(y: int) -> void: _be(s, 9, 1100, 0, y),
			func(y: int) -> void:
				_be(s, 10, 600, 0, y)
				s.jobs.debug_finish(JOB)
				_be(s, 10, 620, 0, y),
			func(y: int) -> void: _be(s, 11, 1200, 0, y)]
		for i in mini(left, 4):
			turns[i].call(1)
		var was := _steps(s)
		t.equal(was.size(), mini(left, 4), "left at step %d" % left)
		for season in [1, 2, 3]:
			for m in [600, 1100, 1200]:
				_be(s, 12, m, season)
		t.equal(_steps(s), was, "the other seasons change nothing")
		s.save_path = "user://test_saves/big_stories.json"
		t.check(s.save_game(), "saved")
		t.equal(s.load_game(), "", "and loaded")
		for i in range(mini(left, 4), 4):
			turns[i].call(2)
		t.equal(_steps(s), Weird.STORY_STEPS, "and the second spring ends it")


## A favor done after its season ended counts, and its picture waits.
func test_a_favor_done_out_of_season(t: TestCase) -> void:
	var s := _session()
	_be(s, 8, 600)
	_be(s, 9, 1100)
	_be(s, 10, 600)
	_be(s, 5, 1200, 1)
	s.jobs.debug_finish(JOB)
	_be(s, 6, 1200, 1)
	t.check(s.first.take_scene().is_empty(), "no picture in summer")
	_be(s, 9, 1200, 0, 2)
	t.check(not s.first.take_scene().is_empty(), "but next spring")


## Two stories never start on one day, and none in First Days.
func test_one_start_a_day(t: TestCase) -> void:
	var s := _session(["t_one", "t_two"])
	_be(s, 8, 600)
	t.equal([_steps(s), _steps(s, "t_two")], [["hint"], []], "one begins")
	_be(s, 9, 600)
	t.equal(_steps(s, "t_two"), ["hint"], "the other the day after")
	s = _session()
	s.jobs.known["station_shipshape"]["finished"] = false
	_be(s, 9, 600)
	t.equal(_steps(s), [], "not before the opening is over")
	s = TestCase.new_first_days_session()
	s.content.tables["spoiler_stories"] = []
	_table(s, "spoiler_stories", [_story("t_one").merged({"from": "season:spring"}, true)])
	_be(s, 3, 600)
	t.check(s.first.cap_on(), "the first days")
	t.equal(_steps(s), [], "nothing strange in them")


## 11: nobody has to go to town, and it does count for nothing there.
func test_no_town_needed(t: TestCase) -> void:
	var s := _session()
	s.town.met.clear()
	var was: Array = s.weird.town_seen.duplicate()
	_be(s, 8, 600)
	t.equal(_steps(s), ["hint"], "the park's own hint")
	t.equal(s.weird.town_seen, was, "no odd thing of the town's is used up")


## 12: the town's hint is someone's chat line, for as long as it's a hint.
func test_the_towns_hint_is_a_chat_line(t: TestCase) -> void:
	var s := _session()
	_table(s, "spoiler_dialogue", [{"id": "t_line", "speaker": "bev", "text": "Clean sold out of string again.", "when": "story:t_one:open and not:story:t_one:glimpse"}])
	s.town.met["bev"] = true
	s.clock.set_date(5, 0, 1)
	t.check(not s.town.line_fits("bev", s.content.row("spoiler_dialogue", "t_line")), "not before its time")
	s.clock.set_date(9, 0, 1)
	s.jobs.known["station_shipshape"]["finished"] = false
	t.check(not s.town.line_fits("bev", s.content.row("spoiler_dialogue", "t_line")), "nor before a story may start")
	s.jobs.known["station_shipshape"]["finished"] = true
	t.equal(str(s.town.choose_line("bev", false).get("id", "")), "t_line", "her line today")
	var seen: Array = s.weird.town_seen.duplicate()
	t.equal(s.town.talk("bev")["text"], "Clean sold out of string again.", "said as the day's chat")
	t.equal([s.weird.town_seen, _steps(s)], [seen, []], "it counts toward nothing else")
	s.facts.put("story:t_one:glimpse", 1)
	t.check(not s.town.line_fits("bev", s.content.row("spoiler_dialogue", "t_line")), "and not once it's been seen")


## 13: ignored, it holds nothing up and says nothing.
func test_ignored_it_holds_nothing_up(t: TestCase) -> void:
	var s := _session()
	var said := _said(s)
	var jobs: Array = s.jobs.known.keys()
	s.clock.set_date(9, 0, 1)
	s.clock.set_minute(1100)
	TestCase.put(s, {"map": Place.PARK, "pos": AT + Vector2(40, 0)})
	for i in 10:
		s.weird.update_park(1.1)
	t.equal([_steps(s), said, s.jobs.known.keys()], [[], [], jobs], "nothing")


## What is seen: the one glimpsed shows for a moment, and is gone.
func test_the_glimpse_is_brief(t: TestCase) -> void:
	var s := _session()
	var there := func(sprite: String) -> bool: return s.weird.park_props().any(func(p: Dictionary) -> bool: return p["sprite"] == sprite)
	_be(s, 8, 600)
	t.check(not there.call("ranger"), "nobody by day")
	s.clock.set_date(9, 0, 1)
	s.clock.set_minute(1100)
	s.weather.force_now(1100, "clear")
	TestCase.put(s, {"map": Place.PARK, "pos": AT + Vector2(14, 0)})
	s.weird.update_park(1.1)
	t.check(there.call("ranger"), "there, from a way off")
	TestCase.put(s, {"map": Place.PARK, "pos": AT})
	s.weird.update_park(1.1)
	t.check(there.call("ranger"), "seen")
	for i in 5:
		s.weird.update_park(1.1)
	t.check(not there.call("ranger"), "and gone")
	t.check(there.call("obj_register_box"), "what it left behind stays")
	s.clock.set_date(9, 1, 1)
	t.check(not there.call("obj_register_box"), "until the season ends")


## And on the screen: the park's view shows each change at once.
func test_the_view_follows(t: TestCase) -> void:
	var s := _session()
	var root := Node2D.new()
	var view := FarView.new()
	view.setup(s, root)
	var at := func(offset: float) -> bool:
		view._process(0.1)
		return view._props.any(func(p: Dictionary) -> bool: return (p["spr"] as Sprite2D).position == ((AT + Vector2(offset, 0)) * FarView.TILE).round())
	_be(s, 8, 1100)
	s.clock.set_date(9, 0, 1)
	s.clock.set_minute(1100)
	TestCase.put(s, {"map": Place.PARK, "pos": AT + Vector2(14, 0)})
	s.weird.update_park(1.1)
	t.check(at.call(2.0) and not at.call(0.0), "the one glimpsed, and nothing left yet")
	TestCase.put(s, {"map": Place.PARK, "pos": AT})
	s.weird.update_park(1.1)
	t.check(at.call(2.0) and at.call(0.0), "what it leaves is there at once")
	for i in 5:
		s.weird.update_park(1.1)
	t.check(not at.call(2.0) and at.call(0.0), "and it is gone in the same minute")
	view._clear()
	view.free()
	root.free()


## 13: a favor left on the clipboard for a year holds nothing else up.
func test_a_favor_never_done(t: TestCase) -> void:
	var s := _session(["t_one", "t_two"])
	s.content.row("spoiler_stories", "t_two")["favor"]["job"] = "cj_badgers"
	_be(s, 8, 600)
	_be(s, 9, 1100)
	_be(s, 10, 600)
	for season in [1, 2, 3]:
		_be(s, 9, 1100, season)
	t.check(s.jobs.is_active(JOB), "still there, never taken back")
	_be(s, 10, 1100, 0, 2)
	_be(s, 11, 600, 0, 2)
	t.equal(_steps(s), ["hint", "glimpse"], "waiting")
	s.jobs.debug_finish("cj_badgers")
	_be(s, 12, 1200, 0, 2)
	_be(s, 12, 1200, 0, 2)
	t.equal(_steps(s, "t_two"), Weird.STORY_STEPS, "the other goes on to its end")


## Its badge says nothing until it's earned.
func test_the_badge_keeps_its_secret(t: TestCase) -> void:
	var s := _session()
	var v := BadgesView.new()
	t.check(v.tip_for(s, _badge(s)) == s.content.text("badge_strange_hidden"), "hidden")
	s.facts.put("story:t_one:picture", 1)
	t.equal(v.tip_for(s, _badge(s)), s.content.text("badge_tip_famous"), "then told")
	v.free()
