extends SceneTree
## Mark's art of 1 January 2027 in the game, by day and at night: the real
## places first, then the pictures no place uses yet, stood in a meadow.
## Saved to user://screenshots/ar54_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_ar54.gd -- <folder of cut pictures> <places|parade>

const SITES := ["hemlock_siding", "patrol_hut", "trapper_shack", "fire_watch", "handcar_shed"]
var main: Node


func _initialize() -> void:
	create_timer(110.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		if (n as CanvasLayer).layer >= 5:   # the night's tint lies under the menus
			(n as CanvasLayer).visible = false
	for i in 25:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	root.get_texture().get_image().save_png("user://screenshots/ar54_%s.png" % name)
	print("saved ", name)


func _go(s: GameSession, at: Vector2) -> void:
	TestCase.put(s, at)
	main.world_view.reset_chunks()
	for i in 15:
		await process_frame
	for i in 9:
		if main.dialog.visible:
			main.dialog.back()


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_ar54.json"
	s.debug.sites_open_start(4242)
	main._begin()
	s.first.on = false
	s.debug.force_weather("clear")
	var args := OS.get_cmdline_user_args()
	if args.size() > 1 and args[1] == "places":
		for id: String in SITES:
			var r := s.regions.row(id)
			var at := s.regions.spot(id) if not r.is_empty() else s.world.landmark_pos(id) if s.world.has_method("landmark_pos") else Vector2.INF
			if at == Vector2.INF:
				print("no spot ", id)
				continue
			s.sites.sites_found[id] = true
			s.debug.open_site(id)
			if not s.content.row("structures", id).is_empty():
				s.debug.repair_all(id, true)
			for r2: Dictionary in s.content.rows("job_spots"):
				if str(r2["id"]).begins_with("shed_"):
					s.jobs.spots_done[str(r2["id"])] = true
			s.jobs.spots_changed.emit()
			for h: int in [11, 22]:
				s.debug.set_time(h * 60)
				await _go(s, at + Vector2(0, 2.5))
				await _shot("%s_%d" % [id, h])
		quit()
		return
	var layout: Array = JSON.parse_string(FileAccess.get_file_as_string(args[0] + "/../parade.json"))
	for page: Dictionary in layout:
		var at := Vector2(float(page["at"][0]), float(page["at"][1]))
		s.debug.set_time(11 * 60)
		await _go(s, at)
		var made: Array = []
		for it: Array in page["things"]:
			var img := Image.load_from_file("%s/%s.png" % [args[0], it[0]]) if not str(it[0]).begins_with("res:") else (load(str(it[0])) as Texture2D).get_image()
			var spr := Sprite2D.new()
			spr.centered = false
			spr.texture = ImageTexture.create_from_image(img)
			if it.size() > 3:
				spr.region_enabled = true
				spr.region_rect = Rect2(it[3][0], it[3][1], it[3][2], it[3][3])
			var sz := Vector2(img.get_size()) if it.size() <= 3 else spr.region_rect.size
			spr.offset = Vector2(-sz.x / 2.0, -sz.y)
			spr.position = (at + Vector2(float(it[1]), float(it[2]))) * 16.0
			main.world_view.sort_root.add_child(spr)
			made.append(spr)
		for h: int in [11, 22]:
			s.debug.set_time(h * 60)
			await _shot("p_%s_%d" % [page["name"], h])
		for n: Node in made:
			n.queue_free()
	quit()
