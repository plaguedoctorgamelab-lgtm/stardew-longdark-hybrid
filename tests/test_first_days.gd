extends RefCounted
## First Days (docs/First Days Spec.md, 0.10.25): the spec's automated tests.


func _fd() -> GameSession:
	# Each test names its park afresh: no park left from the one before.
	DirAccess.make_dir_recursive_absolute("user://test_saves")
	for f in DirAccess.get_files_at("user://test_saves/"):
		if f.begins_with("park_"):
			DirAccess.remove_absolute("user://test_saves/" + f)
	var s := TestCase.new_first_days_session()
	s.weather.today.assign(["clear", "clear", "clear"])
	s.debug.force_weather("clear")
	return s


func _active(s: GameSession) -> Array[String]:
	var out: Array[String] = []
	for k: String in s.jobs.order:
		if s.jobs.is_active(k):
			out.append(k)
	return out


## Takes the axe, cuts the pine, stacks the wood and lights the stove: the
## first job.
func _firewood(s: GameSession) -> void:
	_stack_wood(s)
	s.jobs.event("light", {"structure": "ranger_station"})
	s.jobs.update(true)


func _stack_wood(s: GameSession) -> void:
	(s.structures.chests["ranger_station"] as Inventory).remove("axe", 1)
	s.backpack.add("axe")
	s.jobs.update(true)
	for i in s.tuning.integer("first_days.cuts"):
		s.jobs.work_spot("fd_pine")
	var n := s.backpack.count("firewood")
	s.backpack.remove("firewood", n)
	(s.structures.chests[FirstDays.WOOD_STORE] as Inventory).add("firewood", n)
	s.jobs.update(true)


func _sign(s: GameSession, name: String = "Pine Hollow") -> void:
	s.first.carve(name)
	var at := Vector2i(s.jobs.spot_pos(FirstDays.SIGN_SPOT))
	for t: Vector2i in [at + Vector2i(1, 0), at + Vector2i(-1, 0), at + Vector2i(0, 1), at]:
		if s.signs.place_problem(t, "park_sign") == "":
			s.signs.put_up(t, "park_sign", "")
			break
	s.jobs.update(true)


func _storm(s: GameSession) -> void:
	for id in ["fd_branch_1", "fd_branch_2", "fd_branch_3", "fd_leaves_1", "fd_leaves_2", "station_branch"]:
		s.jobs.work_spot(id)
	# The first trash can is in the supply closet (tracker #136).
	var shelf: Inventory = s.structures.shelves["ranger_station"]
	if shelf.count("trash_can") > 0:
		shelf.remove("trash_can", 1)
		s.backpack.add("trash_can")
	var m := Vector2i(s.jobs.spot_pos("gate_marker"))
	for t: Vector2i in [m, m + Vector2i(1, 0), m + Vector2i(-1, 0), m + Vector2i(0, -1), m + Vector2i(0, 1)]:
		if s.park.place_problem(t) == "" and s.park.put_thing(t, "trash_can"):
			s.backpack.remove("trash_can", 1)
			break
	s.jobs.update(true)


func _chain(s: GameSession) -> void:
	_firewood(s)
	_sign(s)
	_storm(s)
	s.town.met["lyle"] = true
	s.jobs.update(true)


func _survey_at(s: GameSession, p: Vector2) -> void:
	TestCase.put(s, p)
	s.debug.set_time(12 * 60)
	s.surveys.start_survey()
	for i in 60:
		if s.surveys.survey_steps_left == 0:
			break
		s.clock.advance_step()


func test_a_new_game_offers_only_firewood_pinned(t: TestCase) -> void:
	var s := _fd()
	t.equal(_active(s), ["fd_firewood"] as Array[String], "a new game offers exactly Firewood for the Station")
	t.equal(s.jobs.pinned, "fd_firewood", "pinned")
	t.check(not s.jobs.known.has("station_shipshape"), "Get the Station Shipshape is retired as the first job")
	var flag := s.jobs.pages.map_pos("fd_firewood", 1)
	t.check(flag.distance_to(s.jobs.spot_pos(FirstDays.PINE)) < 0.1, "its map flag sits on the downed tree")


func test_the_chain_comes_one_at_a_time(t: TestCase) -> void:
	var s := _fd()
	var chain := ["fd_firewood", "fd_sign", "fd_storm"]
	var most := [0]
	s.jobs.job_added.connect(func(_k: String, _src: String) -> void:
		var n := 0
		for k: String in chain:
			if s.jobs.is_active(k):
				n += 1
		most[0] = maxi(most[0], n))
	t.check(not s.jobs.known.has("fd_sign"), "the sign waits for the firewood")
	_firewood(s)
	t.check(s.jobs.is_done("fd_firewood"), "firewood done")
	t.check(s.jobs.is_active("fd_sign") and s.jobs.pinned == "fd_sign", "then the sign, pinned")
	t.check(not s.jobs.known.has("fd_storm"), "the storm mess waits for the sign")
	_sign(s)
	t.check(s.jobs.is_done("fd_sign"), "sign done")
	t.check(s.jobs.is_active("fd_storm") and s.jobs.pinned == "fd_storm", "then the storm mess, pinned")
	t.check(most[0] <= 1, "never more than one chain job on the clipboard")


func test_the_pine_is_a_short_walk_on_the_faint_path(t: TestCase) -> void:
	var s := _fd()
	var path := s.first.path_tiles()
	t.check(path.size() > 10, "a faint path leads out")
	var door := s.door_front("ranger_station")
	var pine := s.jobs.spot_pos(FirstDays.PINE)
	t.check(door.distance_to(pine) > s.tuning.num("map.home_reveal_radius"), "the pine lies past the mapped home area")
	t.check(s.first.walk_seconds() <= s.tuning.num("first_days.walk_most_seconds"), "within the tuned walk time")
	var last: Vector2i = (path[path.size() - 1] as Array)[0]
	t.check(Vector2(last).distance_to(pine) < 5.0, "the path ends at the tree")
	for e: Array in path:
		t.check(not s.world.is_solid(e[0]), "the path is walkable at %s" % e[0])
	t.check(not s.world.is_solid(Vector2i(pine)), "the pine lies on open ground")


func test_cutting_gives_firewood_and_one_board(t: TestCase) -> void:
	var s := _fd()
	s.backpack.add("axe")
	s.jobs.update(true)
	var cuts := s.tuning.integer("first_days.cuts")
	for i in cuts - 1:
		s.jobs.work_spot("fd_pine")
		t.check(not s.jobs.spots_done.has("fd_pine"), "not done after cut %d" % (i + 1))
		t.equal(s.jobs.spot_sprite("fd_pine"), "obj_downed_pine_%d" % (i + 1), "the tree shows cut %d" % (i + 1))
	s.jobs.work_spot("fd_pine")
	t.check(s.jobs.spots_done.has("fd_pine"), "done after %d cuts" % cuts)
	t.equal(s.jobs.spot_sprite("fd_pine"), "obj_root_plate", "the root plate stays")
	t.equal(s.backpack.count("firewood"), s.tuning.integer("first_days.firewood"), "the tuned firewood")
	t.equal(s.backpack.count("good_board"), 1, "exactly one board")
	# The board can't be sold, dropped or given, and says why.
	var i := -1
	for k in s.backpack.size():
		if s.backpack.item_at(k) == "good_board":
			i = k
	t.check(not s.ground.drop_slot(s.backpack, i), "it can't be dropped")
	t.check(not s.ground.trash_slot(s.backpack, i), "or thrown away")
	for shop: String in s.content.ids("shops"):
		t.equal(s.shops.sell_price(shop, "good_board"), 0, "%s won't buy it" % shop)
	t.check(not (s.tuning.value("town.giftable_kinds") as Array).has(str(s.content.row("items", "good_board")["kind"])), "it can't be given")
	t.check(s.content.text("item_desc_good_board").contains("can't be sold, dropped or given"), "its text says why")


func test_naming_the_park(t: TestCase) -> void:
	var s := _fd()
	_firewood(s)
	t.check(s.crafting.recipes_known.has("carve_park_sign"), "the firewood teaches the sign")
	for bad: String in ["ab", "A name far too long for the board", "Pine*Hollow", "   ", "'--'"]:
		t.check(s.first.name_problem(bad) != "", "'%s' is refused" % bad)
	t.equal(s.first.name_problem("O'Hara's Hollow-2"), "", "letters, digits, spaces, apostrophes, hyphens")
	t.equal(s.content.text("title_park"), "Dusk River Park", "Dusk River Park before a name")
	_sign(s, "Pine Hollow")
	t.equal(s.first.park_name, "Pine Hollow", "the park is named")
	t.check(s.save_path.ends_with("park_pine_hollow.json"), "the save file takes the name: %s" % s.save_path)
	t.check(FileAccess.file_exists(s.save_path), "and is written")
	t.equal(s.first.carve("Other Name"), "fd_name_set", "the name can't be changed later")
	t.equal(s.first.sign_sprite(), "obj_park_sign", "the sign is carved")
	var on_sign := false
	for tile: Vector2i in s.signs.placed:
		if str(s.signs.placed[tile]["item"]) == "park_sign":
			on_sign = true
	t.check(on_sign, "the sign stands by the path")
	t.equal(s.content.text("title_park"), "Pine Hollow", "the title sign")
	t.check(s.content.text("radio_header").begins_with("Pine Hollow"), "a radio line")
	t.check(s.content.text("region_sub_lantern_meadows").begins_with("Pine Hollow"), "the area sign")
	t.check(s.content.text("meet_welcome_lyle").contains("Pine Hollow"), "a townsperson line")
	t.check(s.content.text("park_title").begins_with("Pine Hollow"), "the park's own page")
	t.check(s.content.fill(str(s.content.row("dialogue", "lyle_fd_named")["text"])).begins_with("Pine Hollow"), "the mayor's line about it")
	# Another park can't take a name already used by a save.
	var s2 := TestCase.new_first_days_session()
	s2.save_path = "user://test_saves/other.json"
	t.equal(s2.first.name_problem("Pine Hollow"), "fd_name_taken", "one save per park")
	DirAccess.remove_absolute(s.save_path)


func test_storm_mess_kindling_then_mayor(t: TestCase) -> void:
	var s := _fd()
	_firewood(s)
	_sign(s)
	var box: Inventory = s.structures.chests[FirstDays.WOOD_STORE]
	_storm(s)
	t.equal(box.count("kindling"), 3, "each branch gave kindling to station storage")
	t.check(s.first.kindling_full(), "the basket shows it")
	t.check(s.jobs.is_done("fd_storm"), "the storm mess is cleared")
	t.check(s.town_open, "the gate to town is open")
	t.check(s.jobs.is_active("fd_mayor") and s.jobs.pinned == "fd_mayor", "Meet the Mayor arrives, pinned")
	t.equal(s.first.wood_level(), 3, "the wood box is heaped")
	s.town.met["lyle"] = true
	s.jobs.update(true)
	t.check(s.jobs.is_done("fd_mayor"), "meeting the mayor finishes it")
	t.equal(_active(s).size(), 0, "then the clipboard is empty")
	s.enter_building(Home.STATION)
	t.check(not s.jobs.known.has("fd_desk"), "no Desk's a mess (tracker #135)")


## Mark, 25 Dec: Duskwood is the whole forest; the park is Dusk River Park,
## already on the naming card, to keep or to type over.
func test_the_card_starts_with_the_parks_own_name(t: TestCase) -> void:
	var s := _fd()
	_firewood(s)
	var card := NamingCard.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(card)
	card.setup(s)
	if not card.is_inside_tree():
		await (Engine.get_main_loop() as SceneTree).process_frame   # the tree starts after the first test does
	card.open()
	t.equal(card._edit.text, "Dusk River Park", "filled in")
	t.equal(s.first.name_problem(card._edit.text), "", "and it can be kept")
	card.free()


## 0.11.78: a name can be used once, so a second park is
## offered the first free number instead of a name that is refused.
func test_the_card_offers_a_name_that_is_free(t: TestCase) -> void:
	var s := _fd()
	var dir := s.save_path.get_base_dir() + "/"
	var made: Array[String] = []
	for taken: String in ["Dusk River Park", "Dusk River Park 2"]:
		var path := FirstDays.path_for(taken, dir)
		t.check(not FileAccess.file_exists(path), "%s starts free" % taken)
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string("{}")
		f.close()
		made.append(path)
		t.equal(s.first.name_problem(taken), "fd_name_taken", "%s is now taken" % taken)
		var next := "Dusk River Park %d" % (made.size() + 1)
		t.equal(s.first.offered_name(), next, "so %s is offered" % next)
		t.equal(s.first.name_problem(next), "", "and it can be kept")
	var card := NamingCard.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(card)
	card.setup(s)
	if not card.is_inside_tree():
		await (Engine.get_main_loop() as SceneTree).process_frame
	card.open()
	t.equal(card._edit.text, "Dusk River Park 3", "the card has it filled in")
	card.free()
	for path in made:
		DirAccess.remove_absolute(path)
	t.equal(s.first.offered_name(), "Dusk River Park", "with none taken, the park's own name")


## Tracker #135 and #136 (0.10.26): the station has no dusty or messy pieces
## and no trash bucket; the first trash can waits in the supply closet.
func test_the_station_is_tidy_and_the_can_is_in_the_closet(t: TestCase) -> void:
	var s := _fd()
	for id in ["station_papers", "station_shelf", "station_boots", "station_can"]:
		t.check(not s.jobs.spot_shown(id), "%s is gone" % id)
	t.equal((s.structures.shelves["ranger_station"] as Inventory).count("trash_can"), 1, "a trash can in the supply closet")
	_firewood(s)
	_sign(s)
	_storm(s)
	t.check(s.jobs.is_done("fd_storm"), "the storm mess is done with the closet's can")
	# The older tests' opening keeps its pieces.
	var old := TestCase.new_session()
	t.check(old.jobs.spot_shown("station_papers") and old.jobs.spot_shown("station_can"), "the old opening keeps them")


func test_the_first_night_plays_once_and_waits_for_a_sleep(t: TestCase) -> void:
	var s := _fd()
	var plays := [0]
	s.first.night_due.connect(func() -> void:
		plays[0] += 1
		s.first.after_night())
	s.rest.collapse()
	t.equal(plays[0], 0, "a collapse on night one doesn't play it")
	t.check(not s.first.night_seen, "it waits")
	TestCase.put(s, {"map": Home.STATION})
	s.rest.sleep()
	t.equal(plays[0], 1, "the next sleep plays it")
	t.check(s.first.night_seen, "seen")
	s.rest.sleep()
	t.equal(plays[0], 1, "never twice in one save")
	s.save_game()
	var s2 := TestCase.new_first_days_session()
	s2.save_path = s.save_path
	t.equal(s2.load_game(), "", "loads")
	t.check(s2.first.night_seen, "seen stays seen after a reload")
	s2.first.night_due.connect(func() -> void: plays[0] += 1)
	s2.rest.sleep()
	t.equal(plays[0], 1, "still once")


func test_the_trace_is_on_the_sign(t: TestCase) -> void:
	var s := _fd()
	_firewood(s)
	_sign(s)
	t.equal(s.first.sign_sprite(), "obj_park_sign", "before the night")
	s.first.night_due.connect(func() -> void: s.first.after_night())
	TestCase.put(s, {"map": Home.STATION})
	s.rest.sleep()
	t.equal(s.first.sign_sprite(), "obj_park_sign_moss", "the morning after")


func test_survey_the_gate_area(t: TestCase) -> void:
	var s := _fd()
	_chain(s)
	t.check(not s.jobs.known.has("fd_survey"), "not on day 1")
	s.first.night_due.connect(func() -> void: s.first.after_night())
	TestCase.put(s, {"map": Home.STATION})
	s.rest.sleep()
	s.jobs.morning(false)
	t.check(s.jobs.is_active("fd_survey") and s.jobs.pinned == "fd_survey", "day 2 gives Survey the Gate Area, pinned")
	var pts: Array = s.tuning.value("first_days.survey_at")
	t.equal(pts.size(), 3, "three spots")
	# Tracker #137: each spot is flagged on the ground and the map until surveyed.
	var marks := s.jobs.pages.map_marks().filter(func(m: Dictionary) -> bool: return str(m["key"]) == "fd_survey")
	t.equal(marks.size(), 3, "all three on the map")
	t.check(float(marks[0]["r"]) > 0.0, "with how near is near enough")
	for k in 3:
		t.check(s.jobs.spot_shown("fd_survey_%d" % (k + 1)), "spot %d is flagged" % k)
		t.check(s.jobs.spot_pos("fd_survey_%d" % (k + 1)).distance_to(Vector2(float(pts[k][0]) + 0.5, float(pts[k][1]) + 0.5)) < 1.0, "the flag is on the spot")
	# In any order, each counted once.
	for idx in [2, 0, 2, 1]:
		var p: Array = pts[idx]
		_survey_at(s, Vector2(float(p[0]) + 0.5, float(p[1]) + 0.5))
		t.equal(int(s.jobs.known["fd_survey"]["counts"].get(str(idx), 0)) >= 1, true, "spot %d counted" % idx)
		s.jobs.update(true)
		t.check(not s.jobs.spot_shown("fd_survey_%d" % (idx + 1)) or s.jobs.is_done("fd_survey"), "its flag comes down")
	t.check(s.jobs.is_done("fd_survey"), "all three: done")
	var card := s.jobs.take_card_to_show()
	while not card.is_empty() and str(card.get("key", "")) != "fd_survey":
		card = s.jobs.take_card_to_show()
	t.check(not card.is_empty(), "its finishing card")
	t.check((card.get("unlocked", []) as Array).size() >= 2, "brings the first choice: %s" % str(card.get("unlocked", [])))
	t.check(not s.jobs.known.has("open_pond"), "Kettle Pond waits for the Old Cabin (Mark, 23 Dec)")
	for j in ["open_cabin", "open_outlook"]:
		t.check(s.jobs.is_active(j), "%s is a choice" % j)
	t.check(s.first.open_count() <= s.tuning.integer("first_days.cap"), "within the first week's cap")


func test_the_first_week_cap_holds_jobs_back(t: TestCase) -> void:
	var s := _fd()
	_chain(s)
	var cap := s.tuning.integer("first_days.cap")
	var ids := ["reopen_pond_trail", "open_cabin", "open_outlook", "open_pond", "open_tower", "spruce_gate"]
	var given: Array[String] = []
	for id: String in ids:
		if not s.first.hold_back(id):
			s.jobs.add(id, "given")
			given.append(id)
	t.equal(s.first.open_count(), cap, "no more than %d open jobs" % cap)
	t.equal(s.first.held.size(), ids.size() - cap, "the rest are held back")
	var first_held := str(s.first.held[0])
	s.jobs.debug_finish(given[0])
	s.jobs.update(true)
	t.check(s.jobs.known.has(first_held), "a slot frees: the oldest held job arrives")
	# Day 8: the cap lifts.
	while s.clock.absolute_day() + 1 < 8:
		s.clock.start_next_day()
	s.jobs.update(true)
	t.check(not s.first.cap_on(), "the cap lifts on day 8")
	t.check(s.first.held.is_empty(), "everything held has arrived")
	t.check(s.content.text("fd_can_wait") != "", "first-week cards say it can wait")


func test_quitting_saves_exactly(t: TestCase) -> void:
	var s := _fd()
	_firewood(s)
	TestCase.put(s, Vector2(40.3, 1441.7))
	s.debug.set_time(21 * 60 + 40)
	s.selected_slot = 2
	s.save_game()   # what quitting (pause menu or window) does
	var s2 := TestCase.new_first_days_session()
	s2.save_path = s.save_path
	t.equal(s2.load_game(), "", "loads")
	t.check(s2.place.park_pos().distance_to(Vector2(40.3, 1441.7)) < 0.01, "the same spot, mid-walk")
	t.equal(s2.clock.minute, s.clock.minute, "the same time (9:40 pm)")
	t.equal(s2.current_weather(), s.current_weather(), "the same weather")
	t.equal(s2.backpack.to_array(), s.backpack.to_array(), "the same pack")
	t.equal(s2.selected_slot, s.selected_slot, "the same thing in hand")
	t.equal(s2.jobs.to_dict(), s.jobs.to_dict(), "the same job progress")
	t.equal(s2.first.to_dict(), s.first.to_dict(), "the same First Days state")


func test_a_collapse_keeps_the_day(t: TestCase) -> void:
	var s := _fd()
	_firewood(s)
	s.park.money.earn(s.park.today(), "jobs", 1000)
	var wallet := s.park.money.wallet
	var fee := s.rest.rescue_fee()
	var saves := [0]
	s.saved.connect(func(_ok: bool) -> void: saves[0] += 1)
	s.rest.collapse()
	t.check(s.jobs.is_done("fd_firewood"), "the day's job stays done")
	t.check(s.jobs.spots_done.has("fd_pine"), "the tree stays cut")
	t.check(s.crafting.recipes_known.has("carve_park_sign"), "what was learned stays learned")
	t.equal(s.park.money.wallet, wallet - fee, "the fee is taken once")
	t.equal(saves[0], 1, "and the game has saved")


func test_sleeping_saves_in_every_bed(t: TestCase) -> void:
	var s := _fd()
	var saves := [0]
	s.saved.connect(func(_ok: bool) -> void: saves[0] += 1)
	s.first.night_due.connect(func() -> void: s.first.after_night())
	TestCase.put(s, {"map": Home.STATION})
	s.rest.sleep()
	t.equal(saves[0], 1, "the station bed saves")
	TestCase.put(s, {"map": "test_cabin"})
	s.rest.sleep()
	t.equal(saves[0], 2, "a cabin bed saves")
	TestCase.put(s, {"map": Place.PARK})
	s.camping.camp = {"bed": Vector2i(30, 1444), "fire": Vector2i(31, 1444), "fire_minutes": 0}
	s.camping.camp_sleep()
	t.equal(saves[0], 3, "a bedroll camp saves")


## Tracker #199 (Mark, 20 Dec): a site's job held by the first-week cap is
## not lost, and its notice post says so; once it arrives the post doesn't.
func test_a_held_sites_notice_says_it_waits(t: TestCase) -> void:
	var s := _fd()
	_chain(s)
	if not s.jobs.known.has("fd_survey"):
		s.jobs.add("fd_survey", "given")
	s.jobs.debug_finish("fd_survey")
	s.jobs.update(true)
	for id: String in ["reopen_pond_trail", "open_cabin", "open_outlook", "open_pond", "open_tower"]:
		if not s.jobs.known.has(id) and not s.first.hold_back(id):
			s.jobs.add(id, "given")
	s.sites.sites_found["trout_pool"] = true
	s.jobs.update(true)
	t.check(s.first.held.has("open_trout_pool"), "the clipboard is full: the Trout Pool's job is held")
	var said := []
	s.note_read.connect(func(x: String) -> void: said.append(x))
	s.visit.leave_town()
	TestCase.put(s, s.regions.notice_pos("trout_pool") + Vector2(0, 1))
	s.regions.interact(s.place.park_pos(), 1.2)
	t.check(said.size() == 1 and str(said[0]).contains(s.content.text("rg_notice_held")), "the notice says the job waits for room")
	s.jobs.debug_finish("open_cabin")
	s.jobs.debug_finish("open_outlook")
	s.jobs.update(true)
	t.check(s.jobs.known.has("open_trout_pool"), "slots free: the job arrives, after the one held before it")
	s.regions.interact(s.place.park_pos(), 1.2)
	t.check(said.size() == 2 and not str(said[1]).contains(s.content.text("rg_notice_held")), "and the notice no longer says it waits")


# --- the Polish Pass (M2 piece 8) ------------------------------------------------------

## Acceptance 1: the Chief speaks before anything else, and says it's the
## first day; the first job's hint starts from it.
func test_the_chief_opens_the_first_day(t: TestCase) -> void:
	var s := GameSession.new()
	s.save_path = "user://test_saves/slot_test.json"
	var heard := []
	s.message.connect(func(x: String) -> void: heard.append(x))
	s.note_read.connect(func(x: String) -> void: heard.append(x))
	s.radio_heard.connect(func(l: PackedStringArray) -> void: heard.append("\n".join(l)))
	s.new_game(12345)
	t.equal(heard.size(), 0, "nothing is said before the Chief: %s" % [heard])
	s.first.greet()
	t.equal(heard.size(), 1, "the Chief, on the radio")
	t.check(str(heard[0]).contains("First day on the job") and str(heard[0]).contains("we trust you"), "it's your first day, and you're trusted")
	s.after_reading()
	t.equal(str(heard[-1]), s.content.text("fd_hint_fd_firewood"), "then the first job")
	s.after_reading()
	t.equal(heard.size(), 2, "each once")


## The first job's hint isn't lost with a game left while the Chief talks.
func test_the_first_hint_comes_after_a_load(t: TestCase) -> void:
	var s := TestCase.new_first_days_session()
	s.first.greet()
	var s2 := TestCase.new_first_days_session()
	s2.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	var heard := []
	s2.message.connect(func(x: String) -> void: heard.append(x))
	s2.jobs.update(true)
	t.check(heard.has(s2.content.text("fd_hint_fd_firewood")), "said when the game goes on")


func test_the_chief_ends_the_first_day(t: TestCase) -> void:
	var s := _fd()
	s.first.skip_night()
	TestCase.put(s, {"map": Home.STATION})
	var heard := []
	s.radio_heard.connect(func(l: PackedStringArray) -> void: heard.append("\n".join(l)))
	_firewood(s)
	var day := s.clock.absolute_day()
	s.rest._cf_sleep({"kind": "sleep"}, true)
	t.equal(heard.size(), 1, "the Chief says good night")
	t.check(str(heard[0]).contains(s.content.text("fd_goodnight_fd_firewood")), "about what you did")
	t.equal(s.clock.absolute_day(), day, "not asleep yet")
	s.after_reading()
	t.equal(s.clock.absolute_day(), day + 1, "then to sleep")
	s.rest._cf_sleep({"kind": "sleep"}, true)
	t.equal(heard.size(), 1, "only on the first day")
	t.equal(s.clock.absolute_day(), day + 2, "the next night has no radio")
