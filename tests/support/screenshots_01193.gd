extends SceneTree
## 0.11.93: the railway, and the fixes beside it.
## APPDATA=<empty folder> godot --path . -s tests/support/screenshots_01193.gd


func _initialize() -> void:
	_run.call_deferred()


func _shot(n: String, wait: int = 40) -> void:
	for i in wait:
		await process_frame
	root.get_texture().get_image().save_png("user://screenshots/%s.png" % n)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	main.session.new_game()
	main._begin()
	for i in 20:
		await process_frame
	var s: GameSession = main.session
	s.first.skip_greeting()
	s.visit.leave_town()
	s.jobs.unpin_all() if s.jobs.has_method("unpin_all") else null
	for id: String in ["hollowpine_woods", "northern_line", "skull_lake_north"]:
		s.regions.opened[id] = 0
	for sp: String in ["fire_road_gate", "halt_railcar", "trestle_deck"]:
		s.jobs.spots_done[sp] = true
	s.debug.repair_all("hollowpine_halt", true)
	s.debug.repair_all("hemlock_siding", true)
	s.jobs.refresh_spots()
	s.jobs.mark_dirty()
	for t: Array in [["halt", 305.0, false], ["gate", 466.0, false], ["level", 610.0, true], ["bridge", 858.0, true], ["curve", 939.0, true], ["long_curve", 975.0, true], ["crossing", 1003.0, true], ["siding", 1092.0, false], ["end", 1443.0, false]]:
		main.hud.feed.shown.clear()
		main.hud.feed.waiting.clear()
		s.place.ride("")
		s.vehicles.railcar_pos = s.vehicles.on_the_rails(float(t[1]))
		TestCase.put(s, s.vehicles.railcar_pos)
		s.vehicles.board("railcar")
		if t[2]:
			Input.action_press("move_right")
			await _shot(str(t[0]), 60)
			Input.action_release("move_right")
		else:
			await _shot(str(t[0]))
	s.place.ride("")
	TestCase.put(s, s.world.landmark_pos("hollow_giant") + Vector2(0, 3))
	await _shot("tree")
	TestCase.put(s, Vector2(10.5, 1443.5))
	s.clock.set_date(9, 0, 1)
	s.wellbeing.mode = "full"
	s.wellbeing.off_day = s.clock.absolute_day()
	s.park.office.staff.append({"person": "pearl", "role": "custodian", "assigned": [], "off": false, "from": 0})
	s.park.office.staff.append({"person": "hank", "role": "custodian", "assigned": [], "off": false, "from": 0})
	await _shot("arch")
	for r: Dictionary in s.content.rows("landmarks"):
		s.map.mark_landmark(str(r["id"]))
	main.map_screen.open()
	await _shot("map_open")
	for z in 3:
		main.map_screen.zoom_index = z
		main.map_screen._layout()
		await _shot("map_%d" % z, 5)
	quit()
