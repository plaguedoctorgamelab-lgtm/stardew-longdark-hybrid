extends SceneTree
## Phase 6b, the far bank's sites: one picture for each site built so far,
## and the new pieces at old sites. Saved to user://screenshots/s6b_*. Not
## part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_6b.gd -- [wave]

var main: Node


func _initialize() -> void:
	create_timer(400.0).timeout.connect(func() -> void: quit(2))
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
	var path := "user://screenshots/s6b_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _season(s: GameSession, season: int, day: int) -> void:
	s.clock.season = season
	s.clock.day = day
	s._apply_seasons()
	main.world_view.redraw_land()


func _at(s: GameSession, site: String, off: Vector2, minute: int) -> void:
	s.debug_far_site(site, "go")
	s.outdoor_pos = s.site_door(site) + off
	s.debug_set_time(minute)
	s.far.changed.emit()
	main._on_location_changed(s.location)


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_6b.json"
	s.debug_sites_open_start(4242)
	main._begin()
	s.recipes_new.clear()
	s.pet.choose("dog")
	s.pet.offered = true
	main.dialog.visible = false
	_season(s, 1, 5)
	s.debug_far_bank("bridge")
	# Wave 1: the Hollow Giant, mended, and inside.
	s.debug_repair_all("hollow_giant", true)
	_at(s, "hollow_giant", Vector2(0, 3), 11 * 60)
	await _shot("1_hollow_giant")
	s.enter_building("hollow_giant")
	main._on_location_changed(s.location)
	await _shot("2_hollow_giant_inside")
	s.leave_building()
	main._on_location_changed(s.location)
	# The Beaver Ponds, with their boardwalk and beavers.
	s.jobs.spots_done["beaver_boardwalk"] = true
	s.jobs.spots_changed.emit()
	_at(s, "beaver_ponds", Vector2(0, 2), 10 * 60)
	await _shot("3_beaver_ponds")
	# The new pieces: Kettle Pond's dock.
	s.jobs.spots_done["pond_dock"] = true
	s.jobs.unlocks["pond_dock"] = true
	s.jobs.spots_changed.emit()
	s.outdoor_pos = s.jobs.spot_pos("pond_dock") + Vector2(-2, 2)
	main._on_location_changed(s.location)
	await _shot("4_pond_dock")
	s.jobs.spots_done["outlook_telescope"] = true
	s.jobs.spots_changed.emit()
	s.outdoor_pos = s.jobs.spot_pos("outlook_telescope") + Vector2(-2, 1)
	await _shot("5_telescope")
	quit(0)
