extends SceneTree
## Lab probe for tracker #164: the ground where the Old Fire Road meets the rock, in a new game.
## Run: godot --headless --path . -s tests/support/probe_rock.gd


func _initialize() -> void:
	var s := TestCase.new_session()
	for y in range(1211, 1221):
		var line := ""
		for x in range(22, 36):
			var t := Vector2i(x, y)
			line += "%s%s " % [s.world.ground_at(t).left(4), "#" if s.world.is_solid(t) else " "]
		print(y, " ", line)
	quit(0)
