extends SceneTree
## O6b: the talk box, notes, questions, the pause menu and Options, and a
## shop, after their move out of main.gd. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_o6.gd

var main: Node


func _initialize() -> void:
	create_timer(100.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	root.get_texture().get_image().save_png("user://screenshots/o6_%s.png" % name)


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_o6.json"
	s.debug.sites_open_start(4242)
	main._begin()
	s.debug.set_time(10 * 60)
	main.pause_menu.open()
	await _shot("1_pause")
	main.pause_menu.open_options()
	await _shot("2_options")
	main.pause_menu.close()
	main.dialog.say({"person": "gus", "mood": "happy", "name": "Gus", "text": "Morning, ranger! The crew's got the roof half done."})
	main.dialog.typing = -1.0
	main.dialog.label.visible_characters = -1
	await _shot("3_talk")
	main.dialog.drop()
	main.dialog.open("notice", "\n\n".join(range(30).map(func(i: int) -> String: return "Line %d of a long note." % i)))
	await _shot("4_note")
	main.dialog.back()
	s.pending_confirm = "sleep"
	s.ask_confirm("sleep", "Turn in for the night?")
	await _shot("5_question")
	main.dialog.back()
	main.shop_sheet.open("percolator")
	await _shot("6_shop")
	main.shop_sheet.close()
	quit(0)
