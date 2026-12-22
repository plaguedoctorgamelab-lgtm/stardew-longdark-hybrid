extends SceneTree
## Lab probe for tracker #144 (Bev speaking in Hester's flat): loads a
## report's save and prints who the game puts in a town room, minute by
## minute. Not part of the automated tests.
## Run: godot --headless --path . -s tests/support/probe_room_people.gd -- <report> <room>

var main: Node


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var report := args[0] if args.size() > 0 else "144"
	var room := args[1] if args.size() > 1 else "hester_flat"
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://probe_room.json"
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tracker_data/reports/%s.json" % report))
	s.set_ranger_name("Robin")
	main._begin()
	main.dialog.visible = false
	s.from_dict(rep["save"])
	s.message.connect(func(t: String) -> void: print("MSG  ", t))
	s.townsperson_spoke.connect(func(t: Dictionary) -> void: print("SAYS ", t.get("person", ""), ": ", t.get("text", "")))
	s.choice_requested.connect(func(k: String, t: String, o: Array) -> void: print("ROW  ", k))
	print("clock ", s.clock.time_text(), " in_town ", s.place.in_town(), " inside ", s.place.town_room())
	if not s.place.in_town():
		s.visit.enter_town()
	s.visit.enter_town_room(room)
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(rep["pos"][0], rep["pos"][1])})
	for step in 12:
		for i in 60:
			await process_frame
		var here := s.shops.people_in(room)
		var bev: Dictionary = s.town.people.get("bev", {})
		print(s.clock.time_text(), " people_in: ", here, "  near: '", s.town.person_near(s.place.pos(), s.tuning.num("town.room_talk_reach_tiles"), room), "'  bev goal=", bev.get("goal", ""), " path=", (bev.get("path", []) as Array).size())
	quit(0)
