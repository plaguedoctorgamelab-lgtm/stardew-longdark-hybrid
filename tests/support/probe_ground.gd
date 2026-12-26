extends SceneTree
## Lab probe for tracker #164: the ground along the Old Fire Road in the
## report's save, one char a tile (# solid, O obstacle, @ the ranger, * a
## deadfall to clear).
## Run: godot --headless --path . -s tests/support/probe_ground.gd


func _initialize() -> void:
	create_timer(240.0).timeout.connect(func() -> void: quit(2))
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tracker_data/reports/164.json"))
	var s := TestCase.new_session()
	s.from_dict(rep["save"])
	var firsts := {}
	for p: Array in s.world.meta["trail_job_points"]["fire_road_first"]:
		firsts[Vector2i(int(p[0]), int(p[1]))] = true
	var key := {}
	for y in range(1206, 1226):
		var line := ""
		for x in range(0, 60):
			var t := Vector2i(x, y)
			var g := s.world.ground_at(t)
			if not key.has(g):
				key[g] = "abcdefghijklmnop"[key.size()]
			var c: String = key[g]
			if s.world.is_solid(t):
				c = "#" if s.world.object_at(t) == "" else "T"
			if not s.land.obstacle_at(t).is_empty():
				c = "O"
			if firsts.has(t) or firsts.has(t + Vector2i(0, 1)):
				c = "*"
			if t == Vector2i(28, 1219):
				c = "@"
			line += c
		print("%4d " % y, line)
	print(key)
	var j: Dictionary = s.jobs.def("rg_fire_road")
	for i in (j["steps"] as Array).size():
		print("  card ", j["steps"][i]["kind"], ": ", s.jobs.step_checks.check("rg_fire_road", i))
	quit(0)
