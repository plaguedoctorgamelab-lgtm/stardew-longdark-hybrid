extends SceneTree
## The friends' build (M2 piece 9): the title without Playtest start, the list
## of parks, and F9 in a friend's words. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_friends.gd

const DIR := "user://screenshots/parks/"


func _initialize() -> void:
	create_timer(80.0).timeout.connect(func() -> void: quit(2))
	_run()


func _shot(name: String) -> void:
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://screenshots/fr_%s.png" % name)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	DebugTools.friends = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	await _shot("1_title")
	main.saves_dir = DIR
	for n: String in ["Pine Hollow", "Fern Gully", "Two Dark Park", "Old Dusk River Bend"]:
		var f := FileAccess.open(DIR + FirstDays.file_stem(n) + ".json", FileAccess.WRITE)
		f.store_string(JSON.stringify({"clock": {"day": n.length(), "season": 0, "year": 1}, "first_days": {"park_name": n}}))
		f.close()
	main._continue()
	await _shot("2_parks")
	main.title_screen.back()
	main.session.save_path = "user://screenshots/save_fr.json"
	main.session.new_game(4242)
	main._begin()
	main.report_box.open(root)
	await _shot("3_report")
	quit(0)
