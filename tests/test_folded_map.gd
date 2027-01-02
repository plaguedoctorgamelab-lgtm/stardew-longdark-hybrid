extends RefCounted
## The folded map (docs/Folded Map Spec.md, section 4, lines 3 to 9, 11, 12).

const VIEWS: Array[String] = ["whole", "region", "close"]
const COMPLETE := {"lantern_meadows": [9, 7], "hollowpine_woods": [5, 4], "northern_line": [5, 4], "skull_lake_north": [13, 10], "skull_lake_south": [8, 6], "river_and_swamp": [8, 6]}


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## A game with every region open, and every place mapped but those left out.
func _mapped(left_out: Array = []) -> GameSession:
	var s := TestCase.new_session()
	s.town_open = true
	s.debug.force_weather("clear")
	s.debug.set_time(12 * 60)
	for id in s.regions.region_ids():
		s.regions.opened[id] = 1
	for r: Dictionary in s.content.rows("landmarks"):
		if not left_out.has(r["id"]):
			s.map.mark_landmark(str(r["id"]))
	return s


func _screen(s: GameSession) -> MapScreen:
	var m := MapScreen.new()
	_tree().root.add_child(m)
	m.setup(s)
	return m


func _look(m: MapScreen, view: String) -> void:
	m.zoom_index = VIEWS.find(view)
	m.paper.refresh()
	m._layout()


## Line 3.
func test_a_regions_stages(t: TestCase) -> void:
	var s := TestCase.new_session()
	for id: String in s.regions.region_ids():
		s.regions.opened.erase(id)
		if not s.regions.is_open(id):
			t.equal(s.regions.stage(id), "closed", "%s before it opens" % id)
		s.regions.opened[id] = 1
		var places := s.regions.places_in(id)
		t.equal(places.size(), COMPLETE[id][0], "%s: places counted" % id)
		for lm in places:
			s.map.mapped_landmarks.erase(lm)
		var was := 0
		for n in places.size() + 1:
			if n > 0:
				s.map.mark_landmark(places[n - 1])
			var want := "complete" if n >= int(COMPLETE[id][1]) else ("sketched" if n >= 2 else "blank")
			t.equal(s.regions.stage(id), want, "%s with %d mapped" % [id, n])
			var now := ["blank", "sketched", "complete"].find(s.regions.stage(id))
			t.check(now >= was, "%s never goes back" % id)
			was = now


## Line 4.
func test_old_saves_open_with_the_right_stages(t: TestCase) -> void:
	for f in DirAccess.get_files_at("res://tests/fixtures/saves"):
		var raw := FileAccess.get_file_as_string("res://tests/fixtures/saves/" + f)
		var s := TestCase.new_session()
		s.from_dict(TestCase.upgraded(JSON.parse_string(raw)))
		for id: String in s.regions.region_ids():
			var n := s.regions.places_in(id).filter(s.map.is_landmark_mapped).size()
			var want := "closed"
			if s.regions.is_open(id):
				want = "complete" if n >= int(COMPLETE[id][1]) else ("sketched" if n >= 2 else "blank")
			t.equal(s.regions.stage(id), want, "%s: %s with %d mapped" % [f, id, n])
		var before := JSON.stringify(s.to_dict())
		var m := _screen(s)
		m.get_ready()
		m.open(true)
		for v in VIEWS:
			_look(m, v)
		t.equal(JSON.stringify(s.to_dict()), before, "%s: the map adds nothing to the save" % f)
		m.free()


## Line 5: a place nobody has found, in a region full of color.
func test_color_gives_no_secret_away(t: TestCase) -> void:
	var s := _mapped()
	var m := _screen(s)
	var all := s.map.mapped_landmarks.duplicate()
	for r: Dictionary in s.content.rows("landmarks"):
		var id := str(r["id"])
		s.map.mapped_landmarks = all.duplicate()
		s.map.mapped_landmarks.erase(id)
		s.map.sighted.erase(id)
		var at := s.world.landmark_pos(id)
		t.equal(s.regions.stage(s.regions.region_at(at)), "complete", "%s's region is still complete" % id)
		for v in VIEWS:
			_look(m, v)
			t.check(not m.marks.icons.any(func(i: Dictionary) -> bool: return i["id"] == id), "%s, %s: no mark" % [id, v])
			t.check(not (m.marks.names + m.marks.named).any(func(n: Dictionary) -> bool: return str(n.get("text", n.get("name", ""))) == s.content.text(r["name"])), "%s, %s: no name" % [id, v])
			for h: Dictionary in MapScreen.hints(s):
				t.check(h["id"] != id, "%s: nobody has told of it" % id)
			if v != "whole" and MapPaper.baked()["covers"].has(id):
				t.check(int(m.paper._shade.get_shader_parameter("covers")) == 1, "%s, %s: its land is covered" % [id, v])
				var c: Vector3 = (m.paper._shade.get_shader_parameter("cover") as PackedVector3Array)[0]
				t.check(Vector2(c.x, c.y).distance_to(m.paper.dot_of(at)) < 1.0, "%s, %s: in the right spot" % [id, v])
		var tile := Vector2i(at) - m.paper.bounds.position
		var off := s.map.width * m.paper.bounds.position.y + m.paper.bounds.position.x
		for line: PackedVector2Array in [m.paper._pencil, m.paper._color, m.paper._snowed]:
			var n := 0
			for p in line:
				# The line's own spot is a little wobbled; a walked trail may show.
				if p.distance_to(MapPaper.drawn_at(at, m.paper._noises)) < 6.0 and s.map.revealed[off + tile.y * s.map.width + tile.x] == 0:
					n += 1
			t.equal(n, 0, "%s: no trail to it" % id)
	m.free()


## Line 5, the clearings: the lab draws none that's only a place's own.
func test_no_clearing_is_drawn_for_a_place(t: TestCase) -> void:
	var s := TestCase.new_session()
	var bake: GDScript = load("res://tools/bake_map.gd")
	var pic: Image = (load(MapPaper.DIR + "close_color.png") as Texture2D).get_image()
	var n := MapPaper.noises()
	var k := float(s.tuning.value("map.view_dots")["close"])
	var alike := {"deep_water": "water", "shallows": "water", "lake": "water", "grass": "grass", "tall_grass": "grass", "rock": "rock", "bog": "bog", "fen": "bog"}
	for r: Dictionary in s.content.rows("landmarks"):
		var id := str(r["id"])
		if MapPaper.baked()["covers"].has(id):
			continue      # the game lays ground over these (the test above)
		var at := s.world.landmark_pos(id)
		var c := pic.get_pixelv(Vector2i(MapPaper.dot(MapPaper.drawn_at(at, n), s.world.baked_bounds(), k)))
		if c.g > c.r and c.g > c.b:
			continue      # woods
		# Drawn as open: then the open land round it is far bigger than the place.
		var from := Vector2i(-1, -1)
		for y in range(-8, 9):
			for x in range(-8, 9):
				var g := Vector2i(at) + Vector2i(x, y)
				if from.x < 0 and alike.has(s.world.baked_ground_at(g)):
					from = g
		t.check(from.x >= 0, "%s is drawn as open land where there's none" % id)
		if from.x < 0:
			continue
		var kind: String = alike[s.world.baked_ground_at(from)]
		var seen := {from: true}
		var patch: Array[Vector2i] = [from]
		var i := 0
		while i < patch.size() and patch.size() < int(bake.CLEARING_TILES):
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var g := patch[i] + d
				if not seen.has(g) and alike.get(s.world.baked_ground_at(g), "") == kind:
					seen[g] = true
					patch.append(g)
			i += 1
		t.check(patch.size() >= int(bake.CLEARING_TILES), "%s: its own clearing of %d tiles (%s) is drawn" % [id, patch.size(), kind])


## Line 6, with every trail on the map: a name keeps clear of those to come.
func test_names_cover_nothing(t: TestCase) -> void:
	var s := _mapped()
	s.map.reveal_all()
	var m := _screen(s)
	for v in VIEWS:
		m.open(true)
		_look(m, v)
		var marks := m.marks
		marks._fill_busy()
		t.equal(marks.unplaced, [] as Array[String], "%s: every name has room" % v)
		t.check(marks.names.size() >= (6 if v == "whole" else s.content.rows("landmarks").size()), "%s: %d names" % [v, marks.names.size()])
		for i in marks.names.size():
			var a: Dictionary = marks.names[i]
			for j in i:
				t.check(not (a["rect"] as Rect2).intersects(marks.names[j]["rect"]), "%s: %s lies on %s" % [v, a["text"], marks.names[j]["text"]])
			for o: Dictionary in marks.icons:
				t.check(not (a["rect"] as Rect2).intersects(o["rect"]), "%s: %s lies on %s's icon" % [v, a["text"], o["name"]])
			t.check(marks._busy_under(a["rect"]) >= 0, "%s: %s lies on a border" % [v, a["text"]])
			if a["crosses"]:
				t.check(not _free_beside(marks, a), "%s: %s crosses a line with a free spot beside its icon" % [v, a["text"]])
	m.free()


## Whether a name has a spot right beside its icon with nothing under it, and
## no other icon nearer.
func _free_beside(marks: MapMarks, name: Dictionary) -> bool:
	var own: Array = marks.icons.filter(func(i: Dictionary) -> bool: return i["name"] == name["text"])
	if own.is_empty():
		return false
	var on: Rect2 = own[0]["rect"]
	for lines: PackedStringArray in marks._ways_to_write(name["text"]):
		var size := Vector2(marks._width(lines, MapMarks.NAME_PX), MapMarks.TALL * lines.size())
		for q: Array in MapMarks.spots():
			if int(q[3]) > MapMarks.BESIDE:
				continue
			var r := Rect2(marks._spot(on, size, q), size)
			if not marks._on_paper(r) or marks._busy_under(r) != 0:
				continue
			if marks.icons.any(func(i: Dictionary) -> bool: return r.intersects((i["rect"] as Rect2).grow(1.0)) or (i != own[0] and MapMarks._apart(r, i["rect"]) <= MapMarks._apart(r, on))):
				continue
			if marks.names.any(func(n: Dictionary) -> bool: return n != name and r.intersects((n["rect"] as Rect2).grow_individual(2, 0, 2, 0))):
				continue
			return true
	return false


## A place seen from far off: a cross, with its name right beside it.
func test_a_cross_has_its_name_beside_it(t: TestCase) -> void:
	var s := _mapped(["trout_pool", "picnic_terraces"])
	s.map.sighted["trout_pool"] = true
	s.map.sighted["picnic_terraces"] = true
	var m := _screen(s)
	m.open(true)
	for id: String in ["trout_pool", "picnic_terraces"]:
		var icon: Dictionary = m.marks.icons.filter(func(i: Dictionary) -> bool: return i["id"] == id)[0]
		t.equal(icon["art"], "", "%s is a cross" % id)
		var name: Dictionary = m.marks.names.filter(func(n: Dictionary) -> bool: return n["text"] == icon["name"])[0]
		t.check(MapMarks._apart(name["rect"], icon["rect"]) <= MapMarks.BESIDE + MapMarks.NEAR, "%s: %.0f dots off" % [id, MapMarks._apart(name["rect"], icon["rect"])])
	m.free()


## Line 7.
func test_the_hat_covers_no_place(t: TestCase) -> void:
	var s := _mapped()
	var m := _screen(s)
	for r: Dictionary in s.content.rows("landmarks"):
		var at := s.world.landmark_pos(str(r["id"]))
		s.map.reveal_circle(at, 4)
		TestCase.put(s, at)
		for v in VIEWS:
			_look(m, v)
			t.check(m.marks.hat != Vector2.INF, "%s, %s: the hat shows" % [r["id"], v])
			var hat := Rect2(m.marks.hat - MapMarks.HAT / 2.0, MapMarks.HAT)
			for i: Dictionary in m.marks.icons:
				t.check(not hat.intersects(i["rect"]), "%s, %s: the hat lies on %s" % [r["id"], v, i["name"]])
			t.check(m.marks.hat.distance_to(m.paper.dot_of(at)) < 80.0, "%s, %s: and it's near" % [r["id"], v])
	m.free()


## Line 8: the ground's trails and their lines come in the same pieces.
func test_a_trail_has_no_gaps(t: TestCase) -> void:
	var s := _mapped()
	var m := _screen(s)
	var p := m.paper
	_check_whole(t, p, "as the park is made")
	var ends := {}
	for block: Vector2i in p._trails:
		for l: Array in p._trails[block]:
			for k in 2:
				if ends.has(l[k]):
					# Two squares of ground may ease a point a hair apart.
					t.check((ends[l[k]] as Vector2).distance_to(l[2 + k]) < 1.0, "the lines at %s meet: %.2f tiles" % [l[k], (ends[l[k]] as Vector2).distance_to(l[2 + k])])
				ends[l[k]] = l[2 + k]
	# A trail dug from the station's out into the woods, across the lab's squares.
	var from := Vector2i(s.door_front("ranger_station"))
	while not s.world.ground_at(from) == "trail":
		from += Vector2i(1, 0)
	var dug: Array[Vector2i] = []
	for i in range(1, 70):
		dug.append(from + Vector2i(0, -i))
	for d in dug:
		s.world.set_ground(d, "trail")
	p.refresh()
	t.check(p._changed.is_empty(), "every square dug in is worked out again")
	_check_whole(t, p, "with a trail dug")
	t.check(p._near.keys().any(func(a: Vector2i) -> bool: return Vector2(a + p.bounds.position).distance_to(Vector2(dug[-1])) < 4.0), "the dug trail is drawn to its end")
	m.free()


## Each piece of trail on the ground has one unbroken line.
func _check_whole(t: TestCase, p: MapPaper, when: String) -> void:
	var wide := p.bounds.size.x
	var piece := {}
	var sizes: Array[int] = []
	for i in p._mask.size():
		if p._mask[i] == 0 or piece.has(i):
			continue
		var n := sizes.size()
		var queue: Array[int] = [i]
		piece[i] = n
		var at := 0
		while at < queue.size():
			for d: int in [-wide - 1, -wide, -wide + 1, -1, 1, wide - 1, wide, wide + 1]:
				var o := queue[at] + d
				if o >= 0 and o < p._mask.size() and p._mask[o] == 1 and not piece.has(o):
					piece[o] = n
					queue.append(o)
			at += 1
		sizes.append(queue.size())
	var lines := {}
	var of: Dictionary = {}       # piece -> how many lines it's drawn as
	for a: Vector2i in p._near:
		if lines.has(a):
			continue
		var queue: Array[Vector2i] = [a]
		lines[a] = true
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for o: Vector2i in p._near[c]:
				if not lines.has(o):
					lines[o] = true
					queue.append(o)
		var n: int = piece.get(a.y * wide + a.x, -1)
		of[n] = int(of.get(n, 0)) + 1
		if int(of[n]) > 1:
			t.check(false, "%s: the trail is broken at %s" % [when, a + p.bounds.position])
	t.check(not of.has(-1), "%s: no line where there's no trail" % when)
	for n in sizes.size():
		if sizes[n] > 24:
			t.check(of.has(n), "%s: a piece of trail of %d tiles is drawn" % [when, sizes[n]])


## In a complete region nobody has walked, no scrap of trail is left alone.
func test_no_scraps_of_trail(t: TestCase) -> void:
	var s := _mapped()
	var m := _screen(s)
	m.open(true)
	var left := m.paper._left_out(m.paper.stages())
	var been := {}
	for a: Vector2i in m.paper._near:
		if left.has(a) or been.has(a):
			continue
		var piece: Array[Vector2i] = [a]
		been[a] = true
		var i := 0
		while i < piece.size():
			for c: Vector2i in m.paper._near[piece[i]]:
				if not left.has(c) and not been.has(c):
					been[c] = true
					piece.append(c)
			i += 1
		var walked := piece.any(func(c: Vector2i) -> bool: return s.map.is_revealed(c + m.paper.bounds.position))
		t.check(walked or piece.size() >= MapPaper.SCRAP, "a scrap of %d tiles at %s" % [piece.size(), a + m.paper.bounds.position])
	m.free()


## Line 9.
func test_it_opens_on_the_rangers_region(t: TestCase) -> void:
	var s := _mapped()
	var m := _screen(s)
	for id: String in s.regions.region_ids():
		TestCase.put(s, s.world.landmark_pos(s.regions.places_in(id)[0]))
		s.map.reveal_circle(s.place.park_pos(), 4)
		m.open(true)
		t.equal(VIEWS[m.zoom_index], "region", "%s: it opens on the region" % id)
		var box: Rect2 = MapPaper.baked()["boxes"][s.regions.region_ids().find(id)]
		var mid := (m.paper.dot_of(box.get_center()) - m.paper.from) * MapPaper.DOT
		t.check(mid.distance_to(MapScreen.PAPER_SIZE / 2.0) < 6.0, "%s is centered: %s" % [id, mid])
		var size := box.size * m.paper.scale_dots * MapPaper.DOT
		t.check(size.x <= MapScreen.PAPER_SIZE.x and size.y <= MapScreen.PAPER_SIZE.y, "%s fits the paper: %s" % [id, size])
		t.check(m.stage.text.contains(s.region_banner.name_of(id)), "%s is named: %s" % [id, m.stage.text])
		m.close()
	m.free()


## Line 11.
func test_ice_and_snow_show(t: TestCase) -> void:
	var s := _mapped()
	s.map.reveal_all()
	var m := _screen(s)
	s.world.set_land_season({})
	m.open(true)
	m.close()
	t.check(not m.paper._shade.get_shader_parameter("ice"), "no ice in spring")
	t.check(m.paper._snowed.is_empty() and m.paper._ice.is_empty(), "nor snow")
	var n := m.paper._color.size()
	s.world.set_land_season({"frozen": true, "ice_crossing": true, "snowed": true})
	m.open(true)
	t.check(m.paper._shade.get_shader_parameter("ice"), "the lake is ice")
	t.check(not m.paper._ice.is_empty(), "the river can be crossed")
	t.check(m.paper._snowed.size() > 20, "the high trails are snowed in")
	t.equal(m.paper._snowed.size() + m.paper._color.size(), n, "and none is gone from the map")
	s.world.set_land_season({})
	m.open(true)
	t.check(m.paper._snowed.is_empty() and m.paper._ice.is_empty(), "gone in spring")
	m.free()


## Line 12.
func test_the_hat_shows_when_the_marker_would(t: TestCase) -> void:
	var s := _mapped()
	var m := _screen(s)
	TestCase.put(s, s.world.spawn("fork"))
	s.map.reveal_circle(s.place.park_pos(), 15)
	for w: String in ["clear", "rain", "fog", "storm", "blizzard"]:
		s.debug.force_weather(w)
		m.open(true)
		t.equal(m.marks.hat != Vector2.INF, s.marker_visible(), "in %s" % w)
		t.equal(m.marks.hat != Vector2.INF, w in ["clear", "rain"], "%s" % w)
		t.equal(m.foot.text == "", s.marker_visible(), "%s: lost says so" % w)
	s.debug.force_weather("clear")
	s.debug.set_time(23 * 60)
	m.open(true)
	t.check(m.marks.hat != Vector2.INF, "at night on a trail")
	TestCase.put(s, s.place.park_pos() + Vector2(0, 9))
	m.open(true)
	t.equal(m.marks.hat != Vector2.INF, s.marker_visible(), "at night off it")
	m.free()


## Everyone's map in town is the same paper, with the plan on it.
func test_humdrums_map_is_the_same_paper(t: TestCase) -> void:
	var s := _mapped()
	s.visit.enter_town()
	var m := _screen(s)
	m.open()
	t.check(m.town_sheet.visible and not m.clip.visible, "Humdrum's plan")
	t.equal(Rect2(m.town_sheet.position, m.town_sheet.size), Rect2(m.clip.position, m.clip.size), "on the same sheet")
	m.switch_maps()
	t.check(m.clip.visible and not m.town_sheet.visible, "X turns to the park's")
	m.free()


## The job being followed has the only flag, whatever its kind; a trail still
## to dig has stakes.
func test_one_red_flag(t: TestCase) -> void:
	var s := _mapped()
	var m := _screen(s)
	m.open(true)
	var pinned: Array = s.jobs.pages.map_marks().filter(func(j: Dictionary) -> bool: return j["pinned"])
	t.equal(m.marks.flag != Vector2.INF, not pinned.is_empty(), "the flag is the followed job's")
	if m.marks.flag != Vector2.INF:
		var box := Rect2(m.marks.flag - Vector2(2, 20), Vector2(14, 20))
		t.check(not m.marks.icons.any(func(i: Dictionary) -> bool: return box.intersects(i["rect"])), "beside the place, not on it")
	m.free()


## A place found with no new ground, as by telescope, gets its trail at once.
func test_a_place_found_gets_its_trail(t: TestCase) -> void:
	var s := _mapped(["trout_pool"])
	var m := _screen(s)
	m.open(true)
	var was := m.paper.version
	s.map.mark_landmark("trout_pool")
	m.open(true)
	t.check(m.paper.version > was, "the trails are picked again")
	m.free()


## Tracker #137: each spot still to survey shows, the first with the flag and
## the rest ringed.
func test_every_survey_spot_shows(t: TestCase) -> void:
	var s := TestCase.new_first_days_session()
	s.debug.force_weather("clear")
	for k: String in FirstDays.CHAIN:
		if not s.jobs.is_active(k) and not s.jobs.is_done(k):
			s.jobs.add(k, "given")
		var steps: Array = s.jobs.def(k)["steps"]
		if steps.any(func(st: Dictionary) -> bool: return st["kind"] == "survey"):
			s.jobs.pinned = k
			break
	var spots: Array = s.jobs.pages.map_marks().filter(func(j: Dictionary) -> bool: return j["pinned"])
	t.equal(spots.size(), 3, "three spots to survey")
	var m := _screen(s)
	m.open(true)
	t.check(m.marks.flag != Vector2.INF, "one has the flag")
	for j: Dictionary in spots:
		t.check(m.marks.work.any(func(w: Dictionary) -> bool: return w["pinned"] and (w["at"] as Vector2).distance_to(m.paper.dot_of(j["pos"])) < 1.5), "each is ringed in the view it opens on")
		t.check(not Rect2(m.marks.hat - MapMarks.HAT / 2.0, MapMarks.HAT).has_point(m.paper.dot_of(j["pos"])), "and the hat isn't on it")
	m.free()


## Line 5, the trees: the lab clears none along a trail that leads only to a
## place, so a gap can't give it away.
func test_no_gap_in_the_trees_for_a_secret_trail(t: TestCase) -> void:
	var s := _mapped()
	var m := _screen(s)
	var p := m.paper
	var nothing := PackedByteArray()
	nothing.resize(p.bounds.size.x * p.bounds.size.y)
	var places: Array[Vector2] = []
	for r: Dictionary in s.content.rows("landmarks"):
		places.append(s.world.landmark_pos(str(r["id"])))
	p._trails = (MapPaper.baked()["trails"] as Dictionary).duplicate()
	p._join_all()
	var secret := MapPaper.secret_ways(p._near, places, p.bounds, nothing, 0, p.bounds.size.x)
	# How often a tree stands in the woods on such a trail, and on the others.
	var pic: Image = (load(MapPaper.DIR + "close_color.png") as Texture2D).get_image()
	var k := float(s.tuning.value("map.view_dots")["close"])
	var trees := {true: 0, false: 0}
	var all := {true: 0, false: 0}
	for block: Vector2i in p._trails:
		for l: Array in p._trails[block]:
			if s.world.baked_ground_at(Vector2i(l[0]) + p.bounds.position + Vector2i(5, 0)) != "forest_floor":
				continue
			var hidden := secret.has(l[0]) and secret.has(l[1])
			all[hidden] += 1
			if pic.get_pixelv(Vector2i(MapPaper.dot(l[2], p.bounds, k))).get_luminance() < 0.56:
				trees[hidden] += 1
	t.check(all[true] > 100, "%d tiles of secret trail" % all[true])
	t.check(float(trees[true]) / all[true] > 0.2, "trees stand on %d of %d tiles of secret trail (%d of %d on the others)" % [trees[true], all[true], trees[false], all[false]])
	m.free()


## The legend folds to a tab, and stays as it was left.
func test_the_legend_folds(t: TestCase) -> void:
	var s := _mapped()
	var m := _screen(s)
	m.open(true)
	t.check(not m.legend.visible, "folded at first")
	m.legend_tab.pressed.emit()
	m.close()
	m.open(true)
	t.check(m.legend.visible, "open, as it was left")
	m.free()


## A game loaded over one being played: the map and trail travel know its
## land, not the last one's.
func test_another_game_loaded_has_its_own_land(t: TestCase) -> void:
	var s := _mapped()
	var from := Vector2i(s.door_front("ranger_station"))
	while s.world.ground_at(from) != "trail":
		from += Vector2i(1, 0)
	var plain: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var dug := from + Vector2i(0, -2)
	while s.world.ground_at(dug) != "grass" or s.world.is_solid(dug):
		dug += Vector2i(0, -1)
	s.land.dug[dug] = true
	s.world.set_ground(dug, "trail")
	var with_trail: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var m := _screen(s)
	for go: Array in [[plain, 0], [with_trail, 1], [plain, 0]]:
		m.get_ready()
		s.travel.way(dug)
		s.from_dict(go[0])
		m.open(true)
		var at := dug - m.paper.bounds.position
		t.equal(m.paper._mask[at.y * m.paper.bounds.size.x + at.x], go[1], "the map")
		t.equal(s.travel.way(dug) == TrailTravel.WALK_TRAIL, go[1] == 1, "trail travel")
	m.free()
