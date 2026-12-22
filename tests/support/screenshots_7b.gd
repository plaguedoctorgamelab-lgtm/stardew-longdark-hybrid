extends SceneTree
## Phase 7b, the pleasures: a picture of each new thing for the build email.
## Saved to user://screenshots/s7b_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_7b.gd

var main: Node


func _initialize() -> void:
	create_timer(300.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	main.world_view.update_chunks(true)
	for i in 8:
		await process_frame
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s7b_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _close_all() -> void:
	main.dialog.visible = false
	main.choice_screen.visible = false
	main.session.pending_confirm = ""
	main.hud.show_message("")


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_7b.json"
	main.title_screen.visible = false
	s.debug.sites_open_start(7171)
	s.set_ranger_name("Robin")
	s.wellbeing.new_game("full")
	s.wellbeing.sign_in("full", 6, 1)
	main._begin()
	s.crafting.recipes_new.clear()
	s.pet.choose("dog")
	s.pet.offered = true
	_close_all()
	s.backpack.add("book_the_lighthouse_ledger", 1)
	s.backpack.add("sketchbook", 1)
	# 1. T at home: what can be done here.
	s.location = Home.STATION
	s.interior_pos = s.place.clear_spot(s.interiors[Home.STATION], (s.interiors[Home.STATION] as InteriorLayout).entry)
	main._on_location_changed(s.location)
	s.debug.set_time(19 * 60)
	_close_all()
	s.home_life.request_pastime()
	await _shot("1_pass_time_list")
	_close_all()
	# 2. Reading by the stove, with a line drifting up.
	s.pastimes.begin("read", 60)
	main.vignette.open()
	main.vignette._line.text = "The stove ticks as it cools."
	main.vignette._line_time = 2.0
	main.vignette.set_process(false)
	await _shot("2_reading_by_the_stove")
	s.pastimes.end(true)
	main.vignette.visible = false
	main.vignette.set_process(true)
	# 3. Stargazing at the outlook on a clear night.
	s.location = ""
	var oc: Array = s.world.meta["outlook_center"]
	s.outdoor_pos = Vector2(float(oc[0]), float(oc[1]))
	s.weather.today = ["clear", "clear", "clear"]
	s.debug.set_time(23 * 60)
	main._on_location_changed(s.location)
	_close_all()
	if s.pastimes.begin("stargaze", 60):
		main.vignette.open()
		main.vignette.set_process(false)
		main.vignette._t = 3.0
		main.vignette.queue_redraw()
		await _shot("3_stargazing")
		s.pastimes.end(true)
		main.vignette.visible = false
		main.vignette.set_process(true)
	# 4. The evening journal.
	s.pastimes.moment("talk", {"friend": "Wren"})
	s.pastimes.moment("view")
	s.pastimes.moment("job", {"job": "Get the Station Shipshape"})
	s.pastimes.entries.append({"day": s.clock.absolute_day() - 1, "lines": ["The lake was very still today.", "Ate supper with Wren."]})
	main.journal.open_evening()
	await _shot("4_evening_journal")
	main.journal.visible = false
	# 5. The handbook.
	main.journal.open_page("handbook")
	main.journal._hb_page = "low_day"
	main.journal.open_page("handbook")
	await _shot("5_handbook")
	main.journal.visible = false
	# 6. Snow and skating in winter.
	s.clock.season = 3
	s.pastimes.active = {"id": "skate", "place": "ice", "left": 60, "done": 0, "vignette": "vig_skate", "touch": "snow", "drift": "winter", "since": 0, "book": "", "day": s.clock.absolute_day()}
	main.vignette.open()
	for i in 40:
		main.vignette._move_bits(0.1)
	main.vignette.set_process(false)
	main.vignette.queue_redraw()
	await _shot("6_skating")
	s.pastimes.active = {}
	main.vignette.visible = false
	main.vignette.set_process(true)
	# 7. The slow morning.
	s.pastimes.active = {"id": "sit_while", "place": "porch", "left": 60, "done": 0, "vignette": "vig_slow_morning", "touch": "steam", "drift": "porch", "since": 0, "book": "", "day": s.clock.absolute_day()}
	main.vignette.open()
	for i in 30:
		main.vignette._move_bits(0.1)
	main.vignette._line.text = "Your dog has decided you need company today."
	main.vignette._line_time = 2.0
	main.vignette.set_process(false)
	main.vignette.queue_redraw()
	await _shot("7_slow_day")
	s.pastimes.active = {}
	main.vignette.visible = false
	quit(0)
