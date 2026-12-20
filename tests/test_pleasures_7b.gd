extends RefCounted
## Phase 7b, A full life, stage two (docs/Phase 7 Spec.md): passing time
## and the vignettes, the quiet activities, books and lending, hobbies, the
## evening journal, the slow day, cooking with time, the free library.


func _full() -> GameSession:
	var s := TestCase.new_session()
	s.wellbeing.new_game("full")
	s.wellbeing.sign_in("full", 6, 0)
	return s


func _home(s: GameSession) -> void:
	s.location = Home.STATION
	s.interior_pos = s.clear_spot(s.interiors[Home.STATION], (s.interiors[Home.STATION] as InteriorLayout).entry)


## Outdoors beside water: a dry tile next to the lake or pond.
func _by_water(s: GameSession) -> bool:
	s.location = ""
	s.in_town = false
	var c := Vector2i(s.world.spawn("pond"))
	for r in range(1, 40):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var t := c + Vector2i(dx, dy)
				if s.world.is_solid(t) or s.world.ground_at(t) in Pastimes.WATER:
					continue
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if s.world.ground_at(t + d) in Pastimes.WATER:
						s.outdoor_pos = Vector2(t) + Vector2(0.5, 0.5)
						return true
	return false


func _run(s: GameSession) -> String:
	var line := ""
	var n := 0
	while s.pastimes.is_active() and n < 200:
		s.pastimes.tick()
		n += 1
	return line


func _give_book(s: GameSession, id: String) -> void:
	s.backpack.add(str(s.content.row("ranger_books", id)["item"]), 1)


# --- passing time ------------------------------------------------------------------------

func test_reading_at_home_passes_time_and_reads_chapters(t: TestCase) -> void:
	var s := _full()
	_home(s)
	t.check(s.pastimes.problem("read") == "pt_why_book", "no book, no reading")
	_give_book(s, "small_hours")
	t.equal(s.pastimes.problem("read"), "", "a book in the pack")
	s.clock.set_minute(600)
	t.check(s.pastimes.begin("read", 60), "reading begins")
	t.equal(str(s.pastimes.active["vignette"]), "vig_read_stove", "by the stove")
	_run(s)
	t.equal(s.clock.minute, 660, "an hour passed")
	t.equal(float(s.pastimes.chapters["small_hours"]), 1.0, "a chapter read")
	t.equal(int(s.wellbeing.today["pleasures"]["read"]), 60, "and counted for the day")


func test_stopping_early_still_counts_and_skipping_jumps(t: TestCase) -> void:
	var s := _full()
	_home(s)
	s.clock.set_minute(600)
	s.pastimes.begin("sit_quietly", 60)
	s.pastimes.tick()
	s.pastimes.tick()
	s.pastimes.end(false)
	t.equal(int(s.wellbeing.today["pleasures"]["sit_quietly"]), 20, "stopped after twenty minutes: twenty count")
	t.equal(s.clock.minute, 620, "and no more time passed")
	s.pastimes.begin("sit_quietly", 60)
	s.pastimes.end(true)
	t.equal(s.clock.minute, 680, "skipping passes the rest at once")
	t.equal(int(s.wellbeing.today["pleasures"]["sit_quietly"]), 80, "and it all counts")


func test_activities_need_their_place_season_and_hour(t: TestCase) -> void:
	var s := _full()
	t.check(_by_water(s), "found the water's edge")
	t.check(s.pastimes.places_here().has("water"), "by the water")
	s.clock.season = 0
	t.equal(s.pastimes.problem("swim"), "pt_why_season", "no swimming in spring")
	s.clock.season = 1
	s.clock.set_minute(780)
	s.weather.today = ["clear", "clear", "clear"]
	t.equal(s.pastimes.problem("swim"), "", "a summer swim")
	t.equal(s.pastimes.problem("stargaze"), "pt_why_night", "stars after dark")
	t.equal(s.pastimes.problem("skate"), "pt_why_place", "no ice in summer")
	_home(s)
	t.check(s.pastimes.problem("swim") != "", "no swimming in the station")
	t.equal(s.pastimes.problem("wash"), "", "a wash at home")


func test_a_pleasure_lifts_and_more_adds_nothing_past_a_point(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	var base := wb._fresh_today()
	base["meals"] = {"breakfast": true, "lunch": true}
	base["steps"] = 10
	base["contacts"] = {"wren": 1}
	var sleep := {"place": "own", "hours": 8.0}
	var none := wb._score_day(base, sleep, false, false, false)
	var hour := base.duplicate(true)
	hour["pleasures"] = {"read": 60}
	var three := base.duplicate(true)
	three["pleasures"] = {"read": 180}
	var a := wb._score_day(hour, sleep, false, false, false)
	var b := wb._score_day(three, sleep, false, false, false)
	t.check(float(a["mind"]) > float(none["mind"]), "an hour's reading lifts Mind")
	t.equal(float(b["mind"]), float(a["mind"]), "three hours adds nothing more")
	var lots := base.duplicate(true)
	lots["pleasures"] = {"read": 60, "sit_while": 60, "sit_quietly": 60, "birdwatch": 60, "sketch": 60, "stargaze": 60}
	var c := wb._score_day(lots, sleep, false, false, false)
	t.check(float(c["mind"]) - float(none["mind"]) <= wb.w("pleasure_most") + 0.31, "pleasures together have a ceiling")


func test_just_the_job_has_the_comforts_but_no_threads(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.wellbeing.new_game("job")
	_home(s)
	s.clock.set_minute(600)
	t.check(s.pastimes.begin("sit_quietly", 30), "quiet activities are there in Just the job")
	_run(s)
	t.check((s.wellbeing.today["pleasures"] as Dictionary).is_empty(), "but nothing is counted")


# --- the slow day --------------------------------------------------------------------------

func _low_morning(s: GameSession) -> void:
	for th: String in Wellbeing.THREADS:
		s.wellbeing.values[th] = -0.9
	for i in s.wellbeing.days.size():
		s.wellbeing.days[i]["score"] = {"body": -1.0, "mind": -1.0, "heart": -1.0}
	s.clock.set_minute(1320)
	s.wellbeing.on_sleep("own")
	s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))


func test_a_slow_day_comes_only_after_warnings(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	for i in 7:
		s.clock.start_next_day()
	for i in 7:
		wb.days.append({"abs": i, "score": {"body": -1.0, "mind": -1.0, "heart": -1.0}, "f": wb._fresh_today()})
	var warnings := 0
	var slow_on := -1
	for i in 6:
		_low_morning(s)
		if wb.is_slow_day():
			slow_on = i
			break
		if wb.face == "low":
			warnings += 1
	t.check(slow_on >= 0, "a slow day after a low spell")
	t.check(warnings >= 2, "with at least two mornings' warning first (%d)" % warnings)
	t.equal(s.clock.minute, s.tuning.integer("wellbeing.slow_wake_minute"), "waking late")
	t.check(wb.is_rest_day(), "the clipboard stays shut")
	var counts := {}
	for k: String in s.jobs.order:
		counts[k] = (s.jobs.known[k]["counts"] as Dictionary).duplicate()
	s.jobs.event("talk", {"person": "wren"})
	for k: String in s.jobs.order:
		t.equal(s.jobs.known[k]["counts"], counts.get(k, {}), "no job moves on a slow day")
	var before := wb._mean()
	_low_morning(s)
	t.check(not wb.is_slow_day(), "never two in a row")
	t.check(float(wb.days[-1]["score"]["body"]) >= wb.w("slow_restore"), "a gentle slow day lifts the next morning")
	var slow_days := 1
	# The rest of the seven days from the slow day.
	for i in 5:
		_low_morning(s)
		if wb.is_slow_day():
			slow_days += 1
	t.equal(slow_days, 1, "at most one in seven days")
	t.check(before < 0.0, "it was a low spell")


func test_just_the_job_never_has_a_slow_day(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.wellbeing.new_game("job")
	for i in 10:
		_low_morning(s)
		t.check(not s.wellbeing.is_slow_day(), "no slow day in Just the job")


# --- books ---------------------------------------------------------------------------------

func test_finishing_a_book_and_a_skill_book_helps_once(t: TestCase) -> void:
	var s := _full()
	var xp0 := int(s.skills.xp.get("trailcraft", 0))
	var said := s.pastimes.read_chapters("trail_building_by_hand", 10.0)
	t.check(said.contains("Trail") or said != "", "finishing says something")
	t.check(s.pastimes.finished_books.has("trail_building_by_hand"), "finished")
	var xp1 := int(s.skills.xp.get("trailcraft", 0))
	t.check(xp1 > xp0, "the skill is helped")
	t.equal(s.pastimes.read_chapters("trail_building_by_hand", 10.0), "", "rereading is for pleasure")
	t.equal(int(s.skills.xp.get("trailcraft", 0)), xp1, "the skill is helped once only")


func test_a_cookbook_teaches_its_recipe(t: TestCase) -> void:
	var s := _full()
	t.check(not s.crafting.recipes_known.has("hearty_stew"), "not known")
	s.pastimes.read_chapters("one_pot_suppers", 9.0)
	t.check(s.crafting.recipes_known.has("hearty_stew"), "learned from the book")


func test_lending_a_book_comes_back_with_friendship(t: TestCase) -> void:
	var s := _full()
	_give_book(s, "the_lighthouse_ledger")
	var p0 := s.town.points("wren")
	var said := s.pastimes.lend("wren", "book_the_lighthouse_ledger")
	t.check(said != "", "lent")
	t.check(not s.backpack.has("book_the_lighthouse_ledger"), "out of the pack")
	t.check(s.pastimes.loves("wren", "the_lighthouse_ledger"), "Wren loves a mystery")
	for i in 15:
		s.clock.start_next_day()
	t.equal((s.structures.chests[Home.STATION] as Inventory).count("book_the_lighthouse_ledger"), 1, "back at the station")
	t.check(s.town.points("wren") - p0 >= s.tuning.integer("pastimes.lend_points_loved"), "a well-chosen book means more")
	t.check(not s.pastimes.on_talk("wren").is_empty(), "and Wren talks about it")


func test_a_book_in_town_is_lent_not_given(t: TestCase) -> void:
	var s := _full()
	t.equal(str(s.content.row("items", "book_small_hours")["kind"]), "book", "books are books")
	t.check(s.content.has("reader_tastes", "agnes"), "Agnes has her tastes")


# --- hobbies, the journal, cooking ---------------------------------------------------------

func test_a_hobby_is_noticed_after_a_few_tries(t: TestCase) -> void:
	var s := _full()
	var said := ""
	for i in s.tuning.integer("pastimes.hobby_tries"):
		said = s.pastimes.try_hobby("birdwatching")
	t.check(s.pastimes.hobbies.has("birdwatching"), "a birdwatcher now")
	t.check(said != "", "the journal notices")
	t.equal(s.pastimes.kept_up(), 1, "kept up this week")


func test_the_evening_journal_offers_three_and_writes(t: TestCase) -> void:
	var s := _full()
	s.pastimes.moment("talk", {"friend": "Wren"})
	s.pastimes.moment("water")
	s.pastimes.moment("job", {"job": "Fix the bridge"})
	s.pastimes.moment("book_done", {"book": "Small Hours"})
	var lines := s.pastimes.evening_lines()
	t.check(lines.size() >= 1 and lines.size() <= 3, "one to three lines (%d)" % lines.size())
	t.equal(s.pastimes.evening_lines(), lines, "the same while the page is open")
	s.clock.set_minute(1300)
	t.check(s.pastimes.journal_due(), "due in the evening")
	s.pastimes.write([lines[0]])
	t.equal(s.pastimes.entries.size(), 1, "written")
	t.check(bool(s.wellbeing.today["journal"]), "it counts")
	t.check(not s.pastimes.journal_due(), "once a day")
	var re := RegEx.new()
	re.compile("[0-9]")
	for l: Variant in lines:
		t.check(re.search(str(l)) == null, "no numbers: " + str(l))


func test_sleeping_without_the_page_still_sleeps(t: TestCase) -> void:
	var s := _full()
	_home(s)
	s.clock.set_minute(1300)
	var d := s.clock.absolute_day()
	s.pending_confirm = "sleep"
	s.answer_confirm(true)
	t.equal(s.clock.absolute_day(), d + 1, "with nobody to show the page, bed as before")


func test_cooking_takes_time_in_a_full_life_only(t: TestCase) -> void:
	for mode: String in ["full", "job"]:
		var s := TestCase.new_session()
		s.wellbeing.new_game(mode)
		s.crafting.learn_recipe("bean_chili")
		s.backpack.add("beans", 2)
		s.backpack.add("tomato", 1)
		_home(s)
		s.structures.stove_minutes[Home.STATION] = 600
		s.clock.set_minute(1080)
		var m0 := s.clock.minute
		t.check(s.crafting.craft("bean_chili"), "%s: cooked" % mode)
		var took := s.clock.minute - m0
		if mode == "full":
			t.check(took >= s.tuning.integer("pastimes.cook_meal_minutes"), "a proper supper takes a while (%d)" % took)
		else:
			t.equal(took, s.tuning.integer("crafting.minutes"), "Just the job: as quick as ever")


func test_townsfolk_teach_their_recipe_at_a_few_hearts(t: TestCase) -> void:
	var s := _full()
	s.debug.set_hearts("teo", s.tuning.integer("pastimes.teach_hearts"))
	var said := s.pastimes.on_talk("teo")
	t.check(s.crafting.recipes_known.has("bean_chili"), "Teo teaches his chili")
	t.check(said.size() >= 1, "and says so")


# --- the library, saving ---------------------------------------------------------------------

func test_the_little_free_library_stocks_and_swaps(t: TestCase) -> void:
	var s := _full()
	s.park.things[Vector2i(40, 1400)] = {"id": "free_library", "trash": 0, "lit": 0, "tipped": false}
	for i in 8:
		s.clock.start_next_day()
	t.check(not s.pastimes.library_stock.is_empty(), "a book has turned up")
	var said := s.pastimes.use_library()
	t.check(said != "", "X at the box")
	var has_book := false
	for r: Dictionary in s.content.rows("ranger_books"):
		has_book = has_book or s.backpack.has(str(r["item"]))
	t.check(has_book, "a book to read")


func test_7b_state_survives_saving(t: TestCase) -> void:
	var s := _full()
	_give_book(s, "small_hours")
	s.pastimes.read_chapters("small_hours", 1.0)
	s.pastimes.try_hobby("sketching")
	s.pastimes.moment("water")
	s.pastimes.write(["The lake was very still today."])
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var s2 := GameSession.new()
	s2.from_dict(d)
	t.equal(s2.pastimes.to_dict(), s.pastimes.to_dict(), "everything as it was")


func test_every_vignette_and_new_picture_is_in(t: TestCase) -> void:
	var s := _full()
	for r: Dictionary in s.content.rows("wellbeing_activities"):
		for k: String in r["vignettes"]:
			t.check(Art.has_picture("vig_" + str(r["vignettes"][k])), "vignette " + str(r["vignettes"][k]))
		t.check(s.content.has("text", "pt_" + str(r["id"])), "a name for " + str(r["id"]))
	for r: Dictionary in s.content.rows("ranger_books"):
		t.check(Art.has_picture(str(s.content.row("items", str(r["item"]))["icon"])), "a cover for " + str(r["id"]))
	for p: String in ["handbook_cover", "handbook_welcome", "obj_free_library", "item_sketchbook", "item_star_chart", "item_bird_list"]:
		t.check(Art.has_picture(p), p)


func test_no_numbers_in_7b_lines(t: TestCase) -> void:
	var s := _full()
	var re := RegEx.new()
	re.compile("[0-9%]")
	for r: Dictionary in s.content.rows("text"):
		var id := str(r["id"])
		if id.begins_with("pt_") or id.begins_with("wb_hb_") or id.begins_with("wb_teach_"):
			t.check(re.search(str(r["text"])) == null, "no digits: " + id)
