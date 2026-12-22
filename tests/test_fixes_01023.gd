extends RefCounted
## 0.10.23: Mark's tracker items #129, #131 and #134.


func _load(n: int) -> GameSession:
	var s := TestCase.new_session()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_%d.json" % n))
	s.from_dict(d)
	return s


func _ready_to_build(s: GameSession) -> void:
	s.leave_building()
	# The pond already mapped and open, so its cairn doesn't take the X.
	s.map.mark_landmark(str(s.content.row("sites", "kettle_pond")["landmark"]))
	s.sites.sites_open["kettle_pond"] = true
	TestCase.put(s, s.jobs.spot_pos("pond_dock") + Vector2(0, 1))
	s.backpack.add("hammer", 1)
	s.backpack.add("planks", 6)
	s.backpack.add("nails", 6)


## #131: a new piece's marker isn't there until a job asks for it.
func test_piece_waits_for_its_job(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(s.jobs.is_new_piece("pond_dock"), "the dock is a new piece")
	t.check(not s.jobs.is_new_piece("bridge_mend"), "a mend isn't")
	t.check(not s.jobs.spot_shown("pond_dock"), "no dock marker before its job")
	_ready_to_build(s)
	t.equal(s.jobs.spot_in_reach("hammer", s.place.park_pos(), 3.0), "", "so the hammer finds nothing there")
	s.hands.interact()
	t.check(not s.jobs.spots_done.has("pond_dock"), "and X builds nothing")
	t.equal(s.crafting.have("planks"), 6, "nothing used")
	s.jobs.add("piece_pond_dock", "test")
	t.check(s.jobs.spot_shown("pond_dock"), "shown once the job is given")


## #131: building a new piece asks first; no is no.
func test_building_asks_first(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.jobs.add("piece_pond_dock", "test")
	_ready_to_build(s)
	var asked: Array[String] = []
	s.confirm_requested.connect(func(k: String, q: String) -> void: asked.append(q))
	s.hands.interact()
	t.equal(s.pending_confirm, "build_spot:pond_dock", "X asks")
	t.check(not asked.is_empty() and asked[-1].contains("6 planks"), "saying what it takes (%s)" % [asked])
	s.answer_confirm(false)
	t.check(not s.jobs.spots_done.has("pond_dock"), "no: not built")
	t.equal(s.crafting.have("planks"), 6, "nothing used")
	s.hands.interact()
	s.answer_confirm(true)
	t.check(s.jobs.spots_done.has("pond_dock"), "yes: built")
	t.equal(s.crafting.have("planks"), 0, "and the planks used")


## #131: short of something, it says so instead of asking.
func test_short_says_so(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.jobs.add("piece_pond_dock", "test")
	s.leave_building()
	TestCase.put(s, s.jobs.spot_pos("pond_dock") + Vector2(0, 1))
	s.backpack.add("hammer", 1)
	var said: Array[String] = []
	s.message.connect(func(m: String) -> void: said.append(m))
	s.hands.work_job_spot("pond_dock")
	t.equal(s.pending_confirm, "", "no question")
	t.check(not said.is_empty() and said[-1].contains("short"), "says what's short")


## #131: litter in reach is picked up before a build is offered.
func test_litter_first(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.jobs.add("piece_pond_dock", "test")
	_ready_to_build(s)
	var lt := s.place.park_tile()
	s.park.litter[lt] = 1
	s.hands.interact()
	t.check(not s.park.litter.has(lt), "the litter is picked up")
	t.equal(s.pending_confirm, "", "and no build question")


## #131: Mark's save: the dock that went up by mistake comes down, and its
## planks and nails come back.
func test_marks_dock_comes_down(t: TestCase) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_131.json"))
	t.check((d["jobs2"]["spots"] as Array).has("pond_dock"), "built in the save")
	var said: Array[String] = []
	var s := TestCase.new_session()
	s.message.connect(func(m: String) -> void: said.append(m))
	s.from_dict(d)
	t.check(not s.jobs.spots_done.has("pond_dock"), "taken down")
	t.equal(s.crafting.have("planks"), 10, "6 planks back (4 + 6)")
	t.equal(s.crafting.have("nails"), 38, "6 nails back (32 + 6)")
	t.check(said.any(func(m: String) -> bool: return m.contains("Kettle Pond") and m.contains("back in your pack")), "and says so (%s)" % [said])
	var again := TestCase.new_session()
	again.from_dict(s.to_dict())
	t.equal(again.crafting.have("planks"), 10, "only once")


## #134: parties standing at the same place each get their own patch, and
## parties walking together walk one behind the other.
func test_parties_spread_out(t: TestCase) -> void:
	var s := _load(134)
	var pv := ParkView.new()
	pv.session = s
	# Two more families stopping at the gate with the one already there.
	var fam: Dictionary = {}
	for p: Dictionary in s.park.parties:
		if str(p["state"]) == "dwell":
			fam = p
	t.check(not fam.is_empty(), "a party waiting at the gate")
	for k in 2:
		var p2 := fam.duplicate(true)
		p2["id"] = 900 + k
		s.park.parties.append(p2)
	pv._spread_parties()
	var centers: Array[Vector2] = []
	for p: Dictionary in s.park.parties:
		if str(p["state"]) == "dwell":
			var c: Vector2 = Vector2(p["pos"]) + (pv._party_shift.get(int(p["id"]), Vector2.ZERO) as Vector2)
			t.check(not s.world.is_solid(Vector2i(floori(c.x), floori(c.y))), "on open ground")
			for o: Vector2 in centers:
				t.check(o.distance_to(c) >= 2.2, "apart from the others (%s, %s)" % [o, c])
			centers.append(c)
	t.equal(centers.size(), 3, "three groups")
	# The two day-hiker parties that set off together.
	var lags: Array = []
	for p: Dictionary in s.park.parties:
		if str(p["state"]) == "walk" and Vector2(p["pos"]).distance_to(Vector2(53.72, 1419.5)) < 0.1:
			lags.append(float(pv._party_lag.get(int(p["id"]), 0.0)))
	t.equal(lags.size(), 2, "the pair")
	t.check(lags.size() == 2 and absf(float(lags[0]) - float(lags[1])) >= 1.5, "one walks behind the other (%s)" % [lags])
	# A family's members stand apart, not on top of each other.
	var spots: Array[Vector2] = []
	for i in 4:
		var node := Node2D.new()
		node.set_meta("jitter", Vector2.ZERO)
		pv._pose(node, fam, i)
		spots.append(node.position / 16.0)
		node.free()
	for i in 4:
		for j in range(i + 1, 4):
			t.check(spots[i].distance_to(spots[j]) >= 0.9, "members %d and %d a tile apart (%s)" % [i, j, spots])
	pv.free()


## #129: the message plate fits the lines the label really wraps into.
func test_messages_fit_their_plate(t: TestCase) -> void:
	var s := TestCase.new_session()
	var hud := Hud.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(hud)
	hud.setup(s, KitStyle.theme())
	var bad: Array[String] = []
	var n := 0
	for r: Dictionary in s.content.rows("text"):
		var id := str(r["id"])
		if not (id.begins_with("msg_") or id.begins_with("jt_") or id.begins_with("fb_done") or id.begins_with("fx_")):
			continue
		var text := str(r["text"])
		hud._put_message(text)
		n += 1
		var l: Label = hud.message_label
		var need := l.get_line_count() * (l.get_theme_font("font").get_height(l.get_theme_font_size("font_size")) + l.get_theme_constant("line_spacing"))
		if need > l.size.y + 0.5 or l.get_visible_line_count() < l.get_line_count():
			bad.append(id)
		var plate: Panel = hud._msg_plate
		if plate.position.y < 0 or plate.position.x < 0 or plate.position.x + plate.size.x > 480:
			bad.append(id + " (off screen)")
	t.check(n > 100, "checked %d messages" % n)
	t.equal(bad.size(), 0, "every message fits (%s)" % [bad.slice(0, 5)])
	hud.queue_free()
