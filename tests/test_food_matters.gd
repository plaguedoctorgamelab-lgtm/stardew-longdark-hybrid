extends RefCounted
## Food that matters (docs/Food Matters Proposal.md, as Mark approved it on
## 28 Dec 2026): a proper meal the day before is what fills you.

const LATER := 20     # a day well past the first week


func _at(day: int, mode: String = "full") -> GameSession:
	var s := TestCase.new_session()
	s.wellbeing.mode = mode
	s.clock.set_date(day, 0, 1)
	s.debug.repair_all("ranger_station", true)
	TestCase.put(s, {"map": "ranger_station"})
	s.needs.fed = false
	s.needs.set_values(120.0, 80.0)
	return s


func _eat(s: GameSession, item: String) -> void:
	s.backpack.add(item, 1)
	s.hands.eat(item)


## 1: in a bed, full with a proper meal, two thirds without, in both ways to
## play. A snack isn't a meal.
func test_in_a_bed(t: TestCase) -> void:
	for mode: String in ["full", "job"]:
		var s := _at(LATER, mode)
		s.rest.sleep()
		t.near(s.needs.energy / s.needs.max_energy(), 0.6667, 0.001, mode + ": nothing eaten, two thirds")
		_eat(s, "hot_soup")
		s.rest.sleep()
		t.near(s.needs.energy, s.needs.max_energy(), 0.01, mode + ": a proper meal, full")
		_eat(s, "trail_mix" if s.content.has("foods", "trail_mix") else "berries")
		s.rest.sleep()
		t.near(s.needs.energy / s.needs.max_energy(), 0.6667, 0.001, mode + ": a snack isn't one")


## 1: at a camp and after passing out, today's shares, and a third lower
## without a meal.
func test_at_a_camp_and_after_passing_out(t: TestCase) -> void:
	for fed: bool in [true, false]:
		var k := 1.0 if fed else 0.6667
		var s := _at(LATER)
		s.visit.leave_town()
		s.camping.camp = {"bed": s.place.park_tile(), "fire": s.place.park_tile(), "fire_minutes": 0, "ember": false, "bedroll": "bedroll"}
		s.needs.fed = fed
		s.camping.camp_sleep()
		t.near(s.needs.energy / s.needs.max_energy(), 0.75 * k, 0.001, "a camp, fed %s" % fed)
		s.needs.fed = fed
		s.rest.collapse()
		t.near(s.needs.energy / s.needs.max_energy(), 0.5 * k, 0.001, "passed out, fed %s" % fed)


## 2: the first three mornings are full whatever was eaten; the fourth isn't.
func test_the_first_mornings(t: TestCase) -> void:
	var s := _at(1)
	for n in 4:
		s.rest.sleep()
		t.near(s.needs.energy / s.needs.max_energy(), 1.0 if n < 3 else 0.6667, 0.001, "morning %d" % (n + 1))


## 3: something to eat at the station all through the first week, and not
## after it.
func test_the_larder(t: TestCase) -> void:
	var s := _at(1)
	var chest: Inventory = s.structures.chests["ranger_station"]
	for d in 7:
		t.check(chest.count("tin_of_beans") >= 1, "day %d" % (d + 1))
		t.check(bool(s.content.row("foods", "tin_of_beans")["meal"]), "a proper meal")
		chest.remove("tin_of_beans", chest.count("tin_of_beans"))
		s.rest.sleep()
	t.equal(chest.count("tin_of_beans"), 0, "then the ranger sees to it")


## 4: the morning says so once, and not to a ranger who ate.
func test_the_morning_says_so(t: TestCase) -> void:
	var s := _at(LATER)
	var said: Array = []
	s.message.connect(func(m: String) -> void: said.append(m))
	s.note_read.connect(func(m: String) -> void: said.append(m))
	var line := s.content.text("rest_woke_hungry")
	s.rest.sleep()
	t.equal(said.filter(func(m: String) -> bool: return m.contains(line)).size(), 1, "once")
	said.clear()
	_eat(s, "hot_soup")
	s.rest.sleep()
	t.equal(said.filter(func(m: String) -> bool: return m.contains(line)).size(), 0, "not when fed")


## 6: a game from before opens with the energy it had, and its next morning is
## a full one.
func test_a_game_from_before(t: TestCase) -> void:
	var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v9_by_the_line.json"))
	var s := TestCase.new_session()
	s.from_dict(SaveSystem.whole(TestCase.upgraded(was.duplicate(true))))
	t.near(s.needs.energy, float(was["needs"]["energy"]), 0.01, "as it was")
	t.check(s.needs.fed, "the next night fills it")


## Loading a game of the first week hands out no more tins.
func test_loading_adds_no_tins(t: TestCase) -> void:
	var a := _at(2)
	var chest: Inventory = a.structures.chests["ranger_station"]
	chest.remove("tin_of_beans", chest.count("tin_of_beans"))
	var b := TestCase.new_session()
	b.from_dict(SaveSystem.whole(JSON.parse_string(JSON.stringify(a.to_dict()))))
	t.equal((b.structures.chests["ranger_station"] as Inventory).count("tin_of_beans"), 0, "none")
