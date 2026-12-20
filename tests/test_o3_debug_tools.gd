extends RefCounted
## O3b piece b3 (docs/O3 Split GameSession Spec.md): the debug tools move
## out of GameSession into one facade, `session.debug` (DebugTools), used
## by the tests and the F1 panel.


func test_no_debug_function_is_left_in_the_session(t: TestCase) -> void:
	var left: Array[String] = []
	for l: String in FileAccess.get_file_as_string("res://scripts/game/game_session.gd").split("\n"):
		if l.begins_with("func debug_") or l.begins_with("static func debug_"):
			left.append(l.get_slice("(", 0))
	t.equal(left, [], "no debug_ function in GameSession")


func test_the_tools_are_one_facade(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(s.get("debug") is DebugTools, "session.debug is the DebugTools")
	var d: DebugTools = s.get("debug")
	d.set_time(600)
	t.equal(s.clock.minute, 600, "a tool works through the facade")
	var day := s.clock.day
	d.skip_day()
	t.check(s.clock.day != day, "skip_day moves the day on")
	t.equal(d.add_item("firewood", 2), 0, "add_item adds to the pack (none left over)")
	t.equal(s.backpack.count("firewood"), 2, "the firewood is in the pack")


## The F1 panel calls the tools through the facade.
func test_the_f1_panel_uses_the_facade(t: TestCase) -> void:
	var text := FileAccess.get_file_as_string("res://scripts/debug/debug_panel.gd")
	t.check(not RegEx.create_from_string("session\\.debug_(?!overlay|show_visitors)").search(text), "the panel calls no session.debug_ function")
	t.check(text.contains("session.debug."), "the panel uses session.debug")


static func _button(root: Node, text: String) -> Button:
	for c in root.find_children("*", "Button", true, false):
		if (c as Button).text == text:
			return c
	return null


## F1's buttons press through the facade: +day moves the day on, Clock
## x10 speeds the clock.
func test_f1_buttons_press(t: TestCase) -> void:
	var s := TestCase.new_session()
	var panel := DebugPanel.new()
	panel.setup(s)
	var day := s.clock.day
	var b := _button(panel, "+day")
	t.check(b != null, "the +day button is there")
	b.pressed.emit()
	t.check(s.clock.day != day, "+day moved the day on")
	panel._fast.toggled.emit(true)
	t.check(s.clock.speed_multiplier > 1.0, "Clock x10 sped the clock up")
	panel._fast.toggled.emit(false)
	t.equal(s.clock.speed_multiplier, 1.0, "and back")
	panel.free()
