extends RefCounted
## 0.9.5: Dot's grocery in the wood shop's old spot on Main Street, the wood
## shop moved to the town hall's street, the ingredients and the six new
## recipes (Improvements Spec, sections 5 and 6).


func _shop_ids(s: GameSession, place: String) -> Array:
	var out := []
	for o: Dictionary in s.shops.buy_options(place):
		out.append(str(o["id"]))
	return out


func test_the_grocery_and_the_wood_shop(t: TestCase) -> void:
	var s := TestCase.new_session()
	var g := {}
	var c := {}
	for b: Dictionary in s.town.buildings:
		if str(b["id"]) == "grocery":
			g = b
		if str(b["id"]) == "carpentry":
			c = b
	t.check(not g.is_empty(), "the grocery is in town")
	t.equal(Vector2i(int(g["pos"][0]), int(g["pos"][1])), Vector2i(78, 22), "in the wood shop's old spot on Main Street")
	t.check(not c.is_empty(), "the wood shop is still in town")
	t.check(int(c["pos"][1]) > 35, "down on the town hall's street")
	t.equal(s.shops.keeper("grocery"), Shops.GROCER, "the grocery's own clerk keeps it (Town Talk Spec)")
	t.check(s.content.has("townsfolk", "dot"), "and Dot lives in town")


func test_what_the_grocery_sells(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.clock.season = 0
	var ids := _shop_ids(s, "grocery")
	for it: String in ["flour", "eggs", "milk", "butter", "sugar", "oats", "cheese", "honey"]:
		t.check(ids.has("buy:" + it), "the grocery sells %s" % it)
	t.check(ids.has("buy:seeds_radish"), "and the spring seeds")
	t.check(not _shop_ids(s, "outfitters").has("buy:seeds_radish"), "which the Outfitters no longer sells")
	t.check(_shop_ids(s, "outfitters").has("buy:watering_can"), "the watering can stays at the Outfitters")
	t.check(ids.has("buy:card_pancakes"), "and recipe cards")


func test_a_recipe_card_teaches_the_recipe(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.park.money.earn(0, "test", 500)
	t.check(not s.crafting.recipes_known.has("pancakes"), "pancakes aren't known at first")
	t.equal(s.shops.buy("grocery", "buy", "card_pancakes"), "", "buying the card")
	t.check(s.crafting.recipes_known.has("pancakes"), "teaches the recipe")
	t.equal(s.backpack.count("card_pancakes"), 0, "with nothing to carry")
	t.check(not _shop_ids(s, "grocery").has("buy:card_pancakes"), "and the card isn't sold again")
	var r := s.content.row("recipes", "pancakes")
	t.equal(str(r["station"]), "fire", "pancakes cook at a fire, the stove or the range")
