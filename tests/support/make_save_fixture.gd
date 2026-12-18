extends SceneTree
## Makes tests/fixtures/saves/v<N>.json: a save made by the Player Bot, which
## plays a new game (seed 2026) to the end of First Days, as a player would.
## Run again only when the save version changes (D5); the test file
## tests/test_save_round_trip.gd loads it every run.
## Run: godot --headless --path . -s tests/support/make_save_fixture.gd


func _initialize() -> void:
	var g := GoldenPath.new(2026, "steady")
	g.run(1)
	if not g.goal_day.has("first_days"):
		push_error("the bot did not finish First Days")
		quit(1)
		return
	var path := "res://tests/fixtures/saves/v%d.json" % SaveSystem.VERSION
	if not SaveSystem.write(ProjectSettings.globalize_path(path), g.s.to_dict()):
		push_error("could not write " + path)
		quit(1)
		return
	print("wrote %s (day %d, %s)" % [path, g.s.clock.absolute_day() + 1, g.s.clock.time_text()])
	quit(0)
