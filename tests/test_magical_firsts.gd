extends RefCounted
## M2 piece 2 (docs/Magical Firsts Spec.md, tracker #193): a short scene the
## first time something truly strange happens, before its finishing card.

const TABLE := "spoiler_first_scenes"


func _seen_ids(s: GameSession) -> Array:
	return _keys(s, "seen:")


func _keys(s: GameSession, head: String) -> Array:
	return s.content.rows(TABLE).map(func(r: Dictionary) -> String: return str(r["when"])).filter(func(w: String) -> bool: return w.begins_with(head)).map(func(w: String) -> String: return w.substr(head.length()))


func _rainy_night(s: GameSession) -> void:
	s.visit.leave_town()
	s.clock.minute = 23 * 60
	s.debug.force_weather("rain")


func _frames(n: int) -> void:
	for i in n:
		await (Engine.get_main_loop() as SceneTree).process_frame


func _press(m: Node) -> void:
	var k := InputEventKey.new()
	k.keycode = KEY_X
	k.physical_keycode = KEY_X
	k.pressed = true
	m._unhandled_input(k)


func test_seven_scenes_in_the_table(t: TestCase) -> void:
	var s := TestCase.new_session()
	# A big story's picture is a full one (0.11.104): test_big_stories has those.
	t.equal(s.content.rows(TABLE).filter(func(r: Dictionary) -> bool: return not r.has("picture")).size(), 7, "the moments the spec counts")
	t.equal(_keys(s, "story:").size(), s.content.rows("spoiler_stories").size(), "and one picture a big story")
	t.equal(_seen_ids(s).size(), 4, "creatures first seen")
	t.equal(_keys(s, "job:").size(), 2, "neighbors' first jobs")
	t.equal(_keys(s, "fact:").size(), 1, "a puzzle solved for good")
	for r: Dictionary in s.content.rows(TABLE):
		var id := str(r["id"])
		t.check(s.content.text(str(r["line"])) != str(r["line"]), id + ": its line is written")
		t.check(s.content.text(str(r["line"])).length() <= 110, id + ": and fits on a line")
		if r.has("picture"):
			t.check(Art.has_picture(str(r["picture"])), id + ": its picture is drawn")
			continue
		for th: Dictionary in r["things"]:
			t.check(Art.has_picture(str(th["sprite"])), "%s: %s is drawn" % [id, th["sprite"]])
		for g: String in r["ground"]:
			t.check(Art.has_picture(g), "%s: %s is drawn" % [id, g])
	for a: String in _seen_ids(s):
		t.check(s.content.has("animals", a), a + " is an animal")
	for j: String in _keys(s, "job:"):
		t.check(s.content.has("creature_jobs", j), j + " is a job")


func test_a_first_look_brings_its_scene_once(t: TestCase) -> void:
	for level: String in ["sketch", "photo"]:
		var s := TestCase.new_session()
		for a: String in _seen_ids(s):
			s.wildlife.record(a, level)
			var sc := s.first.take_scene()
			t.equal(str(sc.get("when", "")), "seen:" + a, "%s, first %s: its scene is due" % [a, level])
			s.wildlife.record(a, level)
			s.wildlife.record(a, "photo", true)
			t.equal(s.first.take_scene(), {}, a + ": a second look brings nothing")


func test_an_ordinary_animal_brings_nothing(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.wildlife.record("rabbit", "sketch")
	t.equal(s.first.take_scene(), {}, "a rabbit is a rabbit")


func test_the_last_stone(t: TestCase) -> void:
	var s := TestCase.new_session()
	_rainy_night(s)
	t.check(s.regions.humming(), "the stones hum tonight")
	for pitch in 5:
		t.equal(s.first.take_scene(), {}, "nothing before stone %d is struck" % pitch)
		s.regions.strike(s.regions.stone_with_pitch(pitch))
	t.equal(s.far.fact("hum_tuned"), 1, "all five struck, lowest to highest")
	t.equal(str(s.first.take_scene().get("when", "")), "fact:hum_tuned", "the last one brings the scene")
	s.regions.strike(0)
	t.equal(s.first.take_scene(), {}, "playing them again brings nothing")


func test_a_neighbors_job_brings_its_scene(t: TestCase) -> void:
	var s := TestCase.new_session()
	for j: String in _keys(s, "job:"):
		s.jobs.add(j, "given")
		s.jobs.debug_finish(j)
		t.check(s.jobs.is_done(j), j + " is done")
		t.equal(str(s.first.take_scene().get("when", "")), "job:" + j, j + ": its scene is due")
		t.check(not s.jobs.take_card_to_show().is_empty(), j + ": and its card is still to come")


func test_a_scene_never_plays_twice_in_a_game(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.save_path = "user://test_saves/magical_firsts.json"
	var a: String = _seen_ids(s)[0]
	s.wildlife.record(a, "sketch")
	t.check(not s.first.take_scene().is_empty(), "it plays")
	t.check(s.save_game(), "saved")
	var s2 := TestCase.new_session(7)
	s2.save_path = s.save_path
	t.equal(s2.load_game(), "", "and loaded")
	t.equal(s2.first.take_scene(), {}, "nothing waits after loading")
	s2.wildlife.guide.erase(a)
	s2.wildlife.record(a, "sketch")
	t.equal(s2.first.take_scene(), {}, "and it is remembered as played")


## Quit before it could show (a question was up): it still comes.
func test_a_scene_still_due_outlives_the_save(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.save_path = "user://test_saves/magical_firsts_due.json"
	var a: String = _seen_ids(s)[0]
	s.wildlife.record(a, "sketch")
	t.check(s.save_game(), "saved before it showed")
	var s2 := TestCase.new_session(7)
	s2.save_path = s.save_path
	t.equal(s2.load_game(), "", "and loaded")
	t.equal(str(s2.first.take_scene().get("when", "")), "seen:" + a, "it is still due")
	t.equal(s2.first.take_scene(), {}, "once")
	s2.wildlife.record(_seen_ids(s)[1], "sketch")
	s2.first.skip_scenes()
	t.equal(s2.first.take_scene(), {}, "skipped, none is due")


## Whoever walks in keeps walking until they arrive.
func test_nobody_glides(t: TestCase) -> void:
	var s := TestCase.new_session()
	for r: Dictionary in s.content.rows(TABLE):
		for th: Dictionary in r.get("things", []):
			if not th.has("to"):
				continue
			var half := float(th["start"]) + float(th["secs"]) / 2.0
			var steps := {}
			for i in 20:
				steps[FirstSceneScreen.cell_at(th, half + i * float(th["secs"]) / 41.0)] = true
			t.check(steps.size() > 1, "%s: %s still steps halfway there" % [r["id"], th["sprite"]])


## A game from before 0.11.59, with the moments already behind it.
func test_an_older_game_gets_no_late_scenes(t: TestCase) -> void:
	var s := TestCase.new_session()
	_rainy_night(s)
	for pitch in 5:
		s.regions.strike(s.regions.stone_with_pitch(pitch))
	for a: String in _seen_ids(s):
		s.wildlife.record(a, "sketch")
	for j: String in _keys(s, "job:"):
		s.jobs.add(j, "given")
		s.jobs.debug_finish(j)
	for n: String in s.facts.names():
		if n.begins_with("first_scene:"):
			s.facts.erase(n)
	s.save_path = "user://test_saves/magical_firsts_old.json"
	s.save_game()
	var s2 := TestCase.new_session(7)
	s2.save_path = s.save_path
	t.equal(s2.load_game(), "", "an older game opens")
	s2.jobs.update(true)
	for j: String in _keys(s2, "job:"):
		t.check(s2.jobs.is_done(j), j + " is behind it")
	for a: String in _seen_ids(s2):
		s2.wildlife.record(a, "photo", true)
	s2.regions.strike(0)
	t.equal(s2.first.take_scene(), {}, "and nothing already past pops up")


## In the running game: the scene first, everything waiting for it, any key
## after a breath, then the finishing card.
func test_the_scene_comes_up_before_the_card(t: TestCase) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var m: Node = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(m)
	await _frames(3)
	var s: GameSession = m.session
	s.save_path = "user://test_saves/magical_firsts_main.json"
	s.new_game(11)
	m._begin()
	await _frames(3)
	for sc: Control in [m.dialog, m.quiet_card, m.title_screen, m.choice_screen]:
		sc.visible = false
	s.jobs.cards.clear()
	var j: String = _keys(s, "job:")[0]
	s.jobs.add(j, "given")
	s.jobs.debug_finish(j)
	s.pending_confirm = ""
	m.choice_screen.visible = false
	m.dialog.visible = false
	await _frames(2)
	t.check(m.first_scene.visible, "the scene is up")
	t.check(not m.job_card.visible, "and the card waits")
	t.check(m.menu_open() and m.hud.talk_up, "the clock stops and messages wait")
	_press(m)
	await _frames(2)
	t.check(not m.first_scene._closing, "a key held from play doesn't skip it")
	m.first_scene._t = 60.0
	_press(m)
	_press(m)
	t.check(m.first_scene._closing, "any key ends it")
	var ends := [0]
	m.first_scene.closed.connect(func() -> void: ends[0] += 1)
	for i in 400:
		await tree.process_frame
		if m.job_card.visible:
			break
	t.check(not m.first_scene.visible and m.job_card.visible, "and the finishing card follows")
	t.equal(ends[0], 1, "it ended once, though the key was pressed twice")
	m.queue_free()
	await _frames(3)
