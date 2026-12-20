extends SceneTree
## Lab probe for tracker #107-#128 (0.10.15 reports): loads Mark's saves and
## prints what the game sees. Not part of the automated tests. Run:
##   godot --headless --path . -s tests/support/probe_0117.gd


func _load(n: int) -> GameSession:
	var s := GameSession.new()
	s.save_path = "user://probe_0117.json"
	s.new_game(777)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_%d.json" % n))
	s.from_dict(d)
	return s


func _initialize() -> void:
	var s := _load(112)
	print("== 112 weathervane")
	print("active: ", s.jobs.is_active("lyle_weathervane"), " known: ", s.jobs.known.has("lyle_weathervane"))
	print("def steps: ", s.jobs.def("lyle_weathervane")["steps"])
	for i in 5:
		print(" step ", i, " ", s.jobs.check("lyle_weathervane", i))
	print("bev favor asks: ", s.talking._favor_asks("bev"))
	print("bev ask options: ", s.talking.ask_options("bev").map(func(o: Dictionary) -> String: return str(o["id"])))
	print("bev menu: ", s.visit.talk_options("bev"))
	print("ASK: ", s.talking.ask("bev", "weathervane"))
	s.jobs.update(true)
	for i in 5:
		print(" after step ", i, " ", s.jobs.check("lyle_weathervane", i))
	print("pip favor asks after: ", s.talking._favor_asks("pip"))
	print("== 127 board")
	var s2 := _load(127)
	print("127 active: ", s2.jobs.is_active("lyle_weathervane"), " gus_chair ", s2.jobs.is_active("gus_chair"), " sol ", s2.jobs.is_active("sol_pond_sketch"))
	for k in ["gus_chair", "sol_pond_sketch"]:
		print(k, " steps ", s2.jobs.def(k)["steps"])
		for i in (s2.jobs.def(k)["steps"] as Array).size():
			print("  ", i, " ", s2.jobs.check(k, i))
	quit(0)
