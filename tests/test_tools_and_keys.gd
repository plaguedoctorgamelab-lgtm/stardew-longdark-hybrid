extends RefCounted
## Tools and Keys (M3 piece 6): the tool belt, the item bar's two sides, X with
## the right tool, the lantern that lights itself, and one key for the menu.

const BELT := Inventory.BELT


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _peg(s: GameSession, item: String) -> int:
	return s.backpack.peg_of(item)


## Every slot of the pack full of something that isn't a tool.
func _fill(s: GameSession) -> void:
	for i in s.backpack.size():
		s.backpack.slots[i] = {"item": "stones", "count": s.backpack.stack_size("stones")}


## One of each thing in the way, with nothing else for X beside it.
const IN_THE_WAY := {"axe": Vector2i(416, 1116), "saw": Vector2i(20, 1106), "hammer": Vector2i(738, 743)}


func _beside(s: GameSession, tool: String) -> bool:
	var t: Vector2i = IN_THE_WAY[tool]
	s.place.travel({"map": Place.PARK, "pos": Vector2(t) + Vector2(0.5, 1.5), "facing": 3}, "debug")
	var near := s.land.obstacle_in_reach()
	return not near.is_empty() and s.content.row("obstacles", near["id"])["tool"] == tool and s.guide._x_thing() == ""


# --- A. the belt ------------------------------------------------------------------------

func test_a_tool_goes_to_the_belt(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(s.backpack.slots.all(func(x: Dictionary) -> bool: return x.is_empty()), "a new ranger's pack is empty")
	t.equal(s.selected_item(), "hammer", "with the hammer in hand")
	t.equal(s.backpack.add("axe"), 0, "an axe is taken")
	t.equal(s.backpack.item_at(BELT), "axe", "and hangs on the first peg")
	t.check(s.backpack.slots.all(func(x: Dictionary) -> bool: return x.is_empty()), "not in the pack")
	var chest: Inventory = s.structures.chests["ranger_station"]
	chest.slots[0] = {"item": "saw", "count": 1}
	s.hands.take_from_store(chest, 0)
	t.equal([s.backpack.item_at(_peg(s, "saw")), chest.item_at(0)], ["saw", ""], "one from a chest goes there too")
	chest.slots[0] = {"item": "shovel", "count": 1}
	chest.move_to_slot(0, s.backpack, 5)
	t.equal([s.backpack.item_at(_peg(s, "shovel")), s.backpack.item_at(5)], ["shovel", ""], "even dragged onto a pocket")
	for r: Dictionary in s.content.rows("items"):
		if r["kind"] == "tool" and _peg(s, r["id"]) >= 0:
			t.check(s.content.has("text", r["name"]), "%s has a peg" % r["id"])
	t.equal(_peg(s, "stones"), -1, "stones have none")


func test_a_tool_fits_with_a_full_pack(t: TestCase) -> void:
	var s := TestCase.new_session()
	_fill(s)
	t.equal(s.backpack.room_for("axe"), 1, "there's room for an axe")
	t.equal(s.backpack.add("axe"), 0, "and it goes on")
	t.equal(s.backpack.room_for("axe"), 0, "but not for a second")
	t.equal(s.backpack.add("axe"), 1, "which is left over")


func test_q_turns_the_bar_over(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.backpack.add("map")
	s.backpack.slots[3] = {"item": "apple", "count": 2}
	s.hands.hold_at(_peg(s, "map"))
	s.hands.turn_bar()
	t.check(not s.hands.tools_up(), "Q: the pack's side")
	s.hands.hold_at(3)
	t.equal(s.selected_item(), "apple", "the apple in hand")
	s.hands.turn_bar()
	t.equal(s.selected_item(), "map", "Q: the tools, with the map in hand as before")
	s.hands.turn_bar()
	t.equal(s.selected_slot, 3, "Q: the pack, as it was")


func test_picking_on_each_side(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.backpack.add("axe")
	t.equal(s.hands.bar().size(), 12, "twelve pegs")
	t.equal(s.hands.bar_reach().size(), 10, "ten with a key")
	s.hands.hold_at(BELT)
	s.hands.hold_next(1)
	t.equal(s.selected_item(), "hammer", "the wheel passes the bare pegs")
	s.hands.hold_next(-1)
	t.equal(s.selected_item(), "axe", "both ways")
	s.hands.hold_at(_peg(s, "saw"))
	t.equal(s.selected_item(), "", "a bare peg holds nothing")
	s.hands.hold_at(_peg(s, "lantern"))
	t.equal(s.selected_slot, _peg(s, "saw"), "the lantern can't be held")
	s.hands.hold_at(2)
	t.check(s.hands.tools_up(), "nor a pocket from this side")


func test_a_better_tool_takes_the_peg(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.backpack.add("bedroll")
	s.backpack.add("bedroll_big")
	t.equal(s.tool_in_pack("bedroll"), "bedroll_big", "the big one on the belt")
	t.equal(s.backpack.item_at(0), "bedroll", "the old one in the pack")
	s.backpack.hang_from_slot(0)
	t.equal([s.tool_in_pack("bedroll"), s.backpack.item_at(0)], ["bedroll", "bedroll_big"], "they can trade places")
	s.backpack.replace_at(s.backpack.find_family("lantern"), "glowcap_lantern")
	t.equal(s.backpack.item_at(_peg(s, "lantern")), "glowcap_lantern", "a refit stays on its peg")
	var b := TestCase.new_session()
	b.backpack.add("bedroll")
	_fill(b)
	b.backpack.add("bedroll_big")
	t.equal(b.tool_in_pack("bedroll"), "bedroll_big", "with a full pack the better one still goes on")
	t.check(b.ground.to_dict().values().any(func(v: Variant) -> bool: return str(v).contains("bedroll")), "and the old one is set down")


## Indoors the old one goes in the building's chest; with nowhere at all to put
## it, the better one stays where it was. Nothing is ever lost.
func test_the_old_tool_is_never_lost(t: TestCase) -> void:
	for full: bool in [false, true]:
		var s := TestCase.new_session()
		s.backpack.add("bedroll")
		_fill(s)
		s.place.travel({"map": "ranger_station"}, "door")
		t.check(s.place.in_building(), "indoors")
		var chest: Inventory = s.structures.chests["ranger_station"]
		for i in chest.size():
			chest.slots[i] = {"item": "stones", "count": chest.stack_size("stones")} if full else {}
		chest.slots[0] = {"item": "bedroll_big", "count": 1}
		s.hands.take_from_store(chest, 0)
		t.equal([s.backpack.count("bedroll") + chest.count("bedroll"), s.backpack.count("bedroll_big") + chest.count("bedroll_big")], [1, 1], "both are still there (chest full: %s)" % full)
		t.equal(s.tool_in_pack("bedroll"), "bedroll" if full else "bedroll_big", "the better one is on the belt if the old one had a place")
	var d := TestCase.new_session()
	d.backpack.add("bedroll")
	var from: Inventory = d.structures.chests["ranger_station"]
	from.slots[0] = {"item": "bedroll_big", "count": 1}
	from.move_to_slot(0, d.backpack, 7)
	t.equal([d.tool_in_pack("bedroll"), d.backpack.count("bedroll")], ["bedroll_big", 1], "dragging it in hangs it too")
	d.hands.split_stack(d.backpack, _peg(d, "bedroll"))
	t.equal(d.tool_in_pack("bedroll"), "bedroll_big", "a right-click on a peg does nothing")
	t.equal(d.creatures.taste("sprites", "hammer"), "wont", "and no creature eats a tool")


func test_the_belt_counts_as_carried(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(s.backpack.has("hammer") and s.crafting.has_tool("hammer"), "the hammer is had")
	t.equal(s.backpack.count("hammer"), 1, "once")
	t.check(s.backpack.remove("hammer") and not s.backpack.has("hammer"), "and can be given up")
	s.backpack.add("axe")
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var b := TestCase.new_session()
	b.from_dict(d)
	t.equal(b.backpack.belt, s.backpack.belt, "the belt is saved")
	t.check(b.backpack.slots.all(func(x: Dictionary) -> bool: return x.is_empty()), "and the pack with it")


func test_the_compass_trembles_on_the_belt(t: TestCase) -> void:
	var s := TestCase.new_session()
	for tile: Vector2i in s.forage.magic_used:
		if s.forage.magic_at(tile) == "lodestone_sliver" and s.forage.magic_waiting(tile, s.clock.absolute_day(), s.forage.magic_regrow_mult()):
			s.place.travel({"map": Place.PARK, "pos": Vector2(tile) + Vector2(1.5, 0.5)}, "debug")
			break
	t.check(s.forage.compass_trembling(), "it trembles beside a buried sliver")
	t.check(s.backpack.find_family("compass") >= BELT, "the compass is on its peg")
	s.backpack.remove("compass")
	t.check(not s.forage.compass_trembling(), "and without one nothing trembles")


func test_belt_tools_stay(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.backpack.add("axe")
	var chest: Inventory = s.structures.chests["ranger_station"]
	var screen := InventoryScreen.new()
	_tree().root.add_child(screen)
	screen.setup(s)
	screen.open(null, "")
	t.check(screen.tools_up() and screen._peg_buttons[0].visible and not screen._pack_buttons[0].visible, "the belt shows the tools")
	t.equal(screen._drag_from(Vector2.ZERO, BELT, true, screen._peg_buttons[0]), null, "a tool can't be dragged off")
	screen.open(chest, "Chest")
	t.check(not screen.tools_up() and screen._pack_buttons[0].visible, "with a chest open, the pack's pockets")
	for i in s.backpack.size():
		s.backpack.slots[i] = {"item": "stones", "count": 1}
	for place: Dictionary in s.content.rows("shops"):
		for o: Dictionary in s.shops.sell_options(place["id"]):
			t.check(o["id"] != "sell:axe", "no shop takes it")
	screen.queue_free()


# --- B. the right tool by itself ----------------------------------------------------------

func test_x_clears_with_the_right_tool(t: TestCase) -> void:
	for tool: String in ["axe", "hammer", "saw"]:
		var s := TestCase.new_session()
		t.check(_beside(s, tool), "%s: a place to stand" % tool)
		for it: String in ["axe", "saw"]:
			s.backpack.add(it)
		s.hands.turn_bar()
		s.hands.hold_at(4)
		var origin: Vector2i = s.land.obstacle_in_reach()["origin"]
		var energy := s.needs.energy
		var hits: Array = []
		s.tool_landed.connect(func(what: String, _at: Vector2i, _how: String) -> void: hits.append(what))
		t.check(s.guide.x_hint().contains(s.content.item_name(tool).to_lower()), "%s: the hint says so" % tool)
		s.hands.interact()
		t.check(s.land.cleared.has(origin) or s.land.clearing_progress.has(origin), "%s: X clears it" % tool)
		t.check(s.needs.energy < energy, "%s: at the usual cost" % tool)
		t.equal(hits, [tool], "%s: with that tool" % tool)
		t.equal(s.selected_slot, 4, "%s: and the hand is as it was" % tool)


func test_the_hand_is_as_it_was(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.backpack.add("axe")
	t.check(_beside(s, "axe"), "a place to stand")
	s.hands.hold_at(_peg(s, "hammer"))
	s.hands.interact()
	t.equal(s.selected_item(), "hammer", "still the hammer")


func test_x_says_which_tool(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(_beside(s, "axe"), "a place to stand")
	var said: Array = []
	s.message.connect(func(m: String) -> void: said.append(m))
	t.check(s.guide.x_hint().contains("needs the axe"), "the hint names it (%s)" % s.guide.x_hint())
	s.hands.interact()
	t.check(said.size() == 1 and str(said[0]).contains("axe"), "and so does X (%s)" % [said])
	t.check(s.land.cleared.is_empty() and s.land.clearing_progress.is_empty(), "nothing is cleared")


func test_x_clears_last(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.backpack.add("axe")
	t.check(_beside(s, "axe"), "a place to stand")
	s.ground.to_ground("apple", 1)
	var opened: Array = []
	s.storage_opened.connect(func(_title: String, _inv: Inventory) -> void: opened.append(1))
	s.hands.interact()
	t.check(s.land.clearing_progress.is_empty() and s.land.cleared.is_empty(), "the pile on the ground comes first")
	# Nor does the hint offer it while X would do another thing.
	var r := TestCase.new_session()
	r.backpack.add("axe")
	t.check(_beside(r, "axe"), "a place to stand")
	r.place.riding = "canoe"
	t.check(not r.guide.x_hint().contains("axe"), "riding, X gets out first (%s)" % r.guide.x_hint())
	t.equal(opened.size(), 1, "and is opened")


func test_x_never_fells_or_digs(t: TestCase) -> void:
	var s := TestCase.new_session()
	for it: String in ["axe", "saw", "shovel"]:
		s.backpack.add(it)
	var tried := 0
	var door := Vector2i(s.door_front("ranger_station"))
	for dy in range(-40, 41, 2):
		for dx in range(-40, 41, 2):
			var at := door + Vector2i(dx, dy)
			if s.world.is_solid(at):
				continue
			s.place.travel({"map": Place.PARK, "pos": Vector2(at) + Vector2(0.5, 0.5)}, "debug")
			if s.land.tree_in_reach().x < 0 or s.pending_confirm != "":
				continue
			tried += 1
			s.hands._ix_clear({"at_door": false})
	t.check(tried > 20, "tried beside %d trees" % tried)
	t.check(s.land.chopped.is_empty(), "none felled")
	t.check(s.land.dug.is_empty(), "nothing dug")


func test_the_lantern_lights_itself(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.hands.hold_at(_peg(s, "hammer"))
	s.clock.minute = 720
	t.check(not s.lantern_lit(), "not at noon")
	s.clock.minute = 1380
	t.check(s.lantern_lit(), "lit at night, with the hammer in hand")
	var plain := s.lantern_radius()
	s.backpack.replace_at(_peg(s, "lantern"), "glowcap_lantern")
	t.check(s.lantern_radius() > plain, "the glowcap one reaches further, on its peg")
	s.backpack.remove("glowcap_lantern")
	t.check(not s.lantern_lit(), "and with none it's dark")


# --- C. one key for the menu --------------------------------------------------------------

func _key(main: Node, code: int) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		main._unhandled_input(e)


func _main() -> Node:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	_tree().root.add_child(main)
	await _tree().process_frame
	main.session.save_path = "user://test_saves/slot_test.json"
	main.session.new_game(12345)
	main._begin()
	TestCase.old_opening(main.session)
	for i in 3:
		await _tree().process_frame
	for scr: Control in main.stack.open_screens():
		scr.visible = false
	return main


func test_tab_opens_the_menu(t: TestCase) -> void:
	var main := await _main()
	_key(main, KEY_TAB)
	t.equal(main.stack.page(), "jobs", "the first time, the jobs")
	_key(main, KEY_TAB)
	t.equal(main.stack.page(), "map", "Tab again turns the page")
	_key(main, KEY_ESCAPE)
	t.check(not main.stack.busy(), "Esc closes it")
	_key(main, KEY_TAB)
	t.equal(main.stack.page(), "map", "and it opens where it was")
	_key(main, KEY_ESCAPE)
	var held: int = main.session.selected_slot
	_key(main, KEY_Q)
	t.check(main.session.selected_slot != held, "Q turns the bar over")
	_key(main, KEY_Q)
	t.equal(main.session.selected_slot, held, "and back")
	main.queue_free()


func test_the_old_keys_still_work(t: TestCase) -> void:
	var main := await _main()
	for pair: Array in [[KEY_E, "backpack"], [KEY_J, "jobs"], [KEY_M, "map"], [KEY_O, "people"], [KEY_K, "crafting"], [KEY_B, "book"], [KEY_G, "guide"], [KEY_H, "journal"]]:
		_key(main, pair[0])
		t.equal(main.stack.page(), pair[1], "%s opens its page" % OS.get_keycode_string(pair[0]))
		_key(main, KEY_ESCAPE)
	main.queue_free()


## Nothing says to press a page's old key; each page's own patch still names it.
func test_no_line_teaches_a_page_key(t: TestCase) -> void:
	var s := TestCase.new_session()
	var re := RegEx.create_from_string("([Pp]ress |\\()(E|R|J|M|O|K|B|G|H|L)\\b|\\b(R|O|J|B) (to close|opens)")
	for r: Dictionary in s.content.rows("text"):
		if not str(r["id"]).begins_with("menu_tab_"):
			t.check(re.search(str(r["text"])) == null, "%s: %s" % [r["id"], r["text"]])


func test_skills_and_version_have_a_page(t: TestCase) -> void:
	var main := await _main()
	main.journal.open_checkin()
	main.journal.skills_wanted.emit()
	t.check(main.dialog.visible, "the journal shows the skills")
	main.dialog.visible = false
	main.journal.visible = false
	main.pause_menu.open()
	t.check(_words(main.pause_menu.menu).contains(main.version_text()), "the Esc menu names the version")
	main.queue_free()


func _words(n: Node) -> String:
	var out := ""
	if n is Label:
		out += (n as Label).text + "\n"
	for c in n.get_children():
		out += _words(c)
	return out


func test_the_keys_card(t: TestCase) -> void:
	var main := await _main()
	var p: PauseMenu = main.pause_menu
	p.open()
	p.open_keys()
	t.equal(PauseMenu.KEYS.size(), 8, "eight to learn")
	t.check(p.keys.visible and not p.menu.visible, "the card is up")
	t.check(Rect2(Vector2.ZERO, Vector2(480, 270)).encloses(p.keys.get_rect()), "and fits the screen (%s)" % p.keys.get_rect())
	p.back()
	t.check(p.menu.visible and not p.keys.visible, "Esc goes back to the menu")
	main.queue_free()


## The first days: each line brings in one key at most, and the belt's and the
## menu's keys are each explained once.
func test_first_days_teach_one_key_at_a_time(t: TestCase) -> void:
	var s := TestCase.new_session()
	var times := {}
	for r: Dictionary in s.content.rows("text"):
		if not str(r["id"]).begins_with("fd_hint_"):
			continue
		for k: String in ["Tab", "Q"]:
			if str(r["text"]).contains("ress %s " % k):
				times[k] = int(times.get(k, 0)) + 1
	t.equal(times, {"Tab": 1, "Q": 1}, "Tab and Q are each taught once")


# --- older games ------------------------------------------------------------------------------

func test_an_older_game_gets_its_belt(t: TestCase) -> void:
	var a := TestCase.new_session()
	var d: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
	d["version"] = 13
	d["backpack"] = {"slots": []}
	for i in 24:
		d["backpack"]["slots"].append({})
	var had := ["hammer", "lantern", "bedroll", "bedroll_big", "axe", "apple", "axe"]
	for i in had.size():
		d["backpack"]["slots"][i] = {"item": had[i], "count": 1}
	d["session"]["selected_slot"] = 4
	t.check(SaveSystem.upgrade(d), "it opens")
	var s := TestCase.new_session()
	var said: Array = []
	s.message.connect(func(m: String) -> void: said.append(m))
	s.from_dict(d)
	t.equal(s.selected_item(), "axe", "the axe is still in hand")
	t.equal(s.backpack.item_at(BELT + 5), "bedroll_big", "the better bedroll is on the belt")
	t.equal([s.backpack.item_at(2), s.backpack.item_at(6), s.backpack.item_at(5)], ["bedroll", "axe", "apple"], "the spares and the apple stay in the pack")
	t.equal([s.backpack.item_at(0), s.backpack.item_at(1), s.backpack.item_at(3), s.backpack.item_at(4)], ["", "", "", ""], "and the rest of those places are free")
	var line := s.content.text("msg_belt_new")
	t.equal(said.count(line), 1, "one line says so")
	said.clear()
	s.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.equal(said.count(line), 0, "once")
	# The places in the step are the places on the belt.
	t.equal(SaveSystem.V14_BELT.map(func(p: Array) -> String: return p[0]), s.backpack.belt_order.slice(0, SaveSystem.V14_BELT.size()), "peg by peg")
