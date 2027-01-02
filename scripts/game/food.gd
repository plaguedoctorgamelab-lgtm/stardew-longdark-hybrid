class_name Food
extends RefCounted
## More Food spec (docs/More Food Spec.md): plenty to eat, and somewhere to
## keep it.
##
## - The station pantry (Home.pantry, 40 slots, there from the start): only
##   food and cooking things. Cooking in the station draws from it first,
##   then the backpack. A meal cooked at the station's stove or range makes
##   a second portion, which goes in the pantry. Before 11:00 the pantry
##   offers to pack a lunch. Its ready meals are counted on its hint.
## - "Send to the pantry": food bought in town with a full pack goes up to
##   the station, in the pantry by 18:00.
## - Prepared meals heat at a stove or fire (5 minutes); cup noodles want
##   hot water; staples that aren't eaten raw are "for cooking"; a dozen
##   cookies and a whole pie open into cookies and slices.
## - The shops' daily things: the soup of the day and Rosa's special (one a
##   day, from the day), morning bakes (4 of each until noon; the town buys
##   them up through the morning; Wren saves one at 4 hearts), the bread
##   bowl on cold days, Rosa's bigger plate at 4 hearts.
## - The campfire's own recipes (any fire) and the stove's (indoors only).
## - At the gate campground's fire, a camper shares a plate one evening in
##   four.
## Food never spoils: nothing here changes an item with time.
## Numbers are in tuning "food".

var _s: WeakRef
var deliveries: Array = []       # [item, count] on their way to the pantry
var sent_day: int = -1           # the day they were sent
var bake_day: int = -1           # the day `bought` and `saved` are for
var bought: Dictionary = {}      # bake item -> how many the ranger bought today
var saved: Dictionary = {}       # bake item -> true: Wren's saved one went today
var share_day: int = -1          # the day a camper last shared a plate


func _init(session: GameSession) -> void:
	_s = weakref(session)


func s() -> GameSession:
	return _s.get_ref()


func t(key: String) -> float:
	return s().tuning.num("food." + key)


func new_game() -> void:
	deliveries = []
	sent_day = -1
	bake_day = -1
	bought = {}
	saved = {}
	share_day = -1


## The first week: there is always something to eat at the station.
func larder_kept() -> bool:
	return day() < s().tuning.integer("energy.unfed.larder_days")


## Each of those mornings, and as a game begins: the tins made up to their
## number, if the chest has room.
func stock_larder() -> void:
	if not larder_kept():
		return
	var item: String = s().tuning.value("energy.unfed.larder_item")
	var chest: Inventory = s().structures.chests["ranger_station"]
	var short := s().tuning.integer("energy.unfed.larder_count") - chest.count(item)
	if short > 0:
		chest.add(item, short)


## A game begins: something to eat in the pantry from the first evening (#274).
func fill_pantry() -> void:
	var start: Dictionary = s().tuning.value("first_days.pantry")
	for item: String in start:
		pantry().add(item, int(start[item]))


func to_dict() -> Dictionary:
	return {"deliveries": deliveries.duplicate(true), "sent_day": sent_day, "bake_day": bake_day, "bought": bought.duplicate(),
		"saved": saved.keys(), "share_day": share_day}


func from_dict(d: Dictionary) -> void:
	new_game()
	for e: Variant in d["deliveries"]:
		deliveries.append([str(e[0]), int(e[1])])
	sent_day = int(d["sent_day"])
	bake_day = int(d["bake_day"])
	for k: String in d["bought"]:
		bought[k] = int(d["bought"][k])
	for k: Variant in d["saved"]:
		saved[str(k)] = true
	share_day = int(d["share_day"])


func day() -> int:
	return s().clock.absolute_day()


func minute() -> int:
	return s().clock.minute


func food_row(item: String) -> Dictionary:
	return s().content.row("foods", item) if s().content.has("foods", item) else {}


# --- the pantry ------------------------------------------------------------------------------

func pantry() -> Inventory:
	return s().home.pantry


func pantry_ok(item: String) -> bool:
	return pantry().only.has(item)


## Puts things in the pantry. Returns how many didn't fit (with a gentle
## word when the pantry is full, or the thing isn't food).
func put_in_pantry(item: String, n: int) -> int:
	if not pantry_ok(item):
		s().tell(s().content.text("msg_pantry_only_food"))
		return n
	var left := pantry().add(item, n)
	if left > 0:
		s().tell(s().content.text("msg_pantry_full"))
	return left


func is_meal(item: String) -> bool:
	return bool(food_row(item).get("meal", false))


## Ready meals in the pantry, for the count on its door.
func ready_meals() -> int:
	var n := 0
	var p := pantry()
	for i in p.size():
		var it := p.item_at(i)
		if it != "" and is_meal(it):
			n += int(p.slot(i).get("count", 1))
	return n


## What X at the pantry offers: open it, or (before 11:00) pack a lunch.
func pantry_x() -> void:
	var g := s()
	var c := g.content
	if g.weird.look_in_pantry():
		return
	var lunch := lunch_item()
	if lunch == "" or minute() >= int(t("pack_before")):
		g.open_storage(c.text("ui_pantry"), pantry())
		return
	g.ask_choice("pantry", c.text("pantry_title"), [
		{"id": "pack", "label": c.text("pantry_pack", {"item": c.item_name(lunch).to_lower()})},
		{"id": "open", "label": c.text("pantry_open")}])


## The meal a packed lunch would be: a packable one first, else any meal.
func lunch_item() -> String:
	var p := pantry()
	var any := ""
	for i in p.size():
		var it := p.item_at(i)
		if it == "" or not is_meal(it):
			continue
		if bool(food_row(it).get("pack", false)) or it in ["sandwich", "packed_lunch"]:
			return it
		if any == "":
			any = it
	return any


func pack_lunch() -> bool:
	var g := s()
	var it := lunch_item()
	if it == "" or g.backpack.room_for(it) < 1:
		g.tell(g.content.text("msg_backpack_full"))
		return false
	pantry().remove(it, 1)
	g.backpack.add(it, 1)
	g.tell(g.content.text("msg_pantry_packed", {"item": g.content.item_name(it).to_lower()}))
	return true


func answer(option_id: String) -> void:
	match option_id:
		"pack":
			pack_lunch()
		"open":
			s().open_storage(s().content.text("ui_pantry"), pantry())


## Leftovers: a meal cooked at the station's stove or range makes two
## portions; the second goes in the pantry. A campfire meal makes one.
func on_cooked(r: Dictionary) -> void:
	var g := s()
	var res: Dictionary = r.get("result", {})
	var it := str(res.get("item", ""))
	if it == "" or not is_meal(it) or g.place.building() != Home.STATION:
		return
	var extra := int(t("leftover_portions")) - 1
	if extra <= 0:
		return
	if pantry().add(it, extra) < extra:
		g.tell.call_deferred(g.content.text("msg_leftover", {"item": g.content.item_name(it).to_lower()}))


# --- sending to the pantry -------------------------------------------------------------------

func can_send(item: String) -> bool:
	return pantry_ok(item)


func send(item: String, n: int) -> void:
	deliveries.append([item, n])
	sent_day = day()


## Delivers what was sent, once it's 18:00 or a later day.
func update() -> void:
	if deliveries.is_empty():
		return
	if day() == sent_day and minute() < int(t("send_by")):
		return
	var g := s()
	var got := PackedStringArray()
	var wait := []
	for e: Array in deliveries:
		var left := pantry().add(str(e[0]), int(e[1]))
		if left > 0:
			left = (g.structures.chests[Home.STATION] as Inventory).add(str(e[0]), left)
		if left < int(e[1]):
			got.append(g.content.item_name(str(e[0])).to_lower())
		if left > 0:
			wait.append([e[0], left])
	deliveries = wait
	if not got.is_empty():
		g.park.office.add_note(g.content.text("msg_pantry_delivered", {"items": ", ".join(got)}))


# --- eating -----------------------------------------------------------------------------------

## Before eating from the pack: a box opens, a staple is for cooking, a
## prepared meal heats (or can't), cup noodles want hot water. True when
## that was all (nothing eaten).
func before_eat(item: String) -> bool:
	var g := s()
	var c := g.content
	var row := c.row("items", item)
	if row.has("opens"):
		var opens: Dictionary = row["opens"]
		g.backpack.remove(item, 1)
		for k: String in opens:
			var left := g.backpack.add(k, int(opens[k]))
			if left > 0:
				g.ground.to_ground(k, left)
			g.tell(c.text("msg_opened", {"box": c.item_name(item).to_lower(), "n": int(opens[k]), "item": c.item_name(k).to_lower()}))
		return true
	var f := food_row(item)
	if f.is_empty():
		g.tell(c.text("msg_for_cooking"))
		return true
	if bool(f.get("heat", false)):
		if not g.crafting.can_cook_here():
			g.tell(c.text("msg_needs_heat"))
			return true
		g.pass_minutes(int(t("heat_minutes")))
		g.tell(c.text("msg_heated", {"item": c.item_name(item).to_lower()}))
	if bool(f.get("hot_water", false)) and not hot_water():
		g.tell(c.text("msg_needs_hot_water"))
		return true
	return false


func hot_water() -> bool:
	var g := s()
	return g.crafting.can_cook_here() or g.place.building() == Home.STATION or g.backpack.has("thermos") or g.backpack.has("thermos_coffee")


# --- the shops' daily things ------------------------------------------------------------------

func _new_day() -> void:
	if bake_day != day():
		bake_day = day()
		bought = {}
		saved = {}


## Today's pick from a daily list ("soup", "rosa"): the same all day.
func daily_pick(kind: String) -> String:
	var ids := []
	for r: Dictionary in s().content.rows("foods"):
		if str(r.get("daily", "")) == kind:
			ids.append(str(r["id"]))
	if ids.is_empty():
		return ""
	return ids[posmod(hash([s().seed_value, day(), kind]), ids.size())]


func cold_day() -> bool:
	var g := s()
	return (s().tuning.value("food.cold_seasons") as Array).has(g.clock.season_name()) or (s().tuning.value("food.cold_weathers") as Array).has(g.current_weather())


## The minute the town has bought up a morning bake today.
func sellout_minute(item: String) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s().seed_value, day(), "bake", item])
	return rng.randi_range(int(t("bake_sellout_from")) + 60, int(t("bake_until")))


## How many of a morning bake are left on the trays now.
func bakes_left(item: String) -> int:
	_new_day()
	var per := int(t("bakes_per_day"))
	var from := int(t("bake_sellout_from"))
	var share := clampf(float(minute() - from) / maxf(1.0, float(sellout_minute(item) - from)), 0.0, 1.0)
	var town := floori(per * share)
	return maxi(0, per - town - int(bought.get(item, 0)))


func wren_saves(item: String) -> bool:
	_new_day()
	return not saved.has(item) and s().town.hearts(s().town.who("saves_food")) >= int(t("saved_hearts"))


## Whether a shop line is on sale now (the rest of the rules are the
## shop's own: season, before, from).
func on_sale(_place: String, it: Dictionary) -> bool:
	var item := str(it["item"])
	var daily := str(it.get("daily", food_row(item).get("daily", "")))
	if daily != "" and daily_pick(daily) != item:
		return false
	if bool(it.get("cold", false)) and not cold_day():
		return false
	# After noon the shop's own "before" rule says so.
	if bool(it.get("bake", false)) and minute() < int(t("bake_until")) and bakes_left(item) <= 0 and not wren_saves(item):
		return false
	return true


## A shop line's name, with the bakes left or the soup of the day.
func label(_place: String, it: Dictionary, name: String) -> String:
	var c := s().content
	var item := str(it["item"])
	if bool(it.get("bake", false)) and minute() < int(t("bake_until")):
		var left := bakes_left(item)
		return "%s (%s)" % [name, c.text("shop_bake_left", {"n": left}) if left > 0 else c.text("shop_bake_saved")]
	if str(it.get("daily", "")) == "soup":
		return "%s: %s" % [c.text("shop_soup_of_day"), name]
	return name


## After a line is bought: counts the bake, Wren's saved one.
func on_bought(_place: String, it: Dictionary) -> void:
	if not bool(it.get("bake", false)):
		return
	var item := str(it["item"])
	_new_day()
	var left := bakes_left(item)
	if left <= 0 and wren_saves(item):
		saved[item] = true
		s().tell.call_deferred(s().content.text("shop_wren_saved"))
		return
	bought[item] = int(bought.get(item, 0)) + 1


## The plate as served: Rosa's special is bigger at 4 hearts.
func plate(place: String, item: String, food: Dictionary) -> Dictionary:
	if place != "casa_luna" or not s().town.marked(str(food.get("daily", "")), "daily_cook") or s().town.hearts(str(food["daily"])) < int(t("rosa_hearts")):
		return food
	var f := food.duplicate()
	f["energy"] = float(f["energy"]) * (1.0 + t("rosa_bigger"))
	f["warmth"] = float(f["warmth"]) * (1.0 + t("rosa_bigger"))
	s().tell.call_deferred(s().content.text("shop_rosa_bigger"))
	return f


## The bakery case's picture as the ranger walks in: full in the morning,
## half once the trays run low, empty after noon.
func on_enter_room(place: String) -> void:
	if place != "percolator" or not s().shops.rooms.has(place):
		return
	var lay: InteriorLayout = s().shops.rooms[place]
	var left := 0
	var per := 0
	for it: Dictionary in s().shops.shop(place).get("sells", []):
		if bool(it.get("bake", false)):
			per += int(t("bakes_per_day"))
			if minute() < int(t("bake_until")):
				left += bakes_left(str(it["item"]))
	var art := "int_bakery_case"
	if left <= 0:
		art = "int_bakery_case_empty"
	elif left * 2 <= per:
		art = "int_bakery_case_half"
	for f: Dictionary in lay.furniture:
		if str(f["id"]) == "bakery_case":
			f["sprite"] = art


# --- cooking ---------------------------------------------------------------------------------

## At a real stove: a lit woodstove or the kitchen's range, indoors.
func at_stove() -> bool:
	return s().place.in_building() and s().crafting.can_cook_here()


## The stove's own recipes are hidden at a campfire.
func hidden_here(r: Dictionary) -> bool:
	return bool(r.get("stove_only", false)) and not at_stove()


## The members of a group input ("any deli sandwich"), or [].
func members(item: String) -> Array:
	var c := s().content
	if not c.has("items", item):
		return []
	return c.row("items", item).get("members", [])


# --- campers share a plate -------------------------------------------------------------------

## At the gate fire, one evening in four: a camper's plate, a meal with
## company. Returns the line, or "".
func camper_plate() -> String:
	var g := s()
	if share_day == day():
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([g.seed_value, day(), "share"])
	if rng.randf() >= t("share_chance"):
		share_day = day()
		return ""
	share_day = day()
	var dishes := ["foil_potatoes", "eggs_bacon", "beans_on_toast", "ramen_bowl", "toasted_sandwich"]
	var it: String = dishes[rng.randi() % dishes.size()]
	var f := food_row(it)
	g.needs.eat(f)
	g.wellbeing.on_eat(it, f, "", "outdoors")
	g.wellbeing.on_contact("gate_campers")
	return g.content.text("gc_share_plate", {"item": g.content.item_name(it).to_lower()})
