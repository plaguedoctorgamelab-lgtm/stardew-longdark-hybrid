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
	s.finds._apply_seasons()
	main.world_view.redraw_land()


func _at(s: GameSession, site: String, off: Vector2, minute: int) -> void:
	s.debug.far_site(site, "go")
	s.outdoor_pos = s.sites.site_door(site) + off
	s.debug.set_time(minute)
	s.far.changed.emit()
	main._on_location_changed(s.location)


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_6b.json"
	s.debug.sites_open_start(4242)
	main._begin()
	s.crafting.recipes_new.clear()
	s.pet.choose("dog")
	s.pet.offered = true
	main.dialog.visible = false
	_season(s, 1, 5)
	s.debug.far_bank("bridge")
	var args := OS.get_cmdline_user_args()
	var wave := int(args[0]) if not args.is_empty() else 1
	if wave == 2:
		await _wave2(s)
		quit(0)
		return
	if wave == 4:
		await _wave4(s)
		quit(0)
		return
	if wave == 3:
		await _wave3(s)
		quit(0)
		return
	# Wave 1: the Hollow Giant, mended, and inside.
	s.debug.repair_all("hollow_giant", true)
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


func _wave2(s: GameSession) -> void:
	_season(s, 1, 5)
	s.debug.repair_all("hemlock_tower", true)
	_at(s, "hemlock_tower", Vector2(0, 3), 11 * 60)
	await _shot("w2_1_hemlock_tower")
	s.debug.far_site("birch_point", "open")
	s.jobs.spots_done["birch_float"] = true
	s.jobs.spots_changed.emit()
	_at(s, "birch_point", Vector2(0, 1), 13 * 60)
	await _shot("w2_2_birch_point")
	s.clock.day = 5
	_at(s, "left_eye_island", Vector2(-2, 3), 7 * 60)
	await _shot("w2_3_left_eye_bears")
	_at(s, "upfalls", Vector2(1, 2), 23 * 60)
	await _shot("w2_4_upfalls_night")
	_at(s, "wisp_fen", Vector2(0, 2), int((s.tuning.value("light.sun.summer") as Array)[1]) + 15)
	await _shot("w2_5_wisp_fen_dusk")


func _wave3(s: GameSession) -> void:
	_season(s, 2, 9)
	_at(s, "sprite_market", Vector2(0, 3), 23 * 60)
	await _shot("w3_1_sprite_market_night")
	s.far.deal = "leftovers"
	_at(s, "raccoon_camp", Vector2(0, 4), int((s.tuning.value("light.sun.autumn") as Array)[1]) + 20)
	await _shot("w3_2_raccoon_camp")
	_at(s, "elf_post", Vector2(0, 2), int((s.tuning.value("light.sun.autumn") as Array)[1]) + 10)
	await _shot("w3_3_elf_post")
	_at(s, "ring_of_nine", Vector2(0, 5), 12 * 60)
	await _shot("w3_4_ring_of_nine")
	s.creatures.forced_aurora = s.clock.absolute_day()
	_at(s, "teeth", Vector2(0, 3), 23 * 60)
	await _shot("w3_5_teeth_aurora")


func _wave4(s: GameSession) -> void:
	_season(s, 3, 20)
	_at(s, "right_eye_island", Vector2(0, 5), 23 * 60)
	await _shot("w4_1_lighthouse_night")
	_at(s, "nose_island", Vector2(0, 3), 12 * 60)
	await _shot("w4_2_nose_cave")
	_at(s, "birch_point", Vector2(2, 0), 12 * 60)
	s.debug.far_site("birch_point", "open")
	s.far.changed.emit()
	await _shot("w4_3_birch_point_skating")
