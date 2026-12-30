extends RefCounted
## Mark's play of 0.11.72 (25 Dec), tracker #216 to #225.


func _s(seed_value: int = 12345) -> GameSession:
	var s := TestCase.new_session(seed_value)
	s.visit.leave_town()
	return s


# --- #218, #222: people in heaps -------------------------------------------------------

func test_a_picnic_at_the_gate_is_at_the_tables(t: TestCase) -> void:
	var s := _s()
	s.debug.build("gate_picnic")
	var p := s.park.visitors.spawn("family", 4)
	var legs: Array = p["legs"]
	var at := {}
	for l: Dictionary in legs:
		if str(l["act"]) == "picnic" and str(l["ref"]) == "gate":
			at = l
	if at.is_empty():
		at = {"to": s.park.visitors.picnic_node("gate")}
	t.equal(at["to"], s.park.pad_node("gate_picnic"), "they walk to the tables")
	t.check(at["to"] != s.park.gate_node(), "not to the gate they came in by")


func test_campers_stay_in_their_tents_until_they_are_up(t: TestCase) -> void:
	var s := _s()
	s.debug.build(GateCamp.PAD)
	var p := s.park.visitors.spawn("scout_troop", 7, GateCamp.PAD, 1)
	s.gate_camp.pitch(p)
	p["legs"] = [{"to": s.park.gate_node(), "act": "wake", "ref": ""}]
	p["leg"] = 0
	p["state"] = "dwell"
	p["wait"] = 150.0
	t.check(s.gate_camp.asleep(p), "two hours and more before they leave: in the tent")
	p["wait"] = 10.0
	t.check(not s.gate_camp.asleep(p), "ten minutes before: up")
	t.check(s.gate_camp.by_tent(p), "and by their own tent")


func test_a_partys_name_reads_right(t: TestCase) -> void:
	var s := _s()
	t.equal(s.park.visitors.party_name({"kind": "family", "size": 3}), "a family of 3", "not 3 a family")
	t.equal(s.park.visitors.party_name({"kind": "day_hiker", "size": 1}), "a day hiker", "one")
	t.equal(s.park.visitors.party_name({"kind": "day_hiker", "size": 2}), "2 day hikers", "two")
	for r: Dictionary in s.content.rows("visitor_types"):
		for n: int in [1, 5]:
			var said := s.park.visitors.party_name({"kind": r["id"], "size": n})
			t.check(not said.contains("%d a " % n) and not said.contains("{"), "reads right: " + said)


# --- #221: litter by the way to town -----------------------------------------------------

func test_no_litter_where_the_road_goes_to_town(t: TestCase) -> void:
	var s := _s()
	var gate := Vector2(s.world.meta["gate"][0], s.world.meta["gate"][1]) + Vector2(0.5, 0.5)
	s.park.litter = {}
	for i in 60:
		s.park._drop_litter_near(s.park.gate_node())
	t.check(s.park.litter.size() >= 5, "it still falls, further in: %d" % s.park.litter.size())
	s.park.scatter_litter(gate, 20, 10.0, 5)
	for tile: Vector2i in s.park.litter:
		t.check(s.park.litter_reachable(tile), "clear of the way to town: %s" % tile)
		t.check((Vector2(tile) + Vector2(0.5, 0.5)).distance_to(gate) >= 6.0, "well clear: %s" % tile)
	var d := s.park.to_dict()
	d["litter"] = {"4,1441": 1, "20,1450": 1}
	s.park.from_dict(d)
	t.equal(s.park.litter.keys(), [Vector2i(20, 1450)], "an older game's is swept from there")


# --- #224: the pet -------------------------------------------------------------------------

func test_a_pet_along_does_not_take_the_press(t: TestCase) -> void:
	var s := _s()
	s.pet.choose("dog")
	s.pet.along = true
	s.pet.petted_day = s.clock.absolute_day()
	var at := Vector2(40.5, 1450.5)
	TestCase.put(s, {"map": Place.PARK, "pos": at})
	s.pet.pos = at + Vector2(0.8, 0)
	var tile := Vector2i(at) + Vector2i(1, 0)
	s.park.litter = {tile: 0}
	t.check(not s.guide.x_hint().contains(s.pet.name), "the hint is for the litter")
	s.hands.interact()
	t.check(not s.park.litter.has(tile), "the litter is picked up")
	t.check(s.pet.along, "and the dog is still along")
	s.hands.interact()
	t.check(s.pet.along, "and a stray press out here leaves it along (Mark, 29 Dec)")


func test_a_pet_along_does_not_keep_you_from_its_bowl(t: TestCase) -> void:
	var s := _s()
	s.pet.choose("dog")
	s.pet.along = true
	s.pet.petted_day = s.clock.absolute_day()
	TestCase.put(s, {"map": Place.PARK, "pos": s.pet.bowl_spot()})
	s.pet.pos = s.pet.bowl_spot()
	s.hands.interact()
	t.equal(s.pet.bowl_day, s.clock.absolute_day(), "the bowl is filled")
	t.check(s.pet.along, "and it is still along")


# --- #223: the garden and the season's end ------------------------------------------------

func _planted(s: GameSession, day: int) -> String:
	s.clock.season = 0
	s.clock.day = day
	var tile := s.garden.origin
	s.garden.dig(tile)
	s.backpack.add("seeds_peas", 1)
	return s.garden.plant(tile, "seeds_peas")


func test_planting_too_late_says_so(t: TestCase) -> void:
	t.equal(_planted(_s(), 22), "garden_planted", "peas need 6 days: in time on the 22nd")
	t.equal(_planted(_s(), 23), "garden_planted_late", "and not on the 23rd")


func test_the_garden_warns_before_the_season_ends(t: TestCase) -> void:
	var s := _s()
	s.clock.day = 25
	t.equal(s.garden.season_warning(), "", "nothing planted, nothing said")
	_planted(s, 25)
	t.check(s.garden.season_warning().contains("3 days"), "three days left: " + s.garden.season_warning())
	s.clock.day = 26
	t.equal(s.garden.season_warning(), "", "not every morning")
	s.clock.day = 28
	t.check(s.garden.season_warning() != "", "and on the last day")


# --- #217: the night outdoors, and one kind of weather --------------------------------------

func test_a_night_outdoors_has_its_own_picture(t: TestCase) -> void:
	t.equal(OvernightScreen.picture_for("clear", true), "vig_campfire", "by the fire")
	for w: String in ["overcast", "rain", "snow"]:
		var pic := OvernightScreen.picture_for(w, true)
		t.check(Art.has_picture(pic), "drawn: " + pic)
		t.check(not pic in ["vig_campfire", "vig_night_clear", "vig_night_rain", "vig_night_snow"], "no stars, and no window: " + pic)


func test_the_night_shows_one_weather(t: TestCase) -> void:
	t.check(OvernightScreen.dawn_shows("clear", "clear", false), "a pink dawn over a clear night")
	t.check(not OvernightScreen.dawn_shows("rain", "clear", false), "none over rain")
	t.check(not OvernightScreen.dawn_shows("clear", "overcast", false), "none before a gray morning")
	t.check(not OvernightScreen.dawn_shows("clear", "clear", true), "the window's dawn isn't for a camp")


# --- #225: hearts that wait for something ----------------------------------------------------

func test_full_hearts_say_what_the_last_two_are_for(t: TestCase) -> void:
	var s := _s()
	var who := s.town.who("bookseller")
	t.equal(s.life.capped_line(who), "", "not before the eighth heart")
	s.town.friendship[who] = s.town.cap(who)
	t.check(s.life.capped_line(who).to_lower().contains("bouquet"), "then the page says how")
	s.life.dating[who] = true
	t.equal(s.life.capped_line(who), "", "and not once they are together")
