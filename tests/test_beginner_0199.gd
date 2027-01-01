extends RefCounted
## The beginner playthrough's first notes (31 Dec 2026, #243 to #277): a new
## ranger can always read where to go and which key to press.

const Fd := preload("res://tests/test_first_days.gd")

var fd := Fd.new()


func _step_of(s: GameSession, kind: String, k: String) -> int:
	var steps: Array = s.jobs.def(k)["steps"]
	for i in steps.size():
		if str(steps[i]["kind"]) == kind:
			return i
	return -1


# --- the job page says how, and keeps saying it (#245, #246, #249, #250, #264) ---

func test_every_first_step_says_how(t: TestCase) -> void:
	var s := fd._fd()
	for k: String in FirstDays.CHAIN:
		s.jobs.add(k, "given")
		var steps: Array = s.jobs.def(k)["steps"]
		for i in steps.size():
			var how: String = s.jobs.pages.step_help(k, i)
			t.check(how != "", "%s, step %d says how" % [k, i + 1])
			t.check(s.jobs.pages.step_help(k, i, true) != "", "%s, step %d has a short form for the note" % [k, i + 1])


func test_the_clipboard_and_the_note_show_it(t: TestCase) -> void:
	var s := fd._fd()
	s.first.after_greeting()
	fd._firewood(s)
	t.check(s.jobs.is_active("fd_sign"), "the sign's next")
	var how: String = s.jobs.pages.step_help("fd_sign", 0)
	t.check(how.contains("Tab") and how.contains("Make"), "it says where to carve: " + how)
	var cb := ClipboardScreen.new()
	cb.setup(s)
	cb.open("fd_sign")
	t.check(_has_words(cb, how), "the clipboard shows it under the step")
	cb.free()
	var note := JobNote.new()
	note.setup(s)
	note._update_note(0.1)
	t.check(note._how.visible and note._how.text == s.jobs.pages.step_help("fd_sign", 0, true), "and the pinned note keeps the short form: " + note._how.text)
	note.free()


func _has_words(n: Node, words: String) -> bool:
	if n is Label and (n as Label).text.contains(words):
		return true
	for c: Node in n.get_children():
		if _has_words(c, words):
			return true
	return false


func test_the_first_line_names_the_key(t: TestCase) -> void:
	var s := fd._fd()
	t.check(s.content.text("fd_hint_fd_firewood").contains("Press Tab"), "Tab opens the job (#243), the one menu key the game teaches")


# --- a place to map: how far, and what to bring (#271, #272, #273) ---------------

func test_a_far_place_says_how_far_and_which_way(t: TestCase) -> void:
	var s := fd._fd()
	s.sites.sites_found["outlook"] = true
	s.jobs.add("open_outlook", "given")
	TestCase.put(s, s.door_front("ranger_station") + Vector2(0, 2))
	var how: String = s.jobs.pages.step_help("open_outlook", _step_of(s, "map", "open_outlook"))
	t.check(how.contains(s.content.text("dir_ne")), "which way: " + how)
	t.check(how.contains("hours"), "how long a walk: " + how)


func test_a_sign_step_says_how_to_make_one(t: TestCase) -> void:
	var s := fd._fd()
	s.jobs.add("open_outlook", "given")
	var i := _step_of(s, "sign", "open_outlook")
	t.check(s.jobs.pages.step_help("open_outlook", i).contains("planks"), "no sign in the pack: what it takes")
	t.check(s.jobs.pages.step_help("open_outlook", i, true) == s.content.text("jt_how_sign_make_brief"), "and the note says make one")
	s.backpack.add("trail_sign")
	t.check(s.jobs.pages.step_help("open_outlook", i, true) == s.content.text("jt_how_sign_brief"), "with one in the pack: put it up")


# --- lesson cards: read once, closed by the player (#247, #252, #257, #265, #270, #274, #277) ---

func _lesson(s: GameSession) -> String:
	s.clock.advance_step()
	return s.first.take_lesson()


func test_the_first_work_explains_the_two_bars(t: TestCase) -> void:
	var s := fd._fd()
	TestCase.put(s, s.door_front("ranger_station") + Vector2(0, 2))
	s.debug.set_needs(s.needs.max_energy(), s.needs.max_warmth())
	t.check(_lesson(s) != s.content.text("fd_lesson_bars"), "not before any work")
	s.debug.set_needs(s.needs.max_energy() * 0.94, s.needs.max_warmth())
	t.equal(_lesson(s), s.content.text("fd_lesson_bars"), "after the first cuts")
	t.check(_lesson(s) != s.content.text("fd_lesson_bars"), "once")
	s.first.from_dict(s.first.to_dict())
	t.check(_lesson(s) != s.content.text("fd_lesson_bars"), "and a save remembers it")


func test_rain_the_garden_and_the_evening_have_their_card(t: TestCase) -> void:
	var s := fd._fd()
	s.first.hints["lesson_bars"] = true
	TestCase.put(s, Vector2(s.garden.gate) + Vector2(1.5, 0.5))
	t.equal(_lesson(s), s.content.text("fd_lesson_garden"), "beside the garden")
	s.weather.today.assign(["rain", "rain", "rain"])
	s.debug.force_weather("rain")
	TestCase.put(s, s.door_front("ranger_station") + Vector2(0, 3))
	t.equal(_lesson(s), s.content.text("fd_lesson_rain"), "out in the first rain")
	s.debug.set_time(18 * 60)
	TestCase.put(s, {"map": "ranger_station"})
	t.equal(_lesson(s), s.content.text("fd_lesson_evening"), "home for the first evening")
	t.check(s.content.text("fd_lesson_evening").contains("T"), "it names T (#258)")


func test_no_cards_in_a_long_game(t: TestCase) -> void:
	var s := fd._fd()
	s.clock.minute += 0
	while s.clock.absolute_day() < s.tuning.integer("first_days.lesson_days"):
		s.clock.start_next_day(360)
	s.first.hints = {}
	s.debug.set_needs(50, 50)
	t.equal(_lesson(s), "", "a friend's long game gets none")


func test_the_pantry_starts_with_something(t: TestCase) -> void:
	var s := fd._fd()
	t.check(s.food.ready_meals() >= 2, "ready meals in the pantry on day 1 (#274)")


func test_the_first_week_is_dry(t: TestCase) -> void:
	for sd in [1, 7, 42, 99, 1234]:
		var s := fd._fd()
		s.weather.new_game(sd, 0)
		for d in s.tuning.integer("weather.dry_days"):
			for w: String in s.weather.today:
				t.check(w not in (s.tuning.value("weather.wet") as Array), "seed %d, day %d is %s (#270)" % [sd, d + 1, w])
			s.weather.roll_day(d + 1)


# --- what X does where the ranger stands (#251, #253) ----------------------------

func test_the_gate_and_a_town_door_say_what_x_does(t: TestCase) -> void:
	var s := fd._fd()
	var gate: Dictionary = s.world.interactive_near(s.visit.gate_front(), 6.0)
	TestCase.put(s, (gate["pos"] as Vector2) + Vector2(1.5, 0))
	s.town_open = false
	t.equal(s.guide.stand_hint(), s.content.text("hint_x_gate_shut"), "the road to town isn't open yet")
	s.visit.open_town()
	t.equal(s.guide.stand_hint(), s.content.text("hint_x_gate"), "at the gate")
	# A pet at your heels comes last for X, and last here too.
	s.pet.choose("dog")
	s.pet.along = true
	s.pet.pos = s.place.park_pos()
	t.check(s.pet.in_reach(s.place.park_pos(), 1.0), "the dog is beside the ranger")
	t.equal(s.guide.stand_hint(), s.content.text("hint_x_gate"), "at the gate with the pet along")
	s.talking.welcome.welcomed = true
	s.visit.enter_town()
	s.debug.set_time(12 * 60)
	for b: Dictionary in s.town.buildings:
		if str(b["id"]) == "percolator":
			TestCase.put(s, {"map": Place.TOWN, "pos": Vector2(float(b["door"][0]) + 0.5, float(b["door"][1]) + 1.0)})
	t.check(s.guide.stand_hint().contains(str(s.content.row("town_places", "percolator")["name"])), "at a door, whose it is: " + s.guide.stand_hint())


func test_the_garden_card_names_the_right_shops(t: TestCase) -> void:
	var s := fd._fd()
	var card := s.content.text("fd_lesson_garden")
	for place: String in ["grocery", "outfitters"]:
		t.check(card.contains(str(s.content.row("town_places", place)["name"])), "seeds from the grocery, the can from the outfitters: " + place)


# --- small things that were wrong -------------------------------------------------

func test_the_wood_box_has_its_name(t: TestCase) -> void:
	var s := fd._fd()
	for f: Dictionary in (s.interiors["ranger_station"] as InteriorLayout).furniture:
		if str(f.get("store", "")) == FirstDays.WOOD_STORE:
			t.equal(s.hands.furniture_label(f), "Wood box", "facing it (#244)")
			return
	t.check(false, "the wood box stands in the station")


func test_nothing_to_clear_hides_in_a_marked_plot(t: TestCase) -> void:
	var s := fd._fd()
	for id in ["fd_branch_1", "fd_branch_2", "fd_branch_3", "fd_leaves_1", "fd_leaves_2"]:
		var r := s.jobs.spot_row(id)
		var spot := Rect2(float(r["pos"][0]), float(r["pos"][1]), float(r["size"][0]), float(r["size"][1]))
		for pad: Dictionary in s.content.rows("pads"):
			# The tape is drawn up to two tiles above its plot.
			var plot := Rect2(float(pad["pos"][0]), float(pad["pos"][1]) - 2.0, float(pad["size"][0]), float(pad["size"][1]) + 2.0)
			if not bool(pad.get("built", false)):
				t.check(not plot.intersects(spot), "%s is clear of %s (#248)" % [id, pad["id"]])
		t.check(not s.world.is_solid(Vector2i(spot.position)), id + " is on open ground")


func test_the_kiosk_and_box_are_off_the_path(t: TestCase) -> void:
	var s := fd._fd()
	for pad in ["gate_kiosk", "gate_box"]:
		var r := s.park.pad_row(pad)
		for x in range(int(r["pos"][0]), int(r["pos"][0]) + int(r["size"][0]) + 1):
			for y in range(int(r["pos"][1]), int(r["pos"][1]) + int(r["size"][1])):
				t.check(s.world.ground_at(Vector2i(x, y)) != "trail", "%s and a tile beside it: %d, %d (#269)" % [pad, x, y])


func test_a_camp_not_slept_in_is_gone_by_morning(t: TestCase) -> void:
	var s := TestCase.new_session()
	TestCase.put(s, s.door_front("ranger_station") + Vector2(0, 4))
	s.backpack.add("bedroll")
	s.backpack.add("firewood", 2)
	t.check(s.camping.make_camp(), "a camp")
	s.clock.start_next_day(360)
	t.check(s.camping.camp.is_empty(), "packed up by the next morning (#275)")
	t.check(s.backpack.has("bedroll"), "the bedroll is still in the pack")


func test_the_survey_bar_is_clear_of_the_message(t: TestCase) -> void:
	var s := fd._fd()
	var h := Hud.new()
	h.setup(s, KitStyle.theme())
	h.show_message(s.content.text("msg_survey_start"))
	h.survey_bar.visible = true
	h._update_tip()
	t.check(h._msg_plate.visible, "a message is up")
	# No page is drawn here, so its height on screen can't be measured: a bar
	# is as tall as its letters, and these are as small as they go.
	t.equal(h.survey_bar.get_theme_font_size("font_size"), 1, "a thin bar, not a block")
	t.check(h.survey_bar.position.y + h.survey_bar.size.y <= h._msg_plate.position.y, "the bar is above it (#268)")
	h.free()


func test_the_journal_keeps_inside_the_red_rules(t: TestCase) -> void:
	t.check(JournalScreen.LEFT.position.x >= 115.0, "the left page starts right of its rule (#262)")
	t.check(JournalScreen.RIGHT.end.x <= 369.0, "the right page ends left of its rule")


func test_a_shop_stamp_stays_on_the_paper(t: TestCase) -> void:
	var s := fd._fd()
	s.clock.minute = 12 * 60
	var sh := ShopSheet.new()
	sh.setup(s)
	t.check(s.quill.skill_pointer_ready(), "Hester has a skill book to point to")
	TestCase.put(s, {"map": Place.TOWN})
	s.town.place_everyone()
	sh.open("quill_cobweb")
	t.equal(sh.stamps.get_children().filter(func(b: Node) -> bool: return not b.is_queued_for_deletion()).size(), 3, "buy, talk and skill books")
	# Drawn letters can't be measured here: each stamp measures itself again
	# once it is on the page, which is what kept them all on the paper.
	for b: Node in sh.stamps.get_children():
		if not b.is_queued_for_deletion():
			t.check(not (b as Button).ready.get_connections().is_empty(), "%s is fitted to the page's letters (#256)" % b.get_meta("label"))
	sh.free()
