extends RefCounted
## 0.10.17: fixes from Mark's tracker items #107-#128 (0.10.15 play test),
## several checked against his own saves (tests/fixtures/save_report_*.json).


func _load_report(n: int) -> GameSession:
	var s := TestCase.new_session()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_%d.json" % n))
	s.from_dict(d)
	return s


## #112, #127: Bev's favor question is in the talk menu itself, and asking
## it ticks the step.
func test_a_favors_question_is_in_the_talk_menu(t: TestCase) -> void:
	var s := _load_report(112)
	var menu := s.talking.menu("bev")
	var line := menu.filter(func(o: Dictionary) -> bool: return str(o["id"]) == "fask:weathervane")
	t.equal(line.size(), 1, "Bev's menu asks about the weathervane straight away")
	s.visit.answer_talk("bev", "fask:weathervane")
	s.jobs.update(true)
	t.check(bool(s.jobs.check("lyle_weathervane", 0)["done"]), "and the step ticks")
	t.check(s.talking.menu("pip").any(func(o: Dictionary) -> bool: return str(o["id"]) == "fask:weathervane"), "next, Pip's menu asks it")


## #117: the Ask list is short; places, people and odd things wait behind
## a row each.
func test_the_ask_list_is_short(t: TestCase) -> void:
	var s := _load_report(112)
	var opts := s.talking.ask_options("bev")
	t.check(opts.size() <= 12, "a short list (%d rows; it was 40)" % opts.size())
	t.equal(str(opts[0]["id"]), "weathervane", "the favor's question first")
	var more := opts.filter(func(o: Dictionary) -> bool: return str(o["id"]).begins_with("more:"))
	t.check(more.size() >= 2, "rows for places, people, odd things")
	var all := 0
	for o: Dictionary in more:
		all += s.talking.ask_options("bev", str(o["id"]).substr(5)).size() - 1
	t.check(all >= 25, "every topic is still there behind them (%d)" % all)


## #122: talking opens the low box with the person's picture.
func test_the_talk_box_is_small_with_a_face(t: TestCase) -> void:
	var s := _load_report(112)
	var c := ChoiceScreen.new()
	c.setup(s)
	c.open("talk:bev", "Bev", s.talking.menu("bev"))
	t.check(c.size.y <= 100.0 and c.size.x * c.size.y < 360.0 * 230.0 / 2.0, "about a third the size it was")
	t.check(c.face.visible and c.face.texture != null, "Bev's picture on the left")
	c.open("workbench", "Workbench", [{"id": "a", "label": "A"}])
	t.check(not c.face.visible and c.size.y > 200.0, "other lists keep the big box")
	c.free()


## #113: time runs on at a festival, and the activity says what's next.
func test_lantern_night_runs_on_and_says_whats_next(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.start_festival("lantern_night")
	var m := s.clock.minute
	for i in 30:
		s.process(1.0)
	t.check(s.clock.minute > m, "the clock runs")
	var notes: Array = []
	s.note_read.connect(func(n: String) -> void: notes.append(n))
	s.home_life.answer_festival("fest:colour", "blue")
	s.home_life.answer_festival("fest:wish", "park")
	t.check(str(notes[-1]).contains(s.content.text("fest_whats_next", {"name": s.festivals.name_of("lantern_night"), "time": GameClock.time_of(int(s.festivals.row("lantern_night")["end"]))})), "the wish ends with what's left to do")


## #114: hot chocolate is drunk in town, with C, and says so.
func test_hot_chocolate_in_town(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.town_open = true
	s.visit.enter_town()
	s.backpack.add("hot_chocolate", 1)
	for i in s.backpack.size():
		if s.backpack.item_at(i) == "hot_chocolate":
			s.selected_slot = i
	t.equal(s.guide.use_hint("hot_chocolate"), s.content.text("hint_c_drink"), "C: drink")
	s.needs.warmth = 10.0
	s.hands.use_item()
	t.equal(s.backpack.count("hot_chocolate"), 0, "drunk")
	t.check(s.needs.warmth > 10.0, "and warming")


## #109: a meal made with a full pack offers to be eaten, from the box.
func test_a_meal_with_a_full_pack(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.enter_building("ranger_station")
	s.structures.stove_minutes["ranger_station"] = 600
	s.crafting.learn_recipe("pancakes")
	for it: String in ["flour", "eggs", "milk"]:
		s.crafting.bench_box().add(it, 1)
	while s.backpack.room_for("stones") > 0:
		s.backpack.add("stones", s.backpack.room_for("stones"))
	var asked: Array = []
	s.choice_requested.connect(func(k: String, _ti: String, _o: Array) -> void: asked.append(k))
	t.check(s.crafting.craft("pancakes"), "pancakes made")
	t.check(asked.has("cooked_full:pancakes"), "a full pack asks: eat them now?")
	t.equal(s.crafting.bench_box().count("pancakes"), 1, "they wait in the workbench box")
	s.needs.energy = 10.0
	s.answer_choice("cooked_full:pancakes", "eat")
	t.equal(s.crafting.bench_box().count("pancakes"), 0, "eaten from the box")
	t.check(s.needs.energy > 10.0, "and filling")


## #111: the mayor can be talked to across his desk.
func test_the_mayor_across_his_desk(t: TestCase) -> void:
	var s := _load_report(111)
	s.town.place_everyone()
	var room: InteriorLayout = s.shops.rooms["town_hall"]
	t.check(not room.is_solid(Vector2i(10, 5)), "the floor in front of his desk")
	t.equal(s.shops.person_near("town_hall", Vector2(10.5, 5.5), s.tuning.num("town.room_talk_reach_tiles")), "lyle", "the mayor is in reach from there")


## #119: after the first visit, walking into the gate goes to town.
func test_walking_into_the_gate(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.town_open = true
	s.outdoor_pos = s.visit.gate_front()
	for i in 40:
		s.move(Vector2.LEFT, 0.1)
	t.check(not s.in_town, "the first time, X at the gate (the mayor's welcome)")
	s.meet.welcomed = true
	s.outdoor_pos = s.visit.gate_front()
	for i in 40:
		s.move(Vector2.LEFT, 0.1)
		if s.in_town:
			break
	t.check(s.in_town, "after that, walking in is enough")


## #107, #108, #110: a first line about their shop is said in it; out in
## the street, another. Rosa does her shopping indoors.
func test_first_lines_fit_where_they_are(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.town_open = true
	s.visit.enter_town()
	t.equal(str(s.town.choose_line("rosa", true)["id"]), "rosa_intro_out", "Rosa in the street asks you round")
	t.equal(str(s.town.choose_line("wren", true)["id"]), "wren_intro_out", "Wren too")
	var r := s.content.row("routines", "rosa")
	t.check((r["days"]["tue"] as Array).any(func(e: Array) -> bool: return str(e[1]) == "casa_luna"), "Rosa's morning is at Casa Luna (More Food: breakfast from 8)")
	t.check(not (r["days"]["tue"] as Array).any(func(e: Array) -> bool: return str(e[1]) == "main_street"), "not standing on Main Street")


## #124: a visitor with a question says so; X near them hears it.
func test_a_visitors_question(t: TestCase) -> void:
	var s := TestCase.new_session()
	var p := s.park.spawn("day_hiker", 2)
	t.check(not p.is_empty(), "a party at the gate")
	s.talking.party_q[str(p["id"])] = s.content.ids("visitor_questions")[0]
	s.outdoor_pos = p["pos"]
	var notes: Array = []
	s.note_read.connect(func(n: String) -> void: notes.append(n))
	s.hands.interact()
	t.equal(notes.size(), 1, "X hears their question, in the talk box")
	t.check(not s.talking.asking(str(p["id"])), "and it's answered")


## #125: the thirsty garden says how to water, and where to get a can.
func test_watering_is_explained(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(not s.hands.owns_item("watering_can"), "no can yet")
	t.check(s.content.text("garden_get_can").contains("Outfitters"), "where to buy one")
	s.backpack.add("watering_can", 1)
	t.check(s.hands.owns_item("watering_can"), "with one")
	t.check(s.content.text("garden_how_water").contains("C"), "how to use it")


## #128: each balloon says what it means beside the name.
func test_balloons_say_what_they_mean(t: TestCase) -> void:
	var s := TestCase.new_session()
	for k: String in ["basket", "bubble", "heart", "question"]:
		t.check(s.content.has("text", "sign_means_" + k), "%s explained" % k)
