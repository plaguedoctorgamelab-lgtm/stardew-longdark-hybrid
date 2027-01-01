extends RefCounted
## More Food spec (docs/More Food Spec.md): the automated tests in its
## table, and the shops' daily food, opening boxes, heating, the campfire's
## and stove's recipes, and teaching.


func _money(s: GameSession) -> void:
	s.park.money.earn(s.clock.absolute_day(), "budget", 2000)


func _hearts(s: GameSession, p: String, h: int) -> void:
	s.town.friendship[p] = s.tuning.integer("friendship.points_per_heart") * h


func _station(s: GameSession) -> void:
	s.enter_building("ranger_station")
	s.structures.stove_minutes["ranger_station"] = 600


func _camp(s: GameSession) -> bool:
	s.debug.teleport("station")
	TestCase.put(s, s.place.park_pos() + Vector2(4, 3))
	s.place.turn(GameSession.FACING_RIGHT)
	s.debug.add_item("bedroll")
	s.debug.add_item("firewood", 1)
	return s.camping.make_camp()


func _fill_pack(s: GameSession) -> void:
	for i in s.backpack.size():
		if s.backpack.item_at(i) == "":
			s.backpack.slots[i] = {"item": "stones", "count": 1}


## Pantry holds food only: non-food items cannot be put in.
func test_pantry_food_only(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(not s.home.pantry.accepts("hammer"), "no hammer")
	t.check(not s.home.pantry.accepts("planks"), "no planks")
	t.equal(s.food.put_in_pantry("hammer", 1), 1, "refused")
	t.check(s.home.pantry.accepts("flour"), "flour")
	t.check(s.home.pantry.accepts("rice"), "rice")
	t.check(s.home.pantry.accepts("ham_cheese_sandwich"), "a sandwich")
	t.equal(s.food.put_in_pantry("flour", 3), 0, "flour goes in")


## Pantry capacity: 40 stacks, and a gentle no for the 41st.
func test_pantry_capacity(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.home.pantry.size(), 40, "40 slots")
	var foods := []
	for r: Dictionary in s.content.rows("items"):
		if str(r["kind"]) == "food" and foods.size() < 41:
			foods.append(str(r["id"]))
	for i in 40:
		t.equal(s.home.pantry.add(foods[i], 1), 0, "stack %d fits" % (i + 1))
	var said := []
	s.message.connect(func(m: String) -> void: said.append(m))
	t.equal(s.food.put_in_pantry(foods[40], 1), 1, "the 41st is refused")
	t.check(said.has(s.content.text("msg_pantry_full")), "gently")
	# The pantry is there from the start, beside the stove.
	t.check(not s.home.layout().find("pantry").is_empty(), "the cupboard is in the station")


## Cooking from both: pantry first, then the backpack.
func test_cooking_from_both(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.crafting.learn_recipe("pancakes")
	_station(s)
	s.home.pantry.add("flour", 1)
	s.home.pantry.add("eggs", 1)
	s.backpack.add("flour", 1)
	s.backpack.add("milk", 1)
	t.equal(s.crafting.have("flour"), 2, "both counted")
	t.check(s.crafting.craft("pancakes"), "cooked from both")
	t.equal(s.home.pantry.count("flour"), 0, "pantry flour used first")
	t.equal(s.backpack.count("flour"), 1, "the pack's flour kept")
	t.equal(s.backpack.count("milk"), 0, "milk from the pack")


## A new game without the first week's meals (0.11.99).
func _bare_pantry() -> GameSession:
	var s := TestCase.new_session()
	var start: Dictionary = s.tuning.value("first_days.pantry")
	for item: String in start:
		s.home.pantry.remove(item, int(start[item]))
	return s


## Leftovers: a stove supper puts one meal in the pantry; a campfire meal doesn't.
func test_leftovers(t: TestCase) -> void:
	var s := _bare_pantry()
	s.crafting.learn_recipe("pancakes")
	_station(s)
	for it: String in ["flour", "eggs", "milk"]:
		s.backpack.add(it, 1)
	t.check(s.crafting.craft("pancakes"), "cooked")
	t.equal(s.backpack.count("pancakes"), 1, "one to eat")
	t.equal(s.home.pantry.count("pancakes"), 1, "one in the pantry")
	t.equal(s.food.ready_meals(), 1, "counted on the door")
	var s2 := TestCase.new_session()
	s2.crafting.learn_recipe("pancakes")
	t.check(_camp(s2), "a camp fire")
	for it: String in ["flour", "eggs", "milk"]:
		s2.backpack.add(it, 1)
	t.check(s2.crafting.craft("pancakes"), "cooked at camp")
	t.equal(s2.home.pantry.count("pancakes"), 0, "no leftover at a campfire")


## Pack a lunch: a packed lunch eaten later restores its full effect.
func test_pack_a_lunch(t: TestCase) -> void:
	var s := _bare_pantry()
	s.home.pantry.add("ham_cheese_sandwich", 1)
	s.clock.set_minute(480)
	t.equal(s.food.lunch_item(), "ham_cheese_sandwich", "a lunch to pack")
	t.check(s.food.pack_lunch(), "packed")
	t.equal(s.backpack.count("ham_cheese_sandwich"), 1, "in the pack")
	t.equal(s.home.pantry.count("ham_cheese_sandwich"), 0, "out of the pantry")
	s.clock.set_minute(760)
	s.needs.energy = 20.0
	t.check(s.hands.eat("ham_cheese_sandwich"), "eaten at lunch")
	t.equal(roundi(s.needs.energy), 100, "the full +80")


## Never spoils: no food changes or disappears with time.
func test_never_spoils(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.home.pantry.add("ham_cheese_sandwich", 2)
	s.home.pantry.add("prep_lasagna", 1)
	s.backpack.add("soup_tomato", 1)
	var p0 := s.home.pantry.to_array()
	var b0 := s.backpack.count("soup_tomato")
	for d in 20:
		s.debug.skip_day()
	t.equal(s.home.pantry.to_array(), p0, "the pantry is as it was")
	t.equal(s.backpack.count("soup_tomato"), b0, "the pack too")


## Send to the pantry: food bought with a full pack is there by 18:00.
func test_send_to_pantry(t: TestCase) -> void:
	var s := TestCase.new_session()
	_money(s)
	_fill_pack(s)
	s.clock.set_minute(600)
	t.equal(s.shops.buy("grocery", "buy", "turkey_club"), "", "bought with a full pack")
	t.equal(s.home.pantry.count("turkey_club"), 0, "on its way")
	s.clock.set_minute(1070)
	s.food.update()
	t.equal(s.home.pantry.count("turkey_club"), 0, "not yet at 17:50")
	s.clock.set_minute(1080)
	s.food.update()
	t.equal(s.home.pantry.count("turkey_club"), 1, "in the pantry by 18:00")
	t.equal(s.shops.buy("outfitters", "buy", "rope"), "shop_no_room", "not food: still no room")


## Moose & Beaver unchanged: its menu and prices as its own tab.
func test_moose_beaver_unchanged(t: TestCase) -> void:
	var s := TestCase.new_session()
	var want := [["poutine", 9], ["rotisserie_chicken", 12], ["tourtiere", 10], ["split_pea_soup", 8], ["chicken_wrap", 8], ["pancakes", 7],
		["breakfast_sandwich", 7], ["oat_porridge", 6], ["beaver_tail", 4], ["beaver_tail_maple", 4], ["butter_tart", 3], ["nanaimo_bar", 3],
		["coffee", 3], ["tea", 3], ["hot_chocolate", 3], ["maple_taffy", 4], ["maple_taffy", 4], ["beaver_tail_strawberry", 5], ["pumpkin_soup", 8], ["mb_mug", 15]]
	var got := []
	for it: Dictionary in s.content.row("shops", "moose_beaver")["sells"]:
		got.append([str(it["item"]), int(it["price"])])
	t.equal(got, want, "the same menu and prices")


## Morning bakes: sold from opening to 12:00, and sell out after 4.
func test_morning_bakes(t: TestCase) -> void:
	var s := TestCase.new_session()
	_money(s)
	s.clock.set_minute(300)
	for i in 4:
		t.equal(s.shops.buy("percolator", "away", "croissant"), "", "croissant %d" % (i + 1))
	t.equal(s.shops.buy("percolator", "away", "croissant"), "shop_sold_out", "sold out after 4")
	var ids := s.shops.buy_options("percolator").map(func(o: Dictionary) -> String: return str(o["id"]))
	t.check(not ids.has("away:croissant"), "off the menu")
	t.check(ids.has("away:scone"), "scones still there")
	s.clock.set_minute(730)
	t.equal(s.shops.buy("percolator", "away", "scone"), "shop_too_late", "none after noon")
	# The town buys them up through the morning.
	var s2 := TestCase.new_session()
	s2.clock.set_minute(719)
	var left := 0
	for b: String in ["cinnamon_rolls", "croissant", "scone", "breakfast_sandwich"]:
		left += s2.food.bakes_left(b)
	t.check(left <= 4, "nearly gone by noon (%d left)" % left)
	s2.clock.set_minute(400)
	t.equal(s2.food.bakes_left("scone"), 4, "all there early")


## Wren saves one: at 4 hearts a sold-out bake is still offered once.
func test_wren_saves_one(t: TestCase) -> void:
	var s := TestCase.new_session()
	_money(s)
	_hearts(s, "wren", 4)
	s.clock.set_minute(300)
	for i in 4:
		s.shops.buy("percolator", "away", "cinnamon_rolls")
	var ids := s.shops.buy_options("percolator").map(func(o: Dictionary) -> String: return str(o["id"]))
	t.check(ids.has("away:cinnamon_rolls"), "still offered")
	t.equal(s.shops.buy("percolator", "away", "cinnamon_rolls"), "", "the saved one")
	t.equal(s.backpack.count("cinnamon_rolls"), 5, "five in all")
	t.equal(s.shops.buy("percolator", "away", "cinnamon_rolls"), "shop_sold_out", "only once")
	var s2 := TestCase.new_session()
	_money(s2)
	_hearts(s2, "wren", 3)
	s2.clock.set_minute(300)
	for i in 4:
		s2.shops.buy("percolator", "away", "cinnamon_rolls")
	t.equal(s2.shops.buy("percolator", "away", "cinnamon_rolls"), "shop_sold_out", "not at 3 hearts")


## Casa Luna breakfast: 8:00 to 11:00 only.
func test_casa_breakfast(t: TestCase) -> void:
	var s := TestCase.new_session()
	_money(s)
	t.equal(int(s.town.hours("casa_luna", "tue")[0]), 480, "open from 8:00 (Rosa's day, 0.10.22)")
	s.clock.set_minute(500)
	t.equal(s.shops.buy("casa_luna", "away", "huevos_rancheros"), "", "breakfast at 8:20")
	s.clock.set_minute(661)
	t.equal(s.shops.buy("casa_luna", "away", "chilaquiles"), "shop_too_late", "not after 11:00")
	t.equal(s.shops.buy("casa_luna", "away", "carnitas_tacos"), "", "mains all day")


## Seasonal items appear only in their season.
func test_seasonal(t: TestCase) -> void:
	var s := TestCase.new_session()
	var want := {"elote": ["casa_luna", 1], "hot_cross_buns": ["percolator", 0], "berry_tart": ["percolator", 1],
		"pumpkin_bread": ["percolator", 2], "gingerbread": ["percolator", 3], "prep_corn_chowder": ["grocery", 1], "prep_winter_chili": ["grocery", 3]}
	for season in 4:
		s.clock.season = season
		s.clock.set_minute(600)
		for item: String in want:
			var place: String = want[item][0]
			var ids := s.shops.buy_options(place).map(func(o: Dictionary) -> String: return str(o["id"]).get_slice(":", 1))
			t.equal(ids.has(item), int(want[item][1]) == season, "%s in season %d" % [item, season])


## Campfire meals count: a campfire supper counts as a meal for Body.
func test_campfire_meals_count(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.wellbeing.new_game("full")
	t.check(_camp(s), "a camp fire")
	s.clock.set_minute(1100)
	s.backpack.add("eggs", 1)
	s.backpack.add("bacon", 1)
	t.check(s.crafting.recipes_known.has("eggs_bacon"), "known from the start")
	t.check(s.crafting.craft("eggs_bacon"), "cooked at the fire")
	t.check(s.hands.eat("eggs_bacon"), "eaten")
	t.check((s.wellbeing.today["meals"] as Dictionary).has("supper"), "supper counted")
	var ids := []
	for r: Dictionary in s.content.rows("recipes"):
		if bool(r.get("campfire", false)):
			ids.append(str(r["id"]))
	t.equal(ids.size(), 6, "six campfire recipes")


## Snacks aren't meals: no snack ever counts as a meal.
func test_snacks_arent_meals(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.wellbeing.new_game("full")
	for it: String in ["granola_bar", "jerky", "dried_fruit", "cookie", "brownie", "pie_slice", "croissant", "scone", "chips_salsa", "flan", "smores", "hot_cross_buns", "mexican_hot_chocolate"]:
		t.check(not bool(s.content.row("foods", it).get("meal", false)), "%s is a snack" % it)
	s.clock.set_minute(1100)
	s.backpack.add("jerky", 1)
	s.hands.eat("jerky")
	t.check(not (s.wellbeing.today["meals"] as Dictionary).has("supper"), "jerky isn't supper")


## No buffs in A full life: no new food gives one.
func test_no_buffs(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.wellbeing.new_game("full")
	for r: Dictionary in s.content.rows("foods"):
		if r.has("_gf"):
			t.check(not r.has("boost"), "%s gives no buff" % r["id"])
	s.backpack.add("turkey_club", 1)
	s.clock.set_minute(760)
	s.hands.eat("turkey_club")
	t.check(s.wellbeing.fed_until <= s.clock.absolute_day() * 1440 + s.clock.minute, "well fed isn't set")


## The soup of the day and Rosa's special: one a day, from the day.
func test_daily_dishes(t: TestCase) -> void:
	var s := TestCase.new_session()
	var soups := {}
	for d in 12:
		s.clock.set_minute(600)
		var offered := s.shops.buy_options("grocery").filter(func(o: Dictionary) -> bool: return str(o["id"]).begins_with("buy:soup_"))
		t.equal(offered.size(), 1, "one soup a day")
		soups[str(offered[0]["id"])] = true
		var rosa := s.shops.buy_options("casa_luna").filter(func(o: Dictionary) -> bool: return str(o["id"]).begins_with("here:rosa_special_"))
		t.equal(rosa.size(), 1, "one special a day")
		s.debug.skip_day()
	t.check(soups.size() >= 3, "it changes (%d kinds)" % soups.size())


## Rosa's bigger plate at 4 hearts: 25% more.
func test_rosa_bigger_plate(t: TestCase) -> void:
	var s := TestCase.new_session()
	var sp := s.food.daily_pick("rosa")
	var f := s.content.row("foods", sp)
	t.equal(float(s.food.plate("casa_luna", sp, f)["energy"]), float(f["energy"]), "the usual plate")
	_hearts(s, "rosa", 4)
	t.equal(float(s.food.plate("casa_luna", sp, f)["energy"]), float(f["energy"]) * 1.25, "the bigger plate")


## Prepared meals heat at a stove or fire; staples are for cooking; boxes open.
func test_heat_open_and_staples(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.teleport("station")
	s.backpack.add("prep_lasagna", 1)
	t.check(not s.hands.eat("prep_lasagna"), "cold: not out here")
	t.equal(s.backpack.count("prep_lasagna"), 1, "kept")
	_station(s)
	var m0 := s.clock.minute
	t.check(s.hands.eat("prep_lasagna"), "heated at the stove")
	t.check(s.clock.minute - m0 >= 5, "five minutes")
	s.backpack.add("rice", 1)
	t.check(not s.hands.eat("rice"), "rice is for cooking")
	t.equal(s.backpack.count("rice"), 1, "kept")
	s.backpack.add("cookie_box", 1)
	s.hands.eat("cookie_box")
	t.equal(s.backpack.count("cookie"), 12, "a dozen cookies")
	s.backpack.add("whole_pie", 1)
	s.hands.eat("whole_pie")
	t.equal(s.backpack.count("pie_slice"), 8, "eight slices")


## The stove's recipes stay off a campfire; the campfire's work anywhere with fire.
func test_stove_and_campfire_recipes(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.unlock_recipes()
	t.check(_camp(s), "a camp fire")
	var at_fire := s.crafting.recipes_at("fire").map(func(r: Dictionary) -> String: return str(r["id"]))
	t.check(not at_fire.has("vegetable_soup"), "no stove soup at camp")
	t.check(at_fire.has("foil_potatoes"), "foil potatoes at camp")
	s.backpack.add("turkey_club", 1)
	t.check(s.crafting.craft("toasted_sandwich"), "any deli sandwich toasts")
	t.equal(s.backpack.count("turkey_club"), 0, "the turkey club used")
	var stove := 0
	for r: Dictionary in s.content.rows("recipes"):
		if bool(r.get("stove_only", false)):
			stove += 1
	t.equal(stove, 8, "eight stove recipes")


## Teaching: Rosa's rice and beans, Wren's baked apples later, and the
## family's recipes by letter.
func test_new_recipes_taught(t: TestCase) -> void:
	var s := TestCase.new_session()
	_hearts(s, "rosa", 3)
	s.pastimes.on_talk("rosa")
	t.check(s.crafting.recipes_known.has("rice_beans"), "Rosa teaches rice and beans")
	_hearts(s, "wren", 3)
	s.pastimes.on_talk("wren")
	t.check(s.crafting.recipes_known.has("cinnamon_rolls"), "Wren's rolls first")
	t.check(not s.crafting.recipes_known.has("baked_apples"), "not the apples yet")
	_hearts(s, "wren", 6)
	s.pastimes.on_talk("wren")
	t.check(s.crafting.recipes_known.has("baked_apples"), "baked apples at 6 hearts")


## Campers share a plate about one evening in four.
func test_campers_share(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n := 0
	for d in 80:
		if s.food.camper_plate() != "":
			n += 1
		t.equal(s.food.camper_plate(), "", "once an evening at most")
		s.clock.start_next_day()
	t.check(n >= 10 and n <= 32, "about one evening in four (%d of 80)" % n)


## Saving keeps what's on its way and today's bakes.
func test_save_round_trip(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.food.send("rice", 2)
	s.home.pantry.add("flour", 3)
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var s2 := GameSession.new()
	s2.save_path = "user://test_saves/slot_test.json"
	s2.from_dict(d)
	t.equal(s2.food.deliveries.size(), 1, "the delivery")
	t.equal(s2.home.pantry.count("flour"), 3, "the pantry")
