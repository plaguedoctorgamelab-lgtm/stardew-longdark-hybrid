extends SceneTree
## The ranger's looks in the game (Strange addition, piece 1): choosing one on
## the sign-in sheet and at the station, then on foot, waving, in a room, in
## town, on each vehicle, and the face by the clock.
## Saved to user://screenshots/looks_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_looks.gd

const LOOKS := [
	{"body": "body_b", "skin": "skin_deep", "hair": "hair_curly", "color": "color_black", "hat": "hat_ranger"},
	{"body": "body_a", "skin": "skin_tan", "hair": "hair_short", "color": "color_gray", "hat": "hat_none"},
	{"body": "body_b", "skin": "skin_pale", "hair": "hair_braid", "color": "color_auburn", "hat": "hat_none"},
	{"body": "body_a", "skin": "skin_brown", "hair": "hair_long", "color": "color_teal", "hat": "hat_ranger"},
]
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
	root.get_texture().get_image().save_png("user://screenshots/looks_%s.png" % name)
	print("saved ", name)


func _wear(s: GameSession, k: int) -> void:
	s.wardrobe.wear_look(LOOKS[k])
	s.dressed()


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
		if c != main.inventory_screen and c != main.sign_in:
			c.visible = false


func _quiet() -> void:
	for i in 9:
		if main.dialog.visible:
			main.dialog.back()


## On the railcar at Hollowpine Halt, and in town.
func _far(s: GameSession) -> void:
	s.jobs.unlocks["railcar"] = true
	s.vehicles.railcar_pos = s.vehicles.on_the_rails(s.vehicles._point("railcar").x)
	_wear(s, 3)
	s.place.travel({"map": Place.PARK, "pos": s.vehicles.railcar_pos, "riding": "railcar"}, "railcar")
	main.world_view.reset_chunks()
	await _shot("railcar")
	s.place.travel({"map": Place.PARK, "pos": s.place.park_pos(), "riding": ""}, "test")
	_wear(s, 0)
	TestCase.put(s, {"map": Place.TOWN, "pos": Vector2(s.town.places["square_green"]) + Vector2(0.5, 1.5)})
	main.show_place()
	await _shot("town")


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	main.title_screen.visible = false
	main.sign_in.open()
	main.sign_in.line.text = "Mabel"
	await _shot("sign_in_first")
	for kind: String in ["hair", "color", "color", "skin", "skin", "skin", "body"]:
		main.sign_in.portrait.change(kind, 1)
	await _shot("sign_in")
	main.sign_in.visible = false
	s.save_path = "user://screenshots/save_looks.json"
	s.debug.sites_open_start(4242)
	main._begin()
	s.first.on = false
	s.wellbeing.sign_in("full", 6, 0)
	s.debug.force_weather("clear")
	s.debug.set_time(11 * 60)
	_wear(s, 0)
	TestCase.put(s, s.world.spawn("station") + Vector2(0, 2))
	main.world_view.reset_chunks()
	for i in 15:
		await process_frame
	_quiet()
	await _shot("park")
	_wear(s, 1)
	if OS.get_cmdline_user_args().has("far"):
		await _far(s)
		quit()
		return
	s.waved.emit()
	await _shot("wave")
	for k: Array in [["canoe", 2], ["cart", 3], ["canoe", 3]]:
		_wear(s, k[1])
		# Drawn where the ranger stands, so no lake is needed: the game's own step is held.
		main.set_process(false)
		main.ranger.set_vehicle(k[0])
		main.ranger.show_state(main.ranger.position, 0 if k[1] == 2 else 1, false, 0.0)
		await _shot("%s_%d" % k)
	main.ranger.set_vehicle("")
	main.set_process(true)
	_wear(s, 2)
	s.wardrobe.keep("down_parka")
	s.wardrobe.put_on("down_parka")
	TestCase.put(s, {"map": Home.STATION})
	s.dressed()
	_quiet()
	await _shot("room")
	main.inventory_screen.open(null, "")
	await _shot("clothes")
	main.inventory_screen._show_looks(true)
	await _shot("pack")
	quit()
