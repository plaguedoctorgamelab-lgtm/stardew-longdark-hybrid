extends SceneTree
## One Game Spec, part 6b: runs the real game, does each thing that has a
## sound, and records what comes out of the speakers. Prints each moment's
## loudest point and average in decibels, with the music off and on, and saves
## the Options screen. The lab can't hear; this shows a sound is there and how
## loud it is beside the music. Not an automated test.
## Run: godot --path . -s tests/support/listen_sounds.gd

var cap: AudioEffectCapture


func _initialize() -> void:
	create_timer(100.0).timeout.connect(func() -> void: quit(2))
	_run(load("res://scenes/main.tscn").instantiate())


func _level(what: String, seconds: float) -> void:
	cap.clear_buffer()
	var peak := 0.0
	var sum := 0.0
	var n := 0
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		await process_frame
		for v in cap.get_buffer(cap.get_frames_available()):
			peak = maxf(peak, maxf(absf(v.x), absf(v.y)))
			sum += (v.x * v.x + v.y * v.y) / 2.0
			n += 1
	print("LEVEL %-28s peak %6.1f  average %6.1f" % [what, linear_to_db(peak + 1e-6), linear_to_db(sqrt(sum / maxi(1, n)) + 1e-6)])


func _run(main: Node) -> void:
	root.add_child(main)
	for i in 5:
		await process_frame
	cap = AudioEffectCapture.new()
	cap.buffer_length = 1.0
	AudioServer.add_bus_effect(0, cap)
	var s: GameSession = main.session
	Settings.values["sound"] = 0.75
	Settings.values["music"] = 0.75
	await _level("title music", 3.0)
	s.save_path = "user://screenshots/save_listen.json"
	s.new_game()
	TestCase.old_opening(s)
	main._begin()
	s.town_open = true
	s.debug.set_time(660)
	s.debug.force_weather("clear")
	await create_timer(5.0).timeout
	print("LAYERS ", main.sounds.layers_playing(), " music ", main.music.current_file())
	await _level("music and birds", 3.0)
	Settings.values["music"] = 0.0
	await create_timer(0.5).timeout
	await _level("birds alone", 3.0)
	for id: String in s.content.ids("sounds"):
		var r := s.content.row("sounds", id)
		if str(r["when"]) != "layer":
			main.sounds.play(r)
			await _level(id, 0.9)
	for w: String in ["rain", "snow"]:
		s.debug.force_weather(w)
		await create_timer(5.0).timeout
		await _level(w, 2.0)
	s.debug.force_weather("clear")
	s.debug.set_time(1320)
	await create_timer(5.0).timeout
	await _level("night", 2.0)
	s.debug.set_time(660)
	TestCase.put(s, {"map": Place.TOWN, "pos": Vector2(35, 33)})
	await create_timer(5.0).timeout
	print("LAYERS ", main.sounds.layers_playing())
	await _level("street", 2.0)
	Settings.values["sound"] = 0.0
	await create_timer(1.0).timeout
	await _level("sound off, music off", 1.0)
	Settings.values["sound"] = 0.75
	Settings.values["music"] = 0.75
	main.pause_menu.open_options()
	for i in 5:
		await process_frame
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://screenshots/listen_options.png")
	main.pause_menu.close_options()
	main.town_view.visible = true
	quit()
