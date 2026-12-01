extends SceneTree
## 0.10.6: the way to play as its own step, for the build email.
## Saved to user://screenshots/s0106_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_0106.gd

var main: Node


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 8:
		await process_frame
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s0106_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _run() -> void:
	for i in 5:
		await process_frame
	main.title_screen.visible = false
	main.session.new_game(1010)
	main.sign_in.open()
	main.sign_in._on_submit("Robin")
	await _shot("1_how_to_play")
	main.sign_in.choose_mode("full")
	main.sign_in.day_off = 5
	main.sign_in._build()
	await _shot("2_day_off_and_season")
	quit(0)
