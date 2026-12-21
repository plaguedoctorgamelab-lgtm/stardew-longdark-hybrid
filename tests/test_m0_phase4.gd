extends RefCounted
## M0 step 6, Phase 4 (Mark's decision, 18 Dec 2026): Phase 4 is done once
## these pass: a romance goes from the bouquet to dating, for everyone who can
## be dated; and each station upgrade can be bought and appears. (Festivals
## on their dates are the year-one simulation's.)
##
## Both go through the paths the counter menus use: the gift shop's Buy list,
## Give…, and Gus's upgrade list at Lindqvist Carpentry.


## A session in town on a weekday morning with everyone met and money to spend.
func _town(minute: int = 660) -> GameSession:
	var s := TestCase.new_session()
	s.town_open = true
	for r: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(r["id"])] = true
	while s.clock.weekday() != 2:
		s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.clock.minute = minute
	s.park.money.wallet = 20000
	s.visit.enter_town()
	s.town.place_everyone()
	return s


func _ids(list: Array) -> Array:
	return list.map(func(o: Dictionary) -> String: return str(o["id"]))


func test_every_romance_goes_from_the_bouquet_to_dating(t: TestCase) -> void:
	var people: Array[String] = []
	for r: Dictionary in TestCase.new_session().content.rows("townsfolk"):
		if bool(r.get("romance", false)):
			people.append(str(r["id"]))
	t.check(people.size() >= 4, "%d people can be dated" % people.size())
	for p: String in people:
		var s := _town()
		# The bouquet, bought at the gift shop's counter.
		s.visit.enter_town_room("gifts")
		t.check(_ids(s.shops.menu_options("gifts")).has("buy"), "%s: the gift shop's counter sells" % p)
		var buy := "buy:gifts"
		t.check(_ids(s.list_options(buy)).has("buy:bouquet"), "%s: a bouquet is on its Buy list" % p)
		var w0 := s.park.money.wallet
		s.answer_list(buy, "buy:bouquet")
		t.equal(s.backpack.count("bouquet"), 1, "%s: a bouquet bought" % p)
		t.check(s.park.money.wallet < w0, "%s: and paid for" % p)
		s.visit.leave_town_room()
		# Given at eight hearts, through Give….
		s.debug.set_hearts(p, 8)
		t.check(_ids(s.talking.gift_options(p)).has("bouquet"), "%s: the bouquet shows under Give…" % p)
		s.answer_choice("gift:" + p, "bouquet")
		t.check(s.life.dating.has(p), "%s: dating" % p)
		t.equal(s.backpack.count("bouquet"), 0, "%s: the bouquet is given" % p)
		var per := s.tuning.integer("friendship.points_per_heart")
		t.equal(s.town.cap(p) / per, 10, "%s: dating lifts the hearts to 10" % p)
		# Dating opens the last heart event once ten hearts are reached.
		var last := "he_%s_10" % p
		if s.content.has("heart_events", last):
			for h in [2, 4, 6, 8]:
				if s.content.has("heart_events", "he_%s_%d" % [p, h]):
					s.life.play_through("he_%s_%d" % [p, h])
			s.debug.set_hearts(p, 10)
			t.check(s.life.ready(last), "%s: at ten hearts the last heart event is ready" % p)


func test_each_station_upgrade_can_be_bought_and_appears(t: TestCase) -> void:
	var s := _town()
	var rows := s.content.rows("home_upgrades")
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["order"]) < int(b["order"]))
	t.check(rows.size() >= 3, "%d upgrades" % rows.size())
	var width0 := s.home.layout().size.x
	for r: Dictionary in rows:
		var id := str(r["id"])
		s.visit.enter_town_room("carpentry")
		t.check(_ids(s.shops.menu_options("carpentry")).has("home"), "%s: Gus's counter takes upgrade orders" % id)
		t.equal(s.answer_list("shop:carpentry", "home"), "home", "%s: the upgrade list opens" % id)
		var opt := ""
		for o: Dictionary in s.list_options("home"):
			if str(o["id"]).get_slice(":", 1) == id:
				opt = str(o["id"])
		t.check(opt != "", "%s: it is on the list" % id)
		for m: String in (r["materials"] as Dictionary):
			s.backpack.add(m, int(r["materials"][m]))
		var w0 := s.park.money.wallet
		s.answer_list("home", opt)
		t.equal(s.park.money.wallet, w0 - int(r["price"]), "%s: bought for its price" % id)
		for m: String in (r["materials"] as Dictionary):
			t.equal(s.backpack.count(m), 0, "%s: its %s are taken" % [id, m])
		s.visit.leave_town_room()
		var days := s.tuning.integer("home.build_days")
		for i in days:
			s.clock.start_next_day()
		t.check(s.home.has(id), "%s: built after %d days" % [id, days])
		# It appears: the station's picture, or what's inside it.
		if r.has("sprite"):
			t.equal(s.home.station_sprite(), str(r["sprite"]), "%s: the station looks it from outside" % id)
		if id == "kitchen":
			t.check(not s.home.layout().find("range").is_empty() and not s.home.layout().find("pantry").is_empty(), "kitchen: a range and a pantry inside")
		if r.has("extra_width"):
			t.check(s.home.layout().size.x > width0, "%s: the station is bigger inside" % id)
		t.check(s.home.way_ok(), "%s: nothing inside is blocked" % id)
		s.town.place_everyone()
