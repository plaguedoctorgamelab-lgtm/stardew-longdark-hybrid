class_name TownVisit
extends RefCounted
## The ranger in town (O3c piece c1, from GameSession): the gate in and
## out, rooms, talking to the townsfolk, gifts and favors handed over.

var _s: WeakRef
## The game, held weakly as Park and Vehicles hold it, so it can be freed.
var g: GameSession:
	get:
		return null if _s == null else _s.get_ref()
var content: ContentDB
var tuning: Tuning
var world: WorldData


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	world = session.world


## Through the park gate into Humdrum (Phase 4): like walking into a
## building, but outdoors.
func enter_town() -> void:
	if g.place.in_town():
		return
	g.place.travel({"map": Place.TOWN}, "gate")
	# Talking and Favors: the first time, the mayor is waiting by the sign.
	if g.talking.welcome.maybe_welcome():
		g.talking._chat(g.town.who("mayor"))


## The ranger is on another map: into town, everyone is where their day has
## them; into a room, its cases show what is left.
func on_arrived(from: Dictionary, to: Dictionary) -> void:
	if not g.place.in_town():
		return
	if not str(g.place.maps[from["map"]]["kind"]) in ["town", "town_room"]:
		g.town.place_everyone()
	g.food.on_enter_room(str(to["map"]))


## X at the park gate: through to town, or the road-closed sign before the
## road opens (0.6.7).
func use_gate() -> void:
	if g.town_open:
		enter_town()
	else:
		g.tell(content.text("msg_town_road_closed"))


## Each morning: once the ranger has done what tuning town.opens_when asks
## (the first job, or a few days gone by), the road to Humdrum opens and the
## chief writes to say so.
func _check_town_opens() -> void:
	if g.town_open or not g.conditions.test(str(tuning.value("town.opens_when"))):
		return
	open_town()
	g.park.add_morning_line(content.text("msg_town_opens"))


## The gate to town opens: in a morning (_check_town_opens), or on day 1
## once the storm mess is cleared (First Days).
func open_town() -> void:
	if g.town_open:
		return
	g.town_open = true
	g.park.office.add_letter(content.text("letter_town_opens"), false)


## Back out of town to the park side of the gate.
func leave_town() -> void:
	if not g.place.in_town():
		return
	g.place.travel({"map": Place.PARK}, "gate")
	var trip_line := g.talking.on_enter_park()
	if trip_line != "":
		g.tell.call_deferred(trip_line)


## Whether the view is to stop on the arch over the road: the first time the
## ranger walks into the park from town.
func arch_to_see(from: String, to: String, via: String) -> bool:
	if via != "gate" or from != Place.TOWN or to != Place.PARK or bool(g.facts.value("arch_seen", false)):
		return false
	g.facts.put("arch_seen", true)
	return true


## Whether the ranger is up against the park gate, walking into it.
func _at_gate() -> bool:
	var gnd: Array = world.meta.get("gate", [2, 1442])
	var front := gate_front()
	return g.place.park_pos().x < front.x - 0.4 and absf(g.place.park_pos().y - front.y) <= 1.2 and g.place.park_pos().distance_to(Vector2(float(gnd[0]) + 0.5, float(gnd[1]) + 0.5)) <= 3.5


## The park side of the gate, where the ranger comes back from town.
func gate_front() -> Vector2:
	var gnd: Array = world.meta.get("gate", [2, 1442])
	var p := Vector2(float(gnd[0]) + float(tuning.value("town.gate_offset")[0]), float(gnd[1]) + float(tuning.value("town.gate_offset")[1]))
	if world.is_solid(Vector2i(p)):
		return world.spawn("station")
	return p


## X in town: talk to the person in reach; read the notice board; or a
## building's door, with its name and hours.
func _interact_town() -> void:
	if g.place.town_room() != "":
		_interact_town_room()
		return
	# At a festival its stall, activity and supper table come first.
	if g.festivals.active != "" and g.home_life._interact_festival():
		return
	var person := g.town.person_near(g.place.street_pos(), tuning.num("town.talk_reach_tiles"))
	if person != "":
		g.talking._talk_to(person)
		return
	# Phase 6c: the postcard rack, the Saturday stall, the B&B and Ottoline.
	if g.year.town_interact(g.place.street_pos()):
		return
	# The caravan's door, while Esme reads: a reading.
	if g.town.door_at(g.place.street_pos(), tuning.num("town.door_reach_tiles")) == "caravan" and g.fortune.open_now():
		g.talking.offer_reading()
		return
	if g.town.notice_board_near(g.place.street_pos(), tuning.num("town.door_reach_tiles")):
		g.boards.open_town_board()
		return
	var door := g.town.door_at(g.place.street_pos(), tuning.num("town.door_reach_tiles"))
	# The post office's parcel cubby, by its door, outside hours.
	if door == GameSession.POST_OFFICE and not g.town.is_open(door) and not g.boards.parcels_waiting().is_empty():
		g.boards.collect_parcel(true)
		return
	# Tracker #152: shut, but someone is inside waiting for the ranger (a
	# booked meeting): in, with a line that says so, not the hours.
	if door != "" and g.shops.has_room(door) and not g.town.is_open(door) and g.town.plan_here(door):
		g.place.travel({"map": door, "door": "main"}, "door")
		g.tell(content.text("town_meet_in", {"name": content.row("town_places", door)["name"]}))
		return
	if door == Bookshop.PLACE and not g.town.is_open(door):
		if g.quill.after_hours_ok():
			enter_town_room(door)
			if g.life.has_flag("hester_key"):
				g.tell(content.text("hq_key_late"))
			return
		if g.town.can_visit(Bookshop.FLAT):
			enter_town_room(Bookshop.FLAT)
			g.tell(content.text("town_hester_up"))
			return
	if door != "" and content.has("town_places", door):
		if g.shops.has_room(door) and g.town.is_open(door):
			enter_town_room(door)
		elif g.shops.has_room(door) and g.town.can_visit(door):
			# A house: knock, and whoever is home lets the ranger in.
			enter_town_room(door)
			g.tell(content.text("town_knock_in", {"name": g.shops.first_name(g.town.someone_home(door))}))
		else:
			g.tell(place_line(door))
		return
	g.pet.pat_in_town()


## Through a shop's door into its room (Phase 4, step 5).
func enter_town_room(place: String) -> void:
	if not g.place.in_town() or not g.shops.has_room(place):
		return
	g.place.travel({"map": place, "door": "main"}, "door")
	g.tell(place_line(place))
	_say_minding(place)
	if place == MooseBeaver.PLACE:
		g.mb.on_enter()
	g.weird.on_enter_room(place)
	g.creatures.on_enter_room(place)
	if place == Bookshop.PLACE:
		g.quill.on_enter_shop()
	# A parcel waiting on Dot's shelf: she calls out.
	if place == GameSession.POST_OFFICE and not g.boards.parcels_waiting().is_empty() and g.shops.people_in(place).has(g.town.who("postmaster")):
		g.tell(content.text("po_one_for_you"))


## Minding a shop is just being in it: say so, and how far along it is
## (tracker #226: it looked as if nothing had started).
func _say_minding(place: String) -> void:
	if not g.town.is_open(place):
		return
	for k: String in g.jobs.order:
		if not g.jobs.is_active(k):
			continue
		var d := g.jobs.def(k)
		for i in (d["steps"] as Array).size():
			var stp: Dictionary = d["steps"][i]
			if str(stp["kind"]) != "help" or str(stp["place"]) != place:
				continue
			var c := g.jobs.step_checks.check(k, i)
			if not bool(c["done"]):
				var who := str((g.jobs.known[k]["blanks"] as Dictionary).get("person_name", ""))
				g.tell(content.text("fv_help_here", {"person_name": who, "n": c["n"], "of": c["total"]}))
				return


## Out of a shop onto the street, in front of its door.
func leave_town_room() -> void:
	if g.place.town_room() != "":
		g.place.travel({"map": Place.TOWN}, "door")


## The street in front of a town room's door.
func door_spot(place: String) -> Vector2:
	# Hester's flat is up the shop's stair: out through the shop's door.
	var b := g.town.building(Bookshop.PLACE if place == Bookshop.FLAT else place)
	if b.is_empty():
		return g.place.street_pos()
	var f: Array = b.get("front", [b["door"][0], int(b["door"][1]) + 1])
	return Vector2(float(f[0]) + 0.5, float(f[1]) + 0.5)


## X inside a shop: the counter's menu, a bookshelf, or someone to talk to.
func _interact_town_room() -> void:
	var room: InteriorLayout = g.shops.rooms[g.place.town_room()]
	var f := room.furniture_near(g.place.pos(), tuning.num("shops.counter_reach_tiles"))
	var kind := str(f.get("kind", ""))
	if kind == "counter" and g.place.town_room() == GameSession.POST_OFFICE and not g.boards.parcels_waiting().is_empty():
		g.boards.collect_parcel(false)
		return
	if kind == "counter":
		var k := g.shops.keeper(g.place.town_room())
		if k != "" and not g.shops.people_in(g.place.town_room()).has(k):
			if (g.shops.shop(g.place.town_room()).get("sells", []) as Array).is_empty():
				g.tell(content.text("shop_away", {"name": g.shops.first_name(k)}))
				return
			g.tell(content.text("shop_honour_jar", {"name": g.shops.first_name(k)}))
		# Townsfolk Talk Spec (0.10.36): X at the counter talks to the keeper
		# like anywhere else; Shop is the first button in the row.
		elif k != "" and ((content.has("townsfolk", k) and not MooseBeaver.is_staff(k)) or k == Shops.GROCER):
			g.talking.talk_at_counter(k, g.place.town_room())
			return
		open_shop_list(g.place.town_room())
		return
	if kind == "bookshelf":
		g.ask_list("books", content.text("books_title"), g.shops.book_options())
		return
	# Hester and Books: the creaky stair up to the flat; the map drawers.
	if kind == "stair":
		if g.town.can_visit(Bookshop.FLAT):
			enter_town_room(Bookshop.FLAT)
			g.tell(content.text("town_stair_up"))
		else:
			g.tell(content.text("town_stair_shut"))
		return
	if kind == "map_drawers":
		var mo := g.archive.map_options()
		mo.append({"id": "", "label": content.text("talk_bye")})
		g.ask_choice("oldmaps", content.text("books_title_hs"), mo)
		return
	var person := g.town.person_near(g.place.pos(), tuning.num("town.room_talk_reach_tiles"), g.place.town_room())
	if person != "":
		g.talking._talk_to(person)


## Where the station's mailbox stands: against the station's right-hand
## wall, off the path.
func mailbox_pos() -> Vector2:
	var p: Dictionary = world.structure_placement("ranger_station")
	var extra := g.home.extra_width() if g.home != null else 0
	return Vector2(float(p["pos"][0]) + float(p["size"][0]) + extra + 1.5, float(p["pos"][1]) + float(p["size"][1]) - 0.5)


## The counter's list (buy, sell and the rest) for a shop.
func open_shop_list(place: String) -> void:
	g.ask_list("shop:" + place, g.list_title("shop:" + place), g.list_options("shop:" + place))


## Whether the ranger heard today's forecast.
func forecast_heard_today() -> bool:
	return g.hands.radio_day == g.clock.absolute_day()


## X near a lost thing lying in the park: picked up like a rock.
func pick_lost_near() -> bool:
	var reach := tuning.num("world.interact_reach_tiles") + 0.5
	for e: Dictionary in g.favors.lying():
		var t: Vector2i = e["tile"]
		if g.place.park_pos().distance_to(Vector2(t) + Vector2(0.5, 0.5)) <= reach:
			var key := g.favors.lost_at(t)
			if g.favors.pick_lost(key):
				g.pickup_shown(str(e["item"]), 1)
				var label := g.hands.item_label(str(e["item"]))
				g.tell(content.text("msg_found_thing", {"thing": label if label != "" else content.item_name(str(e["item"]))}))
				g.skills.act("pick")
			return true
	return false


## A building's door: its name, and whether it is open.
func place_line(place: String) -> String:
	if place == "house_fairweather":
		return content.text("town_bnb_sign" if g.year.has_addition("bnb") else "town_empty_house")
	var r := content.row("town_places", place)
	# Town Engine: hours come from the keeper's days.
	var keeps: Array = content.row("places", place).get("keepers", []) if content.has("places", place) else []
	if keeps.is_empty() and not bool(r.get("always", false)):
		if str(r["kind"]) == "home" and g.shops.has_room(place):
			if g.town.someone_home(place) == "":
				return content.text("town_home_nobody", {"name": r["name"]})
			# Tracker #151: going in (a knock, Hester's stair) isn't "too late".
			if g.town.can_visit(place):
				return content.text("town_door_home", {"name": r["name"]})
			return content.text("town_home_too_late", {"name": r["name"]})
		return content.text("town_door_home", {"name": r["name"]})
	var usual: Array = []
	for d: String in Town.DAYS:
		if usual.is_empty():
			usual = g.town.hours(place, d)
	var today := g.town.hours(place, g.town.weekday())
	if not today.is_empty():
		usual = today
	var hours := content.text("town_hours_always") if bool(r.get("always", false)) or usual.is_empty() 		else content.text("town_hours", {"open": GameClock.time_of(int(usual[0])), "close": GameClock.time_of(int(usual[1]))})
	# The days it shuts are part of its hours (tracker #30: the Percolator
	# was shut on a Wednesday while its door said "open 5 am to 6 pm").
	var shut: Array = [] if bool(r.get("always", false)) else g.town.closed_days(place)
	if not shut.is_empty():
		var names: Array[String] = []
		for d: String in shut:
			names.append(content.text("day_" + d))
		hours = content.text("town_hours_closed_days", {"hours": hours, "days": ", ".join(names)})
	if g.town.is_open(place):
		return content.text("town_door_open", {"name": r["name"], "hours": hours})
	if shut.has(g.town.weekday()):
		return content.text("town_door_closed_today", {"name": r["name"], "day": content.text("day_" + g.town.weekday()), "hours": hours})
	return content.text("town_door_closed", {"name": r["name"], "hours": hours})


## The name over the person X would talk to in town, or "".
func town_person_in_reach() -> String:
	if g.place.in_town_room():
		return g.town.person_near(g.place.pos(), tuning.num("town.room_talk_reach_tiles"), g.place.town_room())
	if not g.place.in_town():
		return ""
	return g.town.person_near(g.place.street_pos(), tuning.num("town.talk_reach_tiles"))


## C in town with something held: give it to the person in reach.
func _use_in_town() -> void:
	var person := town_person_in_reach()
	var item := g.selected_item()
	if item != "" and person == "" and g.wardrobe.is_clothing(item):
		g.hands.put_on(item)
		return
	# 0.10.17 (tracker #114): eat or drink in town too, with nobody to give it to.
	if item != "" and person == "" and str(content.row("items", item).get("kind", "")) == "food":
		g.hands.eat(item)
		return
	if item == "letter_home" and person == "":
		g.park.office.read_home_letter()
		return
	# Phase 7c: something left on a friend's step.
	if item != "" and person == "" and not g.place.in_town_room():
		var door := g.town.door_at(g.place.street_pos(), tuning.num("town.talk_reach_tiles") + 0.5)
		if door != "":
			var left := g.people.leave_gift(door, item)
			if left != "":
				g.tell(left)
				return
	# Town Talk Spec: C on a townsperson does exactly what X does.
	if person != "" and content.has("townsfolk", person):
		g.talking._talk_to(person)
		return
	if person == "" or item == "":
		return
	g.talking._give_to(person, item)


# --- answers to what the game asks (O3c piece c2, from GameSession) --------


func _ch_grocer(_q: Dictionary, o: String) -> void:
	g.convo.set_last_line("")
	if o == "shop":
		open_shop_list("grocery")


## Phase 4, step 5: the shops. "close" asks the list to shut.
func _ls_shop(q: Dictionary, o: String) -> String:
	var place: String = q["arg"]
	match o:
		"talk":
			var who := g.shops.keeper(place)
			if MooseBeaver.is_staff(who):
				g.mb.talk(who)
				return "close"
			# 0.10.29: "Talk" picked from the counter's menu talks; it
			# never gives what's in hand.
			g.talking._talk_to(who, true)
			return "close"
		"buy":
			return "buy:" + place
		"sell":
			return "sell:" + place
		"catalog":
			if not g.jobs.unlocks.has("catalog"):
				g.tell(content.text("jt_catalog_locked"))
				return "close"
			return "catalog"
		"home":
			return "home"
		"tip":
			g.mb.tip()
			return ""
		"skillbooks":
			g.talking._say(g.quill.keeper(), g.quill.skill_pointer())
			return "close"
	return ""


func _ls_buy_sell(q: Dictionary, o: String) -> String:
	var place: String = q["arg"]
	if o == "back":
		return "shop:" + place
	var how := o.get_slice(":", 0)
	var item := o.get_slice(":", 1)
	if how == "sell":
		g.shops.sell(place, item)
	else:
		g.shops.buy(place, how, item)
		# 0.10.31: a meal taken in plays as a vignette; the list closes.
		if how == "here" and g.pastimes.is_active():
			return "close"
	return ""


func _ls_books(_q: Dictionary, o: String) -> String:
	var text := g.shops.read_book(o)
	if text != "":
		g.show_note(text)
		# Hester and Books: the reading room rests a little.
		if g.place.town_room() == Archive.PLACE:
			g.archive.on_read()
	return "close"


# --- answers to what the game asks (O3c piece c2, from GameSession) --------


## The answers this owner gives to what the game asks (O3c piece c2: each
## owner registers its own; GameSession only asks each to).
## The talk row's Shop (O4b b3): the talk ends and the counter's list opens.
func register_actions(a: Actions) -> void:
	a.register("talk_shop", "visit", ["place"], func(r: Dictionary, _ctx: Dictionary) -> String:
		g.talking.cancel_talk()
		open_shop_list(str(r["place"]))
		return "")


func register_answers() -> void:
	var c := g.choices
	var l := g.lists
	var wallet := func() -> String: return "  ·  " + g.content.coins(g.park.money.wallet)
	c.add("oldmaps", "archive", func(_q: Dictionary, o: String) -> void:
		if o.begins_with("oldmap:"):
			g.tell(g.archive.study(o.substr(7))))
	c.add("mb_usual", "mb", func(_q: Dictionary, o: String) -> void: g.mb.answer_usual(o))
	c.add("grocer", "shops", _ch_grocer)
	l.add("shop", "shops", _ls_shop, func(q: Dictionary) -> Array: return g.shops.menu_options(q["arg"]),
		func(q: Dictionary) -> String: return content.text("shop_title", {"name": content.row("town_places", q["arg"])["name"]}) + wallet.call())
	l.add("buy", "shops", _ls_buy_sell, func(q: Dictionary) -> Array: return g.shops.buy_options(q["arg"]),
		func(q: Dictionary) -> String: return content.text("shop_title_buy", {"name": content.row("town_places", q["arg"])["name"]}) + wallet.call())
	l.add("sell", "shops", _ls_buy_sell, func(q: Dictionary) -> Array: return g.shops.sell_options(q["arg"]),
		func(q: Dictionary) -> String: return content.text("shop_title_sell", {"name": content.row("town_places", q["arg"])["name"]}) + wallet.call())
	l.add("books", "shops", _ls_books, func(_q: Dictionary) -> Array: return g.shops.book_options(),
		func(_q: Dictionary) -> String: return content.text("books_title"))
