extends SceneTree
## Lab probe for tracker #163: the station's trail network in a new game and
## in the report's save; where the save's network stops short.
## Run: godot --headless --path . -s tests/support/probe_blind_trail.gd


func _initialize() -> void:
	create_timer(240.0).timeout.connect(func() -> void: quit(2))
	var fresh := TestCase.new_session()
	var hf: Dictionary = fresh.sites._trail_reach_from(Vector2i(fresh.door_front("ranger_station")))
	print("fresh: tiles ", hf.size(), " blind reached ", fresh.sites.site_reached("bird_blind"), " gap ", fresh.sites.trail_gap("bird_blind"))
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tracker_data/reports/163.json"))
	var s := TestCase.new_session()
	s.from_dict(rep["save"])
	var hs: Dictionary = s.sites._trail_reach_from(Vector2i(s.door_front("ranger_station")))
	print("save: tiles ", hs.size())
	# Tiles the new game's network has and the save's lacks, next to the save's network: the breaks.
	var breaks := {}
	for t: Vector2i in hf:
		if hs.has(t):
			continue
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if hs.has(t + d):
				breaks[t] = true
	for t: Vector2i in breaks:
		print("break ", t, " solid ", s.world.is_solid(t), " ground ", s.world.ground_at(t), " placed ", s.signs.placed.get(t, {}), " obstacle ", s.land.obstacle_at(t))
	quit(0)
