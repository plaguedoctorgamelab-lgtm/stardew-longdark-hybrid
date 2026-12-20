extends SceneTree
## Phase 7a, A full life: a picture of each new thing for the build email.
## Saved to user://screenshots/s7a_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_7a.gd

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
	var path := "user://screenshots/s7a_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _close_all() -> void:
	main.dialog.visible = false
	main.session.pending_confirm = ""
	main.hud.show_message("")


## A day lived and slept, as the tests do it.
func _live(s: GameSession, meals: int, steps: int, contacts: Array, bed: int, nature: float = 0.0) -> void:
	var slots := ["breakfast", "lunch", "supper"]
	for i in meals:
		s.wellbeing.today["meals"][slots[i]] = true
	s.wellbeing.today["steps"] = steps
	s.wellbeing.today["nature"] = nature
	s.wellbeing.today["nature_place"] = "Lantern Meadows" if nature > 0 else ""
	for p: String in contacts:
		s.wellbeing.on_contact(p)
	s.clock.set_minute(bed)
	s.wellbeing.on_sleep("own")
	s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_7a.json"
	# 1. The sign-in sheet's three new lines.
	main.title_screen.visible = false
	s.new_game(7070)
	main.sign_in.open()
	main.sign_in.line.text = "Robin"
	await _shot("1_sign_in")
	main.sign_in.visible = false
	s.debug.sites_open_start(7070)
	s.set_ranger_name("Robin")
	s.wellbeing.new_game("full")
	s.wellbeing.sign_in("full", 6, 1)
	main._begin()
	s.crafting.recipes_new.clear()
	s.pet.choose("dog")
	s.pet.offered = true
	_close_all()
	# A first week: good days, then a few long ones.
	for i in 4:
		_live(s, 3, 20, ["wren"] if i % 2 == 0 else ["rosa"], 1320, 60.0)
	for i in 2:
		_live(s, 1, 25, [], 1500)
	s.wellbeing.weekly_due = false
	# 2. The face beside the clock, outdoors by the station.
	s.location = ""
	s.outdoor_pos = s.door_front(Home.STATION) + Vector2(2, 2)
	s.debug.set_time(9 * 60)
	main._on_location_changed(s.location)
	_close_all()
	await _shot("2_face_by_the_clock")
	# 3. How I'm doing.
	main.journal.open_checkin()
	await _shot("3_check_in")
	main.journal.visible = false
	# 4. The weekly page: week two's Monday (the week just gone looked back on).
	_close_all()
	main.journal.open_weekly()
	await _shot("4_weekly_page")
	main.journal.close()
	# 5. The day off: the clipboard stamped.
	s.wellbeing.debug_day_off_today(true)
	_close_all()
	main.clipboard.open()
	await _shot("5_day_off_clipboard")
	main.clipboard.close()
	# 6. The Closed today sign by the gate, and turning back at home's edge.
	s.outdoor_pos = s.visit.gate_front() + Vector2(2, -1)
	main._on_location_changed(s.location)
	_close_all()
	await _shot("6_closed_today")
	s.outdoor_pos = s.door_front(Home.STATION) + Vector2(s.wellbeing.w("home_radius_tiles") - 0.3, 0)
	s.move(Vector2.RIGHT, 0.5)
	await _shot("7_turned_back")
	# 8. A low face, for the five expressions.
	for th: String in ["body", "mind", "heart"]:
		s.wellbeing.debug_set_thread(th, -0.6)
	s.wellbeing.debug_day_off_today(false)
	s.outdoor_pos = s.door_front(Home.STATION) + Vector2(2, 2)
	_close_all()
	main.journal.open_checkin()
	await _shot("8_check_in_low")
	quit(0)
