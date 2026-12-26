extends RefCounted
## 0.11.76 (Mark, 25 Dec): when the season turns, ripe crops are picked into
## the station chest. Unripe ones still wither.


func _s() -> GameSession:
	var s := TestCase.new_session(12345)
	s.visit.leave_town()
	s.clock.season = 0
	s.clock.day = 28
	(_chest(s)).clear()
	s.backpack.clear()
	return s


func _chest(s: GameSession) -> Inventory:
	return s.structures.chests["ranger_station"]


## A crop in the plot's nth tile, ripe or not.
func _crop(s: GameSession, n: int, seeds: String, is_ripe: bool) -> Vector2i:
	var tile := s.garden.origin + Vector2i(n, 0)
	s.garden.dig(tile)
	s.backpack.add(seeds, 1)
	s.garden.plant(tile, seeds)
	if is_ripe:
		s.garden.tiles[tile]["grown"] = int(s.garden.tiles[tile]["ripe_at"])
	return tile


func _fill(inv: Inventory) -> void:
	for i in inv.size():
		inv.slots[i] = {"item": "firewood", "count": inv.stack_size("firewood")}


func test_ripe_crops_go_into_the_chest(t: TestCase) -> void:
	var s := _s()
	var a := _crop(s, 0, "seeds_radish", true)
	_crop(s, 1, "seeds_radish", true)
	_crop(s, 2, "seeds_peas", true)
	var green := _crop(s, 3, "seeds_peas", false)
	s.clock.start_next_day()
	t.equal(s.clock.season_name(), "summer", "the season turned")
	t.equal(_chest(s).count("radish"), 2, "both radishes")
	t.equal(_chest(s).count("peas"), 1, "and the ripe peas")
	t.equal(str(s.garden.tiles[a]["crop"]), "", "their soil is free")
	t.check(not bool(s.garden.tiles[a]["withered"]), "with nothing to clear")
	t.check(bool(s.garden.tiles[green]["withered"]), "the unripe ones wither")
	var said := "\n".join(s.wellbeing.morning_lines)
	t.check(said.contains("2 radish") and said.contains("station chest"), "the morning says so: " + said)


func test_an_ordinary_night_picks_nothing(t: TestCase) -> void:
	var s := _s()
	s.clock.day = 20
	var a := _crop(s, 0, "seeds_radish", true)
	s.clock.start_next_day()
	t.check(s.garden.ripe(a), "still in the ground")
	t.equal(_chest(s).count("radish"), 0, "and not in the chest")


func test_a_regrowing_crop_gives_its_last_picking(t: TestCase) -> void:
	var s := _s()
	s.clock.season = 1
	var a := _crop(s, 0, "seeds_beans", true)
	s.clock.start_next_day()
	t.equal(_chest(s).count("beans"), 1, "picked")
	t.check(bool(s.garden.tiles[a]["withered"]), "and the plant is done for the year")


func test_a_first_crop_still_gives_its_idea(t: TestCase) -> void:
	var s := _s()
	s.clock.season = 1
	s.crafting.recipes_known.erase("tomato_soup")
	_crop(s, 0, "seeds_tomato", true)
	s.clock.start_next_day()
	t.check(s.crafting.recipes_known.has("tomato_soup"), "tomato soup, from the first tomato")


func test_a_full_chest_uses_the_backpack(t: TestCase) -> void:
	var s := _s()
	_crop(s, 0, "seeds_radish", true)
	_fill(_chest(s))
	s.clock.start_next_day()
	t.equal(s.backpack.count("radish"), 1, "it's in the backpack")
	t.check("\n".join(s.wellbeing.morning_lines).contains("backpack"), "and the morning says so")


func test_with_no_room_at_all_it_says_so(t: TestCase) -> void:
	var s := _s()
	var a := _crop(s, 0, "seeds_radish", true)
	_fill(_chest(s))
	_fill(s.backpack)
	s.clock.start_next_day()
	t.check(bool(s.garden.tiles[a]["withered"]), "nowhere to put it")
	t.check("\n".join(s.wellbeing.morning_lines).contains("no room"), "and the morning says why")


func test_the_warnings_match(t: TestCase) -> void:
	var s := _s()
	_crop(s, 0, "seeds_radish", false)
	t.check(s.garden.season_warning().contains("station chest"), "the last day says where ripe crops go: " + s.garden.season_warning())
