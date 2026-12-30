extends RefCounted
## O3b piece b1 (docs/O3 Split GameSession Spec.md): interact() becomes a
## registry. Each thing X reaches outdoors is a handler with a name and an
## owner, asked in one order; interact() is under 60 lines.

const MAX_LINES := 60

## Today's order (0.11.27's interact, top to bottom). A change to it is a
## change to what X does, so it is held here.
const ORDER: Array[String] = [
	"porch", "vehicle", "crate", "year", "mailbox", "pet", "regions",
	"bare_site", "creatures", "far", "wildlife", "garden", "door", "camp",
	"landmark_first", "job_spot", "park_sign", "tool_spot", "shut", "visitor", "park",
	"gate", "lost", "pile", "forage", "placed", "world_thing", "shut_water", "clear", "pet_along",
]


## The lines of a top-level function in a script, its header to its last line.
static func _lines_of(path: String, header: String) -> int:
	var lines := FileAccess.get_file_as_string(path).split("\n")
	var start := -1
	var last := -1
	for i in lines.size():
		if start < 0:
			if lines[i].begins_with(header):
				start = i
				last = i
			continue
		var l := lines[i]
		if l.strip_edges() == "":
			continue
		if not (l.begins_with("\t") or l.begins_with(" ")):
			break
		last = i
	return last - start + 1 if start >= 0 else -1


func test_interact_is_short(t: TestCase) -> void:
	var n := _lines_of("res://scripts/game/hands.gd", "func interact() -> void:")  # O3c c1: X moved to Hands
	t.check(n > 0, "interact() is found")
	t.check(n < MAX_LINES, "interact() is %d lines (under %d)" % [n, MAX_LINES])


func test_the_handlers_keep_todays_order(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.interacts.names(), ORDER, "every handler, in the order X asks them")
	for n: String in ORDER:
		t.check(s.interacts.owner_of(n) != "", "%s names its owner" % n)


func test_the_first_handler_that_takes_the_press_wins(t: TestCase) -> void:
	var r := Interacts.new()
	var asked: Array[String] = []
	r.add("a", "x", func(_p: Dictionary) -> bool:
		asked.append("a")
		return false)
	r.add("b", "x", func(_p: Dictionary) -> bool:
		asked.append("b")
		return true)
	r.add("c", "x", func(_p: Dictionary) -> bool:
		asked.append("c")
		return true)
	var press := {"pos": Vector2.ZERO, "reach": 1.0, "at_door": false}
	t.equal(r.run(press), "b", "b took it")
	t.equal(asked, ["a", "b"], "c was never asked")
	var r2 := Interacts.new()
	r2.add_at("d", "x", func(_pos: Vector2, _reach: float) -> bool: return true, true)
	t.equal(r2.run({"pos": Vector2.ZERO, "reach": 1.0, "at_door": true}), "", "a door in reach comes first")
	t.equal(r2.run(press), "d", "away from a door it is asked")
	r.clear()
	t.equal(r.run(press), "", "a cleared registry asks nothing")


## X at the station's door goes in, as it did (the pet and the rest wait).
func test_x_at_the_station_door_goes_in(t: TestCase) -> void:
	var s := TestCase.new_session()
	for st: Dictionary in s.world.meta["structures"]:
		if str(st["id"]) == "ranger_station":
			TestCase.put(s, Vector2(float(st["door"][0]) + 0.5, float(st["door"][1]) + 1.0))
	t.equal(s.structure_at_door(s.place.park_pos()), "ranger_station", "the ranger stands at the station door")
	s.hands.interact()
	t.check(s.place.in_building(), "X went in")
