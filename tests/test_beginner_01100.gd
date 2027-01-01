extends RefCounted
## The beginner playthrough's notes from days 4 to 21 (1 Jan 2027, #278 to
## #290), and the three small choices Mark said yes to (#254, #260, #269).

const Fd := preload("res://tests/test_first_days.gd")

var fd := Fd.new()


# --- #278: the New idea card ------------------------------------------------------------

func test_the_idea_card_holds_every_name(t: TestCase) -> void:
	var s := fd._fd()
	var h := Hud.new()
	h.setup(s, KitStyle.theme())
	var paper := Rect2(Vector2.ZERO, h.toast.size)
	var font := KitStyle.theme().default_font
	if font == null:
		font = ThemeDB.fallback_font
	for l: Control in [h._toast_pic, h._toast_title, h._toast_name]:
		t.check(paper.encloses(Rect2(l.position, l.size)), "on the paper: %s %s" % [l.position, l.size])
	t.check(h._toast_name.autowrap_mode != TextServer.AUTOWRAP_OFF, "a long name goes on to a second line (#278)")
	for r: Dictionary in s.content.rows("recipes"):
		var name := s.content.text(str(r["name"]))
		var tall := font.get_multiline_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, h._toast_name.size.x, 8).y
		t.check(tall <= font.get_height(8) * 2.0 + 0.5, "two lines hold it: " + name)
	h.free()


# --- #279, #260: the supply closet ------------------------------------------------------

func test_more_planks_to_begin(t: TestCase) -> void:
	var s := fd._fd()
	t.equal((s.structures.shelves["ranger_station"] as Inventory).count("planks"), 16, "a few more planks (#279)")


func test_a_delivery_comes_first_in_the_closet(t: TestCase) -> void:
	var s := fd._fd()
	var shelf: Inventory = s.structures.shelves["ranger_station"]
	var before := shelf.count("apple")
	t.check(shelf.slots[0]["item"] != "nails", "nails aren't first before")
	s.park.orders = [{"cat": _supply(s, "nails")}]
	s.park._deliver()
	t.equal(str(shelf.slots[0]["item"]), "nails", "what just came is first (#260)")
	t.equal(shelf.count("apple"), before, "and nothing else is lost")
	# Two full stacks alike are two stacks, and asking twice is asking once.
	var box := Inventory.new(s.content, 8)
	var full := box.stack_size("planks")
	box.add("apple", 2)
	box.add("planks", full * 2)
	box.to_front(["planks", "planks"])
	t.equal(box.count("planks"), full * 2, "no stack is lost")
	t.equal(box.slots.size(), 8, "and no slot is added")
	t.equal(str(box.slots[2]["item"]), "apple", "the rest follow")


func _supply(s: GameSession, item: String) -> String:
	for r: Dictionary in s.content.rows("catalog"):
		if str(r.get("item", "")) == item:
			return str(r["id"])
	return ""


# --- #280: the note board's headings ----------------------------------------------------

func test_each_note_has_a_heading(t: TestCase) -> void:
	var s := fd._fd()
	s.enter_building("ranger_station")
	s.park.office.letters.append({"day": 0, "text": "Hello.", "read": false})
	s.park.office.letters.append({"day": 0, "text": s.quill._t("hq_hint_h6_letter"), "read": false})
	s.park.office.letters.append({"day": 0, "text": "Dear you.\n\n" + s.content.text("family_sign"), "read": false})
	var got: Array = []
	s.boards.notes_up.connect(func(notes: Array) -> void: got.append_array(notes))
	var text := s.boards.read_note_board()
	t.check(got.size() >= 2, "each note on its own")
	for n: Dictionary in got:
		t.check(str(n["head"]) != "", "a heading over: " + str(n["text"]).left(30))
		t.check(text.contains(str(n["text"])), "and its words")
	var heads := got.map(func(n: Dictionary) -> String: return str(n["head"]))
	t.check(heads.has(s.content.text("nb_head_chief")) and heads.has(s.content.text("nb_head_home")) and heads.has(s.content.text("nb_head_letter")), "who each is from: %s" % [heads])


func test_the_box_shows_the_heading(t: TestCase) -> void:
	var s := fd._fd()
	var choice := ChoiceScreen.new()
	choice.setup(s)
	var box := TalkBox.new()
	box.setup(s, choice)
	box.open_notes([{"head": "One", "text": "First."}, {"head": "Two", "text": "Second."}])
	t.check(box.visible and box.name_label.visible and box.name_label.text == "One", "the first heading")
	t.check(box.label.text.begins_with("First."), "over its words")
	box.answer(true)
	t.equal(box.name_label.text, "Two", "X: the next, with its own")
	box.answer(true)
	t.check(not box.visible, "and then it closes")
	box.open("notice", "Plain.")
	t.check(not box.name_label.visible, "a plain notice has none")
	box.free()
	choice.free()


# --- #281, #282: two more lesson cards --------------------------------------------------

func test_a_visitors_first_question_is_explained(t: TestCase) -> void:
	var s := fd._fd()
	var ctx := {"indoors": false}
	t.check(not s.first._lesson_due("question", ctx), "nobody is asking")
	s.park.visitors.parties = [{"id": "p1", "kind": "family", "size": 3, "mood": 3, "pos": s.place.park_pos() + Vector2(2, 0)}]
	s.talking.visitors.party_q["p1"] = str(s.content.rows("visitor_questions")[0]["id"])
	t.check(s.first._lesson_due("question", ctx), "a party near has a question (#281)")
	t.check(s.content.text("fd_lesson_question").contains("X"), "it names the key")


func test_the_first_trail_to_join_is_explained(t: TestCase) -> void:
	var s := fd._fd()
	var ctx := {"indoors": false}
	t.check(not s.first._lesson_due("join", ctx), "not before there is one")
	s.jobs.add("open_hum_stones", "given")
	t.check(not s.first._lesson_due("join", ctx), "not before it is mapped")
	s.sites.sites_found["hum_stones"] = true
	s.map.mark_landmark("hum_stones")
	s.jobs.mark_dirty()
	t.check(s.first._lesson_due("join", ctx), "there is a gap to dig (#282)")
	t.check(s.content.text("fd_lesson_join").to_lower().contains("shovel"), "it names the shovel")


# --- #283, #285: weather ----------------------------------------------------------------

func test_fog_is_thinner(t: TestCase) -> void:
	var s := fd._fd()
	t.equal(s.tuning.num("look.fog_wall"), 0.85, "15% more see-through (#283)")


func test_a_wet_night_outdoors_has_a_wet_picture(t: TestCase) -> void:
	for w: String in ["rain", "storm"]:
		t.equal(OvernightScreen.picture_for(w, true), "vig_camp_rain", w)
	t.check(Art.has_picture("vig_camp_rain"), "there is one (#285)")
	t.equal(OvernightScreen.picture_for("fog", true), "vig_camp_gray", "fog is gray")


# --- #284: how to map a place -----------------------------------------------------------

func test_every_place_says_how_it_is_mapped(t: TestCase) -> void:
	var s := fd._fd()
	var said := 0
	for r: Dictionary in s.content.rows("text"):
		if str(r["id"]).begins_with("js_map_"):
			said += 1
			t.check(str(r["text"]).contains("press X"), "%s: %s" % [r["id"], r["text"]])
	t.check(said > 40, "all of them (#284)")


func test_x_maps_where_the_words_say(t: TestCase) -> void:
	for site: String in ["hum_stones", "picnic_terraces", "cedar_knob", "river_landing", "birch_point"]:
		var s := fd._fd()
		var lm := str(s.content.row("sites", site)["landmark"])
		s.sites.sites_found[site] = true
		TestCase.put(s, s.sites.site_door(site))
		s.hands.interact()
		t.check(s.map.is_landmark_mapped(lm), site + " is mapped with X there")


# --- #287: the Chief and the river ------------------------------------------------------

func test_the_chief_warns_of_the_river_only_before_it(t: TestCase) -> void:
	var s := fd._fd()
	t.check(s.content.text("chief_hint_2").contains("Dusk River"), "it says which river (#287)")
	t.check(_hints(s).has("hint_2"), "said before it is crossed")
	s.jobs.spots_done["bridge_mend"] = 1
	t.check(not _hints(s).has("hint_2"), "never after the bridge is mended")
	t.check(_hints(s).size() >= 4, "the others still come")


func _hints(s: GameSession) -> Array:
	return s.park.office.hints_now().map(func(r: Dictionary) -> String: return str(r["id"]))


# --- #288: the Make page's buttons ------------------------------------------------------

func test_the_buttons_are_clear_of_the_trees(t: TestCase) -> void:
	# The drawn treetops reach up to y 219.
	t.check(Sheet.STAMP_Y + 18.0 <= 220.0, "the buttons end above the trees (#288)")


# --- #289: the survey bar ---------------------------------------------------------------

func test_the_survey_bar_fills_smoothly(t: TestCase) -> void:
	var s := fd._fd()
	s.clock.paused = false
	s.surveys.survey_steps_left = s.surveys._survey_total_steps()
	s.surveys.begin_share()
	t.equal(s.surveys.progress(), 0.0, "empty to begin")
	var per := s.tuning.num("time.real_seconds_per_step")
	var last := 0.0
	for i in 3:
		s.clock.process(per * 0.25)
		var now: float = s.surveys.progress()
		t.check(now > last and now < 1.0, "it goes on inside a step: %.2f (#289)" % now)
		last = now


# --- #290: a kit at its pad -------------------------------------------------------------

func test_a_kit_says_where_and_how(t: TestCase) -> void:
	var s := fd._fd()
	s.park.orders = [{"cat": _kit(s, "picnic_area"), "pad": "gate_picnic"}]
	s.park.morning_lines.clear()
	s.park._deliver()
	var line := "\n".join(s.park.morning_lines)
	t.check(line.to_lower().contains(s.content.text("facility_picnic_area").to_lower()), "what it is: " + line)
	t.check(line.contains(s.park.pad_place("gate_picnic")) and line.contains("hammer"), "where, and the hammer (#290)")


func _kit(s: GameSession, facility: String) -> String:
	for r: Dictionary in s.content.rows("catalog"):
		if str(r["kind"]) == "kit" and str(r.get("facility", "")) == facility:
			return str(r["id"])
	return ""


# --- the reward card, Give a gift, and the signpost -------------------------------------

func test_a_rumor_keeps_its_secret_on_the_card(t: TestCase) -> void:
	var s := fd._fd()
	var said := str(s.actions.do({"kind": "rumor", "landmark": "hum_stones"}, {}))
	t.check(said.contains(s.content.text("landmark_hint_hum_stones").trim_suffix("?")), "the map's own vague name: " + said)
	t.check(not said.contains(s.content.text("landmark_hum_stones")), "not the real one")


func test_give_a_gift(t: TestCase) -> void:
	var s := fd._fd()
	t.equal(s.content.text("ts_give"), "Give a gift", "the row (#254)")
	for id: String in ["ts_give_how", "ts_howto_2", "ts_howto_3", "tt_howto_5"]:
		t.check(not s.content.text(id).contains("Give…"), id)


func test_a_signpost_at_the_fork(t: TestCase) -> void:
	var s := fd._fd()
	var at := Vector2i(-1, -1)
	for y in range(1434, 1446):
		for x in range(24, 38):
			if s.world.object_at(Vector2i(x, y)) == "signpost":
				at = Vector2i(x, y)
	t.check(at.x >= 0, "by the station's fork (#269)")
	if at.x < 0:
		return
	t.check(s.world.ground_at(at) != "trail", "off the trail")
	TestCase.put(s, Vector2(at) + Vector2(0.5, 1.6))
	t.equal(s.guide.stand_hint(), s.content.text("hint_x_read_sign"), "it says X reads it")
	var said: Array[String] = []
	s.message.connect(func(m: String) -> void: said.append(m))
	s.hands.interact()
	t.check(said.has(s.content.text("signpost_fork")), "and X does: %s" % [said])
