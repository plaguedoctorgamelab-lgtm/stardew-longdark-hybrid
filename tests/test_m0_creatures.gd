extends RefCounted
## M0 step 6, Phases 5 and 5b (Mark's decision, 18 Dec 2026): each creature
## can be met and settled. Its job appears through its own trigger, and every
## step is done the way play does it: the creature's own handlers (feeding,
## the stone, the trail, the bell, Gord's talks, the far bank's X spots and
## choices), and time spent near it while it's out. Nothing writes a fact or a
## paw-heart point directly (the older 5b and 6b tests do, to test one thing
## at a time); hours near and paw hearts are earned, a day at a time.
##
## Moving between places is a teleport here (the walks are the Player Bot's
## and the year simulation's); the creature's time of day is set by the clock.


const MAX_DAYS := 60


func _t2(s: GameSession, season: int, day: int, minute: int) -> void:
	s.clock.season = season
	s.clock.day = day
	s.clock.set_minute(minute)
	s.wildlife.morning()
	s.creatures.morning()
	s.wildlife._phase = ""
	s.wildlife.update(0.01)


func _minute_of(s: GameSession, ph: String) -> int:
	var sun: Array = s.tuning.value("light.sun." + s.clock.season_name())
	match ph:
		"dawn":
			return int(sun[0]) + 10
		"day":
			return 13 * 60
		"dusk":
			return int(sun[1]) + 10
	return 23 * 60


func _next_day(s: GameSession) -> void:
	s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.wildlife.morning()
	s.creatures.morning()


## The creature's animals out now, as positions: the wildlife's own animals
## near home, or the far bank's.
func _out(s: GameSession, c: String) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for o: Dictionary in s.far.creatures_out():
		if str(o["creature"]) == c and not o.has("mayor"):
			out.append(Vector2(o["pos"]))
	for a: Dictionary in s.wildlife.visible_animals():
		if str(a.get("creature", "")) == c and str(a["state"]) != "flee":
			out.append(Vector2(a["pos"]))
	if c == "gord" and s.creatures.gord_man_out():
		out.append(s.creatures.gord_spot())
	return out


## An hour beside the creature at this time of day, walking slowly and keeping
## a little way off as a player would, the clock running. True if the game
## counted an hour near today.
func _hour_near(s: GameSession, c: String, ph: String) -> bool:
	var before := s.creatures.fact("near:" + c)
	s.walking_slow = true
	var m0 := _minute_of(s, ph)
	s.clock.set_minute(m0)
	s.wildlife._phase = ""
	s.wildlife.update(0.01)
	# Go to where it lives (out_at gives the near creatures' homes).
	for o: Dictionary in s.creatures.out_at(ph):
		if str(o["creature"]) == c:
			TestCase.put(s, Vector2(o["home"]) + Vector2(0, 4))
	if s.far.creature_ids().has(c):
		TestCase.put(s, s.far.spot(str(s.far.creature_row(c)["site"])) + Vector2(0, 3))
	s.wildlife.update(0.01)
	s.creatures.update(0.01)
	s.far.update(0.01)
	for step in 8:
		var here := _out(s, c)
		if not here.is_empty():
			var p: Vector2 = here[0]
			var an := str(s.creatures.row(c).get("animal", ""))
			var keep := maxf(1.5, s.wildlife.shy_distance(an) + 0.6) if s.content.has("animals", an) else 1.5
			keep = minf(keep, s.tuning.num("creatures.near_tiles") - 0.3)
			TestCase.put(s, p + Vector2(keep, 0))
		s.clock.set_minute(m0 + (step + 1) * 10)
		for k in 5:
			s.wildlife.update(0.2)
		s.creatures.update(0.01)
		s.far.update(0.01)
	s.walking_slow = false
	return s.creatures.fact("near:" + c) > before


## Days of hours near (and its loved food once a day, when given) until the
## near count reaches n. Returns the days it took, or -1.
func _near_days(s: GameSession, c: String, n: int, ph: String, food: String = "") -> int:
	for d in MAX_DAYS:
		if s.creatures.fact("near:" + c) >= n:
			print("    %s: %d hours near in %d days" % [c, n, d])
			return d
		if food != "":
			s.backpack.add(food, 1)
			s.creatures.feed(c, food)
		_hour_near(s, c, ph)
		_next_day(s)
	return -1


## Days of its loved food and an hour near until it has this many paw hearts.
func _hearts(s: GameSession, c: String, h: int, ph: String) -> int:
	var loves: Array = s.creatures.secret_row(c).get("loves", [])
	for d in MAX_DAYS:
		if s.creatures.hearts(c) >= h:
			print("    %s: %d paw hearts in %d days (%d points)" % [c, h, d, int(s.creatures.points.get(c, 0))])
			return d
		if not loves.is_empty():
			s.backpack.add(str(loves[0]), 1)
			s.creatures.feed(c, str(loves[0]))
		_hour_near(s, c, ph)
		_next_day(s)
	return -1


func _settled(t: TestCase, s: GameSession, c: String) -> void:
	s.jobs.update(true)
	t.check(s.creatures.settled(c), "%s: settled (%s)" % [c, s.creatures.current(c) if s.creatures.job_active(c) else "job not active"])


# --- the near creatures (Phase 5b) -------------------------------------------------------------

func test_troll_badgers(t: TestCase) -> void:
	var s := TestCase.new_session()
	var c := s.creatures
	for k in s.tuning.integer("creatures.mischief_for_job"):
		c.on_mischief("old_cabin")
	s.jobs.update(true)
	t.check(s.jobs.is_active("cj_badgers"), "badgers: met (mischief brings their job)")
	_t2(s, 0, 3, _minute_of(s, "dusk"))
	c.watched("troll_badger")   # sketched through the binoculars at the stone
	s.jobs.update(true)
	t.equal(c.current("troll_badgers"), "near:troll_badgers", "badgers: watched")
	t.check(_near_days(s, "troll_badgers", 2, "dusk") >= 0, "badgers: two hours near, earned")
	s.jobs.update(true)
	c.on_choice("creature:terms", "beans")
	s.jobs.update(true)
	t.check(_hearts(s, "troll_badgers", s.tuning.integer("creatures.last_step_hearts"), "dusk") >= 0, "badgers: two paw hearts, earned")
	s.jobs.update(true)
	for w in 2:
		s.backpack.add("tin_of_beans", 1)
		s.clock.set_minute(_minute_of(s, "dusk") + 20)
		c._at_stone("tin_of_beans")
		for i in 7:
			_next_day(s)
	_settled(t, s, "troll_badgers")


func test_jackalopes(t: TestCase) -> void:
	var s := TestCase.new_session()
	var c := s.creatures
	var pads: Array = s.content.ids("pads").filter(func(p: String) -> bool: return str(s.content.row("pads", p).get("facility", "")) == "campground")
	t.check(not pads.is_empty(), "jackalopes: a campground pad to build")
	if pads.is_empty():
		return
	s.debug.build(str(pads[0]))
	s.wildlife.record("jackalope", "sketch")
	_t2(s, 0, 3, 13 * 60)
	s.jobs.update(true)
	t.check(s.jobs.is_active("cj_jackalopes"), "jackalopes: met")
	s.backpack.add("fiddleheads", 1)
	c.feed("jackalopes", "fiddleheads")
	s.jobs.update(true)
	s.backpack.add("fiddleheads", c.trail_spots().size())
	for k in c.trail_spots().size():
		c._lay("fiddleheads")
		_next_day(s)
	s.jobs.update(true)
	t.equal(c.current("jackalopes"), "jack_waited", "jackalopes: the trail laid, a spot a day")
	TestCase.put(s, c.jack_meadow())
	s.clock.set_minute(_minute_of(s, "dusk"))
	s.wildlife._phase = ""
	s.wildlife.update(0.01)
	c.update(0.1)
	s.jobs.update(true)
	t.equal(c.current("jackalopes"), "burrows_filled", "jackalopes: waited at dusk")
	t.check(_hearts(s, "jackalopes", s.tuning.integer("creatures.last_step_hearts"), "dusk") >= 0, "jackalopes: two paw hearts, earned")
	if not s.backpack.has("shovel"):
		s.backpack.add("shovel", 1)
	for b: Vector2i in c.burrows:
		c._fill(b)
	_settled(t, s, "jackalopes")


func test_magic_deer(t: TestCase) -> void:
	var s := TestCase.new_session()
	var c := s.creatures
	s.wildlife.record("magic_deer", "sketch")
	_t2(s, 2, 2, 13 * 60)
	s.jobs.update(true)
	t.check(s.jobs.is_active("cj_magic_deer"), "magic deer: met (its first autumn)")
	# It comes to the yard every few nights while its job wants it.
	for d in MAX_DAYS:
		if c.current("magic_deer") != "deer_seen_yard":
			break
		if c.deer_visits_tonight():
			_hour_near(s, "magic_deer", "night")
		_next_day(s)
	s.jobs.update(true)
	t.check(c.current("magic_deer") != "deer_seen_yard", "magic deer: seen in the yard at night")
	t.check(c.board_lines().size() >= 1, "magic deer: the clue on the note board")
	s.jobs.update(true)
	c.on_enter("static_tower")
	t.check(s.backpack.has("old_bell"), "magic deer: the bell behind the tower's radio")
	s.jobs.update(true)
	c._hang()
	t.check(c.bell_hung, "magic deer: the bell hung")
	s.jobs.update(true)
	t.check(_hearts(s, "magic_deer", s.tuning.integer("creatures.last_step_hearts"), "night") >= 0, "magic deer: two paw hearts, earned")
	_hour_near(s, "magic_deer", "night")
	_settled(t, s, "magic_deer")


func test_gord(t: TestCase) -> void:
	var s := TestCase.new_session()
	var c := s.creatures
	_t2(s, 0, 3, 13 * 60)
	s.wildlife.record("gord_moose", "sketch")
	s.jobs.update(true)
	t.check(s.jobs.is_active("cj_gord"), "Gord: met (seen through the binoculars)")
	_t2(s, 0, 7, _minute_of(s, "dusk") + 30)
	t.check(c.gord_man_out(), "Gord: a man on the full moon")
	c.talk_gord()
	c.on_talk("wren")
	s.jobs.update(true)
	t.check(c.coat_stocked(), "Gord: the outfitters stock his coat")
	s.town_open = true
	s.town.met["marge"] = true
	s.backpack.add("big_coat", 1)
	s.jobs.update(true)
	_t2(s, 0, 21, _minute_of(s, "dusk") + 30)
	c.talk_gord()
	c.on_choice("creature:practise", "0")
	s.jobs.update(true)
	# Wren stays open late for a friend: two hearts with her, earned by talking.
	for d in MAX_DAYS:
		if s.town.hearts("wren") >= s.tuning.integer("creatures.wren_hearts"):
			break
		s.town.talk("wren")
		s.backpack.add("muffin", 1)
		s.town.give("wren", "muffin")
		_next_day(s)
	c.on_talk("wren")
	s.jobs.update(true)
	t.equal(c.current("gord"), "gord_coffee", "Gord: Wren will stay open late")
	# The next full moon: he walks to the Percolator with the ranger.
	for d in MAX_DAYS:
		if c.is_full_moon_day():
			break
		_next_day(s)
	s.clock.set_minute(20 * 60)
	c.talk_gord()
	t.check(c.gord_along, "Gord: he walks with you")
	TestCase.put(s, {"map": Place.TOWN})
	c.on_enter_room("percolator")
	_settled(t, s, "gord")


# --- the far bank's creatures (Phase 6b) --------------------------------------------------------

func _found(s: GameSession, site: String) -> void:
	s.sites.sites_found[site] = true
	s.jobs.update(true)


func test_bears(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.clock.season = 1
	s.clock.day = 3
	_found(s, "left_eye_island")
	t.check(s.jobs.is_active("cj_bears"), "bears: met (the island found)")
	for d in MAX_DAYS:
		if s.creatures.fact("bears_watched") >= 2:
			break
		if s.far.bears_day():
			_hour_near(s, "bears", "dawn")
			_hour_near(s, "bears", "day")
		_next_day(s)
	s.jobs.update(true)
	t.equal(s.creatures.fact("bears_watched"), 2, "bears: watched at two hours")
	for d in MAX_DAYS:
		if s.creatures.fact("near:bears") >= 3 and s.creatures.hearts("bears") >= 2:
			break
		if s.far.bears_day():
			s.backpack.add("berry_pie", 1)
			s.creatures.feed("bears", "berry_pie")
			_hour_near(s, "bears", "day")
		_next_day(s)
	s.jobs.update(true)
	TestCase.put(s, s.far.spot("left_eye_island") + Vector2(0, 3))
	s.far._spring("")
	s.jobs.update(true)
	s.backpack.add("planks", 2)
	s.far._spring("")
	_settled(t, s, "bears")


func test_wisps(t: TestCase) -> void:
	var s := TestCase.new_session()
	_found(s, "wisp_fen")
	t.check(s.jobs.is_active("cj_wisps"), "wisps: met (the fen found)")
	_t2(s, 1, 3, 13 * 60)
	_hour_near(s, "wisps", "dusk")
	s.jobs.update(true)
	t.check(s.creatures.fact("wisps_watched") >= 1, "wisps: watched at dusk")
	s.backpack.add("pine_resin_candle", 1)
	s.creatures.feed("wisps", "pine_resin_candle")
	s.jobs.update(true)
	s.backpack.add("wisp_lantern", s.far.lantern_spots().size())
	for i in s.far.lantern_spots().size():
		s.far._lay_lantern(i, "wisp_lantern")
	s.jobs.update(true)
	t.check(_hearts(s, "wisps", s.tuning.integer("creatures.last_step_hearts"), "dusk") >= 0, "wisps: two paw hearts, earned")
	_hour_near(s, "wisps", "dusk")
	_settled(t, s, "wisps")


func test_sprites(t: TestCase) -> void:
	var s := TestCase.new_session()
	_found(s, "sprite_market")
	t.check(s.jobs.is_active("cj_sprites"), "sprites: met (the market found)")
	_t2(s, 1, 3, 13 * 60)
	_hour_near(s, "sprites", "night")
	s.jobs.update(true)
	t.check(s.creatures.fact("sprites_visited") >= 1, "sprites: visited at night")
	for d in 3:
		s.backpack.add("bottle_cap", 1)
		s.clock.set_minute(_minute_of(s, "night"))
		s.far._stall(1, "bottle_cap")
		_next_day(s)
	s.jobs.update(true)
	t.check(_near_days(s, "sprites", 3, "night") >= 0, "sprites: three hours near, earned")
	t.check(_hearts(s, "sprites", 2, "night") >= 0, "sprites: two paw hearts, earned")
	_settled(t, s, "sprites")


func test_raccoons(t: TestCase) -> void:
	var s := TestCase.new_session()
	_found(s, "raccoon_camp")
	t.check(s.jobs.is_active("cj_raccoons"), "raccoons: met (the camp found)")
	_t2(s, 1, 3, _minute_of(s, "dusk"))
	TestCase.put(s, s.far.spot("raccoon_camp") + Vector2(0, 3))
	s.far._mayor("")
	t.equal(s.creatures.fact("raccoons_met"), 1, "raccoons: met the mayor")
	t.check(_near_days(s, "raccoons", 2, "dusk") >= 0, "raccoons: two hours near, earned")
	s.jobs.update(true)
	s.far.on_choice("far:deal", "leftovers")
	s.jobs.update(true)
	t.check(_hearts(s, "raccoons", s.tuning.integer("creatures.last_step_hearts"), "dusk") >= 0, "raccoons: two paw hearts, earned")
	for w in 2:
		s.backpack.add("apple", 1)
		s.far._bin("apple")
		for i in 7:
			_next_day(s)
	_settled(t, s, "raccoons")


func test_elves(t: TestCase) -> void:
	var s := TestCase.new_session()
	_found(s, "hollow_giant")
	s.sites.sites_open["hollow_giant"] = true
	s.jobs.update(true)
	t.check(s.jobs.is_active("cj_elves"), "elves: met (the Hollow Giant open)")
	_t2(s, 1, 3, 13 * 60)
	_hour_near(s, "elves", "dusk")
	s.jobs.update(true)
	t.check(s.creatures.fact("elves_found") >= 1, "elves: found at dusk")
	s.far.on_choice("far:letter", "0")
	s.jobs.update(true)
	t.check(_near_days(s, "elves", 3, "dusk") >= 0, "elves: three hours near, earned")
	s.jobs.update(true)
	s.backpack.add("nails", 1)
	TestCase.put(s, s.far.spot("hollow_giant") + Vector2(4, 3))
	s.far._elf_doors("")
	s.jobs.update(true)
	t.check(_hearts(s, "elves", s.tuning.integer("creatures.last_step_hearts"), "dusk") >= 0, "elves: two paw hearts, earned")
	s.far.on_choice("far:secret", "0")
	_settled(t, s, "elves")


func test_every_creature_has_a_test_here(t: TestCase) -> void:
	var s := TestCase.new_session()
	var here := ["troll_badgers", "jackalopes", "magic_deer", "gord", "bears", "wisps", "sprites", "raccoons", "elves"]
	for r: Dictionary in s.content.rows("creatures"):
		t.check(here.has(str(r["id"])), "%s is met and settled in this file" % r["id"])
