extends RefCounted
## M0 step 5, the safety net: a new game, as a player starts one (Mark, 17 Dec).
## Two blockers from Mark's new game (A: the way-to-play cards were blank and
## Return had to be pressed several times; B: the catalog was an empty table,
## or named a retired job), each proved by a test that failed first, and the
## new-game smoke test: both ways to play, the first morning, every menu.


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _frames(n: int) -> void:
	for i in n:
		await _tree().process_frame


## A key pressed and let go, as the keyboard sends it.
func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(2)


func _tap(action: String) -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(2)


## The buttons drawn on the sign-in sheet's card (the ways to play, or the
## day off, the seasons and Begin).
func _drawn(sh: SignInSheet) -> int:
	return sh._box.get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion()).size()


## Blocker A: after the name, the two ways to play are drawn; after A full
## life, the day off and the season; and again on the way back.
func test_the_way_to_play_cards_are_drawn(t: TestCase) -> void:
	var sh := SignInSheet.new()
	sh.setup(ContentDB.new(), Tuning.new())
	_tree().root.add_child(sh)
	sh.open()
	await _frames(2)
	sh._on_submit("robin")
	t.equal(sh.step, "mode", "the way to play next")
	t.equal(_drawn(sh), 2, "both ways to play are drawn")
	sh.choose_mode("full")
	t.equal(sh.step, "life", "A full life asks the day off and season")
	t.equal(_drawn(sh), 7 + 4 + 1, "the days, the seasons and Begin are drawn")
	sh._go("mode")
	t.equal(_drawn(sh), 2, "back a step: the ways to play are drawn again")
	sh.queue_free()
	await _frames(1)


## Blocker B, first half: once a site has been found the catalog offers a
## place to send things, and the catalog sheet still draws its lines.
func test_the_catalog_draws_once_a_site_is_found(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.jobs.unlocks["catalog"] = true
	s.debug.money(1000)
	s.sites.sites_found["charcoal_kiln"] = true
	var sh := ShopSheet.new()
	sh.setup(s)
	sh.open("catalog")
	var lines := sh.catalog_lines()
	t.check(not lines.is_empty(), "there are lines to order")
	sh.refresh()
	t.check(sh.list.get_child_count() > 0, "and they're drawn (%d cards)" % sh.list.get_child_count())
	sh.free()


## Mark's answer, 17 Dec: once a site is found, the catalog sheet can send
## an order to its crate. A "Send to" stamp names where orders go; it and
## Q/E step through the station and the found sites; a line sent to a site
## costs the carrying fee too, and the order goes to that site's crate.
func _stamp(sh: ShopSheet, starts: String) -> Button:
	for b: Node in sh.stamps.get_children():
		if b is Button and not b.is_queued_for_deletion() and str(b.get_meta("label", "")).begins_with(starts):
			return b
	return null


func test_the_catalog_sends_an_order_to_a_site(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.jobs.unlocks["catalog"] = true
	s.debug.money(1000)
	var sh := ShopSheet.new()
	sh.setup(s)
	sh.open("catalog")
	sh.refresh()
	var send := s.content.text("cat_send_to", {"place": ""}).strip_edges()
	t.check(send != "" and _stamp(sh, send) == null, "no site found yet: no Send to stamp")
	s.sites.sites_found["charcoal_kiln"] = true
	sh.refresh()
	var b := _stamp(sh, send)
	t.check(b != null, "a site found: the sheet has a Send to stamp")
	t.equal(str(b.get_meta("label", "")) if b != null else "", s.content.text("cat_send_to", {"place": s.park.dest_name("")}), "it starts at the station")
	sh.handle(_action("tab_prev"))
	t.equal(s.park.deliver_to, "charcoal_kiln", "Q sends orders to the kiln")
	b = _stamp(sh, send)
	t.equal(str(b.get_meta("label", "")) if b != null else "", s.content.text("cat_send_to", {"place": s.park.dest_name("charcoal_kiln")}), "and the stamp says so")
	sh.selected = "planks"
	sh.refresh()
	var fee := s.tuning.integer("site_jobs.site_fee")
	var price := int(s.content.row("catalog", "planks")["price"])
	var order := _stamp(sh, s.content.text("cat_order_for", {"n": 0}).split("0")[0])
	t.equal(str(order.get_meta("label", "")) if order != null else "", s.content.text("cat_order_for", {"n": price + fee}), "the Order stamp counts the carrying fee")
	var before := s.park.money.wallet
	sh.handle(_action("confirm"))
	t.equal(before - s.park.money.wallet, price + fee, "and charges it")
	t.equal(s.park.orders.size(), 1, "one order")
	t.equal(str(s.park.orders[0].get("site", "")) if s.park.orders.size() > 0 else "", "charcoal_kiln", "to the kiln's crate")
	b = _stamp(sh, send)
	if b != null:
		b.pressed.emit()
	t.equal(s.park.deliver_to, "", "the stamp steps on, back to the station")
	sh.handle(_action("tab_prev"))
	t.equal(s.park.deliver_to, "charcoal_kiln", "Q steps back")
	sh.free()


func _action(name: String) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = name
	ev.pressed = true
	return ev


## Blocker B, second half: in First Days the catalog opens with the storm
## mess cleared, and before that it says so, not the retired first job.
func test_a_locked_catalog_names_todays_job(t: TestCase) -> void:
	var s := TestCase.new_first_days_session()
	var said: Array[String] = []
	s.message.connect(func(m: String) -> void: said.append(m))
	s.park_work.open_catalog()
	var job := s.content.text("jn_fd_storm")
	t.check(said.size() == 1 and said[0].contains(job), "the locked catalog names %s: %s" % [job, said])
	t.check(said.size() == 1 and not said[0].to_lower().contains("shipshape"), "and not the retired first job")
	t.check(s.jobs.step_checks.catalog_lock("planks") == "" or s.content.text("jt_lock_" + s.jobs.step_checks.catalog_lock("planks")).to_lower().find("shipshape") < 0, "the job card's lock line doesn't name it either")


## The new-game smoke test: from the title, in both ways to play, through the
## real screens with the keyboard; the first morning played by the bot; then
## every menu opened and closed, the catalog included. An engine or script
## error anywhere fails the run.
func test_new_game_smoke(t: TestCase) -> void:
	for mode: String in ["job", "full"]:
		await _smoke(t, mode)


func _smoke(t: TestCase, mode: String) -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	_tree().root.add_child(main)
	await _frames(5)
	var s: GameSession = main.session
	for b in main.title_screen.find_children("*", "Button", true, false):
		if (b as Button).text == s.content.text("ui_new_game"):
			(b as Button).pressed.emit()
	s.save_path = "user://test_saves/smoke_%s.json" % mode
	await _frames(3)
	var sh: SignInSheet = main.sign_in
	t.check(sh.visible and sh.step == "name", "%s: New game shows the sign-in sheet" % mode)
	sh.line.text = "Smoke"
	await _key(KEY_ENTER)
	t.equal(sh.step, "mode", "%s: Return after the name goes on to the way to play" % mode)
	t.equal(_drawn(sh), 2, "%s: both ways to play are drawn" % mode)
	if mode == "job":
		await _key(KEY_RIGHT)
		t.equal(sh.mode, "job", "job: the arrow picks Just the job")
		t.equal(_drawn(sh), 2, "job: still drawn")
		await _key(KEY_ENTER)
	else:
		await _key(KEY_ENTER)
		t.equal(sh.step, "life", "full: Return picks A full life, then the day off and season")
		t.equal(_drawn(sh), 7 + 4 + 1, "full: the days, the seasons and Begin are drawn")
		await _key(KEY_ENTER)
	await _frames(3)
	t.check(main.started and not sh.visible, "%s: one Return on the way to play starts the game" % mode)
	t.equal(s.wellbeing.mode, mode, "%s: in the way chosen" % mode)
	# The first morning: the bot plays the First Days jobs to the storm mess.
	var g := GoldenPath.new(2026, "steady", s)
	g.stop_job = "fd_storm"
	g.max_days = 2
	g.run(1)
	t.check(s.jobs.is_done("fd_storm"), "%s: the first morning's jobs are done (%s)" % [mode, g.bot.failed])
	await _frames(3)
	await _close_all(main)
	t.check(not main.menu_open(), "%s: back in the park with nothing open (%s)" % [mode, _open(main)])
	for action: String in ["backpack", "open_map", "jobs", "book", "journal", "guide", "social", "craft", "skills", "character", "pause"]:
		await _tap(action)
		t.check(main.menu_open(), "%s: %s opens a screen" % [mode, action])
		await _close_all(main)
		t.check(not main.menu_open(), "%s: %s closes (%s)" % [mode, action, _open(main)])
	# The catalog, as X at the station's catalog opens it.
	s.park_work.open_catalog()
	await _frames(2)
	t.check(main.shop_sheet.visible and main.shop_sheet.place == "catalog", "%s: the catalog opens after the storm mess" % mode)
	t.check(main.shop_sheet.list.get_child_count() > 0, "%s: with its lines drawn" % mode)
	await _close_all(main)
	t.check(not main.menu_open(), "%s: and it closes" % mode)
	# Closing the window saves the game as it stands (T7, save on quit).
	DirAccess.remove_absolute(s.save_path)
	var day := s.clock.absolute_day()
	main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	t.check(FileAccess.file_exists(s.save_path), "%s: closing the window saves" % mode)
	var res := SaveSystem.read(s.save_path)
	t.check(res["ok"] and int(res["data"]["clock"]["day"]) == s.clock.day and s.clock.absolute_day() == day, "%s: the day as it stands" % mode)
	main.queue_free()
	await _frames(3)


## Which screens are showing, for a failure message.
func _open(main: Node) -> String:
	var out: Array[String] = []
	for n: String in ["naming_card", "night_screen", "quiet_card", "title_screen", "pause_menu", "options_panel", "inventory_screen", "map_screen", "dialog", "choice_screen", "make_sheet", "shop_sheet", "book_screen", "social_screen", "clipboard", "job_card", "guide_screen", "journal", "vignette", "report_box", "fortune_screen"]:
		var c: Variant = main.get(n)
		if c is CanvasItem and (c as CanvasItem).visible:
			out.append(n)
	if main.scene_player != null and main.scene_player.active():
		out.append("scene_player")
	return ", ".join(out)


## Escape until nothing is open (a screen may sit on another; a finishing
## card closes once its stamp has landed, so wait a moment as a player does).
func _close_all(main: Node) -> void:
	for i in 12:
		if not main.menu_open():
			return
		await _key(KEY_ESCAPE)
		if main.menu_open():
			await _tree().create_timer(0.4).timeout


## Blocker B's wider check (Mark, 17 Dec): nothing waits on a retired job.
## A retired job never appears and isn't noticed; the only one today is Get
## the Station Shipshape, which First Days replaced. Every unlock the
## catalog waits for, and every job that waits for another job, must come
## from a job a new game can reach.
func test_nothing_waits_on_a_retired_job(t: TestCase) -> void:
	var c := ContentDB.new()
	var all: Array = c.rows("jobs") + c.rows("spoiler_jobs") + c.rows("town_favors") + c.rows("creature_jobs")
	var retired := {}
	var by := {}
	# A big story asks its favor itself (0.11.104): given, not retired.
	var given := c.rows("spoiler_stories").map(func(r: Dictionary) -> String: return str(r["favor"]["job"]))
	for r: Dictionary in all:
		by[str(r["id"])] = r
		if str(r.get("appears", "")) == "never" and not r.has("noticed") and not given.has(str(r["id"])):
			retired[str(r["id"])] = true
	t.equal(retired.keys(), ["station_shipshape"], "the one retired job")
	var grants := {}   # unlock -> jobs that grant it
	for r: Dictionary in all:
		for x: Dictionary in r.get("rewards", []):
			if str(x.get("kind", "")) == "unlock":
				if not grants.has(str(x["what"])):
					grants[str(x["what"])] = []
				(grants[str(x["what"])] as Array).append(str(r["id"]))
	var wanted := {"catalog": true}
	for r: Dictionary in c.rows("catalog"):
		if str(r.get("unlock", "")) != "":
			wanted[str(r["unlock"])] = true
	for u: String in wanted:
		var from: Array = grants.get(u, []) + grants.get(u.trim_prefix("catalog_"), [])
		t.check(from.any(func(j: String) -> bool: return not retired.has(j)), "unlock %s comes from a job a new game reaches (%s)" % [u, from])
	var re := RegEx.create_from_string("job_done:([a-z_0-9]+)")
	for r: Dictionary in all:
		if retired.has(str(r["id"])):
			continue
		for m: RegExMatch in re.search_all(str(r.get("appears", ""))):
			var j := m.get_string(1)
			t.check(by.has(j) and not retired.has(j), "%s waits for %s, which a new game reaches" % [r["id"], j])
