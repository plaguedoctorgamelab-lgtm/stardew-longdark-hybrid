extends SceneTree
## Town Engine screenshots: a plan a storm moved, brought to the ranger;
## the invite menu offering only days that work; "Anything else?" after one
## thing; the Why? view. Saved to user://screenshots/s_te_*.
## Run: godot --path . -s tests/support/screenshots_te.gd

var main: Node


func _initialize() -> void:
	create_timer(300.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 8:
		await process_frame
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s_te_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _hide_all() -> void:
	main.dialog.visible = false
	main.choice_screen.visible = false
	main.shop_sheet.visible = false
	main.make_sheet.visible = false
	if main.get("inventory_screen") != null:
		main.inventory_screen.visible = false


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_te.json"
	s.set_ranger_name("Eve")
	main._begin()
	_hide_all()
	s.clock.season = 1
	s.clock.day = 2  # a Tuesday
	s.weather.today.assign(["clear", "clear", "clear"])
	if s.park.week.is_empty():
		s.park._reset_week()
	if s.crafting.recipes_known.is_empty():
		s.crafting._reset_recipes()
	s.home.apply()
	if s.wellbeing.today.is_empty():
		s.wellbeing.today = s.wellbeing._fresh_today()
	s.meet.welcomed = true
	s.town_open = true
	for r: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(r["id"])] = true
		s.town.add_points(str(r["id"]), 600)
	s.clock.minute = 600
	s.visit.enter_town()
	s.town.place_everyone()
	# 1. A storm moves supper with Wren; she brings it to the ranger.
	s.ledger.book("wren", "supper", s.clock.absolute_day(), "casa_luna", 1110)
	s.weather.today.assign(["storm", "storm", "storm"])
	s.town.changed()
	s.ledger.recheck(true)
	s.town_pos = s.town.people["wren"]["pos"] + Vector2(0, 1.2)
	main._on_location_changed(s.location)
	s.visit._talk_to("wren")
	await _shot("1_plan_moved")
	s.visit.after_talk()
	await _shot("1b_plan_choice")
	s.answer_choice("move:wren", "yes")
	_hide_all()
	# 2. Inviting Gus: only days that work are offered.
	s.weather.today.assign(["clear", "clear", "clear"])
	s.town.changed()
	s.answer_choice("invite:gus", "coffee")
	await _shot("2_invite_days")
	_hide_all()
	# 3. One thing, then "Anything else?".
	s.ledger.enqueue("bev", [{"kind": "news", "text": "\"Did you hear? The pond's open again, Ranger!\""}, {"kind": "odd", "text": "\"And something funny about the old bridge...\""}])
	s.town_pos = s.town.people["bev"]["pos"] + Vector2(0, 1.2)
	main._on_location_changed(s.location)
	s.visit._chat("bev")
	await _shot("3_one_thing")
	s.visit.after_talk()
	await _shot("4_anything_else")
	_hide_all()
	# 5. The Why? view.
	s.note_read.emit(s.town.why_text(false))
	await _shot("5_why")
	quit(0)
