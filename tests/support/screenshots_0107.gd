extends SceneTree
## 0.10.7: tonight's tracker fixes, for the build email (and the station's
## rainy windows, tracker #84). Saved to user://screenshots/s0107_*.
## Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_0107.gd

var main: Node


func _initialize() -> void:
	create_timer(150.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 8:
		await process_frame
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s0107_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _run() -> void:
	for i in 5:
		await process_frame
	main.title_screen.visible = false
	var s: GameSession = main.session
	s.new_game(1010)
	# The station in the rain, by day (#84).
	s.weather.today.assign(["clear", "clear", "clear"])
	s.clock.minute = 11 * 60
	s.enter_building(Home.STATION)
	await _shot("0_station_clear")
	s.weather.today.assign(["rain", "rain", "rain"])
	s.clock.minute = 17 * 60 + 30
	print("weather now: ", s.current_weather())
	await _shot("1_station_rain")
	# Pass some time: the how-long list now stays up (#89).
	s.clock.minute = 18 * 60
	s.home_life.request_pastime()
	await _shot("2_pass_time_list")
	main.choice_screen._pick(str(s.pastimes.options()[0]["id"]))
	await _shot("3_how_long")
	main.choice_screen.visible = false
	s.pastimes.active = {}
	# A bought book, read with C: the reading screen with its bars (#82, #90).
	var book: Dictionary = s.content.rows("ranger_books")[0]
	s.backpack.add(str(book["item"]), 1)
	s.home_life.read_book_item(str(book["item"]))
	main.choice_screen._pick("60")
	for i in 40:
		await process_frame
	await _shot("4_reading")
	quit(0)
