extends SceneTree
## Tracker fixes 0.9.15: the cart, the landing. Saved to user://screenshots/s0915_*.
## Run: godot --path . -s tests/support/screenshots_0915.gd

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
	await create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s0915_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _run() -> void:
	for i in 5:
		await process_frame
	await _shot("0_title")
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_0915.json"
	s.debug.sites_open_start(4242)
	main._begin()
	s.crafting.recipes_new.clear()
	main.dialog.visible = false
	# #73: rain in the station's windows.
	s.debug.force_weather("rain")
	s.enter_building("ranger_station")
	main._on_location_changed(s.location)
	await _shot("4_window_rain")
	s.debug.force_weather("snow")
	await _shot("5_window_snow")
	s.leave_building()
	main._on_location_changed(s.location)
	# #72: the calendar with the mouse over Lantern Night.
	s.clock.season = 0
	main.social_screen.open("calendar")
	await process_frame
	var cal: Control = main.social_screen._cal
	main.social_screen._cal_hover = 20
	cal.queue_redraw()
	await _shot("6_calendar_hover")
	main.social_screen.close()
	s.debug.force_weather("clear")
	s.debug.far_bank("bridge")
	s.debug.far_site("logging_camp", "go")
	s.debug.open_site("logging_camp")
	s.jobs.update(true)
	s.outdoor_pos = s.jobs.spot_pos("cart_fix") + Vector2(-1, 2.5)
	s.debug.set_time(12 * 60)
	main._on_location_changed(s.location)
	await _shot("1_cart_broken")
	s.jobs.spots_done["cart_fix"] = true
	s.jobs.unlocks["cart"] = true
	s.jobs.spots_changed.emit()
	s.vehicles.update()
	await _shot("2_cart_fixed")
	s.debug.far_site("river_landing", "go")
	s.outdoor_pos = s.sites.site_pos("river_landing")
	main._on_location_changed(s.location)
	await _shot("3_landing")
	quit(0)
