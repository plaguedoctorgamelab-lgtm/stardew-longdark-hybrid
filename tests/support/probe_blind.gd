extends SceneTree
## Lab probe for tracker #163 (the Meadow Bird Blind won't declare open):
## loads the report's save, prints every opening step, then presses X (the
## game's own interact) from the report's tile and around the hide.
## Run: godot --headless --path . -s tests/support/probe_blind.gd

var said: Array = []


func _initialize() -> void:
	create_timer(240.0).timeout.connect(func() -> void: quit(2))
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tracker_data/reports/163.json"))
	print("loading")
	var s := TestCase.new_session()
	print("new session")
	s.from_dict(rep["save"])
	print("loaded")
	print("gap: ", s.sites.trail_gap("bird_blind"))
	s.message.connect(func(m: String) -> void: said.append("msg: " + m))
	s.note_read.connect(func(m: String) -> void: said.append("note: " + m.left(60)))
	s.confirm_requested.connect(func(k: String, _m: String) -> void: said.append("CONFIRM " + k))
	s.jobs.update(true)
	print("job known: ", s.jobs.known.get("open_bird_blind"))
	var j: Dictionary = s.jobs.def("open_bird_blind")
	for i in (j["steps"] as Array).size():
		print("  card ", j["steps"][i]["kind"], ": ", s.jobs.step_checks.check("open_bird_blind", i))
	print("site_ready: ", s.sites.site_ready("bird_blind"), "  open: ", s.sites.sites_open.has("bird_blind"))
	for st: String in ["find", "map", "reach", "repair", "sign", "settle"]:
		print("  site step ", st, ": ", s.sites.site_step_done("bird_blind", st))
	print("bird_log ", s.far.fact("bird_log"), " full ", s.far.fact("bird_log_full"), " pending '", s.pending_confirm, "'")
	print("report pos ", rep.get("pos"), " tile ", rep.get("tile"), " facing ", rep.get("facing"))
	var reach := s.tuning.num("world.interact_reach_tiles")
	var c := s.sites.site_door("bird_blind")
	var t: Array = str(rep["tile"]).split(", ")
	for p: Vector2 in [Vector2(float(t[0]) + 0.5, float(t[1]) + 0.5), c + Vector2(0, 1), c + Vector2(2, 0), c + Vector2(0, -1)]:
		said.clear()
		s.pending_confirm = ""
		TestCase.put(s, p)
		var b := s.hands.bare_site_in_reach(reach)
		s.hands.interact()
		print("X at ", p, " bare=", b, ": ", said)
	quit(0)
