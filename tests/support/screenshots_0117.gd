extends SceneTree
## 0.10.17 screenshots: the low talk box with a face, the shorter Ask list,
## the message plate, the bigger face by the clock and the balloons, on
## Mark's own saves. Saved to user://screenshots/s_0117_*.
## Run: godot --path . -s tests/support/screenshots_0117.gd

var main: Node


func _initialize() -> void:
	create_timer(180.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 8:
		await process_frame
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s_0117_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _load(n: int) -> GameSession:
	var s: GameSession = main.session
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_%d.json" % n))
	s.from_dict(d)
	main._on_location_changed(s.location)
	main.dialog.visible = false
	return s


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_0117.json"
	s.set_ranger_name("Eve")
	main._begin()
	main.dialog.visible = false
	# Gus, out by Moose & Beaver (#122).
	s = _load(122)
	s.town.place_everyone()
	for i in 20:
		await process_frame
	s.talking._talk_to("gus")
	await _shot("1_talk_gus")
	main.choice_screen.visible = false
	# Bev's Ask list (#112, #117), in the gift shop.
	s = _load(112)
	s.town.place_everyone()
	s.talking._talk_to("bev")
	await _shot("2_talk_bev_favor")
	s.talking.answer_talk("bev", "ask")
	await _shot("3_ask_bev")
	main.choice_screen.visible = false
	# A long message on its plate (#115, #121), and the face (#120).
	s = _load(121)
	s.message.emit("You sit on the square's bench. It's warm, though there's been no sun on it.")
	await _shot("4_message")
	# Balloons over heads, and what one means (#123, #128).
	s = _load(128)
	s.town.place_everyone()
	await _shot("5_balloons")
	quit(0)
