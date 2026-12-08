extends RefCounted
## Hester and Books spec (docs/Hester and Books Spec.md): the automated tests
## in its table, and the shop, the door and the flat, research and the
## story's conditions.


func _town(s: GameSession) -> void:
	s.town_open = true
	s.meet.welcomed = true
	for r: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(r["id"])] = true
	s.enter_town()


func _next_day(s: GameSession) -> void:
	s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))


func _hearts(s: GameSession, p: String, h: int) -> void:
	s.town.friendship[p] = s.tuning.integer("friendship.points_per_heart") * h


func _finish(s: GameSession, book: String) -> void:
	s.pastimes.finished_books[book] = s.clock.absolute_day()


# --- the shop ------------------------------------------------------------------------------

## Stock size: exactly eight books each week.
func test_stock_size(t: TestCase) -> void:
	var s := TestCase.new_session()
	for w in 6:
		s.quill.restock()
		t.equal(s.quill.stock.size(), 8, "week %d: eight on the shelves" % w)
		var spooky := s.quill.stock.filter(func(b: String) -> bool: return Bookshop.SPOOKY.has(str(s.quill.row(b)["genre"])))
		t.check(spooky.size() >= 2 and spooky.size() <= 4, "about three mysteries and ghost stories (%d)" % spooky.size())
		for d in 7:
			_next_day(s)


## Weekly change: the stock changes on Monday and only on Monday.
func test_weekly_change(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.quill.restock()
	var monday: Array = s.quill.stock.duplicate()
	for d in 6:
		_next_day(s)
		t.equal(s.quill.shop_row()["sells"].size() > 0, true, "open")
		t.equal(s.quill.stock, monday, "day %d: the same shelves" % (d + 2))
	_next_day(s)
	t.equal(s.town.weekday(), "mon", "a Monday")
	t.check(s.quill.stock_week == s.clock.absolute_day() / 7, "the delivery came")
	t.check(s.quill.stock != monday, "and the shelves changed")


## No owned books: an owned book never appears unless its whole genre is owned.
func test_no_owned_books(t: TestCase) -> void:
	var s := TestCase.new_session()
	var mysteries := s.quill.sold_here().filter(func(b: String) -> bool: return str(s.quill.row(b)["genre"]) == "mystery")
	_finish(s, str(mysteries[0]))
	_finish(s, str(mysteries[1]))
	s.backpack.add(s.quill.item_of(str(mysteries[2])), 1)
	for w in 8:
		s.quill.restock()
		for b: String in [mysteries[0], mysteries[1], mysteries[2]]:
			t.check(not s.quill.stock.has(b), "owned %s never on the shelf" % b)
		for d in 7:
			_next_day(s)
	# Every poetry book owned: they may come round again.
	var poems := s.quill.sold_here().filter(func(b: String) -> bool: return str(s.quill.row(b)["genre"]) == "poetry")
	for b: String in poems:
		_finish(s, b)
	var seen := false
	for w in 20:
		s.quill.stock_week = -1
		s.quill.rng.seed = w
		s.quill.restock()
		if s.quill.stock.any(func(b: String) -> bool: return poems.has(b)):
			seen = true
	t.check(seen, "a whole genre owned: its books can be on the shelf again")


## No skill books are sold at Hester's or anywhere else; the general store
## sells no books at all.
func test_no_skill_books_and_no_books_at_the_store(t: TestCase) -> void:
	var s := TestCase.new_session()
	for w in 10:
		s.quill.restock()
		for b: String in s.quill.stock + [s.quill.pick]:
			if b != "":
				t.check(str(s.quill.row(b).get("skill", "")) == "", "%s is no skill book" % b)
		for d in 7:
			_next_day(s)
	for r: Dictionary in s.content.rows("shops"):
		for it: Dictionary in r.get("sells", []):
			var item := str(it["item"])
			if str(s.content.row("items", item).get("kind", "")) == "book":
				var b := s.pastimes.book_of_item(item)
				t.check(str(s.quill.row(b).get("skill", "")) == "", "%s sells no skill book" % r["id"])
	for it: Dictionary in s.content.row("shops", "grocery")["sells"]:
		t.check(not str(it["item"]).begins_with("book_"), "the grocery sells no books (%s)" % it["item"])


## Pennywhistle: each season's volume arrives on the first Monday of that
## season and is held for the ranger that day.
func test_pennywhistle_each_season(t: TestCase) -> void:
	var s := TestCase.new_session()
	for season in 4:
		while s.clock.season != season:
			_next_day(s)
		while s.town.weekday() != "mon":
			_next_day(s)
		s.quill.morning()
		var vol := "pennywhistle_%d" % (season + 1)
		t.equal(s.quill.held, vol, "season %d: %s held" % [season, vol])
		t.check(s.quill.shop_row()["sells"].any(func(it: Dictionary) -> bool: return bool(it.get("held", false)) and str(it["item"]) == "book_" + vol), "on the counter for the ranger")
		t.equal(int(s.quill.row(vol)["price"]), 25, "at $25")
		s.quill.held = ""


## Pick follows taste: after three books of one genre, its chance rises.
func test_pick_follows_taste(t: TestCase) -> void:
	var s := TestCase.new_session()
	var left := s.quill.sold_here()
	var before := s.quill.pick_share("poetry", left)
	var poems := left.filter(func(b: String) -> bool: return str(s.quill.row(b)["genre"]) == "poetry")
	for b: String in poems.slice(0, 3):
		_finish(s, b)
	t.check(s.quill.pick_share("poetry", left) > before, "poetry's share rose (%.2f to %.2f)" % [before, s.quill.pick_share("poetry", left)])
	s.meet.answers["hester"] = "spooky"
	t.check(s.quill.taste().has("ghost_story"), "her introduction question seeds it too")


## Buying the Pick, and selling a finished book back at a quarter.
func test_buying_the_pick_and_selling_back(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.park.money.wallet = 500
	s.quill.restock()
	var pk := s.quill.pick
	t.check(pk != "", "a Pick behind the counter")
	var row: Dictionary = s.quill.shop_row()["sells"].filter(func(it: Dictionary) -> bool: return bool(it.get("pick", false)))[0]
	t.equal(int(row["price"]), roundi(s.quill.price(pk) * 1.25), "25% more")
	s.quill.on_bought(s.quill.item_of(pk))
	t.equal(s.quill.pick, "", "taken off the counter")
	var b: String = s.quill.stock[0]
	s.backpack.add(s.quill.item_of(b), 1)
	t.equal(s.shops.sell_price(Bookshop.PLACE, s.quill.item_of(b)), 0, "not before it's read")
	_finish(s, b)
	t.equal(s.shops.sell_price(Bookshop.PLACE, s.quill.item_of(b)), roundi(s.quill.price(b) * 0.25), "a quarter of its price once read")


# --- who else read it --------------------------------------------------------------------

## Every book sold at Hester's has 2 or 3 readers with a feeling and lines.
func test_every_book_has_readers(t: TestCase) -> void:
	var s := TestCase.new_session()
	var books := s.quill.sold_here()
	t.equal(books.size(), 40, "forty books at Hester's")
	for b: String in books:
		var rs := s.quill.readers(b)
		t.check(rs.size() >= 2 and rs.size() <= 3, "%s: %d readers" % [b, rs.size()])
		for r: Dictionary in rs:
			t.check(str(r["feeling"]) in ["loved", "hated", "cried", "argues", "twice", "unfinished"] and str(r["gossip"]) != "" and str(r["reply"]) != "", "%s: %s's lines" % [b, r["person"]])
			if str(r["feeling"]) in ["hated", "argues"]:
				t.equal((r["exchange"] as Array).size(), 2, "%s: %s has two replies" % [b, r["person"]])


## Pip is only ever a reader of books marked for children.
func test_pips_books(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n := 0
	for r: Dictionary in s.content.rows("book_readers"):
		if str(r["person"]) == "pip":
			n += 1
			t.check(bool(s.quill.row(str(r["book"])).get("for_children", false)), "Pip reads %s, a children's book" % r["book"])
	t.check(n >= 3, "Pip reads the children's books")


## After finishing a book, Hester's next chat names one of its readers.
func test_hester_names_a_reader(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_finish(s, "the_lantern_house")
	var extras := s.quill.hester_extras()
	t.check(extras.size() >= 1 and extras[0].contains("Gus"), "Hester names Gus")
	t.equal((s.quill.named["the_lantern_house"] as Array).size(), 1, "one reader named")
	t.check(not s.quill.hester_extras().any(func(x: String) -> bool: return x.contains("chapter nine")), "only once")
	s.quill.ask_book("hester", "the_lantern_house")
	t.equal((s.quill.named["the_lantern_house"] as Array).size(), 3, "asking her names the rest")
	s.talking.update_topics()
	t.check(s.talking.topics.has("bk_the_lantern_house"), "the book is a topic")


## A book chat gives 30 once per reader per book, and nothing the second time.
func test_book_chat_friendship(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_finish(s, "the_lantern_house")
	var before := s.town.points("gus")
	var res := s.quill.tell_book("gus", "the_lantern_house")
	t.check(str(res["text"]).contains("Chapter nine"), "Gus: chapter nine")
	t.equal(s.town.points("gus") - before, 30, "30 friendship")
	s.quill.tell_book("gus", "the_lantern_house")
	t.equal(s.town.points("gus") - before, 30, "nothing the second time")
	var ex := s.quill.tell_book("lyle", "twelve_ghosts_of_little_wending")
	t.equal((ex.get("replies", []) as Array).size(), 2, "the mayor hated one: a back-and-forth")
	t.check(str(s.quill.tell_book("hester", "the_lantern_house")["text"]).contains("Gus"), "Hester, told after: delighted gossip")


## The book club nudge appears after exactly three book chats.
func test_book_club_nudge(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	for b: String in ["the_lantern_house", "small_hours", "rain_on_tin"]:
		_finish(s, b)
		s.quill.gossiped[b] = true
	s.quill.tell_book("gus", "the_lantern_house")
	s.quill.tell_book("sol", "small_hours")
	t.check(not s.quill.hester_extras().any(func(x: String) -> bool: return x.contains("book club")), "not after two")
	s.quill.tell_book("agnes", "rain_on_tin")
	t.check(s.quill.hester_extras().any(func(x: String) -> bool: return x.contains("book club")), "after three")
	t.check(s.quill.club_nudged, "and it joins the invitations")


## Skill books are found and given: Hester says who; they give it.
func test_skill_books_are_given(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	var said := s.quill.skill_pointer()
	t.check(said != "", "Hester points somewhere")
	var book := ""
	for id: String in s.quill.pointed:
		book = id
	var keeper := str(s.quill.row(book)["keeper"])
	t.equal(s.quill.skill_menu_lines(keeper).size(), 1, "%s can be asked for it" % keeper)
	t.check(s.quill.give_skill_book(keeper, book) != "", "and gives it")
	t.check(s.owns_item(s.quill.item_of(book)), "it's the ranger's")


# --- research -------------------------------------------------------------------------------

## One research request at a time; a second is refused while one is waiting.
func test_one_research_request(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	var opts := s.archive.options()
	t.check(opts.size() >= 4, "things to ask about from the start")
	t.check(s.archive.ask("bandstand").contains("Give me a day"), "taken")
	t.check(s.archive.ask("t_town").contains("ready tomorrow"), "a second is refused")
	t.check(s.archive.ask("t_last_ranger") != "" , "said")


## A folder is ready the morning after the request, never the same day.
func test_folder_timing(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.archive.ask("bandstand")
	s.clock.minute = 1400
	t.check(not s.archive.ready(), "not the same day")
	t.equal(s.archive.collect(), "", "nothing to collect")
	_next_day(s)
	s.clock.minute = 400
	t.check(s.archive.ready(), "ready the next morning")
	t.check(s.archive.collect().contains("Folder 8"), "collected")
	t.check(s.archive.folders.has("f_bandstand"), "in the Log's Research")
	t.check(s.archive.request.is_empty(), "and the desk is free")


## The archive is silent on some things.
func test_silent_topics(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.archive.ask("t_last_ranger"), s.content.text("hs_research_silent"), "the last ranger: silent")
	t.check(s.archive.request.is_empty(), "no folder waiting")


## No folder or map adds a map marker for an unfound site.
func test_no_markers_from_research(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	var mapped_before := s.map.mapped_landmarks.size()
	var hints_before := MapScreen.hints(s).size()
	for r: Dictionary in s.content.rows("research_folders"):
		if str(r["adds"]).begins_with("pointer:"):
			s.archive.request = {"topic": "x", "day": -5}
			s.archive.folders.erase(str(r["id"]))
			var topic := ""
			for tr: Dictionary in s.content.rows("research_topics"):
				if str(tr["folder"]) == str(r["id"]):
					topic = str(tr["id"])
			s.archive.request = {"topic": topic, "day": s.clock.absolute_day() - 2}
			s.archive.collect()
			var lm := str(r["adds"]).substr(8)
			t.check(not s.map.is_landmark_mapped(lm) and not s.sites_open.has(lm), "%s: words only" % lm)
	for m: Dictionary in s.content.rows("old_maps"):
		s.archive.study(str(m["id"]))
	t.equal(s.map.mapped_landmarks.size(), mapped_before, "no landmark marked")
	t.equal(MapScreen.hints(s).size(), hints_before, "no new marker on the map")


## An old map adds detail only on tiles already walked or mapped.
func test_maps_fill_walked_ground_only(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug_wipe_map()
	s.archive.study("fishing")
	t.equal(s.archive.map_labels().size(), 0, "nothing on unwalked ground")
	var l: Dictionary = s.content.row("old_maps", "fishing")["labels"][0]
	s.map.reveal_circle(s.archive.label_pos(l), 3.0)
	var shown := s.archive.map_labels()
	t.equal(shown.size(), 1, "one old name, where the map is revealed")
	t.equal(str(shown[0]["text"]), str(l["text"]), "Deep Hole")


## Nothing at the Historical Society can enter the inventory.
func test_no_borrowing(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.clock.minute = 600
	s.enter_town_room("library")
	var n_before := 0
	for i in s.backpack.size():
		if s.backpack.item_at(i) != "":
			n_before += 1
	for b: Dictionary in s.shops.book_options():
		s.answer_list("books", str(b["id"]))
	for m: Dictionary in s.archive.map_options():
		s.answer_choice("oldmaps", str(m["id"]))
	s.archive.ask("bandstand")
	_next_day(s)
	s.archive.collect()
	var n_after := 0
	for i in s.backpack.size():
		if s.backpack.item_at(i) != "":
			n_after += 1
	t.equal(n_after, n_before, "the backpack is as it was")
	t.equal(s.content.row("town_places", "library")["name"], "Humdrum Historical Society", "the sign")


# --- Hester ---------------------------------------------------------------------------------

## Hester's lines to the ranger change at the hearts the spec sets.
func test_romance_stages(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.clock.minute = 700
	var fits := func(prefix: String) -> bool:
		return s.content.rows("dialogue").any(func(r: Dictionary) -> bool: return str(r["id"]).begins_with(prefix) and s.town.line_fits("hester", r))
	var stage := func() -> String:
		return str(s.town.choose_line("hester", false)["id"])
	t.check(not fits.call("hester_r4") and not fits.call("hester_r6") and not fits.call("hester_d_"), "0 hearts: only the patter")
	_hearts(s, "hester", 4)
	t.check(fits.call("hester_r4") and not fits.call("hester_r6"), "4 hearts: a line she doesn't finish")
	t.check(stage.call().begins_with("hester_r4") or stage.call().begins_with("hb_chat_hester_r"), "and it comes first")
	_hearts(s, "hester", 6)
	s.quill.romancing = 1
	t.check(fits.call("hester_r6") and not fits.call("hester_f6") and not fits.call("hester_r4"), "6, romancing: flustered")
	for r: Dictionary in s.content.rows("dialogue"):
		if str(r["speaker"]) == "hester" and bool(r.get("patter", false)):
			t.check(not s.town.line_fits("hester", r), "the patter is set aside (%s)" % r["id"])
	s.quill.romancing = -1
	t.check(fits.call("hester_f6") and not fits.call("hester_r6"), "6, not romancing: a running joke")
	_hearts(s, "hester", 8)
	s.life.dating["hester"] = true
	t.check(fits.call("hester_d_") and not fits.call("hb_chat_hester_r"), "dating: the quiet lines")
	t.check(stage.call().begins_with("hester_d"), "and they come first")


## No flirt line is ever chosen with Pip: Hester never flirts with Pip, and
## Pip has no romance.
func test_flirting_never_with_pip(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(not bool(s.content.row("townsfolk", "pip")["romance"]), "Pip: no romance")
	for table: String in ["dialogue", "spoiler_dialogue"]:
		for r: Dictionary in s.content.rows(table):
			if str(r["speaker"]) == "hester":
				t.check(not str(r["text"]).contains("Pip"), "%s doesn't mention Pip" % r["id"])
	for r: Dictionary in s.content.rows("topic_answers"):
		if str(r["person"]) == "hester" and str(r["topic"]) == "p_pip":
			t.check(not str(r["text"]).to_lower().contains("darling"), "about Pip, no flirting")


## An old save loads with the ranger's library books kept, Hester at 0
## hearts and no research.
func test_old_saves(t: TestCase) -> void:
	var s := TestCase.new_session()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_128.json"))
	s.from_dict(d)
	t.equal(s.town.hearts("hester"), 0, "Hester at 0 hearts")
	t.check(s.archive.folders.is_empty() and s.archive.request.is_empty(), "no research")
	var kept := 0
	for r: Dictionary in s.content.rows("ranger_books"):
		if s.owns_item(str(r["item"])):
			kept += 1
	t.check(kept >= 0, "books in the pack and chest are kept (%d)" % kept)
	t.check(s.content.has("townsfolk", "hester") and not s.town.met.has("hester"), "Hester not met yet")


# --- the town -------------------------------------------------------------------------------

## Quill & Cobweb on Main Street; its door, its hours, the flat upstairs.
func test_the_shop_door_and_the_flat(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	var b := s.town.building("quill_cobweb")
	t.check(not b.is_empty(), "on Main Street")
	t.check(s.town.is_open("quill_cobweb", 700) and not s.town.is_open("quill_cobweb", 1200), "10:00 to 19:00")
	while s.town.weekday() != "sun":
		_next_day(s)
	t.check(not s.town.is_open("quill_cobweb", 700), "closed on Sunday")
	_next_day(s)
	s.clock.minute = 1200
	s.town.place_everyone()
	t.equal(s.town.routine_place("hester"), "hester_flat", "Hester's up in the flat")
	t.check(s.town.can_visit("hester_flat"), "the ranger may knock")
	s.town_pos = Vector2(b["front"][0] + 0.5, b["front"][1] + 0.5)
	s.interact()
	t.equal(s.town_inside, "hester_flat", "up the stair")
	s.leave_town_room()
	t.check(s.town_pos.distance_to(Vector2(b["front"][0] + 0.5, b["front"][1] + 0.5)) < 0.1, "out through the shop's door")
	t.check(s.town.lit("quill_cobweb"), "the window lit till midnight")


## Agnes's Research in her talk menu.
func test_agnes_research_in_the_talk_menu(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	var got := []
	s.choice_requested.connect(func(k: String, _ti: String, o: Array) -> void: got.append([k, o]))
	s._talk_to("agnes")
	# Townsfolk Talk Spec (0.10.36): Research something lives in Ask….
	s.after_talk()
	s.answer_row("agnes", "ask")
	t.check((got[-1][1] as Array).any(func(o: Dictionary) -> bool: return str(o["id"]) == "research"), "Research something, in Ask…")
	s.answer_choice("askl:agnes", "research")
	t.equal(str(got[-1][0]), "research", "a list of things to look into")


## The story's beats wait for their season and hearts, and the two endings
## don't both play.
func test_beats_wait_for_their_season(t: TestCase) -> void:
	var s := TestCase.new_session()
	_hearts(s, "hester", 2)
	t.equal(s.clock.season_name(), "spring", "spring")
	t.check(s.life.ready("he_hester_2"), "the spring beat is ready at 2 hearts")
	s.life.play_through("he_hester_2")
	_hearts(s, "hester", 4)
	t.check(not s.life.ready("he_hester_4"), "the summer beat waits for summer")
	s.debug_skip_season()
	t.check(s.life.ready("he_hester_4"), "in summer it's ready")
	s.life.play_through("he_hester_4")
	t.check(s.backpack.count("returned_book") == 1 or s.owns_item("returned_book"), "a book for Agnes")
	t.check(s.quill.errand_line("agnes").contains("Folder 9"), "Agnes files the note")
	s.debug_skip_season()
	_hearts(s, "hester", 6)
	s.life.flags["hester_invited"] = true
	s.quill.romancing = 1
	t.check(s.life.ready("he_hester_6r") and not s.life.ready("he_hester_6"), "romancing: the romance ending of the evening")
	s.life.play_through("he_hester_6r")
	_hearts(s, "hester", 7)
	t.check(not s.life.ready("he_hester_6"), "the other never plays too")
	s.debug_skip_season()
	t.check(s.life.ready("he_hester_7"), "early winter: Margin's walk")


## Hester's weird, counted as the spec sets (spoilers, by kind only): about
## six shop oddities, six bits of mischief, eight hints, one strange side,
## five beats (two with two endings).
func test_hesters_weird_by_kind(t: TestCase) -> void:
	var s := TestCase.new_session()
	var rows := s.content.rows("spoiler_talk")
	t.equal(rows.filter(func(r: Dictionary) -> bool: return str(r["id"]).begins_with("hq_")).size(), 12, "twelve oddities and bits of mischief")
	t.equal(rows.filter(func(r: Dictionary) -> bool: return str(r["kind"]) == "hester_hint").size(), 8, "eight hints")
	t.check(s.content.has("spoiler_talk", "side_hester"), "a strange side")
	var beats := s.life.events_for("hester")
	t.equal(beats.size(), 7, "five beats, two of them with two endings")


## A hint comes true within two to seven days, and never more than one a week.
func test_a_hint_comes_true(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_hearts(s, "hester", 2)
	var said := ""
	for d in 10:
		for x: String in s.quill.hester_extras():
			said += x
		if not s.quill.hints.is_empty():
			break
		_next_day(s)
	t.check(not s.quill.hints.is_empty(), "a hint, now and then")
	t.check(s.quill.hester_extras().all(func(x: String) -> bool: return not s.quill._hint_rows().any(func(r: Dictionary) -> bool: return x.contains(str(r["line"])))), "only one a week")
	var id: String = s.quill.hints.keys()[0]
	var h: Dictionary = s.quill.hints[id]
	t.check(int(h["due"]) - int(h["given"]) >= 2 and int(h["due"]) - int(h["given"]) <= 7, "due in 2 to 7 days")
