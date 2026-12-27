extends RefCounted
## The test player keeps warm (Mark, 27 Dec 2026): a fire where it stands
## when no door is near, with the bedroll and firewood it carries.


## A park session past First Days' opening, standing at the station door.
func _outside(seed_v: int) -> Array:
	var s := TestCase.new_first_days_session(seed_v)
	var b := Bot.new(s, seed_v, "bot_test_%d" % seed_v)
	b.start()
	if s.place.in_building():
		b.go("park", s.door_front("ranger_station"), 1.0, "outside")
	return [s, b]


## Mark, 27 Dec: cold and far from any door, it lights a fire as a player does.
func _cold_walk(with_kit: bool) -> Array:
	var sb := _outside(5108)
	var s: GameSession = sb[0]
	var b: Bot = sb[1]
	for it: String in ["bedroll", "firewood"]:
		s.backpack.remove(it, s.backpack.count(it))
	if with_kit:
		s.backpack.add("bedroll", 1)
		s.backpack.add("firewood", 3)
	s.needs.set_values(s.needs.max_energy(), 28.0)
	var target := s.place.park_pos() + Vector2(14, -9)
	b.shelter_minutes = -1.0   # no door near enough
	return [s, b, b.walk_to(target, 1.5, "a cold walk")]


func test_a_cold_walk_stops_for_a_fire(t: TestCase) -> void:
	var r := _cold_walk(true)
	var s: GameSession = r[0]
	var b: Bot = r[1]
	t.check(bool(r[2]), "the walk still arrives (%s)" % b.failed)
	t.equal(b.fires, 1, "one fire was lit")
	t.check(s.needs.warmth > 45.0, "the ranger is warm again (%d)" % int(s.needs.warmth))
	t.check(s.camping.camp.is_empty(), "and the camp is packed up")
	t.check(s.backpack.has("bedroll"), "with the bedroll kept")
	t.equal(s.backpack.count("firewood"), 2, "for one firewood")
	t.equal(b.d.debug_calls.size(), 0, "no debug calls (%s)" % [b.d.debug_calls])


func test_no_fire_without_a_bedroll_and_wood(t: TestCase) -> void:
	var r := _cold_walk(false)
	t.equal((r[1] as Bot).fires, 0, "nothing to light it with, no fire")
	t.check((r[1] as Bot).ok(), "and the walk goes on (%s)" % (r[1] as Bot).failed)


func test_it_cuts_firewood_when_short(t: TestCase) -> void:
	var sb := _outside(5109)
	var s: GameSession = sb[0]
	var b: Bot = sb[1]
	s.backpack.add("axe", 0 if s.backpack.has("axe") else 1)
	s.backpack.remove("firewood", s.backpack.count("firewood"))
	b.cut_firewood(3)
	t.check(s.backpack.count("firewood") >= 3, "it has firewood (%d, %s)" % [s.backpack.count("firewood"), b.actions.slice(-4)])


func test_a_blizzard_is_waited_out_indoors(t: TestCase) -> void:
	var sb := _outside(5110)
	var s: GameSession = sb[0]
	var b: Bot = sb[1]
	s.backpack.add("bedroll", 1)
	s.backpack.add("firewood", 3)
	s.weather.force_now(s.clock.minute, "blizzard")
	s.needs.set_values(s.needs.max_energy(), 28.0)
	var there := b.walk_to(s.place.park_pos() + Vector2(14, -9), 1.5, "a walk in a blizzard")
	t.check(not there and b.going_in, "the walk is given up")
	t.equal(b.fires, 0, "no fire: it barely warms in a blizzard")
	b.wait_indoors()
	t.check(s.place.building() != "", "it is indoors")
	t.check(s.needs.warmth >= 90.0, "and warm (%d)" % int(s.needs.warmth))
	t.check(b.ok(), "with nothing gone wrong (%s)" % b.failed)
