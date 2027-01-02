extends RefCounted
## The Folded Map Spec, lines 1 and 2: the map opens at once. This times all
## the work the game does for it; the exported game is timed on screen by hand.

const TENTH := 100.0       # thousandths of a second


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## An old game with most of the park mapped, just loaded.
func _old_game() -> MapScreen:
	var s := TestCase.new_session()
	s.from_dict(TestCase.upgraded(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v9_by_the_line.json"))))
	if s.place.in_town():
		s.visit.leave_town()
	var left := {}
	for id in s.regions.region_ids():
		s.regions.opened[id] = 1
		left[s.regions.places_in(id)[0]] = true
	for r: Dictionary in s.content.rows("landmarks"):
		if not left.has(r["id"]):
			s.map.mark_landmark(str(r["id"]))
			s.map.reveal_circle(s.world.landmark_pos(str(r["id"])), 60)
	var m := MapScreen.new()
	_tree().root.add_child(m)
	m.setup(s)
	m.get_ready()
	return m


func _took(work: Callable) -> float:
	var at := Time.get_ticks_usec()
	work.call()
	return (Time.get_ticks_usec() - at) / 1000.0


## The best of three, each in a game loaded anew: the lab runs other tests at
## the same time.
func test_the_map_opens_at_once(t: TestCase) -> void:
	var best := {}
	for go in 3:
		var m := _old_game()
		var s := m.session
		var took := {"first": _took(m.open.bind(true))}
		took["whole"] = _took(m.change_zoom.bind(-1))
		took["region"] = _took(m.change_zoom.bind(1))
		took["close"] = _took(m.change_zoom.bind(1))
		m.close()
		for i in 8:
			s.world.set_ground(s.place.park_tile() + Vector2i(i, 3), "trail")
		took["dug"] = _took(m.open.bind(true))
		for v: int in [-1, 1, 1]:
			took["dug, view %d" % took.size()] = _took(m.change_zoom.bind(v))
		m.close()
		var id: String = s.regions.region_ids().filter(func(r: String) -> bool: return s.regions.stage(r) == "complete")[0]
		for lm in s.regions.places_in(id):
			s.map.mapped_landmarks.erase(lm)
		m.open(true)
		m.close()
		for lm in s.regions.places_in(id):
			s.map.mark_landmark(lm)
		t.equal(s.regions.stage(id), "complete", "%s fills with color" % id)
		took["filled"] = _took(m.open.bind(true))
		for v: int in [-1, 1, 1]:
			took["filled, view %d" % took.size()] = _took(m.change_zoom.bind(v))
		for k: String in took:
			best[k] = minf(float(best.get(k, INF)), took[k])
		m.free()
	for k: String in best:
		t.check(best[k] < TENTH, "%s: %.0f thousandths of a second" % [k, best[k]])


## The lab's pictures, trails and names are of the land as it is now.
func test_the_labs_pictures_are_up_to_date(t: TestCase) -> void:
	t.equal(MapPaper.baked()["from"], load("res://tools/bake_map.gd").world_mark(), "the land changed: run tools/bake_map.gd, then --import, then tools/bake_map.gd -- names")
	var s := TestCase.new_session()
	var spots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MapMarks.SPOTS))
	for v: String in ["region", "close"]:
		for r: Dictionary in s.content.rows("landmarks"):
			t.check((spots[v] as Dictionary).has(r["id"]), "%s has a spot for its name, %s" % [r["id"], v])
			if (spots[v] as Dictionary).has(r["id"]):
				t.equal(spots[v][r["id"]][0], s.content.text(r["name"]), "the name it has now")


## The graphics card gets the paper's shader ready as the game starts, not
## when the map first opens: a speck of it is drawn out of sight. (How long
## it takes is timed in the exported game: a test has no graphics card.)
func test_the_paper_is_drawn_ahead(t: TestCase) -> void:
	var m := MapScreen.new()
	m.setup(TestCase.new_session())
	var ahead := m.paper.get_node_or_null("DrawnAhead") as SubViewport
	t.check(ahead != null and ahead.render_target_update_mode == SubViewport.UPDATE_ONCE, "drawn once, before the map opens")
	t.check(ahead != null and (ahead.get_child(0) as ColorRect).material == m.paper.land.material, "with the paper's own shader")
	m.free()
