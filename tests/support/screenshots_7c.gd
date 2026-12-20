extends SceneTree
## Phase 7c, the people: pictures for the build email, with no spoilers (no
## letters' or notes' words). Saved to user://screenshots/s7c_*.
## Run: godot --path . -s tests/support/screenshots_7c.gd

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
	var path := "user://screenshots/s7c_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _close_all() -> void:
	main.dialog.visible = false
	main.choice_screen.visible = false
	main.session.pending_confirm = ""
	main.hud.show_message("")


func _vig(s: GameSession, id: String, vig: String, touch: String, line: String) -> void:
	s.pastimes.active = {"id": id, "place": "town", "left": 60, "done": 0, "vignette": vig, "touch": touch, "drift": "town", "since": 0, "book": "", "day": s.clock.absolute_day()}
	main.vignette.open()
	for i in 20:
		main.vignette._move_bits(0.1)
	main.vignette._line.text = line
	main.vignette._line_time = 2.0
	main.vignette.set_process(false)
	main.vignette.queue_redraw()


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_7c.json"
	main.title_screen.visible = false
	s.debug.sites_open_start(7272)
	s.set_ranger_name("Robin")
	s.wellbeing.new_game("full")
	s.wellbeing.sign_in("full", 6, 1)
	main._begin()
	s.crafting.recipes_new.clear()
	s.pet.choose("cat")
	s.pet.offered = true
	for p: String in ["rosa", "wren", "agnes", "sol"]:
		s.town.met[p] = true
		s.debug.set_hearts(p, 4)
	s.park.letters.clear()
	_close_all()
	# 1. Something on the porch.
	s.people.porch.append({"person": "wren", "item": "muffin", "count": 1, "note": ""})
	s.location = ""
	s.outdoor_pos = s.door_front(Home.STATION) + Vector2(1, 2)
	s.debug.set_time(8 * 60)
	main._on_location_changed(s.location)
	_close_all()
	await _shot("1_something_on_the_porch")
	s.people.porch.clear()
	# 2. An invitation in the pass-time list, in town at supper time.
	s.people._add_invite("rosa", "supper", s.clock.absolute_day())
	s.town_open = true
	s.visit.enter_town()
	s.debug.set_time(18 * 60)
	main._on_location_changed(s.location)
	_close_all()
	s.home_life.request_pastime()
	await _shot("2_an_invitation")
	_close_all()
	# 3-6. The people's vignettes (the walk, the porch, the book club, the cat).
	_vig(s, "invite", "vig_walk_friend", "leaves", "Marge points out a woodpecker you'd have walked past.")
	await _shot("3_a_walk_with_a_friend")
	_vig(s, "have_friend_over", "vig_porch_two", "fireflies", "The fireflies come out one at a time.")
	await _shot("4_a_friend_on_the_porch")
	_vig(s, "book_club", "vig_book_club", "bunting", "Someone still hasn't finished the book.")
	await _shot("5_the_book_club")
	_vig(s, "read", "vig_cat_lap", "fire", "The cat purrs. The page can wait.")
	await _shot("6_reading_with_the_cat")
	s.pastimes.active = {}
	main.vignette.visible = false
	main.vignette.set_process(true)
	# 7. The season page.
	s.people.season_summary = {"best": "sit_while", "season": 0, "days_off": 3, "aim": "read", "aim_did": true}
	s.people.season_due = true
	s.clock.season = 1
	main.journal.open_page("season")
	await _shot("7_the_season_page")
	main.journal.visible = false
	s.people.season_due = false
	quit(0)
