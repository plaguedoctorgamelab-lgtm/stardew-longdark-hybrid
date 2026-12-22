extends RefCounted
## O2 piece p4 (D4, test T5): the world sweep. It goes over Place's map
## registry, not a list, so a new building or room is swept with no change
## here. For every map and door: in and out again, each spot the ranger
## lands on clear for their whole body, and every bed reached from where the
## ranger wakes beside it and from every door.


func _half(s: GameSession) -> Vector2:
	var box: Array = s.tuning.value("movement.ranger_box_tiles")
	return Vector2(float(box[0]), float(box[1])) / 2.0


func _solid(s: GameSession, map: String) -> Callable:
	return func(t: Vector2i) -> bool: return not s.place.walkable(map, Vector2(t) + Vector2(0.5, 0.5))


## What is wrong with where the ranger stands: in something, or shut in.
func _stand(s: GameSession, how: String) -> Array[String]:
	var out: Array[String] = []
	var solid := _solid(s, s.place.map_id())
	if Mover.box_hits(s.place.pos(), _half(s), solid):
		out.append("%s: the ranger stands in something at %s" % [how, s.place.pos()])
	var ways := 0
	for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if not solid.call(s.place.tile() + d):
			ways += 1
	if ways == 0:
		out.append("%s: no way to step from %s" % [how, s.place.pos()])
	return out


## Every tile of a room walked to from `from`.
func _walk(s: GameSession, map: String, from: Vector2i) -> Dictionary:
	var solid := _solid(s, map)
	var seen := {}
	if solid.call(from):
		return seen
	seen[from] = true
	var todo: Array[Vector2i] = [from]
	while not todo.is_empty():
		var t: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if not seen.has(t + d) and not solid.call(t + d):
				seen[t + d] = true
				todo.append(t + d)
	return seen


## Whether the ranger, somewhere among `tiles`, has this bed in reach of X:
## at any spot their body fits, not only the middle of a tile.
func _bed_in_reach(s: GameSession, lay: InteriorLayout, bed: Dictionary, tiles: Dictionary) -> bool:
	var reach := s.tuning.num("world.interact_reach_tiles")
	for t: Vector2i in tiles:
		for i in 25:
			var at := Vector2(t) + Vector2(0.1 + 0.2 * (i % 5), 0.1 + 0.2 * floori(i / 5.0))
			if not Mover.box_hits(at, _half(s), lay.is_solid) and str(lay.furniture_near(at, reach).get("id", "")) == str(bed["id"]):
				return true
	return false


func _beds(lay: InteriorLayout) -> Array:
	return lay.furniture.filter(func(f: Dictionary) -> bool: return f["kind"] == "bed")


## Out of the room by `door` and in again.
func _out_and_in(s: GameSession, id: String, door: String) -> Array[String]:
	var how := "%s, %s door" % [id, door]
	var out: Array[String] = []
	var town := str(s.place.maps[id]["kind"]) == "town_room"
	# Hester's flat is up the shop's stair, so its street door is the shop's.
	var street_door := Bookshop.PLACE if id == Bookshop.FLAT else id
	if town and s.town.building(street_door).is_empty():
		return ["%s: no building in town has this door" % how]
	if town:
		s.visit.leave_town_room()
	else:
		s.leave_building(door)
	if s.place.map_id() != (Place.TOWN if town else Place.PARK):
		return ["%s: leaving goes to %s" % [how, s.place.map_id()]]
	out.append_array(_stand(s, how + ", outside"))
	if town:
		var at := s.town.door_at(s.place.pos(), s.tuning.num("town.door_reach_tiles"))
		if at != street_door:
			out.append("%s: outside, the door in reach is '%s'" % [how, at])
		s.visit.enter_town_room(id)
	else:
		# The landing's way out is the cave's mouth, not a door of its own.
		if id != Year.LANDING and s.door_at(id, s.place.pos()) != door:
			out.append("%s: outside, the door in reach is '%s'" % [how, s.door_at(id, s.place.pos())])
		s.enter_building(id)
	if s.place.map_id() != id:
		out.append("%s: going in again goes to %s" % [how, s.place.map_id()])
	elif s.place.pos() != s.place.maps[id]["doors"][door]:
		out.append("%s: going in again lands at %s" % [how, s.place.pos()])
	return out


## One room: its doors, both ways, and its beds.
func _sweep_room(s: GameSession, id: String) -> Array[String]:
	var out: Array[String] = []
	var lay := s.place.layout(id)
	var doors: Dictionary = s.place.maps[id]["doors"]
	for nm: String in lay.doors.values():
		if not doors.has(nm):
			out.append("%s: the way out '%s' has no way in" % [id, nm])
	for door: String in doors:
		var how := "%s, %s door" % [id, door]
		TestCase.put(s, {"map": Place.TOWN if str(s.place.maps[id]["kind"]) == "town_room" else Place.PARK})
		TestCase.put(s, {"map": id, "door": door})
		if s.place.map_id() != id:
			out.append("%s: can't be entered" % how)
			continue
		out.append_array(_stand(s, how + ", inside"))
		var floor_tiles := _walk(s, id, s.place.tile())
		for way: Vector2i in lay.doors:
			if not floor_tiles.has(way):
				out.append("%s: can't walk to the way out at %s" % [how, way])
		for bed: Dictionary in _beds(lay):
			if not _bed_in_reach(s, lay, bed, floor_tiles):
				out.append("%s: can't walk to the bed" % how)
		out.append_array(_out_and_in(s, id, door))
	for bed: Dictionary in _beds(lay):
		s.rest._put_in_bed(id)
		out.append_array(_stand(s, id + ", waking"))
		var woke := _walk(s, id, s.place.tile())
		if not _bed_in_reach(s, lay, bed, woke):
			out.append("%s: the bed can't be reached from where the ranger wakes" % id)
		for way: Vector2i in lay.doors:
			if not woke.has(way):
				out.append("%s: waking, can't walk to the way out at %s" % [id, way])
	return out


## Every map in the registry. `swept` collects "map/door" as each is done.
func _sweep(s: GameSession, swept: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for id: String in s.place.maps:
		var m: Dictionary = s.place.maps[id]
		if str(m["kind"]) in ["room", "town_room"]:
			out.append_array(_sweep_room(s, id))
			for door: String in m["doors"]:
				swept.append("%s/%s" % [id, door])
			continue
		TestCase.put(s, {"map": Place.TOWN if id == Place.PARK else Place.PARK})
		TestCase.put(s, {"map": id})
		out.append_array(_stand(s, id + ", by the gate"))
		if not s.place.walkable(id, m["spawn"]):
			out.append("%s: its spawn is solid" % id)
		swept.append(id)
	return out


func test_every_map_and_door(t: TestCase) -> void:
	var s := TestCase.new_session()
	var swept: Array[String] = []
	for wrong: String in _sweep(s, swept):
		t.check(false, wrong)
	var want := 2
	for id: String in s.place.maps:
		want += (s.place.maps[id]["doors"] as Dictionary).size()
	t.equal(swept.size(), want, "every map and every door swept")
	print("        swept %d maps, %d ways in" % [s.place.maps.size(), swept.size()])


## Built up as far as a room can be: the station with every upgrade, and a
## workbench from a kit in each room that has a place for one.
func test_with_everything_built(t: TestCase) -> void:
	var s := TestCase.new_session()
	for u: Dictionary in s.home.upgrades_in_order():
		s.home.level = maxi(s.home.level, int(u["order"]))
	s.home.apply()
	t.check(s.home.has("kitchen") and s.home.has("second_room"), "the station is fully built")
	var kits := 0
	for id: String in s.interiors:
		if (s.interiors[id] as InteriorLayout).set_up_workbench():
			kits += 1
	t.check(kits > 0, "some room takes a kit")
	for wrong: String in _sweep(s, []):
		t.check(false, wrong)


## A building with a bed has one, and no bed stands where nobody can wake.
func test_the_beds_are_where_the_table_says(t: TestCase) -> void:
	var s := TestCase.new_session()
	for r: Dictionary in s.content.rows("structures"):
		t.equal(_beds(s.interiors[str(r["id"])]).size(), 1 if r.get("has_bed", false) else 0, "%s's beds" % r["id"])


## The sweep finds what it is for: a bed walled off, a blocked doorway, and
## a room added to the registry with no change here.
func test_the_sweep_finds_faults(t: TestCase) -> void:
	var s := TestCase.new_session()
	var lay: InteriorLayout = s.interiors["test_cabin"]
	var keep := lay.furniture.duplicate()
	var bed := lay.furniture_rect(lay.find("bed")).grow(2)
	for y in range(bed.position.y, bed.end.y):
		for x in range(bed.position.x, bed.end.x):
			if not lay.furniture_rect(lay.find("bed")).has_point(Vector2i(x, y)):
				lay.furniture.append({"id": "wall_%d_%d" % [x, y], "kind": "decor", "pos": [x, y], "size": [1, 1]})
	t.check(not _sweep_room(s, "test_cabin").is_empty(), "a bed walled off")
	lay.furniture = keep.duplicate()
	t.equal(_sweep_room(s, "test_cabin"), [] as Array[String], "right again")
	lay.furniture.append({"id": "crate", "kind": "decor", "pos": [floori(lay.entry.x), floori(lay.entry.y)], "size": [1, 1]})
	t.check(not _sweep_room(s, "test_cabin").is_empty(), "something in the doorway")
	lay.furniture = keep
	# A new room, as a new table row would make it.
	var row: Dictionary = (s.content.rows("town_interiors")[0] as Dictionary).duplicate(true)
	row["id"] = "sweep_new_room"
	s.shops.rooms["sweep_new_room"] = InteriorLayout.new(row)
	s.place.build_maps()
	var swept: Array[String] = []
	var found := _sweep(s, swept)
	t.check(swept.has("sweep_new_room/main"), "a new room is swept")
	t.check(found.any(func(w: String) -> bool: return w.begins_with("sweep_new_room")), "and one with no door on the street is reported")
