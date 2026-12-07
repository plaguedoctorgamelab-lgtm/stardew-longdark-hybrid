extends RefCounted
## 0.10.29: tracker items #141, #142, #143, #144 and #145.


func _load(n: int) -> GameSession:
	var s := TestCase.new_session()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_%d.json" % n))
	s.from_dict(d)
	return s


## Report #143's save: Hester has a favor to ask; the ranger in the shop, by
## her, holding a moonflower she likes.
func _at_hester(t: TestCase) -> GameSession:
	var s := _load(143)
	s.debug_set_time(15 * 60)
	if not s.in_town:
		s.enter_town()
	s.enter_town_room(Bookshop.PLACE)
	s.town.place_everyone()
	var here := s.shops.people_in(Bookshop.PLACE)
	t.check(here.has("hester"), "Hester is in her shop")
	s.interior_pos = (here["hester"] as Vector2) + Vector2(0, 1)
	s.backpack.add("moonflower", 1)
	for i in s.backpack.size():
		if s.backpack.item_at(i) == "moonflower":
			s.selected_slot = i
	t.equal(s.selected_item(), "moonflower", "holding the moonflower")
	t.equal(s.meet.sign_of("hester"), "basket", "her favor sign is up")
	return s


## #143: at her counter, X and "Talk" with a gift in hand: the favor is
## asked first; the gift waits.
func test_favor_before_gift_x(t: TestCase) -> void:
	var s := _at_hester(t)
	var rows: Array[String] = []
	var lists: Array[String] = []
	s.choice_requested.connect(func(k: String, _ti: String, _o: Array) -> void: rows.append(k))
	s.list_requested.connect(func(k: String, _ti: String, _o: Array) -> void: lists.append(k))
	s.interact()
	t.check(lists.has("shop:" + Bookshop.PLACE), "X at the counter: her shop's menu")
	s.answer_list("shop:" + Bookshop.PLACE, "talk")
	t.equal(s.have("moonflower"), 1, "the moonflower isn't given")
	t.equal(s.favor_offer, "hester_delivery", "she has her favor ready to ask")
	s.after_talk()
	t.check(rows.has("favask:hester:hester_delivery"), "and asks it once her line is read (%s)" % [rows])
	s.answer_choice("favask:hester:hester_delivery", "yes")
	t.check(s.jobs.is_active("hester_delivery"), "yes: on the clipboard")
	s.cancel_talk()
	# "Talk" from the menu always talks.
	s.answer_list("shop:" + Bookshop.PLACE, "talk")
	t.equal(s.have("moonflower"), 1, "Talk again: still not given")
	s.cancel_talk()
	# Her sign has had its talk today: now a click gives the gift.
	s.use_item()
	t.equal(s.have("moonflower"), 0, "the next click gives the gift")


## #143: C (left-click) with a gift in hand does the same.
func test_favor_before_gift_c(t: TestCase) -> void:
	var s := _at_hester(t)
	s.use_item()
	t.equal(s.have("moonflower"), 1, "the moonflower isn't given")
	t.equal(s.favor_offer, "hester_delivery", "the talk began, with her favor")
	s.cancel_talk()
	s.use_item()
	t.equal(s.have("moonflower"), 0, "then C gives it")


## No sign up: a gift in hand is given at once, as before.
func test_no_sign_gift_at_once(t: TestCase) -> void:
	var s := _at_hester(t)
	t.check(s.sign_first("hester"), "the sign's talk is used up")
	s.use_item()
	t.equal(s.have("moonflower"), 0, "given")


## #144: an "Anything else?" left from a talk with Bev never follows a
## talk with someone else.
func test_no_leftover_anything_else(t: TestCase) -> void:
	var s := _at_hester(t)
	s.ledger.queue["bev"] = [{"day": s.clock.absolute_day(), "kind": "news", "text": "\"Bev's news.\""}]
	s._more_person = "bev"
	var rows: Array[String] = []
	s.choice_requested.connect(func(k: String, _ti: String, _o: Array) -> void: rows.append(k))
	s.sign_first("hester")
	s.backpack.remove("moonflower", 1)
	s.answer_list("shop:" + Bookshop.PLACE, "talk")
	t.check(s._more_person != "bev", "talking to Hester lets Bev's go")
	s.cancel_talk()
	s.after_talk()
	t.check(not rows.has("more:bev"), "no Bev row after Hester's talk (%s)" % [rows])
	s._more_person = "bev"
	s.cancel_talk()
	t.check(not s._offer_more(), "ending a talk lets it go too")


## #142: passing out in town carries the ranger home through the gate.
func test_pass_out_in_town(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.open_town()
	s.enter_town()
	s.enter_town_room(Bookshop.PLACE)
	s.collapse()
	t.check(not s.in_town, "out of town")
	t.equal(s.town_inside, "", "and out of the shop")
	t.check(s.location != "", "in a park bed (%s)" % s.location)


## #142: a save made in that state loads in the bed, not in town.
func test_stuck_save_loads_in_bed(t: TestCase) -> void:
	var s := _load(142)
	t.check(not s.in_town, "not in town")
	t.equal(s.location, "ranger_station", "in the station")


## #145: the campground's bathroom waits for the campground, and says so.
func test_camp_bathroom_waits(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.park.money.wallet = 5000
	var ids := func() -> Array:
		return s.park.catalog_options().map(func(o: Dictionary) -> String: return str(o["id"]))
	t.check(not (ids.call() as Array).has("kit_bathroom@gate_camp_bathroom"), "no campground bathroom before the campground")
	t.equal(s.park.order("kit_bathroom@gate_camp_bathroom"), "msg_pad_ordered", "and it can't be ordered")
	t.equal(s.park.order("kit_campground@gate_campground"), "", "the campground ordered")
	var label := ""
	for o: Dictionary in s.park.catalog_options():
		if str(o["id"]) == "kit_bathroom@gate_camp_bathroom":
			label = str(o["label"])
	t.check(label.contains("gate campground"), "then its bathroom, for the gate campground (%s)" % label)


## Every book kind has a name; a book keeps its title's capitals.
func test_book_words(t: TestCase) -> void:
	var s := TestCase.new_session()
	for r: Dictionary in s.content.rows("items"):
		if r.has("genre"):
			t.check(s.content.has("text", "wb_genre_" + str(r["genre"])), "a name for %s" % r["genre"])
	t.equal(s.content.item_word("book_murder_at_moose_lodge"), s.content.item_name("book_murder_at_moose_lodge"), "a title keeps its capitals")
	t.equal(s.content.item_word("moonflower"), s.content.item_name("moonflower").to_lower(), "other things are lower case")
