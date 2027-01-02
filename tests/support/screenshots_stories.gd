extends SceneTree
## The big story shape (Strange addition, piece 3) on a made-up story: what is
## glimpsed, one of Mark's pictures full screen, and its badge kept and told.
## Saved to user://screenshots/story_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_stories.gd

const AT := Vector2(190.5, 1330.5)

var main: Node


func _initialize() -> void:
	create_timer(70.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 14:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	root.get_texture().get_image().save_png("user://screenshots/story_%s.png" % name)
	print("saved ", name)


func _quiet() -> void:
	main.job_note.feed.clear()
	main.dialog.drop()
	main.up_next.clear()
	for c: Control in main.stack.open_screens():
		c.visible = false


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.new_game(4)
	main._begin()
	for i in 5:
		await process_frame
	_quiet()
	var step := {"near": 8}
	var story := {"id": "t_one", "season": "season:spring", "from": "season:spring", "at": [AT.x, AT.y], "badge": "famous", "hint": step,
		"glimpse": {"near": 1, "things": [{"sprite": "obj_register_box", "offset": [3, -1]}], "secs": 3}, "favor": {"near": 1, "job": "cj_gord"}, "picture": step,
		"things": [{"sprite": "deco_rock_shelf", "offset": [-3, -1]}]}
	s.content.tables["spoiler_stories"] = [story]
	s.content.index["spoiler_stories"] = {"t_one": story}
	s.facts.put("story:t_one:hint", 1)
	s.clock.set_date(9, 0, 1)
	s.clock.set_minute(1110)
	TestCase.put(s, {"map": Place.PARK, "pos": AT})
	for i in 40:
		await process_frame
	_quiet()
	await _shot("glimpse")
	main.first_scene.open_scene({"id": "x", "picture": "vig_camp_rain", "line": "msg_dug", "line_at": 0.1, "seconds": 0.5})
	for i in 150:
		await process_frame
	await _shot("picture")
	quit()
