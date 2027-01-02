extends SceneTree
## The Rocks page, the shelf at the station and the badge (Strange addition,
## piece 2), with a few rocks and then all twelve.
## Saved to user://screenshots/rocks_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_rocks.gd

var main: Node


func _initialize() -> void:
	create_timer(75.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	_clear_notes()
	for i in 14:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	root.get_texture().get_image().save_png("user://screenshots/rocks_%s.png" % name)
	print("saved ", name)


## Puts away what a fresh game has to say.
func _clear_notes() -> void:
	main.job_note.feed.clear()
	main.dialog.drop()
	main.up_next.clear()
	main.hud.feed.clear()
	for c: Node in root.find_children("*", "Control", true, false):
		if c is QuietCard or c.get_script() == main.job_note.get_script():
			(c as Control).visible = false
	for c: Control in main.stack.open_screens():
		if c != main.guide_screen and c != main.book_screen:
			c.visible = false


func _quiet() -> void:
	for i in 9:
		if main.dialog.visible:
			main.dialog.back()


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.new_game(4)
	s.set_ranger_name("Mabel")
	main._begin()
	s.first.skip_all() if s.first.has_method("skip_all") else null
	for i in 5:
		await process_frame
	_quiet()
	s.clock.set_minute(11 * 60)
	var ids: Array = s.wildlife.entries("rock").map(func(r: Dictionary) -> String: return str(r["id"]))
	for k: int in [0, 1, 3, 6]:
		s.wildlife.keep_found(ids[k])
	main.guide_screen.open("rock")
	await _shot("page")
	main.guide_screen.selected = ids[2]
	main.guide_screen.refresh()
	await _shot("shape")
	main.guide_screen.close() if main.guide_screen.has_method("close") else main.guide_screen.hide()
	TestCase.put(s, {"map": Home.STATION})
	main.show_place()
	await _shot("shelf_few")
	for id: String in ids:
		s.wildlife.keep_found(id)
	s.room_changed()
	main.show_place()
	await _shot("shelf_all")
	s.place.travel({"map": Place.PARK, "pos": Vector2(190.5, 1330.5)}, "test")
	main.show_place()
	s.wildlife.found.clear()
	s.tuning.data["rocks"]["sure_after"] = 1
	for y in range(1300, 1360):
		if s.wildlife.found.is_empty():
			s.wildlife.turn_up("dig", Vector2i(190, y))
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://screenshots/rocks_said.png")
	quit()
