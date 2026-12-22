extends RefCounted
## 0.10.31 (tracker #140, Art Request 41): a meal or drink taken in at the
## Percolator, Casa Luna or Moose & Beaver plays as a vignette for an hour.


func _in(t: TestCase, place: String, minute: int) -> GameSession:
	var s := TestCase.new_session()
	s.park.money.wallet = 1000
	s.visit.open_town()
	s.debug.set_time(minute)
	s.visit.enter_town()
	s.visit.enter_town_room(place)
	t.equal(s.place.town_room(), place, "in " + place)
	return s


func _first_here(s: GameSession, place: String) -> String:
	for it: Dictionary in s.shops.shop(place).get("sells", []):
		if bool(it.get("here", false)):
			return str(it["item"])
	return ""


func test_pictures_are_in(t: TestCase) -> void:
	for n: String in ["percolator_morning", "percolator_cold", "casa_luna_supper", "casa_luna_lunch", "mb_lunch", "takeaway_bench"]:
		t.check(Art.has_picture("vig_eat_" + n), "Mark's picture vig_eat_" + n)


## Eating in at the Percolator in the morning: the vignette, an hour long.
func test_percolator_morning_hour(t: TestCase) -> void:
	var s := _in(t, "percolator", 9 * 60)
	var item := _first_here(s, "percolator")
	var before := s.clock.minute
	t.equal(s.answer_list("buy:percolator", "here:" + item), "close", "the list closes for the vignette")
	t.check(s.pastimes.is_active(), "a vignette plays")
	t.equal(str(s.pastimes.active["vignette"]), "vig_eat_percolator_morning", "the morning picture")
	t.equal(int(s.pastimes.active["left"]), 60, "an hour, like an hour's shower")
	t.equal(s.clock.minute, before, "no time passed yet")
	s.pastimes.end(true)
	t.equal(s.clock.minute, before + 60, "an hour passed")


func test_which_picture(t: TestCase) -> void:
	var s := _in(t, "casa_luna", 12 * 60)
	t.equal(s.pastimes.meal_picture("casa_luna"), "eat_casa_luna_lunch", "Casa Luna at noon: lunch")
	s.debug.set_time(18 * 60)
	t.equal(s.pastimes.meal_picture("casa_luna"), "eat_casa_luna_supper", "at six: supper")
	s.debug.set_time(13 * 60)
	t.equal(s.pastimes.meal_picture("moose_beaver"), "eat_mb_lunch", "Moose & Beaver by day")
	s.debug.set_time(22 * 60)
	t.equal(s.pastimes.meal_picture("moose_beaver"), "mb_booth_night", "after dark: the booth at night")
	s.debug.set_time(14 * 60)
	var p := s.pastimes.meal_picture("percolator")
	t.check(p in ["eat_takeaway_bench", "eat_percolator_cold"], "the Percolator in the afternoon: the bench (or cold) (%s)" % p)
	s.clock.season = 3
	t.equal(s.pastimes.meal_picture("percolator"), "eat_percolator_cold", "in winter: cocoa by the window")


## Bought to take away: no vignette.
func test_takeaway_plays_nothing(t: TestCase) -> void:
	var s := _in(t, "casa_luna", 12 * 60)
	var item := _first_here(s, "casa_luna")
	s.answer_list("buy:casa_luna", "away:" + item)
	t.check(not s.pastimes.is_active(), "no vignette for a takeaway")
