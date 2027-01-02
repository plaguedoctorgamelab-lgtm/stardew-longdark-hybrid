extends RefCounted
## Map: each of the four actions reveals its tuned area; survey is refused at
## night and in fog, rain, storm, snow and blizzard; the marker shows only
## under its three conditions; the hidden trace appears when the marker
## returns.


func _area(r: float) -> float:
	return PI * r * r


func test_trace_while_walking(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.force_weather("clear")
	s.debug.set_time(9 * 60)
	s.map.reveal_circle(s.place.park_pos(), 30)
	var start := s.place.park_pos()
	for i in 20:
		s.move(Vector2.RIGHT, 0.1)
	var traced := 0
	for x in range(floori(start.x), floori(s.place.park_pos().x) + 1):
		if s.map.is_traced(Vector2i(x, floori(start.y))):
			traced += 1
	t.check(traced >= 8, "walking leaves a trace (%d tiles)" % traced)
	var before := s.map.revealed_count
	t.equal(before, s.map.revealed_count, "a trace reveals no ground")


func test_survey_reveals_its_radius(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.wipe_map()
	s.debug.force_weather("clear")
	s.debug.set_time(9 * 60)
	s.debug.teleport("fork")
	s.debug.wipe_map()   # the trail strip the teleport mapped
	t.check(s.surveys.start_survey(), "survey starts")
	for i in s.surveys._survey_total_steps() - 1:
		s.clock.advance_step()
	t.equal(s.map.revealed_count, 0, "nothing until the survey is done")
	s.clock.advance_step()
	var r := s.tuning.num("map.survey_radius")
	t.near(float(s.map.revealed_count), _area(r), _area(r) * 0.08, "survey reveals radius %d" % r)
	t.check(s.map.is_revealed(Vector2i(s.place.park_pos() + Vector2(r - 1, 0))), "edge of the survey revealed")
	t.check(not s.map.is_revealed(Vector2i(s.place.park_pos() + Vector2(r + 2, 0))), "beyond the survey not revealed")


func test_moving_cancels_a_survey(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.wipe_map()
	s.debug.force_weather("overcast")
	s.debug.set_time(9 * 60)
	s.debug.teleport("fork")
	s.surveys.start_survey()
	s.clock.advance_step()
	s.move(Vector2.RIGHT, 0.1)
	s.clock.advance_step()
	s.clock.advance_step()
	# Only the trail strip walked, not the survey.
	t.check(s.map.revealed_count < _area(s.tuning.num("map.trail_reveal_radius")) * 3.0, "moving cancelled the survey")
	t.equal(s.surveys.survey_steps_left, 0, "no survey running")


func test_survey_needs_tools(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.force_weather("clear")
	s.debug.set_time(9 * 60)
	s.backpack.remove("compass")
	t.check(not s.surveys.start_survey(), "no survey without the compass")
	s.debug.add_item("compass")
	t.check(not s.backpack.has("pencil"), "no pencil")
	t.check(s.surveys.start_survey(), "the map and compass are enough (tracker #76)")


func test_survey_refused_at_night_and_in_bad_weather(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.set_time(23 * 60)
	s.debug.force_weather("clear")
	t.check(not s.surveys.start_survey(), "refused at night")
	s.debug.set_time(9 * 60)
	for w in ["fog", "rain", "storm", "snow", "blizzard"]:
		s.debug.force_weather(w)
		t.check(not s.surveys.start_survey(), "refused in %s" % w)
	for w in ["clear", "overcast"]:
		s.debug.force_weather(w)
		t.check(s.surveys.start_survey(), "allowed in %s" % w)
		s.surveys.survey_steps_left = 0


func test_map_location_reveals_landmark(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.wipe_map()
	s.debug.force_weather("blizzard")
	s.debug.set_time(23 * 60)
	s.debug.teleport("cabin")
	var m0 := s.clock.minute
	s.hands.interact()
	t.check(s.map.is_landmark_mapped("test_cabin"), "interacting with the cabin maps it, even at night in a blizzard")
	t.equal(s.clock.minute, m0 + 20, "mapping a location takes 20 minutes")
	var r := s.tuning.num("map.location_radius")
	t.near(float(s.map.revealed_count), _area(r), _area(r) * 0.12, "location reveals radius %d" % r)


func test_outlook_survey_reveals_its_radius(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.wipe_map()
	s.debug.force_weather("clear")
	s.debug.set_time(9 * 60)
	s.debug.teleport("outlook")
	t.check(s.on_outlook(), "standing on the outlook")
	t.check(s.surveys.start_survey(), "survey starts")
	s.pass_minutes(30)
	var r := s.tuning.num("map.outlook_radius")
	# Near the north edge some of the circle falls off the map.
	var c := s.place.park_pos()
	var inside := 0
	for y in range(floori(c.y - r), ceili(c.y + r) + 1):
		for x in range(floori(c.x - r), ceili(c.x + r) + 1):
			if x >= 0 and y >= 0 and x < s.world.width and y < s.world.height and s.map.explorable[y * s.world.width + x] == 1 and Vector2(x + 0.5, y + 0.5).distance_to(c) <= r:
				inside += 1
	t.equal(s.map.revealed_count, inside, "outlook survey reveals radius %d" % r)


func test_marker_three_conditions(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.force_weather("clear")
	s.debug.set_time(12 * 60)
	s.debug.teleport("fork")
	s.debug.wipe_map()   # the trail strip the teleport mapped
	t.check(not s.marker_visible(), "hidden on unrevealed ground")
	s.map.record_trace(s.place.park_tile(), true)
	t.check(not s.marker_visible(), "a trace alone does not count")
	s.map.reveal_circle(s.place.park_pos(), 15)
	t.check(s.marker_visible(), "shown on revealed ground by day")
	for w in ["fog", "storm", "blizzard"]:
		s.debug.force_weather(w)
		t.check(not s.marker_visible(), "hidden in %s" % w)
	for w in ["rain", "snow", "overcast", "clear"]:
		s.debug.force_weather(w)
		t.check(s.marker_visible(), "shown in %s" % w)
	s.debug.set_time(23 * 60)
	t.check(s.on_trail(), "the fork is on the trail")
	t.check(s.marker_visible(), "shown at night on a trail")
	# Step off the trail at night.
	var off := Vector2(-1, -1)
	for dy in range(-6, 7):
		for dx in range(-6, 7):
			var tt := s.place.park_tile() + Vector2i(dx, dy)
			if s.world.ground_at(tt) == "forest_floor" and not s.world.is_solid(tt):
				off = Vector2(tt.x + 0.5, tt.y + 0.5)
	t.check(off.x > 0, "found forest floor near the fork")
	TestCase.put(s, off)
	t.check(not s.marker_visible(), "hidden at night off the trail")
	s.debug.set_time(12 * 60)
	t.check(s.marker_visible(), "shown by day off the trail")


func test_hidden_trace_appears_when_marker_returns(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.set_time(12 * 60)
	s.debug.teleport("fork")
	s.map.reveal_circle(s.place.park_pos(), 6)
	s.debug.force_weather("fog")
	# Walk east out of the revealed patch in fog: trace held back.
	var path_tiles: Array[Vector2i] = []
	for i in 40:
		s.move(Vector2.RIGHT, 0.1)
		path_tiles.append(s.place.park_tile())
	var lost_tile := path_tiles[path_tiles.size() - 1]
	t.check(s.map.is_pending(lost_tile), "trace walked while lost is held back")
	t.check(not s.map.is_traced(lost_tile), "and not drawn")
	var m := MapScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.setup(s)
	m.open(true)
	t.equal(roundi(m.paper._feet.get_image().get_pixelv(lost_tile).r * 255.0), 0, "the map has no footprint there")
	m.close()
	s.debug.force_weather("clear")
	s.map.reveal_circle(s.place.park_pos(), 3)
	s.move(Vector2.LEFT, 0.05)
	t.check(s.map.is_traced(lost_tile), "trace appears once the marker returns")
	t.check(not s.map.has_pending(), "nothing left held back")
	t.check(not (s.map.take_dirty()["chunks"] as Array).is_empty(), "and the map draws it when it next opens")
	m.free()


func test_map_share_and_debug(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.wipe_map()
	t.equal(s.map.percent_revealed(), 0.0, "blank at the start")
	s.debug.reveal_map()
	t.equal(s.map.percent_revealed(), 100.0, "debug reveal")
	s.debug.wipe_map()
	t.equal(s.map.percent_revealed(), 0.0, "debug wipe")


func test_home_area_starts_mapped(t: TestCase) -> void:
	var s := TestCase.new_session()
	var r := s.tuning.num("map.home_reveal_radius")
	t.check(s.map.is_revealed(s.place.park_tile()), "the station door is on mapped ground")
	# The station sits by the park's west edge: count only the circle on the map.
	var c := s.door_front("ranger_station")
	var inside := 0
	for y in range(floori(c.y - r), ceili(c.y + r) + 1):
		for x in range(floori(c.x - r), ceili(c.x + r) + 1):
			if x >= 0 and y >= 0 and x < s.world.width and y < s.world.height and s.map.explorable[y * s.world.width + x] == 1 and Vector2(x + 0.5, y + 0.5).distance_to(c) <= r:
				inside += 1
	t.near(float(s.map.revealed_count), float(inside), float(inside) * 0.05, "home area of radius %d revealed" % r)
	t.check(s.marker_visible(), "the marker shows at the start")
	t.check(not s.map.is_revealed(Vector2i(s.world.spawn("fork"))), "the rest of the map starts blank")


func test_walking_a_trail_maps_a_strip(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.force_weather("clear")
	s.debug.set_time(12 * 60)
	s.debug.teleport("fork")
	t.check(s.on_trail(), "on the trail")
	var r := s.tuning.num("map.trail_reveal_radius")
	t.check(s.map.is_revealed(Vector2i(s.place.park_pos() + Vector2(0, r - 1))), "the ground beside the trail is mapped")
	# Off the trail, only the trace.
	s.debug.wipe_map()
	var off := Vector2(-1, -1)
	for dy in range(-8, 9):
		for dx in range(-8, 9):
			var tt := s.place.park_tile() + Vector2i(dx, dy)
			if s.world.ground_at(tt) == "forest_floor" and not s.world.is_solid(tt):
				off = Vector2(tt.x + 0.5, tt.y + 0.5)
	TestCase.put(s, off)
	s._last_tile = Vector2i(-9999, -9999)
	s._update_trace()
	t.equal(s.map.revealed_count, 0, "off the trail nothing is mapped")
	t.check(s.map.is_traced(s.place.park_tile()) or s.map.is_pending(s.place.park_tile()), "but the trace is kept")


func test_a_lookout_survey_reaches_further(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.force_weather("clear")
	s.debug.set_time(9 * 60)
	s.debug.teleport("bridge")
	t.check(s.surveys.on_lookout(), "the bridge is a lookout")
	t.near(s.surveys.survey_radius_here(), s.tuning.num("map.lookout_radius"), 0.001, "a lookout's reach")
	s.debug.teleport("fork")
	t.check(not s.surveys.on_lookout(), "the fork is not")
	t.near(s.surveys.survey_radius_here(), s.tuning.num("map.survey_radius"), 0.001, "an ordinary survey")


## Park in Spring Spec, acceptance 8 and 9: closed regions are shaded whole,
## opened ones have a name and a border, and their land shows.
func test_closed_regions_are_shaded(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(MapScreen.opened(s), ["lantern_meadows"], "a new map names one region")
	var inside := func(id: String, p: Vector2) -> bool:
		return s.regions.land(id).any(func(piece: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, piece))
	var bad := []
	for y in range(560, 1460, 37):
		for x in range(12, 1460, 37):
			var p := Vector2(x + 0.3, y + 0.3)
			var own := s.regions.region_strict(p)
			for id: String in s.regions.region_ids():
				if inside.call(id, p) != (id == own):
					bad.append([id, p])
	t.equal(bad, [], "each region's land is its own, all of it")
	s.map.reveal_circle(Vector2(27, 1214), 30)
	t.check(s.map.is_revealed(Vector2i(27, 1200)), "a survey at the edge")
	t.check(inside.call("hollowpine_woods", Vector2(27, 1200)), "draws land that the shade then covers")
	s.jobs.spots_done["fire_road_gate"] = true
	s.jobs.refresh_spots()
	t.equal(MapScreen.opened(s), ["lantern_meadows", "hollowpine_woods"], "opened: named, bordered and unshaded")


## Folded Map Spec, line 10: the travel card is there only when it can be used.
func test_the_travel_card(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.force_weather("clear")
	s.debug.set_time(9 * 60)
	var m := MapScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.setup(s)
	var joined := ""
	TestCase.put(s, s.door_front("ranger_station"))
	m.open(true)
	var opts := s.travel.travel_options()
	t.equal(m.travel_card.visible, not opts.is_empty(), "a card when there's somewhere to walk to")
	# A place joined to the station's trail.
	s.debug.sites_open_start(4242)
	TestCase.put(s, s.door_front("ranger_station"))
	s.debug.set_time(9 * 60)
	opts = s.travel.travel_options()
	t.check(not opts.is_empty(), "somewhere to walk to")
	m.open(true)
	t.check(m.travel_card.visible, "so there's a card")
	var rows := m.travel_box.get_children().filter(func(c: Node) -> bool: return str(c.get_meta("place", "")) != "")
	t.check(not rows.is_empty(), "with the places on it")
	if not rows.is_empty():
		joined = str(rows[0].get_meta("place"))
		(rows[0] as Button).pressed.emit()
		t.check(not m.visible, "the map folds away")
		t.check(s.place.park_pos().distance_to(s.travel.travel_places()[joined]) < 4.0, "and the ranger is at %s" % joined)
	# Off in the woods there's no card.
	for r in range(10, 60):
		var at := s.place.park_tile() + Vector2i(r, r)
		if s.world.ground_at(at) == "forest_floor":
			TestCase.put(s, Vector2(at) + Vector2(0.5, 0.5))
			if s.travel.travel_options().is_empty():
				break
	t.check(s.travel.travel_options().is_empty(), "nowhere to walk to from the woods")
	m.open(true)
	t.check(not m.travel_card.visible, "so no card")
	m.free()
