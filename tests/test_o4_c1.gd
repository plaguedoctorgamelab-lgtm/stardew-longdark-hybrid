extends RefCounted
## O4c piece c1: friendship (D12). Town owns it, with D12's one list and every
## amount in tuning; nothing else gives any.

## D12's list, as the record writes it (docs/decisions/0012-friendship-one-owner.md).
## paid: a fixed amount from tuning; carried: the amount comes with it (a gift
## by taste, a favor's reward, a festival's and a heart event's own spec).
const D12_PAID := {"chat": 20, "introduction": 20, "station_visit": 40, "invitation": 30}
const D12_CARRIED := ["gift", "favor", "festival", "heart_event"]


func _full() -> GameSession:
	var s := TestCase.new_session()
	s.wellbeing.new_game("full")
	s.wellbeing.sign_in("full", 6, 1)
	s.set_ranger_name("Robin")
	return s


func _scripts(dir: String, out: Array) -> void:
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		if d != "debug":   # the F1 panel sets hearts on purpose (check_rules leaves it out too)
			_scripts(dir.path_join(d), out)


## D12's check: every call that adds friendship, compared with the record.
func test_every_friendship_call_is_on_d12s_list(t: TestCase) -> void:
	var files: Array = []
	_scripts("res://scripts", files)
	var call := RegEx.create_from_string("befriend\\(([^,]+), \"(\\w+)\"")
	var sources := {}
	for f: String in files:
		var src := FileAccess.get_file_as_string(f)
		t.check(not src.contains("town.add_points("), f + ": adds no friendship but through Town's one list")
		if f.ends_with("/town.gd"):
			t.equal(src.count("add_points("), 2, "town.gd: add_points is only defined and called by befriend")
			t.equal(RegEx.create_from_string("\\bfriendship\\[[^\\]]+\\]\\s*=").search_all(src).size(), 2, "town.gd: one write into friendship, and the load")
		for m: RegExMatch in call.search_all(src):
			var source := m.get_string(2)
			sources[source] = true
			t.check(D12_PAID.has(source) or D12_CARRIED.has(source), "%s: %s is on D12's list" % [f.get_file(), source])
	for source: String in D12_PAID.keys() + D12_CARRIED:
		t.check(sources.has(source), source + " has its caller")
	var s := TestCase.new_session()
	var paid: Dictionary = s.tuning.value("friendship.paid")
	t.equal(paid.size(), D12_PAID.size(), "every fixed amount in tuning")
	for k: String in D12_PAID:
		t.equal(int(paid.get(k, -1)), int(D12_PAID[k]), k + " at D12's number")
	t.equal(s.tuning.value("friendship.carried"), D12_CARRIED, "the rest carry their own amount")
	var bookshop := FileAccess.get_file_as_string("res://scripts/town/bookshop.gd")
	t.check(bookshop.contains("\"kind\": \"friendship\""), "Hester's errands go through the favor path (the favor reward's verb)")


## A source not on the list gives nothing.
func test_a_source_off_the_list_gives_nothing(t: TestCase) -> void:
	var s := _full()
	s.town.met["wren"] = true
	var p0 := s.town.points("wren")
	var before_errors := s.town.unknown_sources
	t.equal(s.town.befriend("wren", "postcard", 50), 0, "nothing added")
	t.equal(s.town.points("wren"), p0, "friendship unchanged")
	t.equal(s.town.unknown_sources, before_errors + 1, "and the lab is told")


## A first meeting pays once: the chat and the introduction, 20 between them.
func test_a_first_meeting_pays_once(t: TestCase) -> void:
	var s := _full()
	s.town_open = true
	s.visit.enter_town()
	var p := "bev"
	t.check(not s.town.met.has(p), "not met yet")
	var p0 := s.town.points(p)
	s.town.talk(p)
	s.talking.finish_meeting(p)
	t.equal(s.town.points(p) - p0, D12_PAID["introduction"], "a first meeting pays 20, not 40")
	s.talking.finish_meeting(p)
	t.equal(s.town.points(p) - p0, D12_PAID["introduction"], "and never again")
	s.clock.start_next_day()
	var p1 := s.town.points(p)
	s.town.talk(p)
	t.equal(s.town.points(p) - p1, D12_PAID["chat"], "the next day's chat pays its 20")


## The station visit: 40, once a day, through the ledger.
func test_station_visit_pays_forty_once_a_day(t: TestCase) -> void:
	var s := _full()
	s.town.met["wren"] = true
	s.debug.set_hearts("wren", 4)
	var p0 := s.town.points("wren")
	s.people.on_activity("have_friend_over", {"done": 60, "friend": "wren"})
	t.equal(s.town.points("wren") - p0, D12_PAID["station_visit"], "a visit pays 40")
	var kept := s.ledger.plans.filter(func(pl: Dictionary) -> bool: return str(pl["activity"]) == "station_visit" and str(pl["person"]) == "wren")
	t.equal(kept.size(), 1, "the visit is a plan in the ledger")
	s.people.on_activity("have_friend_over", {"done": 60, "friend": "wren"})
	t.equal(s.town.points("wren") - p0, D12_PAID["station_visit"], "a second visit the same day pays nothing")


## A townsperson's invitation: 30, through the ledger.
func test_an_invitation_pays_thirty(t: TestCase) -> void:
	var s := _full()
	s.town.met["rosa"] = true
	s.debug.set_hearts("rosa", 4)
	s.people._add_invite("rosa", "supper", s.clock.absolute_day())
	var inv: Dictionary = s.ledger.invites()[0]
	var p0 := s.town.points("rosa")
	s.people.on_activity("invite", {"done": 30, "invite": inv})
	t.equal(s.town.points("rosa") - p0, D12_PAID["invitation"], "an invitation kept pays 30")
	t.check(s.ledger.invites().is_empty(), "and the ledger lets it go")


## Postcards are switched off and parked: Dot's counter has no postcards,
## and a card already on its way pays nothing.
func test_postcards_are_parked(t: TestCase) -> void:
	var s := _full()
	t.check(not FileAccess.get_file_as_string("res://scripts/town/shops.gd").contains("\"postcard\""), "no postcards at the post office counter")
	for o: Dictionary in s.shops.menu_options(GameSession.POST_OFFICE):
		t.check(str(o["id"]) != "postcard", "none offered")
	t.check(not s.talking.has_method("send_postcard"), "nothing sends one")
	s.town.met["sol"] = true
	var p0 := s.town.points("sol")
	s.talking.outgoing.append({"person": "sol", "card": "pc_kettle_pond", "day": s.clock.absolute_day()})
	s.clock.start_next_day()
	s.talking.plans_morning()
	t.equal(s.town.points("sol"), p0, "an old save's card arrives and pays nothing")


## Lent books and doorstep gifts (both off the list) give none.
func test_old_extras_give_none(t: TestCase) -> void:
	var s := _full()
	s.town.met["wren"] = true
	s.debug.set_hearts("wren", 4)
	var p0 := s.town.points("wren")
	s.pastimes.lent.append({"person": "wren", "book": "the_lighthouse_ledger", "back": s.clock.absolute_day()})
	s.pastimes.morning()
	s.people.left_gifts["wren"] = "berries"
	s.people.on_talk("wren")
	t.equal(s.town.points("wren"), p0, "no friendship from either")


## Hester's errands pay through the favor path, by their own tuned amounts.
func test_hesters_errand_pays_through_the_favor_path(t: TestCase) -> void:
	var s := _full()
	s.town.met["hester"] = true
	var p0 := s.town.points("hester")
	s.backpack.add("returned_book", 1)
	t.check(s.quill.errand_line("agnes") != "", "Agnes takes the book")
	t.equal(s.town.points("hester") - p0, int(s.quill.tune("returned_points")), "Hester's thanks, its own amount")


## An old save: everyone already met counts as introduced.
func test_old_save_counts_the_met_as_introduced(t: TestCase) -> void:
	var s := _full()
	s.town.met["bev"] = true
	var d := s.to_dict()
	(d["town"] as Dictionary).erase("introduced")
	var s2 := TestCase.new_session()
	s2.from_dict(d)
	var p0 := s2.town.points("bev")
	t.equal(s2.town.befriend("bev", "introduction"), 0, "no introduction pay for someone met before")
	t.equal(s2.town.points("bev"), p0, "unchanged")
