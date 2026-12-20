extends SceneTree
## 0.10.27 screenshots: the Dialog Rework. Their line in the talk box, the
## row under it, Ask about's three lines, a reply's two answers, the gift
## icon, a call balloon, a wave answer and overheard chatter, Got a minute?
## fading into the scene. Saved to user://screenshots/s_dr_*.
## Run: godot --path . -s tests/support/screenshots_dr.gd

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
	var path := "user://screenshots/s_dr_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _quiet() -> void:
	main.session.jobs.cards.clear()
	main.dialog.visible = false
	main.choice_screen.visible = false
	main.quiet_card.visible = false
	main.job_card.visible = false
	main.hud._put_message("")


func _stand(s: GameSession, p: String, at: Vector2) -> void:
	s.town.people[p]["pos"] = at
	s.town.people[p]["path"] = []
	s.town.people[p]["goal"] = "square_green"
	s.meet.waits[p] = s.meet.now() + 600


func _empty_hand(s: GameSession) -> void:
	for i in s.backpack.size():
		if s.backpack.item_at(i) == "":
			s.selected_slot = i
			return


## Reads the talk box's line (finished typing), as a press would.
func _read() -> void:
	main._typing = -1.0
	main.dialog_label.visible_characters = -1
	main._close_dialog(true)


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.new_game(4343)
	s.save_path = "user://screenshots/park_unnamed_dr.json"
	s.set_ranger_name("Eve")
	s.weather.today.assign(["clear", "clear", "clear"])
	s.debug.force_weather("clear")
	s.debug.set_time(10 * 60)
	main._begin()
	_quiet()
	s.town_open = true
	s.meet.welcomed = true
	s.meet.whos_who = true
	for r: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(r["id"])] = true
	s.visit.enter_town()
	_quiet()
	var here: Vector2 = s.town.people["bev"]["pos"] + Vector2(-1.2, 0)
	s.town_pos = here
	main._on_location_changed(s.location)
	_stand(s, "bev", here + Vector2(1.2, 0))
	_empty_hand(s)
	s.meet._since_arrival = -9999.0
	# 1. Bev speaks first: one line in the box.
	s.visit._talk_to("bev")
	await create_timer(0.3).timeout
	await _shot("1_line_typing")
	main._typing = -1.0
	main.dialog_label.visible_characters = -1
	await _shot("2_line")
	while main.dialog.visible:
		_read()
		await process_frame
	await _shot("3_row")
	# 4. Ask about: three lines.
	main.choice_screen._pick("ask")
	await _shot("4_ask_about")
	main.choice_screen._pick("q_odd")
	await _shot("5_answer")
	while main.dialog.visible:
		_read()
		await process_frame
	await _shot("6_row_again")
	main.choice_screen.close()
	_quiet()
	# 7. A reply: two answers, the light one highlighted.
	s.convo.begin("wren")
	s.visit._pending_reply = {"speaker": "wren", "replies": s.content.row("dialogue", "tf_chat_wren_0")["replies"]}
	s.convo.last_line = "Big day out there?"
	s.visit.after_talk()
	await _shot("7_reply")
	main.choice_screen.close()
	_quiet()
	# 8. Holding a gift near Rosa: the parcel over her head.
	_stand(s, "rosa", here + Vector2(-1.2, 0.2))
	s.town.people["bev"]["pos"] = here + Vector2(8, 3)
	var gift := ""
	for it: String in s.town.taste_list("rosa", "love"):
		if s.content.has("items", it):
			gift = it
			break
	s.backpack.add(gift, 1)
	for i in s.backpack.size():
		if s.backpack.item_at(i) == gift:
			s.selected_slot = i
	await _shot("8_gift_icon")
	s.visit._talk_to("rosa")
	main._typing = -1.0
	main.dialog_label.visible_characters = -1
	await _shot("9_gift_reaction")
	while main.dialog.visible:
		_read()
		await process_frame
	_quiet()
	_empty_hand(s)
	# 10. Balloons: a call, a wave answer, overheard chatter.
	_stand(s, "pip", here + Vector2(2.5, -1.5))
	s.convo.balloon("pip", "Eve! Over here!", true)
	_stand(s, "marge", here + Vector2(-4, 2))
	s.convo.balloon("marge", s.convo.balloon_line("marge", "wave"))
	await _shot("10_balloons")
	s.convo.balloons.clear()
	var r: Dictionary = s.content.row("overheard_chatter", "oc_sol_lyle_1")
	_stand(s, "sol", here + Vector2(3, 1))
	_stand(s, "lyle", here + Vector2(4.5, 1))
	s.convo.balloon("sol", str(r["lines"][0][1]))
	await create_timer(1.0).timeout
	s.convo.balloon("lyle", str(r["lines"][1][1]))
	await _shot("11_chatter")
	s.convo.balloons.clear()
	# 12. Got a minute? fades into the scene.
	s.wellbeing.mode = "full"
	s.wellbeing.off_day = s.clock.absolute_day()
	s.convo.begin("sol")
	s.visit.answer_row("sol", "spend")
	await create_timer(0.25).timeout
	await _shot("12_fading_in")
	main._typing = -1.0
	main.dialog_label.visible_characters = -1
	await _shot("13_spend_line")
	while main.dialog.visible:
		_read()
		await process_frame
	await _shot("14_two_responses")
	quit(0)
