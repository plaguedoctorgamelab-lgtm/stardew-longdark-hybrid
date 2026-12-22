extends SceneTree
## Lab probe for tracker #160 (the badger stone at the gate): loads the report's
## save, walks into Gifts & Notions and asks Bev what she wants.
## Run: godot --headless --path . -s tests/support/probe_badger.gd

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
	s.save_path = "user://probe_badger.json"
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tracker_data/reports/160.json"))
	s.set_ranger_name("Robin")
	main._begin()
	main.dialog.visible = false
	s.from_dict(rep["save"])
	s.debug.set_time(11 * 60 + 30)
	s.message.connect(func(t: String) -> void: print("MSG  ", t))
	s.choice_requested.connect(func(k: String, t: String, o: Array) -> void: print("ROW  ", k, " | ", t, " | ", o))
	s.townsperson_spoke.connect(func(t: Dictionary) -> void: print("SAYS ", t.get("text", "")))
	var st: Vector2 = s.creatures.stone()
	print("stone: ", st, " ranger: ", s.place.park_pos(), " stage: ", s.creatures.current("troll_badgers"))
	for t in s.park.litter.keys():
		if Vector2(t).distance_to(st) < 6: print("litter ", t)
	for t in s.ground.piles.keys():
		if Vector2(t).distance_to(st) < 6: print("pile ", t)
	# walk a line past the stone and press X at each step
	for dx in range(-4, 5):
		TestCase.put(s, st + Vector2(dx * 0.5, 1.0))
		print("at ", s.place.park_pos(), " stone hit: ", s.creatures.in_reach(s.place.park_pos(), s.tuning.num("world.interact_reach_tiles")), " pickup: ", s.park_work.pickup_in_reach(), " hint: ", s.guide.x_hint())
	quit(0)
