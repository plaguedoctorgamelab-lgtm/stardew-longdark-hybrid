extends RefCounted
## O2 piece p1 (D4): one Place owns where the ranger is. The map registry
## lists every map from the tables that hold them (the park, each building,
## the town, each town room); Place answers where the ranger is, rightly in
## town too; one travel(place, via) moves the ranger and announces it once.


func _moves(s: GameSession) -> Array:
	var heard: Array = []
	s.place.place_changed.connect(func(from: Dictionary, to: Dictionary, via: String) -> void: heard.append([from, to, via]))
	return heard


## Every structure and every town room is a map, with the park and the town.
func test_registry_lists_every_map(t: TestCase) -> void:
	var s := TestCase.new_session()
	var maps: Dictionary = s.place.maps
	t.check(maps.has(Place.PARK) and maps.has(Place.TOWN), "the park and the town are maps")
	t.equal(str(maps[Place.PARK]["kind"]), "park", "the park's kind")
	t.equal(str(maps[Place.TOWN]["kind"]), "town", "the town's kind")
	for r: Dictionary in s.content.rows("structures"):
		t.check(maps.has(str(r["id"])) and str(maps[str(r["id"])]["kind"]) == "room", "building %s is a room map" % r["id"])
	for r: Dictionary in s.content.rows("town_interiors"):
		t.check(maps.has(str(r["id"])) and str(maps[str(r["id"])]["kind"]) == "town_room", "town room %s is a map" % r["id"])
	t.equal(maps.size(), 2 + s.content.rows("structures").size() + s.content.rows("town_interiors").size(), "nothing else, and no id twice")
	for id: String in maps:
		var m: Dictionary = maps[id]
		t.check(str(m["view"]) in ["world", "town", "room"], "%s names its view" % id)
		t.check(m.has("spawn") and m["spawn"] is Vector2, "%s has a spawn" % id)


## Each room's doors come from its layout; each park building's door from
## the world; each town room's door from the town's buildings.
func test_maps_name_their_doors(t: TestCase) -> void:
	var s := TestCase.new_session()
	for id: String in s.place.maps:
		var m: Dictionary = s.place.maps[id]
		if str(m["kind"]) in ["room", "town_room"]:
			t.check(not (m["doors"] as Dictionary).is_empty(), "%s has a door" % id)
	t.check((s.place.maps[Home.STATION]["doors"] as Dictionary).has("main"), "the station's main door")


## Place answers where the ranger is: park, park room, town street, town
## room. tile() is the tile on the ranger's own map (not the park gate in town).
func test_place_answers_where_the_ranger_is(t: TestCase) -> void:
	var s := TestCase.new_session()
	var p := s.place
	t.check(p.outdoors() and not p.in_town() and p.room() == "", "in the park")
	t.equal(str(p.here()["map"]), Place.PARK, "the park map")
	t.equal(p.tile(), Vector2i(floori(s.place.park_pos().x), floori(s.place.park_pos().y)), "the park tile")
	t.check(p.travel({"map": Home.STATION}, "door"), "into the station")
	t.check(not p.outdoors() and p.room() == Home.STATION and not p.in_town(), "in a park room")
	t.check(p.travel({"map": Place.TOWN}, "gate"), "out and into town")
	t.check(p.outdoors() and p.in_town() and p.room() == "", "on the town street")
	t.equal(p.tile(), Vector2i(floori(s.place.street_pos().x), floori(s.place.street_pos().y)), "the town tile, not the park gate's")
	t.check(p.travel({"map": "percolator"}, "door"), "into the Percolator")
	t.check(not p.outdoors() and p.in_town() and p.room() == "percolator", "in a town room")
	t.equal(str(p.here()["map"]), "percolator", "its map")


## One travel goes anywhere from anywhere, and announces once.
func test_travel_announces_once(t: TestCase) -> void:
	var s := TestCase.new_session()
	var heard := _moves(s)
	var route := [[Home.STATION, "door"], [Place.PARK, "door"], [Place.TOWN, "gate"], ["percolator", "door"],
		[Place.TOWN, "door"], ["casa_luna", "door"], [Home.STATION, "gate"], ["percolator", "gate"], [Place.PARK, "gate"]]
	for leg: Array in route:
		var n := heard.size()
		t.check(s.place.travel({"map": leg[0]}, str(leg[1])), "travel to %s" % leg[0])
		t.equal(heard.size(), n + 1, "one announcement for %s" % leg[0])
		t.equal(str(s.place.here()["map"]), str(leg[0]), "the ranger is in %s" % leg[0])
		t.equal(str((heard[-1][1] as Dictionary)["map"]), str(leg[0]), "the announcement says where to")
		t.equal(str(heard[-1][2]), str(leg[1]), "and how")
	t.equal(str((heard[0][0] as Dictionary)["map"]), Place.PARK, "and where from")


## A spot on the same map: moved there, announced once, facing kept or given.
func test_travel_on_the_same_map(t: TestCase) -> void:
	var s := TestCase.new_session()
	var heard := _moves(s)
	var to := s.world.spawn("station") + Vector2(2, 0)
	t.check(s.place.travel({"map": Place.PARK, "pos": to, "facing": GameSession.FACING_LEFT}, "warp"), "a warp in the park")
	t.equal(s.place.park_pos(), to, "moved there")
	t.equal(s.place.facing, GameSession.FACING_LEFT, "facing as asked")
	t.equal(heard.size(), 1, "announced once")


## The spawn check: a spot in a wall puts the ranger at the map's spawn.
func test_spawn_check(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(s.place.travel({"map": Home.STATION, "pos": Vector2(0.5, 0.5)}, "warp"), "into the station's corner wall")
	t.equal(s.place.pos(), s.place.maps[Home.STATION]["spawn"], "at the room's spawn instead")
	t.check(s.place.walkable(Home.STATION, s.place.pos()), "which can be stood on")


## A map that doesn't exist, or a locked building: no move, no announcement.
func test_travel_refuses(t: TestCase) -> void:
	var s := TestCase.new_session()
	var heard := _moves(s)
	t.check(not s.place.travel({"map": "nowhere"}, "warp"), "no such map")
	var locked := ""
	for r: Dictionary in s.content.rows("structures"):
		if not s.structures.is_open(str(r["id"])):
			locked = str(r["id"])
			break
	t.check(locked != "", "a building is still locked at the start")
	t.check(not s.place.travel({"map": locked}, "door"), "a locked building")
	t.equal(str(s.place.here()["map"]), Place.PARK, "still in the park")
	t.equal(heard.size(), 0, "nothing announced")
