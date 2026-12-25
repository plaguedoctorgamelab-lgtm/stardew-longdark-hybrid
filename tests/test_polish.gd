extends RefCounted
## The Polish Pass (docs/Polish Pass Spec.md, M2 piece 8): the gate's arch,
## loose stones, letters from home, the night between days, and custodians.
## The first day is in test_first_days, the warnings and the stove in
## test_needs, the Hum Stones and trail travel in test_regions, and the
## messages in tools/check_data.py.


func _s(seed_value: int = 12345) -> GameSession:
	var s := TestCase.new_session(seed_value)
	s.visit.leave_town()
	return s


# --- 2: the gate ---------------------------------------------------------------------

func test_the_arch_has_the_parks_name_once_carved(t: TestCase) -> void:
	var s := TestCase.new_first_days_session()
	t.equal(s.first.arch_name(), "", "blank before the sign is carved")
	s.first.park_name = "Pine Hollow"
	t.equal(s.first.arch_name(), "Pine Hollow", "then the park's name")


func test_the_view_stops_on_the_arch_once(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(not s.visit.arch_to_see(Place.TOWN, Place.PARK, "trail"), "not on the trail")
	t.check(s.visit.arch_to_see(Place.TOWN, Place.PARK, "gate"), "the first walk in from town")
	t.check(not s.visit.arch_to_see(Place.TOWN, Place.PARK, "gate"), "and only the first")


# --- 3: loose stones -----------------------------------------------------------------

## The stones showing on a day, by tile.
func _stones(s: GameSession, day: int) -> Dictionary:
	var out := {}
	for tile: Vector2i in s.forage.spots:
		if s.forage.spots[tile] == "stones" and s.regions.region_at(Vector2(tile)) == "lantern_meadows" and s.forage.has_ground(tile, day):
			out[tile] = true
	return out


## The most in any one screen (30 by 17 tiles), a screen starting at each stone.
func _most_on_a_screen(stones: Dictionary) -> int:
	var most := 0
	for a: Vector2i in stones:
		for back in 17:
			var r := Rect2i(a - Vector2i(0, back), Vector2i(30, 17))
			var n := 0
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					if stones.has(Vector2i(x, y)):
						n += 1
			most = maxi(most, n)
	return most


func test_few_loose_stones_and_none_on_a_trail(t: TestCase) -> void:
	for seed_value: int in [12345, 7, 4242, 1, 2, 99]:
		var s := _s(seed_value)
		# The third day, and later ones, with stones nobody picked up.
		for day: int in [3, 20, 90]:
			var stones := _stones(s, day)
			t.check(stones.size() > 20, "there are still stones to find: %d" % stones.size())
			var most := _most_on_a_screen(stones)
			t.check(most <= 12, "at most 12 on a screen, seed %d, day %d: %d" % [seed_value, day, most])
			var on_trail := 0
			for tile: Vector2i in stones:
				if s.world.ground_at(tile) == "trail":
					on_trail += 1
			t.equal(on_trail, 0, "none on a trail")


func test_a_new_trail_has_no_stones_either(t: TestCase) -> void:
	var s := _s()
	for tile: Vector2i in _stones(s, 3):
		s.world.set_ground(tile, "trail")
		t.check(not s.forage.has_ground(tile, 3), "dug trail: the stone is gone")
		return


# --- 5: letters from home ------------------------------------------------------------

func test_a_letter_from_home_opens_in_the_hand(t: TestCase) -> void:
	var s := _s()
	var notes := []
	s.note_read.connect(func(x: String) -> void: notes.append(x))
	s.park.office.add_letter("From the Chief.")
	s.people._family_letter("Dear ranger, the garden is doing its best.")
	s.backpack.add("letter_home", 1)
	s.selected_slot = s.backpack.find_family("letter_home")
	s.hands.use_item()
	t.equal(notes.size(), 1, "C opens it")
	t.check(str(notes[0]).contains("doing its best"), "the letter from home, not the Chief's")
	t.check(str(notes[0]).contains(s.content.text("letter_home_kept")), "the first one says where they're kept")
	t.equal(s.park.office.unread_letters().size(), 1, "read now, the Chief's still waiting")
	t.equal(s.park.office.home_letters().size(), 1, "and in the Log from then on")
	s.hands.use_item()
	t.check(not str(notes[1]).contains(s.content.text("letter_home_kept")), "where they're kept is said once")
	TestCase.put(s, {"map": Place.TOWN})
	s.hands.use_item()
	t.equal(notes.size(), 3, "in town too")


func test_letters_from_home_have_their_own_heading(t: TestCase) -> void:
	var s := _s()
	s.people._family_letter("Dear ranger.")
	s.park.office.add_letter("From the Chief.", true)
	for l: Dictionary in s.park.office.letters:
		l["read"] = true
	var b := BookScreen.new()
	b.setup(s)
	b.open("letters")
	var all := b.letters_to_reread()
	t.equal(str(all[0]["from"]), "home", "letters from home come first")
	t.equal(str(all[-1]["from"]), "park", "then the park's")
	b._badges.free()
	b.free()


# --- 8: the night ----------------------------------------------------------------------

func test_the_nights_picture(t: TestCase) -> void:
	t.equal(OvernightScreen.picture_for("clear"), "vig_night_clear", "stars")
	t.equal(OvernightScreen.picture_for("overcast"), "vig_night_clear", "a gray night has the quiet picture")
	t.equal(OvernightScreen.picture_for("storm"), "vig_night_rain", "rain on the glass")
	t.equal(OvernightScreen.picture_for("blizzard"), "vig_night_snow", "snow")


func _night(s: GameSession) -> OvernightScreen:
	var o := OvernightScreen.new()
	o.setup(s)
	s.rest.night_due.connect(o.open_night)
	o.closed.connect(s.rest.after_night)
	return o


func test_the_night_shows_and_any_key_ends_it(t: TestCase) -> void:
	var s := _s()
	s.first.skip_night()
	var o := _night(s)
	s.weather.today.assign(["rain", "rain", "rain"])
	s.debug.force_weather("rain")
	TestCase.put(s, {"map": Home.STATION})
	var day := s.clock.absolute_day()
	var notes := []
	s.note_read.connect(func(x: String) -> void: notes.append(x))
	s.pending_wake.append(["foraging", 2])
	s.rest.turn_in("sleep")
	t.check(o.visible, "the night's picture is up")
	t.equal(o.picture, "vig_night_rain", "for that night's weather")
	t.equal(s.clock.absolute_day(), day, "the room is still darkening")
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = KEY_SPACE
	t.check(o.handle(e), "any key")
	t.equal(s.clock.absolute_day(), day + 1, "it's morning")
	t.equal(notes.size(), 0, "the morning's note waits")
	o.finish()
	t.check(not o.visible, "and the picture is gone")
	t.equal(notes.size(), 1, "then the morning's note")
	o.free()


func test_the_night_ends_by_itself(t: TestCase) -> void:
	var s := _s()
	s.first.skip_night()
	var o := _night(s)
	TestCase.put(s, {"map": Home.STATION})
	var day := s.clock.absolute_day()
	s.rest.turn_in("sleep")
	var secs := 0.0
	while o.visible and secs < 10.0:
		o.advance(0.1)
		secs += 0.1
	t.check(not o.visible, "it closes")
	t.check(secs >= 3.0 and secs <= 5.0, "after about 4 seconds: %.1f" % secs)
	t.equal(s.clock.absolute_day(), day + 1, "one night passed")
	o.free()


func test_passing_out_has_a_shorter_night(t: TestCase) -> void:
	var s := _s()
	s.first.skip_night()
	var o := _night(s)
	var told := []
	s.rest.collapsed.connect(func(x: String) -> void: told.append(x))
	s.rest.collapse()
	t.check(o.visible, "a night here too")
	t.equal(told.size(), 0, "what happened is told after it")
	var secs := 0.0
	while o.visible and secs < 10.0:
		o.advance(0.1)
		secs += 0.1
	t.check(secs < 3.0, "shorter: %.1f" % secs)
	t.equal(told.size(), 1, "then the notice")
	o.free()


func test_the_first_night_keeps_its_own_picture(t: TestCase) -> void:
	var s := TestCase.new_first_days_session()
	var o := _night(s)
	var plays := [0]
	s.first.night_due.connect(func() -> void: plays[0] += 1)
	TestCase.put(s, {"map": Home.STATION})
	s.rest.turn_in("sleep")
	t.equal(plays[0], 1, "the first night's own picture")
	t.check(not o.visible, "and not this one over it")
	o.free()


# --- 11: custodians ----------------------------------------------------------------------

func _custodian(s: GameSession, keys: Array) -> Dictionary:
	var st := {"person": "x", "role": "custodian", "assigned": keys, "off": false, "from": 0}
	s.park.office.staff.append(st)
	return st


func test_a_custodian_picks_up_round_what_they_look_after(t: TestCase) -> void:
	var s := _s()
	s.wellbeing.sign_in("job", 6, 0)
	s.debug.build("gate_bathroom")
	var at := s.park.pad_center("gate_bathroom")
	s.park.litter.clear()
	s.park.scatter_litter(at, 5, 4.0, 1)
	var near := s.park.litter.size()
	t.check(near > 0, "litter by the bathroom")
	var far := Vector2i(at) + Vector2i(60, 0)
	s.park.litter[far] = 0
	_custodian(s, ["gate_bathroom"])
	s.park.office._staff_work()
	t.equal(s.park.litter_near(at, 5.0), 0, "gone by morning")
	t.check(s.park.litter.has(far), "the rest of the park is the trail crew's")


func test_a_custodian_with_nothing_to_do_takes_something_on(t: TestCase) -> void:
	var s := _s()
	s.wellbeing.sign_in("job", 6, 0)
	s.debug.build("gate_bathroom")
	var st := _custodian(s, [])
	s.park.office._staff_work()
	t.equal(st["assigned"], ["gate_bathroom"], "the bathroom by the gate")


## The first walk in, in the running game, with the key held as it always is.
func test_the_view_rests_on_the_arch_with_the_key_held(t: TestCase) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var m: Node = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(m)
	for i in 3:
		await tree.process_frame
	var s: GameSession = m.session
	s.save_path = "user://test_saves/polish_arch.json"
	s.new_game(11)
	TestCase.old_opening(s)
	m._begin()
	s.jobs.cards.clear()
	TestCase.put(s, {"map": Place.TOWN, "pos": Vector2(s.town.exit_x - 0.1, s.place.street_pos().y)})
	for scr: Control in m.stack.open_screens():
		scr.visible = false
	Input.action_press("move_right")
	var waited := 0
	while s.place.in_town() and waited < 120:
		waited += 1
		await tree.process_frame
	t.check(s.place.map_id() == Place.PARK, "through the gate")
	await tree.create_timer(1.2).timeout
	t.check(m._arch_left > 0.0, "the view is on the arch, the key still held")
	t.check(m.camera.position.distance_to(m.world_view.arch_center()) < 2.0, "right on it")
	await tree.create_timer(2.5).timeout
	t.check(m._arch_left <= 0.0, "and comes back")
	Input.action_release("move_right")


	m.queue_free()
	for i in 3:
		await tree.process_frame


## The night in the running game: over everything, and a real key ends it.
func test_a_key_ends_the_night_in_the_game(t: TestCase) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var m: Node = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(m)
	for i in 3:
		await tree.process_frame
	var s: GameSession = m.session
	s.save_path = "user://test_saves/polish_night.json"
	s.new_game(11)
	TestCase.old_opening(s)
	m._begin()
	s.first.skip_night()
	TestCase.put(s, {"map": Home.STATION})
	s.jobs.cards.clear()
	for scr: Control in m.stack.open_screens():
		scr.visible = false
	var day := s.clock.absolute_day()
	s.rest.turn_in("sleep")
	await tree.process_frame
	t.check(m.stack.top() == m.overnight, "the night is over everything")
	t.check(m.menu_open(), "and nothing else plays")
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.physical_keycode = KEY_SPACE
	ev.pressed = true
	Input.parse_input_event(ev)
	await tree.create_timer(1.0).timeout
	t.check(not m.overnight.visible, "a key ended it")
	t.equal(s.clock.absolute_day(), day + 1, "one night")
	m.queue_free()
	for i in 3:
		await tree.process_frame


## A game started while a night or a good night was waiting starts clean.
func test_a_new_game_has_no_night_waiting(t: TestCase) -> void:
	var s := _s()
	s.first.skip_night()
	var o := _night(s)
	TestCase.put(s, {"map": Home.STATION})
	s.rest.turn_in("sleep")
	o.visible = false
	s.new_game(7)
	var day := s.clock.absolute_day()
	s.rest.after_night()
	s.after_reading()
	t.equal(s.clock.absolute_day(), day, "nothing left over from the game before")
	o.free()


## Art Request 48: a name of any length stays on the board.
func test_the_name_fits_the_arch_board(t: TestCase) -> void:
	var s := TestCase.new_first_days_session()
	var wide := float(s.tuning.value("look.arch.board")[2])
	for n: String in ["Fern", "Dusk River Park", "W".repeat(s.tuning.integer("first_days.name_max"))]:
		s.first.park_name = n
		var arch := GateArch.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(arch)
		arch.setup(s)
		var px := arch._name.get_theme_font_size("font_size")
		var w := arch._name.get_theme_font("font").get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		t.check(w <= wide or px == int(s.tuning.value("look.arch.name_sizes").back()), "%s: %.0f wide at size %d, board %.0f" % [n, w, px, wide])
		arch.free()
