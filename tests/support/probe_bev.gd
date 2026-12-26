extends SceneTree
## Lab probe for tracker #161 (Bev won't take the stones): loads the report's
## save, walks into Gifts & Notions and asks Bev what she wants.
## Run: godot --headless --path . -s tests/support/probe_bev.gd

var main: Node
var s: GameSession


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	await _frames(5)
	s = main.session
	s.save_path = "user://probe_bev.json"
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tracker_data/reports/161.json"))
	s.set_ranger_name("Robin")
	main._begin()
	main.dialog.visible = false
	s.from_dict(rep["save"])
	s.debug.set_time(11 * 60 + 30)
	s.message.connect(func(t: String) -> void: print("MSG  ", t))
	s.choice_requested.connect(func(k: String, t: String, o: Array) -> void: print("ROW  ", k, " | ", t, " | ", o))
	s.townsperson_spoke.connect(func(t: Dictionary) -> void: print("SAYS ", t.get("text", "")))
	print("active: ", s.jobs.is_active("bev_window"), " check: ", s.jobs.step_checks.check("bev_window", 0))
	print("wants: ", s.jobs.pages.wants("bev", "stones"), " count: ", s.backpack.count("stones"))
	print("gift options: ", s.talking.gift_options("bev"))
	s.visit.enter_town()
	s.visit.enter_town_room("gifts")
	await _frames(5)
	print("person in reach: ", s.visit.town_person_in_reach())
	s.talking._talk_to("bev")
	await _frames(5)
	var row: Array = s.convo.row("bev")
	print("row: ", row)
	s.talking.answer_talk("bev", str(row[0]["id"]))
	await _frames(5)
	print("done: ", s.jobs.is_done("bev_window"), " stones left: ", s.backpack.count("stones"))
	var sp := SpinBox.new()
	sp.max_value = 26
	root.add_child(sp)
	sp.get_line_edit().text = "12"
	sp.apply()
	print("spin applied: ", sp.value)
	quit(0)
