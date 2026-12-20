extends SceneTree
## Phase 6c, the year: a picture of each new thing for the build emails.
## Saved to user://screenshots/s6c_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_6c.gd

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
	var path := "user://screenshots/s6c_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _close_all() -> void:
	main.dialog.visible = false
	main.session.pending_confirm = ""


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_6c.json"
	s.debug.sites_open_start(4242)
	main._begin()
	s.crafting.recipes_new.clear()
	s.pet.choose("dog")
	s.pet.offered = true
	_close_all()
	s.debug.far_bank("bridge")
	# 1. A journal page glinting in the Hollow Giant.
	s.debug.repair_all("hollow_giant", true)
	s.enter_building("hollow_giant")
	s.interior_pos = Vector2(5.5, 6.5)
	main._on_location_changed(s.location)
	await _shot("1_page_glint")
	s.leave_building()
	# 2. The landing under Nose Island.
	s.debug.year("pages")
	s.debug.far_site("nose_island", "go")
	s.year.cave()
	main._on_location_changed(s.location)
	_close_all()
	await _shot("2_landing")
	s.leave_building()
	main._on_location_changed(s.location)
	# 3. The Log's mysteries page.
	for c: String in ["radio", "tune", "logbook"]:
		s.year.clue("lighthouse", c)
	s.year.clue("signs", "clue_1")
	_close_all()
	main.book_screen.open("mysteries")
	await _shot("3_log_mysteries")
	main.book_screen.visible = false
	# 4. The signal lamp at Static Tower at night.
	s.year.lamp_placed = true
	s.year.answered_day = s.clock.absolute_day()
	s.outdoor_pos = s.year.lamp_pos() + Vector2(-1, 2)
	s.debug.set_time(23 * 60)
	s.far.changed.emit()
	main._on_location_changed(s.location)
	await _shot("4_signal_lamp")
	# 5. The review and status on the Log's park page.
	s.debug.year("status", 3)
	s.debug.year("review")
	_close_all()
	main.book_screen.open("park")
	await _shot("5_log_status_review")
	main.book_screen.visible = false
	# 6. Humdrum: the Saturday stall, the B&B and Ottoline.
	s.debug.year("status", 4)
	s.clock.season = 1
	s.clock.day = 6
	s.debug.set_time(10 * 60)
	s.visit.enter_town()
	s.town_pos = Vector2(22.5, 47.5)
	main._on_location_changed(s.location)
	await _shot("6_bnb")
	s.town_pos = Vector2(36.5, 36.0)
	await _shot("7_saturday_stall")
	s.visit.leave_town()
	# 8. The badges page.
	_close_all()
	main.book_screen.open("badges")
	await _shot("8_badges")
	main.book_screen.visible = false
	# 9. The heron on midsummer night.
	s.debug.year("midsummer")
	s.outdoor_pos = s.far.ledge_pos() + Vector2(-2, 2)
	s.far.changed.emit()
	main._on_location_changed(s.location)
	await _shot("9_heron")
	quit(0)
