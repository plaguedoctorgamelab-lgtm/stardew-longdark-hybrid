extends RefCounted
## O6b, D7: the five rules that sat in screens, in the systems that own them,
## with no screen anywhere.


func test_the_pet_is_offered_by_the_pet(t: TestCase) -> void:
	var s := TestCase.new_session()
	var asked: Array = []
	s.choice_requested.connect(func(kind: String, _title: String, opts: Array) -> void: asked.append([kind, opts.size()]))
	TestCase.put(s, {"map": Place.PARK})
	s.pet.offer_if_due()
	t.equal(asked, [], "not in the first spring")
	s.clock.season = 1
	TestCase.put(s, {"map": "ranger_station"})
	s.pet.offer_if_due()
	t.equal(asked, [], "not indoors")
	TestCase.put(s, {"map": Place.PARK})
	s.pending_confirm = "sleep"
	s.pet.offer_if_due()
	t.equal(asked, [], "not over a question")
	s.pending_confirm = ""
	s.pet.offer_if_due()
	s.pet.offer_if_due()
	t.equal(asked, [["pet", 2]], "then once, a dog or a cat")


func test_pastimes_keeps_its_own_time(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.force_weather("clear")
	TestCase.put(s, {"map": Place.PARK})
	var from := s.clock.minute
	t.check(s.pastimes.begin("sit_while", 60), "sitting a while")
	var per := s.tuning.num("pastimes.seconds_per_step")
	s.pastimes.run(per * 0.5)
	t.equal(s.clock.minute, from, "half a step: nothing yet")
	s.pastimes.run(per * 0.5)
	t.equal(s.clock.minute, from + s.clock.step_minutes(), "a whole step passes")
	s.pastimes.run(per * 20.0)
	t.check(not s.pastimes.is_active(), "and it ends by itself")
	t.equal(s.clock.minute, from + 60, "an hour on")
	# One stopped partway leaves nothing over for the next.
	s.pastimes.begin("sit_while", 60)
	s.pastimes.run(per * 0.9)
	s.pastimes.end(false)
	from = s.clock.minute
	t.check(s.pastimes.begin("sit_while", 60), "sitting again")
	s.pastimes.run(per * 0.5)
	t.equal(s.clock.minute, from, "the next one starts its own first step")


func test_the_shop_says_what_can_be_bought(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.park.money.wallet = 0
	var seen := 0
	for place: String in ["percolator", "casa_luna", "outfitters", "gifts", "quill_cobweb"]:
		if not s.content.has("shops", place):
			continue
		for it: Dictionary in s.shops.shop(place).get("sells", []):
			var item := str(it["item"])
			var kind := "here" if bool(it.get("here", false)) else "buy"
			for wallet: int in [0, 99999]:
				s.park.money.wallet = wallet
				var why := s.shops.problem(place, kind, item)
				var c := s.clock.minute
				t.equal(s.shops.buy(place, kind, item), why, "%s %s with %d: what it says is what it does" % [place, item, wallet])
				s.pastimes.active = {}
				s.clock.minute = c
				seen += 1
	t.check(seen > 10, "things were tried (%d)" % seen)


## The rule itself, where each answer is known.
func test_why_a_shop_says_no(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.park.money.wallet = 99999
	var timed := 0
	for it: Dictionary in s.shops.shop("moose_beaver")["sells"]:
		var item := str(it["item"])
		if not s.shops._on_shelf(it) or not s.food.on_sale("moose_beaver", it):
			continue
		var kind := "here" if bool(it.get("here", false)) else "buy"
		if it.has("from"):
			s.clock.minute = int(it["from"]) - 1
			t.equal(s.shops.problem("moose_beaver", kind, item), "shop_too_early", item + " before its hour")
			s.clock.minute = int(it["from"])
			t.equal(s.shops.problem("moose_beaver", kind, item), "", item + " from its hour")
			timed += 1
		if it.has("before"):
			s.clock.minute = int(it["before"])
			t.equal(s.shops.problem("moose_beaver", kind, item), "shop_too_late", item + " after its hour")
			s.clock.minute = int(it["before"]) - 1
			t.equal(s.shops.problem("moose_beaver", kind, item), "", item + " until its hour")
			timed += 1
	t.check(timed > 0, "dishes with hours were asked (%d)" % timed)
	s.clock.minute = 10 * 60
	var price := s.shops.price_of("percolator", "here", "coffee")
	s.park.money.wallet = price - 1
	t.equal(s.shops.problem("percolator", "here", "coffee"), "shop_cant_afford", "a coin short")
	s.park.money.wallet = price
	t.equal(s.shops.problem("percolator", "here", "coffee"), "", "just enough")
	t.equal(s.shops.problem("percolator", "buy", "saw"), "shop_away", "not on the shelf")


func test_the_catalog_counts_the_carrying(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.jobs.unlocks["catalog"] = true
	s.sites.sites_found["charcoal_kiln"] = true
	var lines := s.park.catalog_options().filter(func(o: Dictionary) -> bool: return o.has("cat") and str(o["pad"]) == "")
	var id := str(lines[0]["id"])
	var price := int(lines[0]["price"])
	t.equal(s.park.order_cost(id), price, "to the station: its price")
	s.park.set_deliver_to("charcoal_kiln")
	var fee := s.tuning.integer("site_jobs.site_fee")
	t.equal(s.park.order_cost(id), price + fee, "to a site: with the carrying")
	s.park.money.wallet = price + fee - 1
	t.check(not s.park.can_order(id), "a coin short")
	t.equal(s.park.order(id), "msg_cant_afford", "and it can't be ordered")
	s.park.money.wallet = price + fee
	t.check(s.park.can_order(id), "enough")
	t.equal(s.park.order(id), "", "and it is")


func test_a_full_pack_says_so(t: TestCase) -> void:
	var s := TestCase.new_session()
	var chest: Inventory = s.structures.shelves["ranger_station"]
	chest.clear()
	chest.add("hammer", 1)
	for i in s.backpack.size():
		s.backpack.slots[i] = {"item": "saw", "count": 1}
	var said: Array = []
	s.message.connect(func(m: String) -> void: said.append(m))
	s.hands.take_from_store(chest, 0)
	t.equal(said, [s.content.text("msg_backpack_full")], "said once")
	t.equal(chest.count("hammer"), 1, "and it stays in the chest")
	s.backpack.slots[0] = {}
	s.hands.take_from_store(chest, 0)
	t.equal([said.size(), s.backpack.count("hammer")], [1, 1], "with room it comes along")
	s.backpack.slots[0] = {"item": "sticks", "count": 4}
	s.hands.split_stack(s.backpack, 0)
	t.equal(said.size(), 2, "no room to split either")


func test_closing_a_page_is_the_people_pages_rule(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.wellbeing.weekly_due = true
	s.people.season_due = true
	s.people.year_page_due = true
	var order := []
	for i in 3:
		var k := s.people.page_due()
		order.append(k)
		s.people.page_closed(k, {"intent": "Swim more"})
	t.equal(order, ["season", "year", "weekly"], "the season first, then the year, then the week")
	t.equal(s.people.page_due(), "", "each once")
	t.equal(s.wellbeing.intention, "Swim more", "the week's intention is kept")
	var before := s.pastimes.entries.size()
	s.people.page_closed("evening", {"lines": ["A quiet day."]})
	t.equal(s.pastimes.entries.size(), before + 1, "the evening's lines are written")
