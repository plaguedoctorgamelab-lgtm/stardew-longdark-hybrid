extends SceneTree
## 0.11.8: the way-to-play cards after the name (blocker A), for the status email.
## Run: godot --path . -s tests/support/screenshots_0118.gd

var main: Node


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(3)


func _run() -> void:
	await _frames(10)
	var s: GameSession = main.session
	for b in main.title_screen.find_children("*", "Button", true, false):
		if (b as Button).text == s.content.text("ui_new_game"):
			(b as Button).pressed.emit()
	s.save_path = "user://test_saves/shot_0118.json"
	await _frames(5)
	main.sign_in.line.text = "Robin"
	await _key(KEY_ENTER)
	await _frames(20)
	root.get_texture().get_image().save_png("res://docs/status/0118_shots/way_to_play.png")
	await _key(KEY_ENTER)
	await _frames(20)
	root.get_texture().get_image().save_png("res://docs/status/0118_shots/day_off_and_season.png")
	quit(0)
