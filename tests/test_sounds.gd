extends RefCounted
## One Game Spec, part 6b: the sounds table and the player that follows it.

var _was: float = 0.0   # the lab's own Sound setting, put back after each test

const DAY := {"title": false, "season": "spring", "night": false, "indoors": false, "festival": false, "first_morning": false, "place": "lantern_meadows"}
## Asked for in Sound Request 2 and silent until Mark sends them. Take each off as it comes.
const WAITING := ["hit_saw", "built", "ranger_tired", "ranger_cold", "ranger_ate", "ranger_hello", "hello_child", "hello_bright", "hello_warm", "hello_older"]


## A game with its sounds, listening, at a loudness (put back by _done).
func _sounds(s: GameSession, level: float = 0.75) -> Sounds:
	_was = Settings.loudness("sound")
	Settings.values["sound"] = level
	var n := Sounds.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(n)
	n.setup(s)
	if not n.is_inside_tree():
		await (Engine.get_main_loop() as SceneTree).process_frame   # the tree starts after the first test does
	return n


func _done(n: Sounds) -> void:
	Settings.values["sound"] = _was
	n.free()


## Walks on the spot's own map until a footstep is due, all on one ground.
func _walk(s: GameSession, n: Sounds, map: String, tile: Vector2i) -> String:
	n.heard.clear()
	n._since.clear()
	var at := Vector2(tile) + Vector2(0.5, 0.5)
	TestCase.put(s, {"map": map, "pos": at})
	for i in 40:
		s.place.step(at + Vector2(0.1 * (i % 2), 0))
	return n.heard[0] if not n.heard.is_empty() else ""


func _town_tile(s: GameSession, ground: String) -> Vector2i:
	for y in s.town.size.y:
		for x in s.town.size.x:
			if s.town.ground_name(Vector2i(x, y)) == ground and not s.town.is_solid(Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func test_every_row_is_heard_at_its_moment(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n := await _sounds(s)
	for r: Dictionary in s.content.rows("sounds"):
		t.equal(ResourceLoader.exists(str(r["file"])), not r["id"] in WAITING, "%s's file is in, or waited for" % r["id"])
		if r["id"] in WAITING:
			continue
		if str(r["when"]) == "layer":
			continue
		var length := (load(str(r["file"])) as AudioStream).get_length()
		for take: Array in r["takes"]:
			t.check(float(take[0]) + float(take[1]) <= length + 0.02, "%s's take is inside its file" % r["id"])
		for of: String in r.get("of", [""]):
			n.heard.clear()
			n._since.clear()
			n.moment(str(r["when"]), of)
			t.equal(Array(n.heard), [r["id"]], "%s %s" % [r["when"], of])
	_done(n)


## The lab can't hear, so it measures: each take holds its hit, soon after it
## starts, and all of them come out about as loud as each other.
func test_every_take_holds_its_hit(t: TestCase) -> void:
	var s := TestCase.new_session()
	for r: Dictionary in s.content.rows("sounds"):
		if r["id"] in WAITING:
			continue
		for take: Array in r.get("takes", []):
			var pb := (load(str(r["file"])) as AudioStream).instantiate_playback()
			pb.start(float(take[0]))
			var peak := 0.0
			var early := 0.0
			var rate := AudioServer.get_mix_rate()
			var heard := pb.mix_audio(1.0, int(float(take[1]) * rate))
			for i in heard.size():
				peak = maxf(peak, maxf(absf(heard[i].x), absf(heard[i].y)))
				if i < rate * 0.17:
					early = peak
			var db := linear_to_db(peak) + float(r["db"]) + (float(take[2]) if take.size() > 2 else 0.0)
			t.check(db > -20.0 and db < -5.0, "%s at %s peaks at %.1f dB" % [r["id"], take[0], db])
			t.check(early >= peak * 0.5, "%s at %s is heard at once" % [r["id"], take[0]])


func test_the_games_own_signals_are_followed(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n := await _sounds(s)
	n.update(0.1, DAY)
	s.tool_hit("axe", Vector2i.ZERO, "tree")
	s.tool_hit("shovel", Vector2i.ZERO, "dirt")
	s.tool_hit("watering_can", Vector2i.ZERO, "water")
	s.pickup_shown("firewood", 1)
	s.jobs.job_done.emit("nothing")
	TestCase.put(s, {"map": Place.PARK})
	s.place.travel({"map": Place.TOWN}, "gate")
	s.place.travel({"map": "percolator"}, "door")
	s.park.money.earn(1, "test", 5)
	n.update(0.1, DAY)
	t.equal(Array(n.heard), ["hit_axe", "hit_shovel", "splash", "pick_up", "job_done", "gate", "door", "coins"], "each in its turn")
	n.heard.clear()
	s.new_game(5)
	n.update(0.1, DAY)
	n.update(0.1, DAY)
	t.check(not n.heard.has("coins"), "a new game's wallet is not counted out")
	var page := Control.new()
	page.visible = false
	(Engine.get_main_loop() as SceneTree).root.add_child(page)
	n.follow_pages([page])
	page.visible = true
	t.check(n.heard.has("page"), "a sheet opening sounds like a page")
	page.free()
	_done(n)


## Picking up by hand, through the game's own ways of doing it.
func test_what_the_hand_takes_is_heard(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n := await _sounds(s)
	var spot := Vector2i(-1, -1)
	for f: Vector2i in s.forage.spots:
		if s.forage.forage_showing(f):
			spot = f
			break
	t.check(bool(s.forage.pick_forage_around(spot)["ok"]), "a plant is picked")
	t.equal(Array(n.heard), ["pick_up"], "and heard, once")
	n.heard.clear()
	n._since.clear()
	var at := s.place.park_tile() + Vector2i(2, 0)
	s.park.litter[at] = 0
	s.park_work.pick_litter(at)
	t.check(n.heard.has("pick_up"), "so is litter")
	n.heard.clear()
	n._since.clear()
	n.moment("tool", "hammer")
	s.jobs.spot_worked.emit("fd_pine")
	s.place.travel({"map": Place.PARK, "pos": s.place.pos()}, "canoe")
	t.equal(Array(n.heard), ["hit_hammer", "hit_axe", "splash"], "a job's own spot, and the canoe")
	n.heard.clear()
	n._since.clear()
	n.update(0.1, {"title": true, "season": "", "night": false, "indoors": false, "festival": false, "place": ""})
	n.moment("tool", "axe")
	t.check(n.heard.is_empty(), "nothing is heard behind the title")
	_done(n)


func test_a_missing_file_is_silent(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n := await _sounds(s)
	t.check(not n.play({"id": "none", "when": "tool", "file": "res://audio/sounds/not_there.mp3", "db": 0, "takes": [[0, 1]]}), "nothing plays")
	n.moment("tool", "a tool with no row")
	n.moment("a moment with no row")
	t.check(n.heard.is_empty(), "and nothing breaks")
	_done(n)


func test_the_footstep_is_the_grounds(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n := await _sounds(s)
	for c: Array in [["town_grass", "step_grass"], ["town_cobbles", "step_cobbles"], ["town_boards", "step_boards"], ["town_gravel", "step_trail"]]:
		t.equal(_walk(s, n, Place.TOWN, _town_tile(s, c[0])), c[1], "in town, on %s" % c[0])
	# One park tile, given each ground in turn: the table answers for all of them.
	var at := Vector2i(s.world.spawn("station"))
	for c: Array in [["grass", "step_grass"], ["trail", "step_trail"], ["boards", "step_boards"], ["shallows", "step_water"]]:
		s.world.set_ground(at, c[0])
		t.equal(_walk(s, n, Place.PARK, at), c[1], "in the park, on %s" % c[0])
	s.world.set_ground(at, "")
	t.equal(Sounds.ground(s), s.world.ground_at(at), "the park's own ground again")
	TestCase.put(s, {"map": "ranger_station"})
	t.equal(Sounds.ground(s), "floor", "boards indoors")
	# Every ground that can be walked on has a footstep.
	var known: Array = []
	for r: Dictionary in s.content.rows("sounds"):
		if str(r["when"]) == "step":
			known.append_array(r["of"])
	for g: String in s.world.meta["ground_codes"].values() + (s.tuning.value("movement.ground_speed") as Dictionary).keys() + s.town.ground_names.values():
		if not g in NOT_WALKED and g != "town_water":
			t.check(known.has(g), "%s has a footstep" % g)
	_done(n)


const NOT_WALKED := ["deep_water", "lake", "trail_snowed"]


func test_riding_makes_no_footsteps_and_takes_differ(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n := await _sounds(s)
	s.place.ride("cart")
	for i in 60:
		s.place.step(s.place.pos() + Vector2(0.1 * (1 if i % 2 == 0 else -1), 0))
	t.check(not Array(n.heard).any(func(h: String) -> bool: return h.begins_with("step")), "no boots on a cart")
	var r := s.content.row("sounds", "step_cobbles")
	var last := -1
	for i in 30:
		n._since.clear()
		n.play(r)
		t.check(int(n._last_take["step_cobbles"]) != last, "never the same take twice running")
		last = int(n._last_take["step_cobbles"])
	_done(n)


func test_the_layer_follows_place_time_and_weather(t: TestCase) -> void:
	var s := TestCase.new_session()
	var rows := s.content.rows("sounds")
	for c: Array in [
		[{}, "clear", false, "amb_birds_day"],
		[{"place": "town"}, "clear", false, "amb_street"],
		[{"night": true}, "clear", false, "amb_crickets_night"],
		[{"night": true, "place": "town"}, "clear", false, "amb_crickets_night"],
		[{}, "rain", false, "amb_rain"],
		[{"place": "town"}, "storm", true, "amb_rain"],
		[{}, "clear", true, "amb_stream"],
		[{"season": "winter"}, "clear", false, "amb_wind_winter"],
		[{}, "snow", false, "amb_wind"],
		[{"indoors": true}, "rain", false, ""],
		[{"title": true}, "clear", false, ""],
	]:
		var m := DAY.duplicate()
		m.merge(c[0], true)
		t.equal(Sounds.pick_layer(rows, m, c[1], c[2]), c[3], "%s, %s, by water %s" % c.slice(0, 3))


func test_layers_fade_and_only_one_stays(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n := await _sounds(s)
	s.weather.force_now(s.clock.minute, "rain")
	for i in 50:
		n.update(0.1, DAY)
	t.equal(n.layers_playing(), ["res://audio/sounds/amb_rain.mp3"], "rain")
	var indoors := DAY.duplicate()
	indoors["indoors"] = true
	for i in 50:
		n.update(0.1, indoors)
	t.equal(n.layers_playing(), [], "gone indoors")
	_done(n)


func test_sound_off_is_silent_and_leaves_the_music(t: TestCase) -> void:
	var s := TestCase.new_session()
	var music := Settings.loudness("music")
	var n := await _sounds(s, 0.0)
	for r: Dictionary in s.content.rows("sounds"):
		if str(r["when"]) != "layer":
			t.check(not n.play(r), "%s is silent" % r["id"])
	for i in 50:
		n.update(0.1, DAY)
	t.equal(n.layers_playing(), [], "no background either")
	t.equal(Settings.loudness("music"), music, "the music is as it was")
	_done(n)


## The moments with no file yet are told of all the same: a stand-in file shows each is asked for.
func test_the_waited_for_sounds_have_their_moments(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n := await _sounds(s)
	for id: String in WAITING:
		s.content.row("sounds", id)["file"] = "res://audio/sounds/pick_up.mp3"
	n.update(0.1, DAY)
	s.tool_hit("saw", Vector2i.ZERO, "trunk")
	s.structures.opened.emit("old_cabin")
	s.waved.emit()
	s.needs.eat({"energy": 1})
	s.needs.set_values(1.0, 1.0)
	n.update(0.1, DAY)
	t.equal(Array(n.heard), ["hit_saw", "built", "ranger_hello", "ranger_ate", "ranger_tired", "ranger_cold"], "each in its turn")
	n.heard.clear()
	n._since.clear()
	n.update(0.1, DAY)
	t.check(n.heard.is_empty(), "a yawn as it starts, not all the while")
	s.speak({"person": "wren", "text": "One."})
	n._since.clear()
	s.speak({"person": "wren", "text": "Two."})
	t.equal(Array(n.heard), ["hello_bright"], "one hello to a talk")
	n.talk_over()
	n._since.clear()
	s.speak({"person": "wren", "text": "Three."})
	t.equal(n.heard.size(), 2, "and one to the next")
	var voiced: Array = []
	for r: Dictionary in s.content.rows("sounds"):
		if str(r["when"]) == "townsfolk":
			voiced.append_array(r["of"])
	voiced.sort()
	var people: Array = s.content.ids("townsfolk").duplicate()
	people.sort()
	t.equal(voiced, people, "everyone in Humdrum has one voice")
	_done(n)


## Mark, 24 Dec 2026: sliders, and every sound down 10%.
func test_the_sliders(t: TestCase) -> void:
	var was := Settings.loudness("sound")
	for c: Array in [["off", 0.0], ["low", 0.5], ["medium", 0.75], ["high", 1.0], ["nonsense", 0.75], [0.35, 0.35], [7, 1.0]]:
		t.equal(Settings.loudness_from(c[0]), c[1], "a settings file with %s" % c[0])
	var s := TestCase.new_session()
	var top := s.tuning.num("audio.sound_top_db")
	Settings.values["sound"] = 0.75
	# Medium was -4 dB; nine tenths of that is 0.92 dB less.
	t.check(absf(Settings.decibels("sound", top) - (-4.0 + linear_to_db(0.9))) < 0.1, "it starts 10% quieter than it was")
	var last := Settings.SILENT
	for i in range(0, 21):
		Settings.values["sound"] = i / 20.0
		var db := Settings.decibels("sound", top)
		t.check(db > last or i == 0, "louder with each step")
		last = db
	t.equal(last, top, "and loudest at the end")
	Settings.values["sound"] = 0.0
	t.equal(Settings.decibels("sound", top), Settings.SILENT, "off is silent")
	Settings.values["sound"] = was
