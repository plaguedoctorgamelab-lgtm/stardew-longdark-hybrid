extends RefCounted
## The playtest start: the First Days opening done and the cabin, the
## outlook, the pond and the tower open, done in the world.


func test_the_playtest_start_opens_the_first_sites(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.sites_open_start(4242)
	t.check(s.jobs.is_done("fd_survey"), "the First Days opening is done")
	for k: String in ["open_cabin", "open_outlook", "open_pond", "open_tower"]:
		t.check(s.jobs.is_done(k), "%s is done" % k)
	for id: String in DebugTools.PLAYTEST_SITES:
		t.check(s.sites.sites_open.has(id), "%s is open" % id)
		t.check(s.sites.site_reached(id), "%s is joined to the station by trail" % id)
		t.check(s.sites.site_signed(id), "%s has its sign" % id)
	t.check(s.structures.is_open("test_cabin") and s.structures.is_open("static_tower"), "the cabin and the tower are repaired")
	for k: String in DebugTools.PLAYTEST_TRAIL_JOBS:
		t.check(s.jobs.is_done(k), "%s is done" % k)
	t.check(s.travel.travel_places().has("static_tower"), "trail travel reaches the tower")
	t.check(s.town_open, "the road to town is open")
	t.equal(s.place.building(), "", "the ranger is outside")
	t.check(s.clock.day >= 2, "on a fresh morning")
	t.equal(s.jobs.take_card_to_show(), {}, "no old \"done\" cards wait to pop up")
	for id: String in DebugTools.PLAYTEST_SITES:
		var lm := str(s.content.row("sites", id)["landmark"])
		t.check(s.map.is_landmark_mapped(lm), "%s is on the map" % id)


func test_the_playtest_start_saves_and_loads(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.sites_open_start(4242)
	var d := s.to_dict()
	var s2 := TestCase.new_session()
	s2.from_dict(d)
	for id: String in DebugTools.PLAYTEST_SITES:
		t.check(s2.sites.sites_open.has(id), "%s is still open after a load" % id)
	t.check(s2.jobs.is_done("open_tower"), "and the jobs stay done")


## The title's own Playtest start (O5 s2: it had stopped on an error before
## the sign-in sheet): pressed, signed, and the game is open with nothing of
## the work done for the player waiting to pop up.
func test_the_titles_playtest_start_opens_the_game(t: TestCase) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var main: Node = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	for i in 5:
		await tree.process_frame
	var s: GameSession = main.session
	for b in main.title_screen.find_children("*", "Button", true, false):
		if (b as Button).text == s.content.text("ui_playtest_start"):
			(b as Button).pressed.emit()
	s.save_path = "user://test_saves/playtest_title.json"
	t.check(main.sign_in.visible and not main.title_screen.visible, "it goes on to the sign-in sheet")
	t.check(not main.dialog.visible, "with no note left open")
	t.equal(main.job_note.feed.waiting.size() + main.job_note.feed.shown.size(), 0, "and no job news waiting")
	if main.sign_in.visible:
		main.sign_in.visible = false
		main.sign_in.signed.emit("Smoke")
	for i in 5:
		await tree.process_frame
	t.check(main.started, "signed, the game is open")
	var said: Array = (main.hud.feed.shown + main.hud.feed.waiting).map(func(e: Dictionary) -> String: return str(e["text"]))
	t.check(not said.any(func(l: String) -> bool: return l == s.content.text("fd_hint_axe") or l == s.content.text("fd_hint_fd_firewood")), "with no hints for steps already done: %s" % [said])
	t.check(s.first.on and s.sites.sites_open.has("old_cabin"), "at the playtest start")
	main.queue_free()
	for i in 3:
		await tree.process_frame
