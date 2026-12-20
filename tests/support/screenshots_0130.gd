extends SceneTree
## 0.11.30 check by hand: the real game with F1 open, a few of its buttons
## pressed through session.debug (O3b b3). Saved to user://screenshots/s_0130_*.
## Run: godot --path . -s tests/support/screenshots_0130.gd

var main: Node


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 8:
		await process_frame
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s_0130_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


static func _button(at: Node, text: String) -> Button:
	for c in at.find_children("*", "Button", true, false):
		if (c as Button).text == text:
			return c
	return null


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.new_game()   # as the title's New game does (main._start_new)
	s.save_path = "user://screenshots/save_0130.json"
	s.set_ranger_name("Eve")
	main._begin()
	main.dialog.visible = false
	var ev := InputEventAction.new()
	ev.action = "debug_panel"
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	await process_frame
	print("F1 open: ", main.debug_panel.visible)
	await _shot("1_f1_open")
	var day := s.clock.day
	var minute := s.clock.minute
	_button(main.debug_panel, "+day").pressed.emit()
	print("+day: day ", day, " -> ", s.clock.day)
	main.debug_panel._hour.get_line_edit().text = "18"
	_button(main.debug_panel, "Set hour").pressed.emit()
	print("Set hour 18: minute ", minute, " -> ", s.clock.minute)
	_button(main.debug_panel, "Reveal map").pressed.emit()
	print("Reveal map: pressed")
	await _shot("2_after_buttons")
	quit(0)
