extends SceneTree
## Starts the real game in a window, sets up a few moments with the debug
## tools, and saves a picture of each to user://screenshots/. Used by the lab
## to check what the game looks like; not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots.gd

var main: Node


func _initialize() -> void:
	create_timer(240.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/%s.png" % name
	img.save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _run() -> void:
	await _frames(5)
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save.json"
	s.new_game(4242)
	main._begin()
	s.debug.force_weather("clear")
	s.debug.set_time(10 * 60)
	await _frames(10)
	await _shot("01_station_morning")
	s.debug.teleport("fork")
	main.world_view.reset_chunks()
	await _shot("02_fork")
	s.debug.teleport("cabin")
	main.world_view.reset_chunks()
	await _shot("03_cabin_broken")
	s.debug.set_time(21 * 60)
	s.selected_slot = 1
	await _shot("04_cabin_night_lantern")
	s.debug.set_time(12 * 60)
	s.debug.force_weather("fog")
	await _shot("05_fog")
	s.debug.force_weather("blizzard")
	await _shot("06_blizzard")
	for st in ["door", "walls", "roof", "window"]:
		s.debug.cabin_step(st, true)
	s.debug.force_weather("rain")
	await _shot("07_cabin_repaired_rain")
	s.enter_building("test_cabin")
	await _shot("08_cabin_inside")
	s.leave_building()
	s.debug.force_weather("clear")
	s.debug.teleport("outlook")
	main.world_view.reset_chunks()
	s.surveys.start_survey()
	s.pass_minutes(30)
	main.map_screen.open()
	await _shot("09_map_after_outlook_survey")
	main.map_screen.close()
	s.debug.teleport("station")
	main.world_view.reset_chunks()
	s.enter_building("ranger_station")
	await _shot("10_station_inside")
	s.hands.use_radio()
	await _shot("11_radio")
	main._close_dialog(false)
	# Added after the first play: note board, job list, map hint, camp, stumps.
	var layout: InteriorLayout = s.interiors["ranger_station"]
	var board := layout.furniture_rect(layout.find("note_board"))
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(board.position.x + 0.5, board.end.y + 0.5)})
	s.hands.interact()
	await _shot("12_note_board")
	main._close_dialog(false)
	main._show_dialog("jobs", s.content.text("job_list_title") + "\n\n" + "\n".join(s.job_lines()))
	await _shot("13_job_list")
	main._close_dialog(false)
	s.leave_building()
	s.debug.wipe_map()
	s.map.reveal_circle(s.door_front("ranger_station"), 20)
	main.map_screen.open()
	await _shot("14_map_cabin_hint")
	main.map_screen.close()
	s.debug.teleport("fork")
	main.world_view.reset_chunks()
	s.debug.add_item("axe")
	s.debug.add_item("bedroll")
	s.debug.add_item("firewood", 3)
	TestCase.put(s, s.place.park_pos() + Vector2(3, 3))
	for i in 3:
		s.place.turn(i % 4)
		s.land.chop()
	s.place.turn(GameSession.FACING_RIGHT)
	s.camping.make_camp()
	TestCase.put(s, s.place.park_pos() + Vector2(0, 1.2))
	s.debug.set_time(22 * 60)
	s.debug.force_weather("clear")
	s.selected_slot = 0
	await _shot("15_camp_at_night")
	# Phase 2a: ring two, the tower, signs and the bigger map.
	s.debug.set_time(11 * 60)
	for spot in ["pond", "tower", "bridge"]:
		s.debug.teleport(spot)
		main.world_view.reset_chunks()
		await _shot("2a_%s" % spot)
	s.debug.teleport("tower")
	for st: Dictionary in s.content.row("structures", "static_tower")["repair_steps"]:
		s.structures.debug_complete_step("static_tower", st["id"])
	main.world_view.reset_chunks()
	await _shot("2a_tower_repaired")
	s.enter_building("static_tower")
	await _shot("2a_tower_inside")
	s.surveys.start_survey()
	s.pass_minutes(30)
	s.leave_building()
	s.debug.teleport("fork")
	main.world_view.reset_chunks()
	var front := s.place.park_tile() + Vector2i(0, -2)
	s.debug.put_up(front, "trail_marker")
	s.debug.add_item("shovel")
	TestCase.put(s, s.place.park_pos() + Vector2(4, 4))
	s.place.turn(GameSession.FACING_RIGHT)
	s.land.dig()
	s.land.dig()
	await _shot("2a_marker_and_dug_trail")
	main.map_screen.open()
	main.map_screen.change_zoom(-2)
	await _shot("2a_map_zoomed_out")
	main.map_screen.close()
	s.debug.teleport("station")
	main.world_view.reset_chunks()
	s.enter_building("ranger_station")
	s.debug.add_item("planks", 6)
	s.debug.add_item("nails", 6)
	main.choice_screen.open_workbench()
	await _shot("2a_workbench")
	main.choice_screen.close()
	for it in ["saw", "shovel", "apple", "sandwich", "hot_soup", "firewood", "trail_sign", "trail_marker", "repair_kit", "roofing", "window_glass"]:
		s.debug.add_item(it, 1)
	main.inventory_screen.open(null, "")
	await _shot("3_backpack")
	main.inventory_screen.close()
	# Phase 2b: forage, ideas and crafting, the workbench with a magic slot,
	# cooking, the pack frame, a kit workbench, boardwalk, skills.
	s.backpack.clear()
	for it in ["lantern", "map", "compass", "bedroll"]:
		s.debug.add_item(it, 1)
	s.leave_building()
	s.debug.teleport("station")
	TestCase.put(s, s.place.park_pos() + Vector2(4, 3))
	s.debug.set_time(11 * 60)
	s.debug.force_weather("clear")
	s.clock.season = 0
	main.world_view.reset_chunks()
	var here := s.place.park_tile()
	var kinds := ["sticks", "stones", "reeds", "wild_onion", "fiddleheads", "wildflowers", "hazelnuts", "mushrooms"]
	for i in kinds.size():
		s.debug.spawn_forage(here + Vector2i(i * 2 - 7, -2), kinds[i])
	main.world_view.refresh_forage()
	await _shot("2b_forage")
	for it in [["reeds", 3], ["hazelnuts", 2], ["berries", 2], ["stones", 3], ["mushrooms", 2], ["wild_onion", 1]]:
		s.debug.add_item(it[0], it[1])
	main.choice_screen.open_station("anywhere")
	await _shot("2b_crafting")
	main.choice_screen.close()
	s.place.turn(GameSession.FACING_RIGHT)
	s.debug.add_item("firewood", 2)
	s.camping.make_camp()
	main.choice_screen.open_station("fire")
	await _shot("2b_cooking")
	main.choice_screen.close()
	s.debug.spawn_forage(here + Vector2i(-2, -3), "glowcap")
	s.debug.set_time(23 * 60)
	main.world_view.refresh_forage()
	await _shot("2b_glowcap_at_night")
	s.debug.set_time(11 * 60)
	s.forage.pick_forage(here + Vector2i(-2, -3))
	s.enter_building("ranger_station")
	s.backpack.clear()
	for it in ["lantern", "map", "compass", "bedroll"]:
		s.debug.add_item(it, 1)
	for it in [["firewood", 4], ["saw", 1], ["rope", 2], ["sticks", 4], ["pine_resin", 1], ["glowcap", 1], ["stones", 3]]:
		s.debug.add_item(it[0], it[1])
	main.choice_screen.open_workbench()
	await _shot("2b_workbench_slot")
	main.choice_screen.close()
	s.crafting.craft("pack_frame")
	main.inventory_screen.open(null, "")
	await _shot("2b_pack_frame")
	main.inventory_screen.close()
	s.debug.repair_all("test_cabin", true)
	s.debug.add_item("workbench_kit")
	s.enter_building("test_cabin")
	s.crafting.set_up_kit()
	await _shot("2b_cabin_workbench")
	s.debug.set_skill("foraging", 5)
	s.debug.set_skill("woodcraft", 3)
	s.rest.sleep()
	await _shot("2b_wake_up")
	main._close_dialog(true)
	await _shot("2b_specialty_choice")
	main.choice_screen.close()
	s.skills.choose_specialty("foraging", "gatherer")
	main._show_dialog("notice", s.content.text("ui_skills_title") + "

" + "
".join(s.skills.skill_lines()))
	await _shot("2b_skills")
	quit(0)
