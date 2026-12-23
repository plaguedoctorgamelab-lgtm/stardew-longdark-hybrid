extends SceneTree
## Talking and Favors, stages 1 to 3, for the build email. Saved to
## user://screenshots/stf_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_talk.gd

var main: Node
var s: GameSession


func _initialize() -> void:
	create_timer(240.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 10:
		await process_frame
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/stf_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _clear() -> void:
	main.dialog.visible = false
	main.choice_screen.visible = false
	s.pending_confirm = ""


func _run() -> void:
	for i in 5:
		await process_frame
	main.title_screen.visible = false
	s = main.session
	s.save_path = "user://screenshots/save_tf.json"
	s.debug.sites_open_start(7272)
	s.set_ranger_name("Robin")
	s.wellbeing.new_game("job")
	main._begin()
	s.pet.offered = true
	s.park.office.letters.clear()
	_clear()
	s.town_open = true
	s.talking.welcome.welcomed = false
	s.weather.today.assign(["clear", "clear", "clear"])
	while s.clock.weekday() != 1:
		s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.debug.set_time(10 * 60)
	# 1. The welcome: the mayor waiting by the town sign.
	s.visit.enter_town()
	await _shot("1_welcome")
	_clear()
	s.talking.after_talk()
	await _shot("2_introduction")
	_clear()
	s.talking.welcome.answer_name("lyle", "first")
	s.talking.welcome.intro = {"person": "lyle", "step": "answer"}
	s.talking.answer_question("lyle", "mostly")
	for r: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(r["id"])] = true
	s.town.place_everyone()
	# 3. The Who's Who on the People screen.
	main.social_screen.open() if main.social_screen.has_method("open") else null
	main.social_screen.visible = true
	main.social_screen.page = "whos_who"
	main.social_screen.refresh()
	await _shot("3_whos_who")
	main.social_screen.visible = false
	# 4. The town board, Take it or Leave it.
	s.favors.auto_take = false
	for i in 3:
		s.favors._stock_board(1)
	s.boards.read_town_note(0)
	await _shot("4_board_note")
	_clear()
	# 5. The talk menu, and asking Bev about the bridge for Wren's favor.
	s.jobs.add("wren_rumor_run", "board")
	s.town.friendship["bev"] = 300
	s.visit.enter_town_room("gifts")
	s.town.place_everyone()
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(5.5, 5.5)})
	s.talking._talk_to("bev")
	await _shot("5_talk_menu")
	_clear()
	s.answer_choice("talk:bev", "ask")
	await _shot("6_ask_about")
	_clear()
	s.answer_choice("ask:bev", "old_bridge")
	await _shot("7_bev_on_the_bridge")
	_clear()
	s.visit.leave_town_room()
	# 8. Dot's counter with a parcel waiting.
	s.jobs.add("lyle_parcel", "mail")
	s.visit.enter_town_room("town_hall")
	s.town.place_everyone()
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(3.5, 6.5)})
	s.place.turn(GameSession.FACING_UP)
	await _shot("8_dots_counter")
	_clear()
	s.visit.leave_town_room()
	# 9. The map with rumor circles.
	s.talking.town_news.add_circle("old_bridge", "agnes")
	s.visit.leave_town()
	main.map_screen.visible = true
	main.map_screen.refresh() if main.map_screen.has_method("refresh") else null
	await _shot("9_rumor_circles")
	main.map_screen.visible = false
	quit(0)
