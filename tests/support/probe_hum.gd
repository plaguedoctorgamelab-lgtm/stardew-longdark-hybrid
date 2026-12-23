extends SceneTree
## Lab probe for tracker #156/#158: loads a report's save and presses X / C at
## spots, printing what the game says. Not part of the automated tests.
## Run: godot --headless --path . -s tests/support/probe_hum.gd -- <report>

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
	var args := OS.get_cmdline_user_args()
	var report := args[0] if args.size() > 0 else "156"
	await _frames(5)
	s = main.session
	s.save_path = "user://probe_hum.json"
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tracker_data/reports/%s.json" % report))
	s.set_ranger_name("Robin")
	main._begin()
	main.dialog.visible = false
	s.from_dict(rep["save"])
	s.message.connect(func(t: String) -> void: print("MSG  ", t))
	s.note_read.connect(func(t: String) -> void: print("NOTE ", t.left(200)))
	print("weather ", s.current_weather(), " phase ", s.wildlife.phase(), " humming ", s.regions.humming())
	print("pos ", s.place.park_pos(), " reach ", s.tuning.num("world.interact_reach_tiles"))
	for k in 5:
		print("stone ", k, " at ", s.regions._hum_pos("hum_stones", k), " d=", s.place.park_pos().distance_to(s.regions._hum_pos("hum_stones", k)))
	print("hint: ", main.has_method("x_hint"))
	print("--- X at report pos")
	s.hands.interact()
	await _frames(3)
	print("--- X beside each stone")
	for k in 5:
		var hp: Vector2 = s.regions._hum_pos("hum_stones", k)
		TestCase.put(s, hp + Vector2(0, 1.0))
		print("stone ", k, " at ", s.place.park_pos())
		s.hands.interact()
		await _frames(2)
	print("--- hammer beside stone 1 (by the post)")
	TestCase.put(s, s.regions._hum_pos("hum_stones", 1) + Vector2(0, 1.0))
	print("x hint: ", s.guide.x_hint())
	var slot := -1
	for i in s.backpack.size():
		if s.backpack.item_at(i) == "hammer":
			slot = i
	print("hammer slot ", slot)
	s.selected_slot = slot
	print("c hint: ", s.guide.use_hint())
	s.hands.use_item()
	await _frames(2)
	print("--- job cards")
	var dd := s.jobs.def("open_hollow_giant")
	print("def keys ", dd.keys(), " type ", dd.get("type"))
	print("has site ", s.content.has("sites", "hollow_giant"), " row ", s.content.row("sites", "hollow_giant"))
	print("strict ", s.regions.region_strict(Vector2(1007, 680)))
	for k: String in ["open_hollow_giant", "open_picnic_terraces", "piece_pond_dock", "fix_cart", "hester_delivery", "open_landing"]:
		print(k, " -> ", s.regions.region_name(s.regions.job_region(k)))
	print("--- terraces spots")
	for id in ["terrace_walls", "terrace_tables"]:
		print(id, " shown ", s.jobs.spot_shown(id), " open ", s.jobs.spot_open(id), " pos ", s.jobs.spot_pos(id), " sprite '", s.jobs.spot_sprite(id), "'")
	quit(0)
