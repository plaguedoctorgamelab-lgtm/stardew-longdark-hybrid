extends SceneTree
## 0.11.5 screenshot: the bouquet under Give… (M0 blocker, T20); then Teo
## takes it at 8 hearts (printed). Saved to user://screenshots/s_0115_*.
## Run: godot --path . -s tests/support/screenshots_0115.gd

var main: Node


func _initialize() -> void:
	create_timer(240.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 8:
		await process_frame
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s_0115_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_0115.json"
	s.set_ranger_name("Eve")
	main._begin()
	main.dialog.visible = false
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_147.json"))
	s.from_dict(d["save"])
	s.debug.set_time(12 * 60)
	s.visit.enter_town()
	main._on_location_changed(s.location)
	s.backpack.add("bouquet", 1)
	s.debug.set_hearts("teo", 8)
	# 1. Give… for Teo, with the bouquet in the list.
	s.talking.answer_talk("teo", "give")
	await _shot("1_give_list")
	# Teo takes it (the message is checked in test_town_talk).
	s.answer_choice("gift:teo", "bouquet")
	print("dating teo: ", s.life.dating.has("teo"))
	quit(0)
