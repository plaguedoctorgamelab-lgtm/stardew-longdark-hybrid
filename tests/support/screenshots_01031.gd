extends SceneTree
## 0.10.31: the eating-out vignettes (Art Request 41), as they play.
## Saved to user://screenshots/s_01031_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_01031.gd

var main: Node


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s_01031_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_01031.json"
	s.set_ranger_name("Robin")
	main._begin()
	main.dialog.visible = false
	s.park.money.wallet = 1000
	s.visit.open_town()
	for c: Array in [["percolator", 9 * 60, "coffee"], ["casa_luna", 18 * 60, "enchiladas"], ["moose_beaver", 13 * 60, "poutine"]]:
		s.debug.set_time(int(c[1]))
		s.visit.enter_town()
		s.visit.enter_town_room(str(c[0]))
		s.answer_list("buy:" + str(c[0]), "here:" + str(c[2]))
		for i in 90:
			await process_frame
		await _shot(str(c[0]))
		s.pastimes.end(true)
		main.vignette.visible = false
		s.visit.leave_town()
	quit(0)
