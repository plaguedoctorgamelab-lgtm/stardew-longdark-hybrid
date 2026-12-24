extends RefCounted
## O6b (docs/O6 Screens and Coins Spec.md): one owner for which screen is open
## and one path for keys. Real key presses, in the running game.


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _frames(n: int) -> void:
	for i in n:
		await _tree().process_frame


## A key pressed and let go, as the keyboard sends it.
func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(2)


func _game(name: String) -> Node:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	_tree().root.add_child(m)
	await _frames(3)
	var s: GameSession = m.session
	s.save_path = "user://test_saves/%s.json" % name
	s.new_game(11)
	TestCase.old_opening(s)
	s.debug.force_weather("clear")
	m._begin()
	await _frames(3)
	_quiet(m)
	await _frames(2)
	return m


## Nothing waiting to come up by itself, and nothing open.
func _quiet(m: Node) -> void:
	var s: GameSession = m.session
	s.jobs.cards.clear()
	s.pet.mark_offered()
	s.pending_confirm = ""
	for scr: Control in m.stack.open_screens():
		scr.visible = false


func _done(m: Node) -> void:
	m.queue_free()
	await _frames(3)


## [the key, the screen it opens]
func _doors(m: Node) -> Array:
	return [[KEY_E, m.inventory_screen], [KEY_R, m.inventory_screen], [KEY_J, m.clipboard], [KEY_M, m.map_screen], [KEY_O, m.social_screen],
		[KEY_K, m.make_sheet], [KEY_B, m.book_screen], [KEY_G, m.guide_screen], [KEY_H, m.journal], [KEY_L, m.dialog], [KEY_T, m.choice_screen]]


## 5: every screen with a key of its own: opened by it, closed by Esc, and
## opened and closed by the key alone.
func test_esc_and_its_own_key_close_every_screen(t: TestCase) -> void:
	var m := await _game("o6_doors")
	for d: Array in _doors(m):
		var scr: Control = d[1]
		var what := "%s (%s)" % [OS.get_keycode_string(d[0]), scr.get_class()]
		if scr.get_script() != null:
			what = "%s (%s)" % [OS.get_keycode_string(d[0]), (scr.get_script() as Script).get_global_name()]
		for shut: Key in [KEY_ESCAPE, d[0]]:
			await _key(d[0])
			t.check(scr.visible and m.stack.top() == scr, what + " opens")
			t.check(m.session.clock.paused, what + ": the clock waits")
			await _key(shut)
			t.check(not m.menu_open(), "%s: %s closes it" % [what, OS.get_keycode_string(shut)])
			t.check(not m.session.clock.paused, what + ": the clock runs")
			_quiet(m)
	await _done(m)


## 5, for what the ranger opens in the world: a chest, by X.
func test_the_x_that_opened_a_chest_closes_it(t: TestCase) -> void:
	var m := await _game("o6_chest")
	var s: GameSession = m.session
	s.open_storage("Chest", s.structures.shelves["ranger_station"])
	await _frames(1)
	t.check(m.inventory_screen.visible, "a chest is open")
	await _key(KEY_X)
	t.check(not m.menu_open(), "X closes it")
	s.open_storage("Chest", s.structures.shelves["ranger_station"])
	await _key(KEY_ESCAPE)
	t.check(not m.menu_open(), "and so does Esc")
	await _done(m)


## Esc with nothing open pauses, and Esc again plays on; from Options it goes
## back a step.
func test_pause_and_options(t: TestCase) -> void:
	var m := await _game("o6_pause")
	await _key(KEY_ESCAPE)
	t.check(m.pause_menu.visible and m.session.clock.paused, "Esc pauses")
	m.pause_menu.open_options()
	t.check(m.pause_menu.options.visible, "Options")
	await _key(KEY_ESCAPE)
	t.check(m.pause_menu.visible and not m.pause_menu.options.visible, "Esc: back to the pause menu")
	await _key(KEY_ESCAPE)
	t.check(not m.menu_open(), "Esc: back to play")
	await _done(m)


## 6: with any screen up, no key of the world's does anything.
func test_no_key_reaches_the_world_under_a_menu(t: TestCase) -> void:
	var m := await _game("o6_world")
	var s: GameSession = m.session
	t.check(m.stack.screens.size() >= 22, "every screen is in the stack (%d)" % m.stack.screens.size())
	for d: Array in _doors(m):
		for k: Key in [KEY_3, KEY_C, KEY_F, KEY_V, KEY_X]:
			if k == d[0] or (k == KEY_X and d[0] in [KEY_K, KEY_L]):
				continue   # X makes things on the crafting sheet, and closes a note
			_quiet(m)
			await _key(d[0])
			s.selected_slot = 0
			var waves := [0]
			var on_wave := func() -> void: waves[0] += 1
			s.waved.connect(on_wave)
			var said := [0]
			var on_say := func(_x: String) -> void: said[0] += 1
			s.message.connect(on_say)
			await _key(k)
			s.waved.disconnect(on_wave)
			s.message.disconnect(on_say)
			t.equal([s.selected_slot, waves[0], said[0]], [0, 0, 0], "%s under %s" % [OS.get_keycode_string(k), OS.get_keycode_string(d[0])])
	_quiet(m)
	await _key(KEY_3)
	t.equal(s.selected_slot, 2, "and with nothing open the slot key works")
	await _done(m)


## 7: two screens up: the key goes to the one on top, and only it closes.
func test_esc_closes_only_the_top_one(t: TestCase) -> void:
	var m := await _game("o6_two")
	for under: Array in _doors(m):
		if under[1] == m.dialog:
			continue
		await _key(under[0])
		m.session.show_note("A note.")
		await _frames(1)
		t.check(m.stack.top() == m.dialog, "the note is on top")
		await _key(KEY_ESCAPE)
		t.check(not m.dialog.visible and (under[1] as Control).visible, "%s: Esc closes only the note" % OS.get_keycode_string(under[0]))
		await _key(KEY_ESCAPE)
		t.check(not m.menu_open(), "and Esc again closes the page")
		_quiet(m)
	await _done(m)


## Every other screen, however it was opened: Esc leaves it, and nothing
## stays open.
func test_esc_closes_the_screens_without_a_key(t: TestCase) -> void:
	var m := await _game("o6_others")
	var s: GameSession = m.session
	var opens := {
		"a shop": [m.shop_sheet, func() -> void: m.shop_sheet.open("percolator")],
		"the catalog": [m.shop_sheet, func() -> void: m.shop_sheet.open("catalog")],
		"the workbench": [m.make_sheet, func() -> void: s.workbench_opened.emit()],
		"a pastime": [m.vignette, func() -> void: s.pastimes.begin("sit_while", 60)],
		"the naming card": [m.naming_card, func() -> void: m.naming_card.open()],
		"a list": [m.choice_screen, func() -> void: s.ask_choice("pet", "Which?", s.pet.offer_options())],
	}
	for what: String in opens:
		(opens[what][1] as Callable).call()
		await _frames(2)
		t.check(m.stack.top() == opens[what][0], what + " opens")
		await _key(KEY_ESCAPE)
		t.check(not (opens[what][0] as Control).visible, what + ": Esc leaves it")
		_quiet(m)
		await _frames(2)
	await _done(m)


## The report box (F9) is over everything, the pause menu too.
func test_the_report_box_is_on_top(t: TestCase) -> void:
	var m := await _game("o6_report")
	m.pause_menu.open()
	m.report_box.visible = true
	t.check(m.stack.top() == m.report_box, "over the pause menu")
	await _key(KEY_ESCAPE)
	t.check(not m.report_box.visible and m.pause_menu.visible, "Esc closes only the report")
	await _done(m)


## A page turning is heard as pause and Options open and go back, not as
## they close.
func test_options_and_back_sound_like_pages(t: TestCase) -> void:
	var m := await _game("o6_page_sound")
	var heard := func() -> int: return m.sounds.heard.count("page")
	for step: Array in [["open", 1], ["open_options", 1], ["close_options", 1], ["close", 0]]:
		var was: int = heard.call()
		m.sounds._since.clear()
		m.pause_menu.call(step[0])
		t.equal(heard.call() - was, step[1], str(step[0]))
	await _done(m)


## Esc closes a long note at once; X turns its pages.
func test_a_long_note(t: TestCase) -> void:
	var m := await _game("o6_note")
	var long := "\n\n".join(range(30).map(func(i: int) -> String: return "Line %d of a long note." % i))
	m.session.show_note(long)
	await _frames(1)
	t.check(not m.dialog.pages.is_empty(), "it has more pages")
	await _key(KEY_X)
	t.check(m.dialog.visible, "X turns the page")
	m.session.show_note(long)
	await _key(KEY_ESCAPE)
	t.check(not m.dialog.visible, "Esc closes it")
	await _done(m)


## Tab turns the game menu's pages all the way round, one open at a time.
func test_tab_turns_the_pages(t: TestCase) -> void:
	var m := await _game("o6_tabs")
	await _key(KEY_E)
	for i in 8:
		t.equal(m.stack.open_screens().size(), 1, "one page open")
		await _key(KEY_TAB)
	t.check(m.inventory_screen.visible, "back to the pack")
	await _key(KEY_ESCAPE)
	t.check(not m.menu_open(), "and closed")
	await _done(m)


## A question answered by keys reaches its owner, whatever its kind: the
## screens keep no list of kinds.
func test_a_question_of_any_kind_is_answered(t: TestCase) -> void:
	var m := await _game("o6_ask")
	var s: GameSession = m.session
	var got := []
	s.confirms.add("o6_test", "test", func(_q: Dictionary, yes: bool) -> void: got.append(yes))
	for k: Key in [KEY_X, KEY_ESCAPE, KEY_Y, KEY_N]:
		s.pending_confirm = "o6_test"
		s.ask_confirm("o6_test", "Well?")
		await _key(k)
		t.check(not m.menu_open(), "answered")
	t.equal(got, [true, false, true, false], "yes, no, yes, no")
	var both := s.lists.verbs().filter(func(v: String) -> bool: return s.choices.verbs().has(v))
	t.equal(both, [], "no verb is both a list and a choice")
	await _done(m)
