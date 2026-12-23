extends RefCounted
## 0.10.29: tracker items #141, #142, #143, #144 and #145.


func _load(n: int) -> GameSession:
	var s := TestCase.new_session()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_%d.json" % n))
	s.from_dict(TestCase.upgraded(d))
	return s


## Report #143's save: Hester has a favor to ask; the ranger in the shop, by
## her, holding a moonflower she likes.
func _at_hester(t: TestCase) -> GameSession:
	var s := _load(143)
	s.debug.set_time(15 * 60)
	if not s.place.in_town():
		s.visit.enter_town()
	s.visit.enter_town_room(Bookshop.PLACE)
	s.town.place_everyone()
	var here := s.shops.people_in(Bookshop.PLACE)
	t.check(here.has("hester"), "Hester is in her shop")
	TestCase.put(s, {"map": s.place.map_id(), "pos": (here["hester"] as Vector2) + Vector2(0, 1)})
	s.backpack.add("moonflower", 1)
	for i in s.backpack.size():
		if s.backpack.item_at(i) == "moonflower":
			s.selected_slot = i
	t.equal(s.selected_item(), "moonflower", "holding the moonflower")
	t.equal(s.talking.sign_of("hester"), "need", "her \"!\" is up")
	return s


## #143, as the Townsfolk Talk Spec has it (0.10.36): X at her counter
## talks to her; her favor comes first, as a card; the gift in hand waits.
func test_favor_before_gift_x(t: TestCase) -> void:
	var s := _at_hester(t)
	var rows: Array[String] = []
	var lists: Array[String] = []
	var said := [""]
	s.choice_requested.connect(func(k: String, _ti: String, _o: Array) -> void: rows.append(k))
	s.list_requested.connect(func(k: String, _ti: String, _o: Array) -> void: lists.append(k))
	s.townsperson_spoke.connect(func(d: Dictionary) -> void: said[0] = str(d.get("text", "")))
	s.hands.interact()
	t.check(not lists.has("shop:" + Bookshop.PLACE), "X at the counter talks; no shop list first")
	t.equal(s.crafting.have("moonflower"), 1, "the moonflower isn't given")
	t.equal(s.talking.favor_offer, "hester_delivery", "she has her favor ready to ask")
	t.check(said[0].begins_with(s.content.text("te_favor_lead")), "her favor first: " + said[0])
	s.talking.after_talk()
	t.check(s.convo.last_line.contains("for Hester"), "the favor card shows over I'll do it / Not now: " + s.convo.last_line)
	if s.content.has("text", "fvs_hester_delivery_0"):
		t.check(s.convo.last_line.contains(s.content.text("fvs_hester_delivery_0")), "with its steps")
	t.check(rows.has("favask:hester:hester_delivery"), "and asks it once her line is read (%s)" % [rows])
	s.answer_choice("favask:hester:hester_delivery", "yes")
	t.check(s.jobs.is_active("hester_delivery"), "yes: on the clipboard")
	var row_ids: Array = s.convo.row("hester").map(func(o: Dictionary) -> String: return str(o["id"]))
	t.check(row_ids.has("shop") and row_ids.has("give"), "the row has Shop and Give… (%s)" % [row_ids])
	s.talking.answer_row("hester", "shop")
	t.check(lists.has("shop:" + Bookshop.PLACE), "Shop opens her counter's list")


## Give… in the row gives the gift.
func test_no_sign_gift_at_once(t: TestCase) -> void:
	var s := _at_hester(t)
	var rows: Array = []
	s.choice_requested.connect(func(k: String, _ti: String, o: Array) -> void: rows.append([k, o]))
	s.talking._talk_to("hester")
	s.talking.cancel_talk()
	s.talking._talk_to("hester")
	s.talking.answer_row("hester", "give")
	var gift: Array = rows.filter(func(r: Array) -> bool: return str(r[0]).begins_with("gift:"))
	t.check(not gift.is_empty(), "Give… opens the pack")
	s.answer_choice("gift:hester", "moonflower")
	t.equal(s.crafting.have("moonflower"), 0, "given")


## #142: passing out in town carries the ranger home through the gate.
func test_pass_out_in_town(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.open_town()
	s.visit.enter_town()
	s.visit.enter_town_room(Bookshop.PLACE)
	s.rest.collapse()
	t.check(not s.place.in_town(), "out of town")
	t.equal(s.place.town_room(), "", "and out of the shop")
	t.check(s.place.building() != "", "in a park bed (%s)" % s.place.building())


## #142: a save made in that state loads in the bed, not in town.
func test_stuck_save_loads_in_bed(t: TestCase) -> void:
	var s := _load(142)
	t.check(not s.place.in_town(), "not in town")
	t.equal(s.place.building(), "ranger_station", "in the station")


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
