extends RefCounted
## M2, the first fixes (docs/M2 Vertical Season.md): #196, a campground built
## in any season of year one brings its creature that year; #198, opening the
## outlook and the cabin points to the places around them.

const CREATURE := "jackalopes"
const JOB := "cj_jackalopes"


func _next_morning(s: GameSession) -> void:
	s.clock.day += 1
	s.clock.set_minute(6 * 60)
	s.creatures.update(0.1)
	s.jobs.update(true)


func _built(season: int, pad: String) -> GameSession:
	var s := TestCase.new_session()
	s.clock.season = season
	s.clock.day = 5
	s.debug.build(pad)
	_next_morning(s)
	return s


func test_a_campground_in_any_season_brings_its_creature(t: TestCase) -> void:
	for season in 4:
		var s := _built(season, "gate_campground")
		t.check(s.clock.year == 1, "season %d of year one" % season)
		t.equal(s.creatures.burrows.size(), s.tuning.integer("creatures.burrows"), "season %d: they dig in the next morning, nothing sketched first" % season)
		t.check(s.jobs.is_active(JOB), "season %d: the job appears" % season)
		s.wildlife._phase = ""
		t.check(s.creatures.out_at("dusk").any(func(o: Dictionary) -> bool: return str(o["creature"]) == CREATURE), "season %d: they are out at dusk" % season)


func test_the_big_campground_brings_it_too(t: TestCase) -> void:
	var s := _built(1, "gate_campground_big")
	t.check(s.jobs.is_active(JOB), "the big summer campground counts as a campground")
	t.check(not s.creatures.trail_spots().is_empty(), "and has a trail to the meadow")


func test_no_campground_no_creature(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.clock.season = 1
	_next_morning(s)
	t.check(s.creatures.burrows.is_empty() and not s.jobs.is_active(JOB), "nothing digs without a campground")


## The food they love has to be there in every season, or the job starts and
## can't be finished until spring.
func test_what_it_loves_can_be_had_all_year(t: TestCase) -> void:
	var s := _built(3, "gate_campground")
	var stock: Array = (s.content.row("shops", "grocery")["sells"] as Array).filter(func(r: Dictionary) -> bool: return not r.has("season") and not r.has("seasons")).map(func(r: Dictionary) -> String: return str(r["item"]))
	var all_year: Array = (s.creatures.secret_row(CREATURE)["loves"] as Array).filter(func(i: String) -> bool: return stock.has(i))
	t.check(not all_year.is_empty(), "the grocery sells something they love all year")
	if all_year.is_empty():
		return
	var food := str(all_year[0])
	s.backpack.add(food, 10)
	s.creatures.feed(CREATURE, food)
	s.jobs.update(true)
	t.equal(s.creatures.current(CREATURE), "trail", "in winter: found what they love")
	for k in s.creatures.trail_spots().size():
		s.creatures.trail_day = -1
		s.creatures._lay(food)
	s.jobs.update(true)
	t.equal(s.creatures.current(CREATURE), "jack_waited", "in winter: the trail is laid")


func test_the_outlook_and_the_cabin_point_around_them(t: TestCase) -> void:
	for row: Array in [["open_outlook", ["trout_pool", "picnic_terraces", "hum_stones"]], ["open_cabin", ["kettle_pond", "bird_blind"]]]:
		var s := TestCase.new_session()
		s.jobs.add(str(row[0]), "given")
		s.rumors.clear()
		s.jobs.debug_finish(str(row[0]))
		for lm: String in row[1]:
			t.check(s.rumors.has(lm), "%s marks %s roughly on the map" % [row[0], lm])
			t.check(not s.map.is_landmark_mapped(lm), "%s: still to be found" % lm)
			t.check(s.surveys.hint_known(lm), "%s: its circle shows" % lm)


## A game already in summer, saved with its campground built and nothing dug,
## gets its creature the morning after it is loaded.
func test_a_game_already_past_spring_gets_it(t: TestCase) -> void:
	var a := TestCase.new_session()
	a.clock.season = 1
	a.clock.day = 5
	a.debug.build("gate_campground")
	var b := GameSession.new()
	b.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	t.check(b.creatures.burrows.is_empty(), "loading changes nothing by itself")
	_next_morning(b)
	t.check(b.jobs.is_active(JOB), "the next morning they are there")
