extends RefCounted
## 0.10.7: tonight's play test (tracker #81-#101). Passing time starts, a
## bought book can be read, the journal always has something to say, the
## meals line matches the day, the next heart shows as words, the rain
## shell goes on and off, the garden says when it's thirsty, animals keep
## out of the plot, the berries favour waits for summer, shop-counter lines
## are said in the shop, closed shops are dark at night, and T is mentioned.


func _full() -> GameSession:
	var s := TestCase.new_session()
	s.wellbeing.new_game("full")
	s.wellbeing.sign_in("full", 6, 1)
	return s


func _lines(s: GameSession, slot: String) -> Array:
	var out := []
	for r: Dictionary in s.content.rows("wellbeing_lines"):
		if str(r["kind"]) == "journal" and str(r["slot"]) == slot:
			out.append(str(r["text"]))
	return out


func test_the_second_list_stays_open(t: TestCase) -> void:
	var s := _full()
	var cs := ChoiceScreen.new()
	cs.setup(s)
	s.choice_requested.connect(func(k: String, title: String, o: Array) -> void: cs.open(k, title, o))
	cs.chosen.connect(func(k: String, id: String) -> void: s.answer_choice(k, id))
	s.enter_building(Home.STATION)
	s.clock.minute = 19 * 60
	s.home_life.request_pastime()
	t.equal(cs.kind, "pastime", "T opens the pass-time list")
	cs._pick(str(s.pastimes.options()[0]["id"]))
	t.equal(cs.kind, "pastime_len", "choosing opens how long")
	t.check(cs.visible, "and the how-long list stays on screen (#89)")
	cs._pick(str(s.pastimes.length_options()[0]["id"]))
	t.check(s.pastimes.is_active(), "and choosing a length starts it")
	t.check(not cs.visible, "the list closes")
	cs.free()


func test_a_book_in_hand_can_be_read(t: TestCase) -> void:
	var s := _full()
	var row: Dictionary = s.content.rows("ranger_books")[0]
	s.backpack.add(str(row["item"]), 1)
	s.enter_building(Home.STATION)
	s.clock.minute = 19 * 60
	var asked := []
	s.choice_requested.connect(func(k: String, _title: String, _o: Array) -> void: asked.append(k))
	s.home_life.read_book_item(str(row["item"]))
	t.equal(asked, ["pastime_len"], "C with a book asks how long (#82)")
	t.equal(s.pastimes.prefer_book, str(row["id"]), "and that book is the one read")
	t.equal(s.pastimes.book_to_read(), str(row["id"]), "the reading picks it")
	t.equal(s.pastimes.reading_where(str(row["id"])), s.content.text("pt_where_0"), "just started, in words")


func test_the_journal_is_never_empty(t: TestCase) -> void:
	var s := _full()
	for i in 30:
		var l := s.wellbeing.pick("journal", "hard", {}, true)
		t.check(l != "", "a line on night %d even when all were used lately (#100)" % i)
		s.clock.minute += 1440


func test_the_meals_line_matches_the_day(t: TestCase) -> void:
	var s := _full()
	s.wellbeing.today["meals"] = {}
	var none: Array = s.pastimes.evening_lines()
	t.check(_lines(s, "meals_none").has(none[0]), "no meals at all: said so (#81)")
	s.pastimes._offer = []
	s.wellbeing.today["meals"] = {"breakfast": true, "lunch": true, "supper": true}
	for l: String in s.pastimes.evening_lines():
		t.check(not _lines(s, "meals_missed").has(l) and not _lines(s, "meals_none").has(l), "three meals: nothing about missing any")
	s.pastimes._offer = []
	s.wellbeing.today["meals"] = {"supper": true}
	var some: Array = s.pastimes.evening_lines()
	t.check(_lines(s, "meals_missed").has(some[0]), "supper only: lunch missed, said kindly")


func test_the_next_heart_in_words(t: TestCase) -> void:
	var s := _full()
	var per := s.tuning.integer("friendship.points_per_heart")
	s.debug.set_hearts("nell", 1)
	t.equal(s.town.heart_progress_text("nell"), "", "just made a heart: nothing to say")
	s.town.friendship["nell"] = per + per / 2
	t.equal(s.town.heart_progress_text("nell"), s.content.text("town_heart_halfway"), "halfway, in words (#86, #101)")
	s.town.friendship["nell"] = per + per * 9 / 10
	t.equal(s.town.heart_progress_text("nell"), s.content.text("town_heart_nearly"), "nearly")
	t.check(not s.town.heart_progress_text("nell").contains("%"), "no numbers")


func test_the_rain_shell_goes_on_and_off(t: TestCase) -> void:
	var s := TestCase.new_session()
	var w := s.wardrobe
	w.spare.append("rain_shell")
	var coat := str(w.worn.get("coat", ""))
	t.equal(w.rain_shell_step(true), "on", "rain: the shell goes on (#87)")
	t.equal(str(w.worn["coat"]), "rain_shell", "and is worn")
	t.equal(w.rain_shell_step(true), "", "still raining: nothing more")
	if coat != "":
		t.equal(w.rain_shell_step(false), "off", "dry again: back to the coat")
		t.equal(str(w.worn["coat"]), coat, "the same coat as before")


func test_the_garden_says_when_its_thirsty(t: TestCase) -> void:
	var s := TestCase.new_session()
	var g := s.garden
	var tile := g.origin + Vector2i(1, 1)
	g.tiles[tile] = g._soil()
	g.tiles[tile]["crop"] = "radish"
	g.tiles[tile]["ripe_at"] = 5
	g.morning(false)
	t.check(g.thirsty, "an unwatered crop: the garden's thirsty (#97)")
	t.equal(int(g.tiles[tile]["grown"]), 0, "and it didn't grow")
	g.morning(true)
	t.check(not g.thirsty, "rain waters it")
	t.check(s.content.text("garden_planted").contains("to water them"), "planting says to water")


func test_animals_keep_out_of_the_garden(t: TestCase) -> void:
	var s := TestCase.new_session()
	var src := FileAccess.get_file_as_string("res://scripts/living/wildlife.gd")
	t.check(src.contains("garden.in_plot"), "wildlife checks the garden plot (#99)")
	t.check(s.garden.in_plot(s.garden.origin), "the plot has tiles")


func test_the_berries_favour_waits_for_summer(t: TestCase) -> void:
	var s := TestCase.new_session()
	var r := s.content.row("town_favors", "dot_berries")
	s.town.met["dot"] = true
	t.check(not s.conditions.test(str(r["appears"])), "not in spring (#94)")
	s.clock.season = 1
	t.equal(s.clock.season_name(), "summer", "summer")
	t.check(s.conditions.test(str(r["appears"])), "in summer")


func test_shop_lines_are_said_in_the_shop(t: TestCase) -> void:
	var s := TestCase.new_session()
	var r := s.content.row("dialogue", "dot_18")
	t.check(bool(r.get("at_work", false)), "Dot's shop line is marked")
	t.check(not s.town.line_fits("dot", r), "not said out on the street (#95)")


func test_closed_shops_are_dark(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.clock.minute = 23 * 60
	t.check(not s.town.lit("outfitters"), "a shut shop's windows are dark at night (#96)")
	t.check(s.town.lit("bandstand"), "the rest as before")
	s.clock.minute = 12 * 60
	t.check(s.town.lit("outfitters") == s.town.is_open("outfitters"), "an open shop is lit")


func test_t_is_mentioned_the_first_evening_home(t: TestCase) -> void:
	var s := _full()
	var said := []
	s.message.connect(func(m: String) -> void: said.append(m))
	s.clock.minute = 18 * 60
	s.enter_building(Home.STATION)
	t.check(said.has(s.content.text("pt_intro")), "a word about T (#83)")
	s.leave_building()
	said.clear()
	s.enter_building(Home.STATION)
	t.check(not said.has(s.content.text("pt_intro")), "only once")
	var d := s.pastimes.to_dict()
	s.pastimes.from_dict(d)
	t.check(s.pastimes.intro_told, "remembered in the save")


func test_no_tin_of_beans_after_a_proper_supper(t: TestCase) -> void:
	var s := _full()
	s.wellbeing.days = [{"f": {"meal_n": 0, "steps": 0, "chilled": 0, "worked": 0, "nature": 0, "friend_meal": "", "festival": "", "sleep": 8}}]
	s.wellbeing.today["meals"] = {}
	t.check(s.wellbeing._cues("body", "").has("meals_missed"), "missed meals lately: noticed")
	s.wellbeing.today["meals"] = {"supper": true}
	t.check(not s.wellbeing._cues("body", "").has("meals_missed"), "not on the evening of a proper supper (#81)")
