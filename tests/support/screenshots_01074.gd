extends SceneTree
## 0.11.74: the cold lesson as it shows in the game.
## APPDATA=<empty folder> godot --path . -s tests/support/screenshots_01074.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	main.session.new_game()
	main._begin()
	for i in 20:
		await process_frame
	var s: GameSession = main.session
	main.hud.feed.shown.clear()
	main.hud.feed.waiting.clear()
	s.first.skip_greeting()
	s.first.hints["fd_firewood"] = true
	TestCase.put(s, s.door_front("ranger_station") + Vector2(4, 3))
	s.weather.today.assign(["rain", "rain", "rain"])
	s.debug.set_time(20 * 60)
	s.debug.force_weather("rain")
	s.debug.set_needs(200, 81)
	s.backpack.add("bedroll")
	s.clock.advance_step()
	for i in 40:
		await process_frame
	root.get_texture().get_image().save_png("user://screenshots/cold_lesson.png")
	quit()
