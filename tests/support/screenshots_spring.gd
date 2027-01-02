extends SceneTree
## The spring story, step by step, in the running game.
## Saved to user://screenshots/spring_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_spring.gd

var main: Node
var s: GameSession


func _initialize() -> void:
	create_timer(70.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _wait(8)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	root.get_texture().get_image().save_png("user://screenshots/spring_%s.png" % name)
	print("saved ", name)


func _quiet() -> void:
	main.job_note.feed.clear()
	main.dialog.drop()
	main.up_next.clear()
	for c: Control in main.stack.open_screens():
		c.visible = false


func _be(day: int, minute: int, off: Vector2) -> void:
	s.clock.set_date(day, 0, 1)
	s.clock.set_minute(minute)
	s.weather.force_now(minute, "clear")
	TestCase.put(s, {"map": Place.PARK, "pos": Vector2(279.5, 1337.5) + off})


func _run() -> void:
	await _wait(5)
	s = main.session
	s.new_game(4)
	main._begin()
	await _wait(5)
	_quiet()
	for k: String in ["station_shipshape", "fd_survey"]:
		if s.jobs.known.has(k):
			s.jobs.known[k]["finished"] = true
		else:
			s.jobs.add(k, "given")
			s.jobs.debug_finish(k)
	s.jobs.cards.clear()
	_be(8, 600, Vector2(0, 4))
	await _wait(100)
	await _shot("1_hint")
	_quiet()
	_be(9, 1110, Vector2(0, 4))
	await _wait(75)
	await _shot("2_glimpse")
	_quiet()
	s.weird.morning()
	_be(10, 600, Vector2(0, 1.6))
	await _wait(100)
	await _shot("3_ask")
	_quiet()
	await _wait(5)
	await _shot("4_parts")
	s.backpack.add("nails", 4)
	s.backpack.add("rope", 1)
	s.backpack.add("glowcap", 1)
	s.jobs.work_spot("kids_machine")
	await _wait(5)
	_quiet()
	await _shot("5_half")
	s.jobs.work_spot("kids_magic")
	await _wait(5)
	_quiet()
	await _shot("6_still")
	_be(10, 1170, Vector2(0, 14))
	await _wait(30)
	_quiet()
	_be(10, 1290, Vector2(10, 1))
	await _wait(40)
	await _shot("7_lit")
	_be(10, 1290, Vector2(0, 2))
	for i in 400:
		await process_frame
		if main.first_scene.visible:
			break
		if main.dialog.visible:
			main.dialog.back()
	await _wait(200)
	await _shot("8_picture")
	quit()
