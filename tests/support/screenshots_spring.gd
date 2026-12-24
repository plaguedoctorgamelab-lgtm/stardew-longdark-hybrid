extends SceneTree
## The Park in Spring, part 5b, the look: every place in Lantern Meadows in
## spring, opened, by day, dusk, night and rain. Saved to
## user://screenshots/spring_<place>_<when>.png. Not an automated test.
## Run: godot --path . -s tests/support/screenshots_spring.gd -- 0 2
## (this half of the places, of how many halves; none given: all of them).
## `-- 0 1 autumn high_water,cart_trail`: a season, and only those places.

const WHENS := [["day", 11 * 60, "clear"], ["dusk", 19 * 60 + 15, "clear"], ["night", 23 * 60, "clear"], ["rain", 14 * 60, "rain"]]
const PLACES := ["station", "gate", "old_cabin", "outlook", "kettle_pond", "bird_blind", "static_tower", "logging_camp", "picnic_terraces",
	"trout_pool", "hum_stones", "fire_road_gate", "line_tree", "high_water", "bridge", "cart_trail", "cart_bend", "oak_wood"]

var main: Node


func _initialize() -> void:
	create_timer(110.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _at(s: GameSession, place: String) -> Vector2:
	match place:
		"station": return s.door_front("ranger_station") + Vector2(0, 2)
		"gate": return Vector2(s.park.gate_node()) + Vector2(3, 0.5)
		"fire_road_gate", "line_tree", "high_water": return s.jobs.spot_pos(place) + Vector2(-2, 2)
		"bridge": return s.jobs.spot_pos("bridge_mend")
		"cart_bend": return Vector2(665, 899)
		"oak_wood": return s.door_front("ranger_station") + Vector2(24, 10)
		"cart_trail": return s.sites.site_door("logging_camp") + Vector2(-14, 6)
	return s.sites.site_door(place) + Vector2(0, 1.5)


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_spring.json"
	s.set_ranger_name("Robin")
	TestCase.old_opening(s)
	main._begin()
	main.dialog.visible = false
	s.visit.leave_town()
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	for id: String in PLACES:
		if s.content.has("sites", id):
			s.sites.sites_found[id] = true
			s.debug.open_site(id)
	s.map.reveal_circle(s.place.park_pos(), 400)
	while not s.jobs.take_card_to_show().is_empty():
		pass
	var args := OS.get_cmdline_user_args()
	var part := int(args[0]) if args.size() > 1 else 0
	var parts := int(args[1]) if args.size() > 1 else 1
	if args.size() > 2:
		s.clock.season = ["spring", "summer", "autumn", "winter"].find(args[2])
	var only: PackedStringArray = args[3].split(",") if args.size() > 3 else PackedStringArray()
	for i in PLACES.size():
		if i % parts != part or (not only.is_empty() and not only.has(PLACES[i])):
			continue
		TestCase.put(s, _at(s, PLACES[i]))
		main.world_view.reset_chunks()
		for w: Array in WHENS:
			s.debug.force_weather(str(w[2]))
			s.debug.set_time(int(w[1]))
			for f in 24:
				await process_frame
			main.dialog.visible = false
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://screenshots/spring_%s_%s.png" % [PLACES[i], w[0]])
	print("done part ", part)
	quit(0)
