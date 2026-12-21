extends RefCounted
## Phase 7d: Moose & Beaver (docs/Moose & Beaver Spec.md, its Tests list).
## Open every hour of every day; cheaper than the Percolator and Casa Luna;
## proper meals count as meals and treats don't; take-away is a packed
## lunch; the "well fed" buff only in Just the job; the night cook's usual;
## old saves; the seasonal gifts; a full set unlocks nothing.

const P := "moose_beaver"


func _full() -> GameSession:
	var s := TestCase.new_session()
	s.wellbeing.new_game("full")
	s.wellbeing.sign_in("full", 6, 1)
	return s


func _inside(s: GameSession, minute: int) -> void:
	s.clock.minute = minute
	s.in_town = true
	s.town_inside = P
	s.park.money.wallet = 5000


func test_open_every_hour_of_every_day(t: TestCase) -> void:
	var s := TestCase.new_session()
	var shut := 0
	for d in 7:
		for h in range(0, 1440 + 300, 30):
			if not s.town.is_open(P, h):
				shut += 1
		s.clock.start_next_day()
	t.equal(shut, 0, "open at every hour of every day, past midnight too")
	s.weather.today.assign(["storm", "storm", "storm"])
	t.check(s.town.is_open(P), "in a storm")
	s.wellbeing.mode = "full"
	t.check(s.town.is_open(P), "on any day off or festival: it never checks")
	t.check(s.town.lit(P), "and always lit at night")


func test_cheaper_than_the_percolator_and_casa_luna(t: TestCase) -> void:
	var s := TestCase.new_session()
	var cheapest_elsewhere := {}
	for place: String in ["percolator", "casa_luna"]:
		for it: Dictionary in s.shops.shop(place)["sells"]:
			cheapest_elsewhere[str(it["item"])] = int(it["price"])
	var meal_elsewhere := 999
	for place: String in ["casa_luna"]:
		for it: Dictionary in s.shops.shop(place)["sells"]:
			# More Food: Rosa's breakfasts (before 11) aren't the dinners it undercuts.
			if bool(s.content.row("foods", str(it["item"])).get("meal", false)) and not it.has("before"):
				meal_elsewhere = mini(meal_elsewhere, int(it["price"]))
	for it: Dictionary in s.shops.shop(P)["sells"]:
		var item := str(it["item"])
		if cheapest_elsewhere.has(item):
			t.check(int(it["price"]) < int(cheapest_elsewhere[item]), "%s cheaper than in town" % item)
		if s.content.has("foods", item) and bool(s.content.row("foods", item).get("meal", false)):
			t.check(int(it["price"]) < meal_elsewhere, "%s cheaper than any meal at Casa Luna" % item)


func test_proper_meals_count_and_treats_do_not(t: TestCase) -> void:
	var s := _full()
	_inside(s, 12 * 60)
	t.equal(s.shops.buy(P, "here", "butter_tart"), "", "a butter tart bought")
	t.check(not (s.wellbeing.today["meals"] as Dictionary).has("lunch"), "a treat isn't a meal")
	t.equal(s.shops.buy(P, "here", "poutine"), "", "poutine bought")
	t.check((s.wellbeing.today["meals"] as Dictionary).has("lunch"), "a proper meal counts as lunch")
	for id: String in ["beaver_tail", "beaver_tail_maple", "butter_tart", "nanaimo_bar", "tea", "maple_taffy", "beaver_tail_strawberry"]:
		t.check(not bool(s.content.row("foods", id).get("meal", false)), "%s is a treat" % id)


func test_take_away_is_a_packed_lunch(t: TestCase) -> void:
	var s := _full()
	_inside(s, 8 * 60)
	t.equal(s.shops.buy(P, "away", "breakfast_sandwich"), "", "a sandwich to go")
	t.check(s.backpack.has("breakfast_sandwich"), "in the backpack")
	var food := s.content.row("foods", "breakfast_sandwich")
	t.check(bool(food["meal"]) and bool(s.content.row("foods", "packed_lunch")["meal"]), "a proper meal, like a packed lunch")


func test_well_fed_only_in_just_the_job(t: TestCase) -> void:
	var job := TestCase.new_session()
	job.wellbeing.new_game("job")
	_inside(job, 12 * 60)
	job.shops.buy(P, "here", "poutine")
	t.check(job.wellbeing.walk_mult() < 1.0, "Just the job: well fed")
	var full := _full()
	_inside(full, 12 * 60)
	full.shops.buy(P, "here", "poutine")
	t.equal(full.wellbeing.walk_mult(), 1.0, "A full life: no buff")


func test_served_by_the_time_of_day(t: TestCase) -> void:
	var s := TestCase.new_session()
	_inside(s, 7 * 60)
	t.equal(s.shops.buy(P, "here", "rotisserie_chicken"), "shop_too_early", "no chicken at breakfast")
	t.equal(s.shops.buy(P, "here", "pancakes"), "", "pancakes at breakfast")
	_inside(s, 26 * 60 + 60)
	t.equal(s.shops.buy(P, "here", "poutine"), "", "poutine at 3 am")


func test_lorraine_by_day_desmond_by_night(t: TestCase) -> void:
	var s := TestCase.new_session()
	_inside(s, 12 * 60)
	t.equal(s.shops.keeper(P), MooseBeaver.DAY, "Lorraine by day")
	t.check(s.shops.people_in(P).has(MooseBeaver.DAY), "behind the counter")
	_inside(s, 27 * 60)
	t.equal(s.shops.keeper(P), MooseBeaver.NIGHT, "Desmond at 3 am")
	var spoke := []
	s.townsperson_spoke.connect(func(talk: Dictionary) -> void: spoke.append(talk))
	s.talking._talk_to(MooseBeaver.NIGHT)
	t.equal(spoke.size(), 1, "he says something")
	t.check(bool(spoke[0]["no_hearts"]), "no hearts: not a townsperson")
	t.check(not s.content.has("townsfolk", MooseBeaver.NIGHT), "and not in the cast")


func test_the_usual_after_three_late_visits(t: TestCase) -> void:
	var s := TestCase.new_session()
	var asked := []
	s.choice_requested.connect(func(k: String, _ti: String, _o: Array) -> void: asked.append(k))
	for n in 3:
		_inside(s, 23 * 60)
		s.talking._talk_to(MooseBeaver.NIGHT)
		t.check(not asked.has("mb_usual"), "not before visit %d" % (n + 1))
		s.shops.buy(P, "here", "poutine")
		s.clock.start_next_day()
	_inside(s, 23 * 60)
	s.talking._talk_to(MooseBeaver.NIGHT)
	t.check(asked.has("mb_usual"), "\"The usual?\" after three late visits")
	t.equal(s.mb.usual(), "poutine", "and it's the poutine")
	var before := s.park.money.wallet
	s.answer_choice("mb_usual", "yes")
	t.equal(before - s.park.money.wallet, s.mb.price_of("poutine"), "yes buys it")
	_inside(s, 13 * 60)
	asked.clear()
	s.talking._talk_to(MooseBeaver.DAY)
	t.check(not asked.has("mb_usual"), "Lorraine doesn't ask: it's the night cook's")


func test_gifts_never_twice_one_a_day_none_after_the_set(t: TestCase) -> void:
	var s := TestCase.new_session()
	var seen := {}
	for d in 6:
		_inside(s, 12 * 60)
		s.shops.buy(P, "here", "poutine")
		s.shops.buy(P, "here", "rotisserie_chicken")
		var today := 0
		for id: String in s.mb.gifts:
			if int(s.mb.gifts[id]) == s.clock.absolute_day():
				today += 1
		t.check(today <= 1, "at most one a day (day %d)" % d)
		s.clock.start_next_day()
	for id in s.mb.season_set("spring"):
		t.check(s.mb.gifts.has(id), "%s collected in four meals' days" % id)
		seen[id] = true
	t.equal(seen.size(), 4, "four different gifts: never a duplicate")
	t.check(s.mb.set_complete("spring"), "the set is complete")
	var n := s.mb.gifts.size()
	_inside(s, 12 * 60)
	s.shops.buy(P, "here", "poutine")
	t.equal(s.mb.gifts.size(), n, "no more once the set is complete")
	t.check(s.backpack.has("gift_shelf") or (s.structures.chests[Home.STATION] as Inventory).has("gift_shelf"), "the shelf came with the first")


func test_missed_gifts_come_back_next_year(t: TestCase) -> void:
	var s := TestCase.new_session()
	_inside(s, 12 * 60)
	s.shops.buy(P, "here", "poutine")
	t.equal(s.mb.gifts.size(), 1, "one spring gift this year")
	s.clock.year += 1
	s.clock.start_next_day()
	_inside(s, 12 * 60)
	s.shops.buy(P, "here", "poutine")
	t.equal(s.mb.gifts.size(), 2, "next spring, another")
	var springs := 0
	for id: String in s.mb.gifts:
		if id.begins_with("gift_spring"):
			springs += 1
	t.equal(springs, 2, "both spring, two different")


func test_a_full_set_unlocks_nothing(t: TestCase) -> void:
	var s := TestCase.new_session()
	var flags := s.facts.names()
	var unlocks := s.jobs.unlocks.duplicate()
	for id in s.mb.season_set("spring"):
		s.mb.gifts[id] = 1
	_inside(s, 12 * 60)
	s.shops.buy(P, "here", "poutine")
	t.equal(s.jobs.unlocks, unlocks, "nothing unlocked")
	for k: String in s.facts.names():
		t.check(flags.has(k) or k == "rain_day", "no new flag %s" % k)


func test_old_saves_load_with_the_restaurant(t: TestCase) -> void:
	var s := TestCase.new_session()
	var d := s.to_dict()
	d.erase("moose_beaver")
	var s2 := TestCase.new_session()
	s2.from_dict(d)
	t.equal(s2.mb.gifts.size(), 0, "an old save: nothing collected")
	_inside(s2, 12 * 60)
	t.equal(s2.shops.buy(P, "here", "poutine"), "", "and the restaurant works")
	s2.mb.late_orders["poutine"] = 2
	var d2 := s2.to_dict()
	var s3 := TestCase.new_session()
	s3.from_dict(JSON.parse_string(JSON.stringify(d2)))
	t.equal(s3.mb.to_dict(), s2.mb.to_dict(), "saved and loaded exactly")


func test_the_shelf_shows_what_was_collected(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.mb.gifts["gift_summer_2"] = 3
	var rows: Array = s.mb.shelf_rows()
	t.equal((rows[0] as Array).size(), 0, "no spring yet")
	t.equal(rows[1], ["gift_summer_2"], "summer's board")
	t.check(s.content.has("furniture", "gift_shelf") and s.content.has("furniture", "mb_mug"), "the shelf and mug can be set down")


func test_the_place_and_its_pictures(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(not s.town.building(P).is_empty(), "on the town map")
	t.check(s.shops.has_room(P), "with a room inside")
	for pic: String in ["town_moose_beaver", "town_moose_beaver_night", "town_mascot_statue", "npc_mb_day", "npc_mb_night",
			"portrait_mb_day_neutral", "portrait_mb_night_happy", "vig_mb_booth_night", "furniture_gift_shelf", "poster_mb_winter"]:
		t.check(Art.has_picture(pic), pic)
	for season: String in MooseBeaver.SEASONS:
		for id in s.mb.season_set(season):
			t.check(Art.has_picture(id), id)
	s.clock.season = 3
	var decor: Array = s.shops.inside_row(P)["decor"]
	var sprites := decor.map(func(d: Dictionary) -> String: return str(d["sprite"]))
	t.check(sprites.has("poster_mb_winter") and sprites.has("int_mb_window_steamed"), "winter: its poster and steamed windows")


func test_storm_night_line(t: TestCase) -> void:
	var s := TestCase.new_session()
	_inside(s, 23 * 60)
	s.weather.today.assign(["storm", "storm", "storm"])
	t.equal(s.mb.line(MooseBeaver.NIGHT), s.content.text("mb_storm"), "the whole town waiting out the weather")


func test_pass_time_in_a_booth(t: TestCase) -> void:
	var s := _full()
	_inside(s, 23 * 60)
	t.check(s.pastimes.places_here().has(P), "a place to pass time")
	t.equal(s.pastimes.problem("sit_while"), "", "sit a while in a booth")
	t.check(s.pastimes.begin("sit_while", 30), "begins")
	t.equal(str(s.pastimes.active["vignette"]), "vig_mb_booth_night", "the booth at night")
