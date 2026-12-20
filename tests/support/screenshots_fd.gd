extends SceneTree
## 0.10.25 screenshots: First Days. The first job pinned, the faint path and
## the downed pine, a cut, the wood box filling, the carving card, the sign
## up, the storm mess and the resume card. The sealed night one is shot to
## user://screenshots/sealed/ (lab only). Saved to user://screenshots/s_fd_*.
## Run: godot --path . -s tests/support/screenshots_fd.gd

var main: Node


func _initialize() -> void:
	create_timer(300.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String, sealed: bool = false) -> void:
	for i in 8:
		await process_frame
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	var dir := "user://screenshots/sealed" if sealed else "user://screenshots"
	DirAccess.make_dir_recursive_absolute(dir)
	var path := "%s/s_fd_%s.png" % [dir, name]
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _quiet() -> void:
	main.session.jobs.cards.clear()
	main.dialog.visible = false
	main.quiet_card.visible = false
	main.job_card.visible = false
	main.hud._put_message("")


func _outdoors(s: GameSession, at: Vector2) -> void:
	s.location = ""
	s.outdoor_pos = at
	main._on_location_changed("")


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	for f in DirAccess.get_files_at("user://screenshots/"):
		if f.begins_with("park_"):
			DirAccess.remove_absolute("user://screenshots/" + f)
	s.new_game(4242)
	s.save_path = "user://screenshots/park_unnamed_fd.json"
	s.set_ranger_name("Eve")
	s.weather.today.assign(["clear", "clear", "clear"])
	s.debug.force_weather("clear")
	s.debug.set_time(8 * 60)
	main._begin()
	_quiet()
	# 1. Day 1: one job, pinned, by the station door.
	_outdoors(s, s.door_front("ranger_station") + Vector2(2, 1))
	main.hud._put_message(s.content.text("fd_hint_fd_firewood"))
	await _shot("1_first_job")
	# 2. The faint path out east, and the downed pine.
	(s.structures.chests["ranger_station"] as Inventory).remove("axe", 1)
	s.backpack.add("axe")
	s.jobs.update(true)
	_quiet()
	_outdoors(s, s.jobs.spot_pos(FirstDays.PINE) + Vector2(-9, 1.5))
	await _shot("2_path_and_pine")
	# 3. Two cuts in, sawdust flying.
	_outdoors(s, s.jobs.spot_pos(FirstDays.PINE) + Vector2(-3, 1.5))
	s.jobs.work_spot(FirstDays.PINE)
	s.jobs.work_spot(FirstDays.PINE)
	await _shot("3_two_cuts")
	s.jobs.work_spot(FirstDays.PINE)
	s.jobs.work_spot(FirstDays.PINE)
	await _shot("4_root_plate")
	# 5. The wood box heaped, inside the station.
	var n := s.backpack.count("firewood")
	s.backpack.remove("firewood", n)
	(s.structures.chests[FirstDays.WOOD_STORE] as Inventory).add("firewood", n)
	s.jobs.update(true)
	_quiet()
	s.location = Home.STATION
	s.interior_pos = Vector2(4.5, 9.6)
	main._on_location_changed(Home.STATION)
	await _shot("5_wood_box")
	# 6. The carving card.
	_quiet()
	s.crafting.craft("carve_park_sign")
	await _shot("6_carving_card")
	main.naming_card._edit.text = "Pine Hollow"
	main.naming_card._carve()
	_quiet()
	# 7. The sign up beside the station path.
	_outdoors(s, s.jobs.spot_pos(FirstDays.SIGN_SPOT) + Vector2(0, 1.2))
	s.facing = GameSession.FACING_UP
	s.selected_slot = s.backpack.to_array().map(func(e: Dictionary) -> String: return str(e.get("item", ""))).find("park_sign")
	s.signs.begin_place()
	s.jobs.update(true)
	await process_frame
	_quiet()
	_outdoors(s, s.jobs.spot_pos(FirstDays.SIGN_SPOT) + Vector2(1.5, 2.5))
	await _shot("7_sign_up")
	# 8. The storm mess round the station yard.
	_quiet()
	_outdoors(s, Vector2(22.5, 1441.5))
	await _shot("8_storm_mess")
	# 9. The clipboard says it can wait.
	main.open_tab("jobs")
	await _shot("9_can_wait")
	main.clipboard.close()
	# 10. Saved and resumed: the resume card.
	s.save_game()
	main._show_resume_card()
	await _shot("10_resume_card")
	_quiet()
	# Sealed (lab only): night one and the morning after.
	main.night_screen.open()
	await create_timer(7.0).timeout
	await _shot("night_one", true)
	main.night_screen.visible = false
	s.first.night_seen = true
	main.world_view.refresh_park_sign()
	_outdoors(s, s.jobs.spot_pos(FirstDays.SIGN_SPOT) + Vector2(1.5, 2.5))
	await _shot("morning_sign", true)
	s.first.read_sign()
	await _shot("moss_close_up", true)
	quit(0)
