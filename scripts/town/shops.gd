class_name Shops
extends RefCounted
## Humdrum's shops (Phase 4 Spec, 4a step 5): the rooms inside them, who is
## in each, the counter's menu, buying and selling, the coffee's speed boost
## and the library's books. What each shop sells and buys is content data
## (shops, town_interiors, books); the numbers are in tuning "shops".
##
## The ranger walks into a shop through its door during its hours. Inside,
## X at the counter opens the shop's menu (talk to the keeper, buy, sell,
## or the post office's catalog); X at a bookshelf lists the books. At
## closing time the keeper sees the ranger out.

var _s: WeakRef
var content: ContentDB
var tuning: Tuning
var rooms: Dictionary = {}        # place id -> InteriorLayout
var boost_until: int = -1         # absolute minute the coffee wears off
var books_read: Dictionary = {}   # book id -> true
var rng := RandomNumberGenerator.new()


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	for r: Dictionary in content.rows("town_interiors"):
		rooms[str(r["id"])] = InteriorLayout.new(r)


func session() -> GameSession:
	return _s.get_ref()


func has_room(place: String) -> bool:
	return rooms.has(place)


func inside_row(place: String) -> Dictionary:
	var inside: Dictionary = content.row("town_interiors", place)["interior"]
	# Phase 7d: Moose & Beaver's walls change with the season: the steamed
	# windows in winter, and the season's promotion poster.
	if place != MooseBeaver.PLACE:
		return inside
	var season := session().clock.season_name()
	var out := inside.duplicate(true)
	for d: Dictionary in out["decor"]:
		if d.has("winter") and season == "winter":
			d["sprite"] = d["winter"]
		if d.has("season_art"):
			d["sprite"] = str(d["season_art"]) + season
	return out


func shop(place: String) -> Dictionary:
	# Hester and Books: Quill & Cobweb's shelves change each week.
	if place == Bookshop.PLACE and session().quill != null:
		return session().quill.shop_row()
	return content.row("shops", place) if content.has("shops", place) else {}


func keeper(place: String) -> String:
	# Phase 7d: whoever's on at Moose & Beaver, Lorraine or Desmond.
	if place == MooseBeaver.PLACE:
		return session().mb.on_duty()
	var keepers := keepers_of(place)
	return str(keepers[0]) if not keepers.is_empty() else ""


## Who keeps a place, from the one source, the places table's keepers (O4a
## a2, T27: the wave's "due at work", the shop's hours and its keeper all
## read this). Moose & Beaver's staff are on duty by turns, not keepers.
func keepers_of(place: String) -> Array:
	return content.row("places", place).get("keepers", []) if content.has("places", place) else []


## Town Talk Spec, stage 3: the grocery's own clerk. Not a townsperson (no
## hearts, no favors, no talk row); her day opens the grocery.
const GROCER := "grocer"


## Someone behind a counter who isn't a townsperson: Moose & Beaver's
## staff, or the grocery's clerk.
static func is_clerk(person: String) -> bool:
	return person == GROCER or MooseBeaver.is_staff(person)


func first_name(person: String) -> String:
	if MooseBeaver.is_staff(person):
		return session().mb.staff_name(person)
	if person == GROCER:
		return content.text("grocer_name")
	return str(content.row("townsfolk", person)["name"]).get_slice(" ", 0) if not session().town.marked(person, "full_name") else str(content.row("townsfolk", person)["name"])


# --- who is in a room ---------------------------------------------------------

## Everyone in a room now, {person: tile position (centre)}: the keeper
## behind the counter while the shop is open, and anyone else whose routine
## has them here, at the room's guest spots in turn.
func people_in(place: String) -> Dictionary:
	var out := {}
	if not rooms.has(place):
		return out
	var town := session().town
	var inside := inside_row(place)
	var k := keeper(place)
	var guests: Array = inside.get("guest_spots", [])
	var gi := 0
	var ids := town.people.keys()
	ids.sort()
	# Phase 5b: Gord by the Percolator's window on full-moon evenings.
	if place == "percolator" and session().creatures.gord_in_cafe() and not guests.is_empty():
		var gs: Array = guests[guests.size() - 1]
		out["gord"] = Vector2(float(gs[0]) + 0.5, float(gs[1]) + 0.5)
	for id: String in ids:
		var p: Dictionary = town.people[id]
		if str(p["goal"]) != place or not (p["path"] as Array).is_empty():
			continue
		# Town Engine: someone with a spot of their own here stands at it (the
		# mayor at his desk); the keeper, or staff at work, behind the counter.
		var own: Dictionary = inside.get("spots", {})
		var act := str(town.answer(id)["activity"])
		var at_counter := id == k or act == "work"
		# O4a a3 (#200): a keeper a favor's meeting holds in their own shut
		# shop is there to meet the ranger, at the counter.
		if own.has(id):
			out[id] = Vector2(float(own[id][0]) + 0.5, float(own[id][1]) + 0.5)
		elif at_counter and (town.is_open(place) or act == "plan") and not out.values().has(_counter(inside)):
			out[id] = _counter(inside)
		elif id == k:
			pass
		elif gi < guests.size():
			out[id] = Vector2(float(guests[gi][0]) + 0.5, float(guests[gi][1]) + 0.5)
			gi += 1
	# Phase 7d: the counter person on now, behind Moose & Beaver's counter.
	if MooseBeaver.is_staff(k):
		var ka: Array = inside["keeper_at"]
		out[k] = Vector2(float(ka[0]) + 0.5, float(ka[1]) + 0.5)
	# The grocery's clerk, behind her counter while it's open.
	if k == GROCER and town.is_open(place):
		out[k] = _counter(inside)
	return out


func _counter(inside: Dictionary) -> Vector2:
	var ka: Array = inside["keeper_at"]
	return Vector2(float(ka[0]) + 0.5, float(ka[1]) + 0.5)


# --- the counter's menu -------------------------------------------------------

## The menu at a shop's counter: [{id, label, enabled}].
func menu_options(place: String) -> Array:
	var out := []
	var k := keeper(place)
	var r := shop(place)
	var here := people_in(place).has(k)
	if here:
		out.append({"id": "talk", "label": content.text("shop_talk", {"name": first_name(k)})})
	# With the keeper out (Wren walks to the creek at 15:00), the honour jar
	# on the counter still takes money for what's on sale.
	if not (r.get("sells", []) as Array).is_empty():
		out.append({"id": "buy", "label": content.text("shop_buy")})
	if r.has("buys"):
		out.append({"id": "sell", "label": content.text("shop_sell"), "enabled": here})
	if bool(r.get("catalog", false)):
		out.append({"id": "catalog", "label": content.text("shop_catalog"), "enabled": here})
	# Gus takes orders for the station's upgrades (Phase 4b).
	if bool(r.get("upgrades", false)):
		out.append({"id": "home", "label": content.text("home_menu"), "enabled": here})
	if place == Bookshop.PLACE and here and session().quill.skill_pointer_ready():
		out.append({"id": "skillbooks", "label": content.text("hb_menu_skill")})
	if place == MooseBeaver.PLACE:
		out.append({"id": "tip", "label": content.text("shop_tip", {"price": tuning.integer("moose_beaver.tip")})})
	return out


func _effect_text(food: String) -> String:
	var f := content.row("foods", food)
	var parts := PackedStringArray()
	if int(f.get("energy", 0)) > 0:
		parts.append(content.text("fx_energy", {"n": int(f["energy"])}))
	if int(f.get("warmth", 0)) > 0:
		parts.append(content.text("fx_warmth", {"n": int(f["warmth"])}))
	if str(f.get("boost", "")) == "coffee":
		parts.append(content.text("fx_speed", {"hours": tuning.integer("shops.coffee_minutes") / 60}))
	return ", ".join(parts)


## What a shop sells: [{id, label, enabled}]. A dish eaten here or taken
## away is two lines.
func buy_options(place: String) -> Array:
	var out := []
	var r := shop(place)
	var wallet := session().park.money.wallet
	var minute := posmod(session().clock.minute, 1440)
	for it: Dictionary in r.get("sells", []):
		var item := str(it["item"])
		if not _on_shelf(it):
			continue
		# More Food: the soup of the day, Rosa's special, the morning bakes.
		if not session().food.on_sale(place, it):
			continue
		var name := session().food.label(place, it, content.item_name(item))
		var count := int(it.get("count", 1))
		if count > 1:
			name = "%s ×%d" % [name, count]
		var price := int(it["price"])
		var what := _effect_text(item) if content.has("foods", item) else ""
		var late := it.has("before") and minute >= int(it["before"])
		if late:
			what = content.text("fx_before", {"time": GameClock.time_of(int(it["before"]))})
		if it.has("from") and minute < int(it["from"]):
			late = true
			what = content.text("fx_from", {"time": GameClock.time_of(int(it["from"]))})
		if bool(it.get("here", false)):
			out.append({"id": "here:" + item, "label": content.text("shop_buy_here", {"name": name, "what": what, "price": price}), "enabled": price <= wallet and not late})
			var away := price + int(r.get("takeaway_extra", 0))
			out.append({"id": "away:" + item, "label": content.text("shop_buy_away", {"name": name, "price": away}), "enabled": away <= wallet and not late})
		elif bool(it.get("pick", false)) or bool(it.get("held", false)):
			# Hester's Pick, and a Pennywhistle held for the ranger.
			var pre := content.text("shop_hester_pick" if bool(it.get("pick", false)) else "shop_hester_penny", {"name": name})
			out.append({"id": "buy:" + item, "label": content.text("shop_buy_line", {"name": pre, "what": "", "price": price}).replace("  ·    ·  ", "  ·  "), "enabled": price <= wallet})
		else:
			out.append({"id": "buy:" + item, "label": content.text("shop_buy_line", {"name": name, "what": content.text("item_use_" + item) if content.has("text", "item_use_" + item) else "", "price": price}).replace("  ·    ·  ", "  ·  "), "enabled": price <= wallet})
	out.append({"id": "back", "label": content.text("shop_back")})
	return out


## What a shop would pay for one of an item, or 0 if it doesn't buy it.
func sell_price(place: String, item: String) -> int:
	var r := shop(place)
	if not r.has("buys"):
		return 0
	if place == Bookshop.PLACE:
		return session().quill.buy_back_price(item)
	var share := tuning.num("shops.buy_share")
	var prices: Dictionary = r["buys"].get("prices", {})
	if prices.has(item):
		return maxi(1, roundi(float(prices[item]) * share))
	var row := content.row("items", item) if content.has("items", item) else {}
	if str(row.get("kind", "")) == "favor":   # a favor thing is never sold
		return 0
	if row.has("sell"):
		return maxi(1, roundi(float(row["sell"]) * share))
	return 0


func sell_options(place: String) -> Array:
	var out := []
	var bp := session().backpack
	var seen := {}
	for slot: int in bp.slots.size():
		var item := bp.item_at(slot)
		if item == "" or seen.has(item):
			continue
		seen[item] = true
		var p := sell_price(place, item)
		if p > 0:
			out.append({"id": "sell:" + item, "label": content.text("shop_sell_line", {"name": content.item_name(item), "n": bp.count(item), "price": p})})
	if out.is_empty():
		out.append({"id": "back", "label": content.text("shop_sell_none", {"name": first_name(keeper(place))})})
	else:
		out.append({"id": "back", "label": content.text("shop_back")})
	return out


## 0.9.5 and 0.9.6: a recipe card is sold until its recipe is known; the
## pack frame until it's had, and the expedition pack only after it.
func _stocked(it: Dictionary) -> bool:
	var s := session()
	if it.has("learn"):
		return not s.crafting.recipes_known.has(str(it["learn"]))
	match str(it.get("pack", "")):
		"frame":
			return not s.crafting.pack_frame
		"expedition":
			return s.crafting.pack_frame and not s.crafting.expedition_pack
	return true


## Whether a line is on the shelf at all: seeds in their own season, Gord's
## coat once you've met him (Phase 5b), a card or a pack not had yet.
func _on_shelf(it: Dictionary) -> bool:
	if it.has("season") and str(it["season"]) != session().clock.season_name():
		return false
	if it.has("fact") and session().creatures.fact(str(it["fact"])) <= 0:
		return false
	return _stocked(it)


## The goods on sale now: [{item, price, count, here, late}].
func goods(place: String) -> Array:
	var out := []
	var r := shop(place)
	var minute := posmod(session().clock.minute, 1440)
	# Phase 7d: Moose & Beaver serves some dishes at some hours (breakfast
	# until 11, lunch and supper from then): "not now" rather than sold out.
	var hours := place == MooseBeaver.PLACE
	for it: Dictionary in r.get("sells", []):
		if not _on_shelf(it):
			continue
		# More Food: the soup of the day, Rosa's special, the morning bakes.
		if not session().food.on_sale(place, it):
			continue
		var late := it.has("before") and minute >= int(it["before"])
		var when := ""
		if hours and late:
			when = content.text("shop_served_until", {"time": GameClock.time_of(int(it["before"]))})
		if it.has("from") and minute < int(it["from"]):
			late = true
			when = content.text("shop_served_from", {"time": GameClock.time_of(int(it["from"]))})
		out.append({"item": str(it["item"]), "price": int(it["price"]), "count": int(it.get("count", 1)), "here": bool(it.get("here", false)), "late": late, "when": when, "away": int(it["price"]) + int(r.get("takeaway_extra", 0)), "pick": bool(it.get("pick", false)), "held": bool(it.get("held", false)),
			"label": session().food.label(place, it, content.item_name(str(it["item"])))})
	return out


func _line(place: String, item: String) -> Dictionary:
	for it: Dictionary in shop(place).get("sells", []):
		if str(it["item"]) == item and _on_shelf(it):
			return it
	return {}


## What a line costs: its price, and the box when taken away.
func price_of(place: String, kind: String, item: String) -> int:
	return int(_line(place, item)["price"]) + (int(shop(place).get("takeaway_extra", 0)) if kind == "away" else 0)


## Whether it can be carried off. Clothes go with the spare clothes.
func can_carry(item: String, count: int) -> bool:
	return session().wardrobe.is_clothing(item) or session().backpack.room_for(item) >= count


## Why a line can't be bought now, as a text id, or "" when it can. The shop
## sheet and buy() both ask here (O6b).
func problem(place: String, kind: String, item: String) -> String:
	var s := session()
	var it := _line(place, item)
	var minute := posmod(s.clock.minute, 1440)
	if it.is_empty():
		return "shop_away"
	if not s.food.on_sale(place, it):
		return "shop_sold_out"
	if it.has("from") and minute < int(it["from"]):
		return "shop_too_early"
	if it.has("before") and minute >= int(it["before"]):
		return "shop_too_late"
	if not s.park.money.can_afford(price_of(place, kind, item)):
		return "shop_cant_afford"
	# A recipe card is read on the spot, a pack is worn, and food with a full
	# pack goes up to the station's pantry (More Food).
	if kind != "here" and not it.has("learn") and not it.has("pack") and not can_carry(item, int(it.get("count", 1))) and not s.food.can_send(item):
		return "shop_no_room"
	return ""


## Buys one line. kind is "here", "away" or "buy". Returns "" or the text
## id of why not; the message for the ranger is emitted here.
func buy(place: String, kind: String, item: String) -> String:
	var s := session()
	var r := shop(place)
	var it := _line(place, item)
	var why := problem(place, kind, item)
	if why == "shop_too_early" or why == "shop_too_late":
		s.tell(content.text(why, {"item": content.item_name(item), "time": GameClock.time_of(int(it["from" if why == "shop_too_early" else "before"]))}))
	elif why != "" and why != "shop_away":
		s.tell(content.text(why, {"item": content.item_name(item)}))
	if why != "":
		return why
	var price := price_of(place, kind, item)
	# A recipe card is read on the spot, and a pack is worn: nothing to carry.
	if it.has("learn") or it.has("pack"):
		s.park.money.spend(s.clock.absolute_day(), "shops", price)
		if it.has("learn"):
			s.crafting.learn_recipe(str(it["learn"]))
			s.tell(content.text("shop_learned_card", {"recipe": content.text("recipe_" + str(it["learn"])).to_lower(), "price": price}))
		else:
			s.crafting.buy_pack(str(it["pack"]))
			s.tell(content.text("shop_bought_pack", {"item": content.item_name(item).to_lower(), "slots": s.backpack.size(), "price": price}))
		return ""
	var count := int(it.get("count", 1))
	var clothes := s.wardrobe.is_clothing(item)
	if kind != "here" and not can_carry(item, count):
		# More Food: food with a full pack goes up to the station's pantry.
		s.park.money.spend(s.clock.absolute_day(), "shops", price)
		s.food.send(item, count)
		s.food.on_bought(place, it)
		s.tell(content.text("msg_sent_to_pantry", {"name": first_name(keeper(place)), "item": content.item_name(item).to_lower()}))
		return ""
	s.park.money.spend(s.clock.absolute_day(), "shops", price)
	s.food.on_bought(place, it)
	if kind == "here":
		var food := s.food.plate(place, item, content.row("foods", item))
		s.needs.eat(food)
		if str(food.get("boost", "")) == "coffee":
			start_boost()
		var line := content.text("shop_ate_here", {"item": content.item_name(item).to_lower(), "effect": _effect_text(item)})
		if item == "muffin":
			line += " " + content.text("shop_muffin_" + s.clock.season_name())
		s.tell(line)
		var fp: Dictionary = r.get("free_plate", {})
		if str(fp.get("item", "")) == item and rng.randf() < float(fp["chance"]):
			s.needs.eat(food)
			s.tell(content.text("shop_free_plate"))
		# 0.10.31 (tracker #140): at the three eateries the meal plays as a
		# vignette, an hour like a shower; elsewhere the old few minutes.
		var vignette := s.pastimes.active.is_empty() and Pastimes.EAT_OUT.has(place)
		if not vignette:
			s.pass_minutes(int(r.get("here_minutes", 0)))
		var said := s.hands.meal_eaten(item, food)
		if said != "":
			s.tell(said)
		if place == MooseBeaver.PLACE:
			for l: String in s.mb.on_meal(item, kind):
				s.tell(l)
		if vignette:
			s.pastimes.begin_meal(place)
	elif clothes:
		# Clothes go with the spare clothes, not the backpack: R to put them on.
		for i in count:
			s.wardrobe.keep(item)
		s.tell(content.text("shop_bought_clothes", {"item": content.item_name(item).to_lower(), "price": price}))
	else:
		s.backpack.add(item, count)
		s.tell(content.text("shop_bought", {"item": content.item_word(item), "price": price}))
		if place == Bookshop.PLACE:
			var said := s.quill.on_bought(item)
			if said != "":
				s.tell(said)
		if place == MooseBeaver.PLACE and kind == "away":
			for l: String in s.mb.on_meal(item, kind):
				s.tell(l)
	return ""


## Sells one of an item. Returns "" or why not.
func sell(place: String, item: String) -> String:
	var s := session()
	var p := sell_price(place, item)
	if not people_in(place).has(keeper(place)):
		return "shop_away"
	if p <= 0 or not s.backpack.remove(item, 1):
		return "shop_sell_none"
	s.park.money.earn(s.clock.absolute_day(), "shop_sales", p)
	if place == Bookshop.PLACE:
		s.quill.on_sold_back(item)
		s.tell(content.text("shop_hester_back", {"item": content.item_name(item), "price": p}))
		return ""
	s.tell(content.text("shop_sold", {"item": content.item_name(item).to_lower(), "price": p}))
	return ""


# --- coffee -------------------------------------------------------------------

func now() -> int:
	return session().clock.absolute_day() * 1440 + session().clock.minute


func start_boost() -> void:
	boost_until = now() + tuning.integer("shops.coffee_minutes")
	session().tell(content.text("shop_coffee_on"))


## The extra share of walking speed from coffee now (0 when none).
func speed_boost() -> float:
	return tuning.num("shops.coffee_boost") if boost_until > now() else 0.0


## Each frame: the coffee wearing off.
func process() -> void:
	if boost_until >= 0 and boost_until <= now():
		boost_until = -1
		session().tell(content.text("shop_coffee_off"))


# --- the library ----------------------------------------------------------------

func book_options() -> Array:
	var out := []
	for b: Dictionary in content.rows("books"):
		# The town archive opens with Agnes's trust.
		if b.has("needs") and not session().life.has_flag(str(b["needs"])):
			continue
		out.append({"id": str(b["id"]), "label": content.text("book_line_read" if books_read.has(b["id"]) else "book_line", {"title": b["title"]})})
	return out


## Reads a book: its pages, and a recipe the first time if it teaches one.
func read_book(id: String) -> String:
	if not content.has("books", id):
		return ""
	var b := content.row("books", id)
	var first := not books_read.has(id)
	books_read[id] = true
	var text := str(b["title"]) + "\n\n" + "\n\n".join(PackedStringArray(b["pages"]))
	if first and str(b.get("teaches", "")) != "" and session().crafting.learn_recipe(str(b["teaches"])):
		text += "\n\n" + content.text("book_teaches", {"name": content.text(str(content.row("recipes", b["teaches"])["name"]))})
	return text


# --- saving -------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"boost_until": boost_until, "books_read": books_read.keys()}


func from_dict(d: Dictionary) -> void:
	boost_until = int(d["boost_until"])
	books_read = {}
	for id: Variant in d["books_read"]:
		books_read[str(id)] = true


func new_game() -> void:
	boost_until = -1
	books_read = {}
