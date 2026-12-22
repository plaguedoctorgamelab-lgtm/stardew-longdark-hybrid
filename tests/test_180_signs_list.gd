extends RefCounted
## Tracker #180 (Mark's play test, 0.11.7): the signs list never removed
## signs already made. Putting up a sign asks which place it names; a place
## that a sign standing nearby already names is not offered again (a sign to
## the same place from another junction still is).


## Whatever owns the signs: GameSession before O3c c1, `session.signs` after.
static func _signs(s: GameSession) -> Object:
	var o: Variant = s.get("signs")
	return o if o is Object else s


static func _ids(list: Array) -> Array:
	return list.map(func(e: Dictionary) -> String: return str(e["id"]))


func test_a_place_signed_here_is_not_offered_again(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.new_game()
	var signs := _signs(s)
	t.check(_ids(signs.call("sign_places")).has("ranger_station"), "the station is offered at first")
	var here := s.place.park_tile()
	s.backpack.add("trail_sign", 1)
	var tile := Vector2i(-1, -1)
	for c: Vector2i in signs.call("place_tiles"):
		if signs.call("place_problem", c, "trail_sign") == "":
			tile = c
			break
	if tile == Vector2i(-1, -1):
		(signs.get("placed") as Dictionary)[here + Vector2i(1, 0)] = {"item": "trail_sign", "place": "ranger_station"}
	else:
		t.check(signs.call("put_up", tile, "trail_sign", "ranger_station"), "a sign to the station goes up")
	t.check(not _ids(signs.call("sign_places")).has("ranger_station"), "the station is not offered again here")


func test_a_sign_far_away_does_not_count(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.new_game()
	var signs := _signs(s)
	var far := s.place.park_tile() + Vector2i(s.tuning.integer("signs.same_place_tiles") + 10, 0)
	(signs.get("placed") as Dictionary)[far] = {"item": "trail_sign", "place": "ranger_station"}
	t.check(_ids(signs.call("sign_places")).has("ranger_station"), "a sign elsewhere leaves the station offered")
