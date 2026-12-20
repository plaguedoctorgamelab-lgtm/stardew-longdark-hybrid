extends SceneTree
## Lab probe for tracker #163: a text map of the trails between the Old Cabin
## and the Meadow Bird Blind in a new game. H on the station's network, t trail
## not on it, ~ water, # solid, B the blind, P Kettle Pond. One char = 2x2 tiles.
## Run: godot --headless --path . -s tests/support/probe_trail_map.gd


func _initialize() -> void:
	var s := TestCase.new_session()
	var home: Dictionary = s.sites._trail_reach_from(Vector2i(s.door_front("ranger_station")))
	var grounds: Array = s.tuning.value("sites.reach_grounds")
	print("reach grounds ", grounds)
	for y in range(970, 1215, 3):
		var line := ""
		for x in range(330, 480, 2):
			var c := "."
			var t := Vector2i(x, y)
			for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2)]:
				var u := t + d
				var g := s.world.ground_at(u)
				if home.has(u):
					c = "H"
					break
				if grounds.has(g) and not s.world.is_solid(u):
					c = "t"
				elif c == "." and (g == "water" or g == "deep_water" or g == "shallows"):
					c = "~"
			if Vector2i(x, y).distance_to(Vector2i(437, 990)) < 2.5:
				c = "B"
			line += c
		print("%4d " % y, line)
	quit(0)
