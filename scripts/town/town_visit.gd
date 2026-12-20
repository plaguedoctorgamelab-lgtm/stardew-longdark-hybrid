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
var favor_offer: String = ""         # a favor the person just talked to would ask for
var _counter_next: String = ""     # 0.10.36: the next talk is at this shop's counter (its row has Shop)
var _reading_offer: bool = false     # talking to Esme at her caravan offers a reading
## The grocery clerk's line: one of her own that fits now, in turn.
var _grocer_talks := 0
var _spend_lead: String = ""     # "Sure, walk with me", before a Spend time's first line
var _gift_in_box: bool = false   # a gift by right-click: their reaction in the box
var _spend_choice: Dictionary = {}   # a Spend time's beat, its choice shown once the line is read
var _spend_person: String = ""


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	world = session.world


## Through the park gate into Humdrum (Phase 4): like walking into a
## building, but outdoors.
func enter_town() -> void:
	if g.in_town:
		return
	g.surveys._cancel_survey()
	g.in_town = true
	g.town_pos = g.town.entry
	g.facing = GameSession.FACING_LEFT
	g.town.place_everyone()
	g.town_moved(true)
	g.tell(content.text("msg_town_enter"))
	g.meet.on_enter_town()
	# Talking and Favors: the first time, the mayor is waiting by the sign.
	if g.meet.maybe_welcome():
		_chat("lyle")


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
	g.park.morning_lines.append(content.text("msg_town_opens"))


## The gate to town opens: in a morning (_check_town_opens), or on day 1
## once the storm mess is cleared (First Days).
func open_town() -> void:
	if g.town_open:
		return
	g.town_open = true
	g.park.letters.append({"day": g.park.today(), "text": content.text("letter_town_opens"), "read": false})


## Back out of town to the park side of the gate.
func leave_town() -> void:
	if not g.in_town:
		return
	g.in_town = false
	g.town_inside = ""
	g.outdoor_pos = gate_front()
	var trip_line := g.slow.on_enter_park()
	if trip_line != "":
		g.message.emit.call_deferred(trip_line)
	g.facing = GameSession.FACING_RIGHT
	g._last_tile = Vector2i(-9999, -9999)
	g.town_moved(false)


## Whether the ranger is up against the park gate, walking into it.
func _at_gate() -> bool:
	var gnd: Array = world.meta.get("gate", [2, 1442])
	var front := gate_front()
	return g.outdoor_pos.x < front.x - 0.4 and absf(g.outdoor_pos.y - front.y) <= 1.2 and g.outdoor_pos.distance_to(Vector2(float(gnd[0]) + 0.5, float(gnd[1]) + 0.5)) <= 3.5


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
	if g.town_inside != "":
		_interact_town_room()
		return
	# At a festival its stall, activity and supper table come first.
	if g.festivals.active != "" and g.home_life._interact_festival():
		return
	var person := g.town.person_near(g.town_pos, tuning.num("town.talk_reach_tiles"))
	if person != "":
		_talk_to(person)
		return
	# Phase 6c: the postcard rack, the Saturday stall, the B&B and Ottoline.
	if g.year.town_interact(g.town_pos):
		return
	# The caravan's door, while Esme reads: a reading.
	if g.town.door_at(g.town_pos, tuning.num("town.door_reach_tiles")) == "caravan" and g.fortune.open_now():
		_reading_offer = true
		g.home_life.offer_reading()
		return
	if g.town.notice_board_near(g.town_pos, tuning.num("town.door_reach_tiles")):
		g.boards.open_town_board()
		return
	var door := g.town.door_at(g.town_pos, tuning.num("town.door_reach_tiles"))
	# The post office's parcel cubby, by its door, outside hours.
	if door == GameSession.POST_OFFICE and not g.town.is_open(door) and not g.boards.parcels_waiting().is_empty():
		g.boards.collect_parcel(true)
		return
	# Tracker #152: shut, but someone is inside waiting for the ranger (a
	# booked meeting): in, with a line that says so, not the hours.
	if door != "" and g.shops.has_room(door) and not g.town.is_open(door) and g.town.plan_here(door):
		g.town_inside = door
		g.interior_pos = (g.shops.rooms[door] as InteriorLayout).entry
		g.facing = GameSession.FACING_UP
		g.town_moved(true)
		g.tell(content.text("town_meet_in", {"name": content.row("town_places", door)["name"]}))
		return
	if door == Bookshop.PLACE and not g.town.is_open(door):
		if g.quill.after_hours_ok():
			enter_town_room(door)
			if g.life.flags.has("hester_key"):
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


## Through a shop's door into its room (Phase 4, step 5).
func enter_town_room(place: String) -> void:
	if not g.in_town or not g.shops.has_room(place):
		return
	g.town_inside = place
	g.interior_pos = (g.shops.rooms[place] as InteriorLayout).entry
	g.facing = GameSession.FACING_UP
	g.food.on_enter_room(place)
	g.town_moved(true)
	g.tell(place_line(place))
	if place == MooseBeaver.PLACE:
		g.mb.on_enter()
	g.weird.on_enter_room(place)
	g.creatures.on_enter_room(place)
	if place == Bookshop.PLACE:
		g.quill.on_enter_shop()
	# A parcel waiting on Dot's shelf: she calls out.
	if place == GameSession.POST_OFFICE and not g.boards.parcels_waiting().is_empty() and g.shops.people_in(place).has("dot"):
		g.tell(content.text("po_one_for_you"))


## Out of a shop onto the street, in front of its door.
func leave_town_room() -> void:
	if g.town_inside == "":
		return
	# Hester's flat is up the shop's stair: out through the shop's door.
	var b := g.town.building(Bookshop.PLACE if g.town_inside == Bookshop.FLAT else g.town_inside)
	g.town_inside = ""
	if not b.is_empty():
		var f: Array = b.get("front", [b["door"][0], int(b["door"][1]) + 1])
		g.town_pos = Vector2(float(f[0]) + 0.5, float(f[1]) + 0.5)
	g.facing = GameSession.FACING_DOWN
	g.town_moved(true)


## X inside a shop: the counter's menu, a bookshelf, or someone to talk to.
func _interact_town_room() -> void:
	var room: InteriorLayout = g.shops.rooms[g.town_inside]
	var f := room.furniture_near(g.interior_pos, tuning.num("shops.counter_reach_tiles"))
	var kind := str(f.get("kind", ""))
	if kind == "counter" and g.town_inside == GameSession.POST_OFFICE and not g.boards.parcels_waiting().is_empty():
		g.boards.collect_parcel(false)
		return
	if kind == "counter":
		var k := g.shops.keeper(g.town_inside)
		if k != "" and not g.shops.people_in(g.town_inside).has(k):
			if (g.shops.shop(g.town_inside).get("sells", []) as Array).is_empty():
				g.tell(content.text("shop_away", {"name": g.shops.first_name(k)}))
				return
			g.tell(content.text("shop_honour_jar", {"name": g.shops.first_name(k)}))
		# Townsfolk Talk Spec (0.10.36): X at the counter talks to the keeper
		# like anywhere else; Shop is the first button in the row.
		elif k != "" and ((content.has("townsfolk", k) and not MooseBeaver.is_staff(k)) or k == Shops.GROCER):
			_counter_next = g.town_inside
			_talk_to(k)
			return
		open_shop_list(g.town_inside)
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
	var person := g.shops.person_near(g.town_inside, g.interior_pos, tuning.num("town.room_talk_reach_tiles"))
	if person != "":
		_talk_to(person)


## Where the station's mailbox stands: against the station's right-hand
## wall, off the path.
func mailbox_pos() -> Vector2:
	var p: Dictionary = world.structure_placement("ranger_station")
	var extra := g.home.extra_width() if g.home != null else 0
	return Vector2(float(p["pos"][0]) + float(p["size"][0]) + extra + 1.5, float(p["pos"][1]) + float(p["size"][1]) - 0.5)


## Town Talk Spec: every talk with a townsperson runs through this one path,
## on the street, in a shop, at a counter or in a doorway (C does the same).
##   1. At a shop counter, the talk is with the keeper.
##   2. Not met yet: the first meeting.
##   3. First talk today: the top item on their list, then the row.
##   4. Already talked today: an "again" line, then the row (a favor ask at
##      the top of their list is still asked: the "!" is always kept).
func _talk_to(person: String, _talk_only: bool = false) -> void:
	var at_counter := _counter_next
	_counter_next = ""
	g.ledger.check_meets()
	if content.has("townsfolk", person):
		g.convo.begin(person)
		g.convo.counter = at_counter
	else:
		g.convo.end()
	# Town Talk Spec: Dot's introduction and the cubby key happen only at
	# her own counter; met anywhere else, she says where to find her.
	if person == "dot" and not g.town.met.has(person) and g.town_inside != GameSession.POST_OFFICE:
		_say(person, content.text("tt_dot_at_counter"), "happy")
		return
	if not content.has("townsfolk", person) or not g.town.met.has(person) or MooseBeaver.is_staff(person) or person == "gord":
		_chat(person)
		return
	# Closing time: at a shut counter, a step that can be done now comes
	# first; otherwise the keeper says when and where to find them.
	if at_counter != "" and not g.town.is_open(at_counter) and g.convo.favor_action(person).is_empty() and g.ledger.top_item(person).get("kind", "") != "favor_ask":
		_say(person, closing_line(person))
		return
	_talk_today(person)


func grocer_line() -> String:
	var fits: Array[String] = []
	for i in 40:
		var id := "grocer_line_%d" % i
		if not content.has("text", id):
			break
		var r := content.row("text", id)
		var cond := r.duplicate()
		cond.erase("at_work")
		if g.town.line_fits(Shops.GROCER, cond):
			fits.append(str(r["text"]))
	_grocer_talks += 1
	return content.text("grocer_greet") if fits.is_empty() else fits[_grocer_talks % fits.size()]


## A keeper after hours: "We're closed now. Find me at the grocery tomorrow
## from 8:00 am."
func closing_line(person: String) -> String:
	var w := g.town.next_work(person)
	if w.is_empty():
		return g.convo.again_line(person)
	var at := GameClock.time_of(int(w["minute"]))
	var when := content.text("tt_when_today", {"time": at}) if int(w["days"]) == 0 		else content.text("tt_when_tomorrow", {"time": at}) if int(w["days"]) == 1 		else content.text("tt_when_day", {"day": content.text("day_" + Town.DAYS[posmod(g.clock.absolute_day() + int(w["days"]), 7)]), "time": at})
	return content.text("tt_closing_where", {"place": str(content.row("places", str(w["place"])).get("name", w["place"])), "when": when})


## Whether the day's real talk with them has happened.
func talked_today(person: String) -> bool:
	return int(g.town.talked_day.get(person, -1)) == g.clock.absolute_day()


## Town Talk Spec: the day's one thing (the top of their list), or an
## "again" line.
func _talk_today(person: String) -> void:
	g.jobs.update()
	var item := g.ledger.top_item(person)
	var kind := str(item.get("kind", ""))
	_pending_reply = {}
	if talked_today(person) and kind != "favor_ask" and kind != "piece":
		_say(person, g.convo.again_line(person))
		return
	g.weird.on_talk(person)   # M0 fix 6: Gus is asked
	g.creatures.on_talk(person)
	g.year.on_talk(person)
	g.creatures.on_chat(person)
	var was_name: String = content.globals["ranger"]
	if g.ranger_name != "" and not g.meet.uses_first_name(person):
		content.globals["ranger"] = "Ranger"
	var before := g.town.hearts(person)
	var talk := g.town.talk(person)   # friendship, once a day
	talk["hearts_before"] = before
	content.globals["ranger"] = was_name
	g.wellbeing.on_talk(person)
	g.jobs.event("talk", {"person": person})
	match kind:
		"favor_ask":
			favor_offer = str(item["id"])
			g.quill.on_favor_offered(person)
			talk["text"] = favor_card_lead(favor_offer)
		"chat":
			# Book talk is Hester's chat: who else read it, one more a day.
			# M0 fix 2: typed both ways (an untyped [] here stopped the talk).
			var book: Array[String] = []
			if person == "hester":
				book = g.quill.hester_extras()
			if not book.is_empty():
				talk["text"] = book[0]
			else:
				var lr := g.town.line_row(person)
				_pending_reply = lr if lr.has("replies") else {}
		_:
			talk["text"] = str(item.get("text", ""))
	g.ledger.mark_told(person, item)
	talk["person"] = person
	g.speak(talk)


## The row under the box (Dialog Rework): at most three choices.
func show_row() -> void:
	var p := g.convo.person
	if p == "" or not content.has("townsfolk", p):
		g.convo.end()
		return
	g.ask_choice("row:" + p, str(content.row("townsfolk", p)["name"]), g.convo.row(p))


## The conversation ends at once (the cancel key, or walking away): nothing
## is lost and nothing counts twice.
func cancel_talk() -> void:
	g.log_event("talk_closed")
	g.convo.end()
	_pending_reply = {}
	favor_offer = ""
	_reading_offer = false
	if not g.slow.scene.is_empty():
		_spend_choice = {}
		g.slow.skip()
		g.tell(content.text("dr_spend_left", {"name": g.shops.first_name(_spend_person)}))
	if not g.meet.intro.is_empty():
		_finish_intro_quietly(str(g.meet.intro["person"]))
	elif g.meet.welcome_due != "":
		_finish_intro_quietly(g.meet.welcome_due)


## An introduction left halfway: the highlighted name stands, and the
## welcome token is still given (0.10.36: the question waits for later).
func _finish_intro_quietly(p: String) -> void:
	# Town Talk Spec: cut short, the meeting still counts; the name defaults
	# to "Ranger".
	if not g.meet.call_name.has(p):
		g.meet.answer_name(p, "ranger")
	g.meet.intro = {}
	var said := g.meet.finish_meeting(p)
	if said != "":
		g.tell(said.get_slice("\n\n", said.get_slice_count("\n\n") - 1))


## The counter's list (buy, sell and the rest) for a shop.
func open_shop_list(place: String) -> void:
	g.ask_list("shop:" + place, g.list_title("shop:" + place), g.list_options("shop:" + place))


## A pick in the row (Town Talk Spec): the favor step, a place choice
## (Shop, Research, Esme's reading), Give… or Bye.
func answer_row(p: String, option_id: String) -> void:
	g.log_event("answer", "%s: %s" % [p, option_id])
	if option_id == "" or option_id == "bye":
		cancel_talk()
		return
	if option_id == "shop":
		var place := g.convo.counter
		cancel_talk()
		open_shop_list(place)
		return
	if option_id == "reading":
		cancel_talk()
		_reading_offer = true
		g.home_life.offer_reading()
		return
	if option_id == "errand":
		_say(p, g.quill.errand_line(p), "happy")
		return
	# A company favor's appointment kept: its scene, with its vignette.
	if option_id.begins_with("meet:"):
		var fav := option_id.substr(5)
		var pl := g.ledger.appointment(fav)
		var place := str(pl.get("place", ""))
		if not pl.is_empty():
			g.ledger.drop(pl)
		g.convo.end()
		g.slow.start(p, "spend", {"place": place, "favor": fav})
		_spend_beat(p)
		return
	if option_id == "report":
		var rs := g.convo.report_step(p)
		g.jobs.event("talk", {"person": p})
		var ex := g.talking._favor_exchange(str(rs.get("key", "")), int(rs.get("i", -1)), p) if not rs.is_empty() else {}
		_say(p, g.talking._fill(str(ex.get("text", content.text("dr_report_any")))) if not ex.is_empty() else content.text("dr_report_any"), "happy")
		return
	if option_id.begins_with("give:") or option_id.begins_with("claim:"):
		answer_talk(p, option_id)
		_say(p, _handed_line(p), "happy")
		return
	answer_talk(p, option_id)


## A topic picked on the notebook's Topics page ("Something else…"); none
## picked, back to the row.
func ask_from_notebook(p: String, topic: String) -> void:
	if g.convo.person != p:
		return
	if topic == "":
		show_row()
		return
	_say(p, g.talking.ask(p, topic))


## Their thanks for a favor's thing handed over.
func _handed_line(p: String) -> String:
	var k := "dr_handed_" + p
	return content.fill(content.text(k if content.has("text", k) else "dr_handed_any", {"name": g.shops.first_name(p)}).replace("{ranger}", g.meet._call(p)))


## Town Engine: the invite's day menu offers only days the plan can happen
## (the place open, the person free, no festival); if none of the next
## three work, the first day that does.
func invite_days(person: String, activity: String) -> Array:
	var act := activity.get_slice(":", 0) if activity.begins_with("park_trip:") else activity
	var ids := ["inv_today", "inv_tomorrow", "inv_day_after"]
	var out := []
	for i in 3:
		if g.ledger.why_not(person, act, g.clock.absolute_day() + i) == "":
			out.append({"id": str(i), "label": content.text(ids[i])})
	if out.is_empty():
		var nd := g.ledger.next_good_day(person, act, g.clock.absolute_day() + 3)
		if nd >= 0:
			out.append({"id": str(nd - g.clock.absolute_day()), "label": content.text("day_" + Town.DAYS[posmod(nd, 7)])})
	out.append({"id": "", "label": content.text("talk_bye")})
	return out


## The talk menu's own lines for favor things in the pack (stage 1).
func talk_options(person: String) -> Array:
	var out := favor_lines(person)
	out.append({"id": "chat", "label": content.text("talk_chat")})
	return out


## Favor things to hand over to someone: "Teo, I found your keys!"
func favor_lines(person: String) -> Array:
	var out := []
	if not content.has("townsfolk", person):
		return out
	var seen := {}
	for i in g.backpack.size():
		var item := g.backpack.item_at(i)
		if item == "" or seen.has(item):
			continue
		seen[item] = true
		# Anything an open favor asks of them, ordinary things too: Bev's
		# three stones never showed, and Give hides job things (#161).
		var want := g.jobs.wants(person, item)
		if not want.is_empty():
			out.append({"id": "give:" + item, "label": _favor_give_line(person, item)})
			continue
		var o := g.favors.owner_of(item)
		if not o.is_empty() and not bool(o.get("taken", true)) and str(o.get("owner", "")) == person:
			out.append({"id": "claim:" + item, "label": content.text("talk_yours", {"name": g.shops.first_name(person), "thing": _thing(item)})})
	return out


## Things in the pack someone could be given as a gift (Town Talk Spec): no
## tools, favor items or job items, and nothing once their gift limit is
## reached ([] then, so Give… leaves the row).
func gift_options(person: String) -> Array:
	var out := []
	if not content.has("townsfolk", person):
		return out
	# Town Talk: the bouquet is given through Give… like any gift (accepted
	# only at 8 hearts); it isn't a weekly gift, so it shows past the limit.
	if g.backpack.count("bouquet") > 0:
		out.append({"id": "bouquet", "label": content.item_name("bouquet")})
	var bday := g.town.is_birthday(person) and int(g.town.birthday_gift_year.get(person, 0)) != g.clock.year
	if g.town.gifts_left(person) <= 0 and not bday:
		return out
	var seen := {"bouquet": true}
	for i in g.backpack.size():
		var item := g.backpack.item_at(i)
		if item == "" or seen.has(item):
			continue
		seen[item] = true
		if str(content.row("items", item).get("kind", "")) in ["favor", "tool", "job"] or g.town.taste(person, item) == "no":
			continue
		if _job_item(item):
			continue
		out.append({"id": item, "label": content.item_name(item)})
	return out


## Whether some open job or favor wants this item from anyone (it is handed
## over only through the favor step in its owner's row).
func _job_item(item: String) -> bool:
	if not g.favors.owner_of(item).is_empty() or item in ["returned_book", "unread_book"]:
		return true
	for r: Dictionary in content.rows("townsfolk"):
		if not g.jobs.wants(str(r["id"]), item).is_empty():
			return true
	return false


## Someone's answer or reaction, shown in the talk box (no friendship for
## the talk itself).
func _say(person: String, text: String, mood: String = "neutral") -> void:
	g.speak({"person": person, "name": str(content.row("townsfolk", person)["name"]), "text": text, "hearts": g.town.hearts(person), "mood": mood})


func _thing(item: String) -> String:
	return content.text("fv_thing_" + item) if content.has("text", "fv_thing_" + item) else content.item_name(item).to_lower()


func _favor_give_line(person: String, item: String) -> String:
	var who := g.shops.first_name(person)
	if item == "parcel":
		return content.text("talk_give_parcel", {"name": who})
	if item in Favors.LOST_THINGS:
		return content.text("talk_found_yours", {"name": who, "thing": _thing(item)})
	return content.text("talk_give", {"name": who, "item": content.item_name(item).to_lower()})


## A choice made in the talk's small menu.
func answer_talk(person: String, option_id: String) -> void:
	g.log_event("answer", "%s: %s" % [person, option_id])
	if option_id == "" :
		return
	# A favor's question straight from the talk menu (tracker #112).
	if option_id.begins_with("fask:"):
		_say(person, g.talking.ask(person, option_id.substr(5)))
		return
	if option_id == "research":
		var ro := g.archive.options()
		if not g.archive.request.is_empty():
			_say(person, g.archive.collect() if g.archive.ready() else content.text("hs_research_waiting"))
			return
		if ro.is_empty():
			_say(person, content.text("hs_research_none"))
			return
		ro.append({"id": "", "label": content.text("talk_bye")})
		g.ask_choice("research", content.text("hs_research_title"), ro)
		return
	if option_id.begins_with("skillbook:"):
		_say(person, g.quill.give_skill_book(person, option_id.substr(10)), "happy")
		return
	if option_id == "give":
		# Town Talk Spec: "Give Rosa…", with "Never mind" highlighted, so
		# pressing on never gives.
		var opts := gift_options(person)
		opts.push_front({"id": "", "label": content.text("tt_never_mind"), "default": true})
		g.ask_choice("gift:" + person, content.text("tt_give_title", {"name": g.shops.first_name(person)}), opts)
		return
	if option_id.begins_with("give:"):
		var item := option_id.substr(5)
		var want := g.jobs.wants(person, item)
		if not want.is_empty():
			_hand_over(person, item, want)
		return
	if option_id.begins_with("claim:"):
		var item := option_id.substr(6)
		if g.favors.claim(person, item) != "":
			var want := g.jobs.wants(person, item)
			if not want.is_empty():
				_hand_over(person, item, want)


## A first meeting with a townsperson, or the talk of someone who isn't one
## (Moose & Beaver's counter people and Gord have their own).
func _chat(person: String) -> void:
	# 0.10.28: the jobs catch up before the talk holds the world still.
	g.jobs.update()
	if MooseBeaver.is_staff(person):
		g.mb.talk(person)
		return
	if person == "gord":
		g.creatures.talk_gord()
		return
	# The grocery's clerk: one of her own lines, then Shop and Bye.
	if person == Shops.GROCER:
		var opts := []
		if g.town.is_open("grocery"):
			opts.append({"id": "shop", "label": content.text("ts_shop")})
		opts.append({"id": "", "label": content.text("dr_bye"), "default": true})
		g.convo.last_line = "\"" + grocer_line() + "\""
		g.ask_choice("grocer:" + person, g.shops.first_name(person), opts)
		return
	g.creatures.on_talk(person)
	g.year.on_talk(person)
	g.creatures.on_chat(person)
	var was_name: String = content.globals["ranger"]
	if g.ranger_name != "" and not g.meet.uses_first_name(person):
		content.globals["ranger"] = "Ranger"
	var townsfolk := content.has("townsfolk", person)
	var first := townsfolk and not g.town.met.has(person)
	var before := g.town.hearts(person) if townsfolk else 0
	var welcome := g.meet.intro_line(person)
	var talk := g.town.talk(person)
	talk["hearts_before"] = before
	if welcome != "":
		talk["text"] = welcome
	if first:
		# Town Talk Spec: who they are, and where you'll usually find them;
		# then their name for you and their welcome token (after_talk).
		g.meet.start_intro(person)
		g.weird.on_intro(person)
		for extra: String in [_find_me(person), g.boards._cubby_key_from(person)]:
			if extra != "":
				talk["text"] = str(talk.get("text", "")) + GameSession.PARA + extra
	content.globals["ranger"] = was_name
	_pending_reply = {}
	g.wellbeing.on_talk(person)
	g.jobs.event("talk", {"person": person})
	talk["person"] = person
	g.speak(talk)


## "You'll usually find Bev at Gifts & Notions." for someone who keeps a
## place in town; "" for the rest.
func _find_me(p: String) -> String:
	for r: Dictionary in content.rows("town_places"):
		var staff: Array = content.row("places", str(r["id"])).get("staff", []) if content.has("places", str(r["id"])) else []
		if (str(r.get("keeper", "")) == p or staff.has(p)) and r.has("name"):
			var n := str(r["name"])
			n = content.text(n) if content.has("text", n) else n
			if n.begins_with("The "):
				n = "the " + n.substr(4)
			return content.text("ts_find_me", {"name": g.shops.first_name(p), "place": n})
	return ""


## Townsfolk Talk Spec (0.10.36): a favor asked in person is their lead line
## in the box; the card shows over "I'll do it" / "Not now" (offer_favor).
func favor_card_lead(_id: String) -> String:
	return content.text("te_favor_lead")


## A thing someone would love that the ranger doesn't know yet, said as a
## tip; it is noted as known. "" when there is none.
func _gift_tip(person: String) -> String:
	if not content.has("townsfolk", person):
		return ""
	var known: Dictionary = g.town.gifts_known.get(person, {})
	for item: String in g.town.taste_list(person, "love"):
		if not known.has(item) and content.has("items", item):
			known[item] = "love"
			g.town.gifts_known[person] = known
			return content.text("wb_tip_love", {"name": g.shops.first_name(person), "item": content.item_name(item).to_lower()})
	return ""


## After someone's line is read: the next beat of a first meeting, a chat's
## two-answer reply, a favor card, or the row.
func after_talk() -> void:
	if not _spend_choice.is_empty():
		var c := _spend_choice
		_spend_choice = {}
		var beat := int(g.slow.scene.get("beat", 0)) if not g.slow.scene.is_empty() else 0
		g.ask_choice("spend:" + _spend_person, str(c["title"]), g.convo.spend_options(_spend_person, beat))
		return
	var step := g.meet.next_intro()
	if step.is_empty() and g.meet.welcome_due != "":
		var wp := g.meet.welcome_due
		var w := g.meet.finish_meeting(wp)
		if w != "":
			_say(wp, w, "happy")
			return
	if not step.is_empty():
		var so: Array = step["options"]
		if not so.is_empty():
			(so[0] as Dictionary)["default"] = true
		g.ask_choice(str(step["kind"]), str(step["title"]), so)
		return
	if not _pending_reply.is_empty():
		var r := _pending_reply
		var p := str(r.get("speaker", ""))
		g.ask_choice("reply:" + p, str(content.row("townsfolk", p)["name"]), Convo.reply_options(r["replies"]))
		return
	if favor_offer != "":
		offer_favor()
		return
	if g.home_life.offer_reading():
		return
	if g.convo.active():
		show_row()


## Town Talk Spec: the first time a "!" is on screen outside a talk, the
## tip, once per save.
func sign_seen() -> void:
	if g.talking.flags.has("tip_tt") or g.convo.active() or g.meet.ui_busy:
		return
	g.talking.flags["tip_tt"] = true
	g.tell(content.text("tt_tip"))


## F: wave. A townsperson answers in a balloon and waits (or, due at work,
## keeps walking); park visitors wave back.
func wave() -> void:
	g.raised_hand()
	var said := g.meet.wave()
	# Dialog Rework: a townsperson's answer floats over their head.
	if g.meet.last_waver != "":
		g.convo.balloon(g.meet.last_waver, said)
		g.meet.last_waver = ""
		return
	if said != "":
		g.tell(said)


## A gift from the talk menu's Give…: as C with it held would.
## How the ranger's messages name a townsperson: their row's "called" if it
## has one (the mayor), else their first name.
func town_called(person: String) -> String:
	var r: Dictionary = content.row("townsfolk", person)
	return str(r.get("called", str(r["name"]).get_slice(" ", 0)))


func give_gift(person: String, item: String) -> void:
	if item == "bouquet":
		_give_bouquet(person)
		return
	var res := g.town.give(person, item)
	var who := town_called(person)
	if not res["ok"]:
		if res["reason"] in ["no", "limit"]:
			g.tell(content.text("town_gift_" + str(res["reason"]), {"name": who}))
		return
	g.wellbeing.on_contact(person)
	g.pastimes.moment("gift", {"friend": g.shops.first_name(person)})
	var key := "town_gift_birthday" if bool(res.get("birthday", false)) else "town_gift_" + str(res["taste"])
	_say(person, content.text(key, {"name": who, "item": content.item_name(item).to_lower()}), "happy")


## A favor finished: the town hears; if it finished away from the person,
## they'll want to say thank you.
func _on_favor_done(key: String) -> void:
	if not g.jobs.known.has(key) or str(g.jobs.def(key)["type"]) != "townsfolk":
		return
	g.favors.forget_lost(key)
	var p := g.favors.person_of(key)
	if p == "":
		return
	g.talking.on_event("favor_done:" + p)
	g.weird.on_favor_done(str(g.jobs.known[key]["id"]))
	var steps: Array = g.jobs.def(key)["steps"]
	# Tracker #153: Spend time and a trip end in their company, so no thanks
	# left waiting for later.
	if not steps.is_empty() and not str(steps[-1]["kind"]) in ["give_to", "talk_to", "spend", "trip"]:
		g.ledger.thanks_due[p] = true


## The next beat of a Spend time, as a small choice.
func _spend_beat(person: String) -> void:
	var b := g.slow.beat()
	if b.is_empty():
		return
	# What they say shows in the talk box; the four ways to answer follow
	# once it's read.
	_spend_choice = b
	_spend_person = person
	var lead := _spend_lead
	_spend_lead = ""
	_say(person, (lead + "\n\n" if lead != "" else "") + str(b["line"]), "happy")


## The post office counter: send a postcard.
func send_postcard() -> void:
	var cards := g.slow.cards_held()
	if cards.is_empty():
		g.tell(content.text("pc_none"))
		return
	cards.append({"id": "", "label": content.text("talk_bye")})
	g.ask_choice("pc_card", content.text("pc_choose"), cards)


## Whether the ranger heard today's forecast.
func forecast_heard_today() -> bool:
	return g.hands.radio_day == g.clock.absolute_day()


## After someone's line is read: the favor they ask, as a yes or no.
func offer_favor() -> void:
	if favor_offer == "":
		return
	var id := favor_offer
	favor_offer = ""
	var r := content.row("town_favors", id)
	# Dialog Rework: asked in person, the answer fills the row. Townsfolk
	# Talk Spec (0.10.36): the favor card shows over it, whole.
	if g.convo.active():
		g.convo.last_line = g.favors.card_text({"id": id})
		g.ask_choice("favask:%s:%s" % [g.convo.person, id], str(content.row("townsfolk", g.convo.person)["name"]), [
			{"id": "yes", "label": content.text("dr_favor_yes"), "default": true}, {"id": "no", "label": content.text("dr_favor_no")}])
		return
	g.pending_confirm = "favor:" + id
	g.ask_confirm(g.pending_confirm, content.text("fv_ask", {"name": g.shops.first_name(str(r["from"])), "name_job": content.text(str(r["name"])), "note": content.text(str(r["note"]))}))


## X near a lost thing lying in the park: picked up like a rock.
func pick_lost_near() -> bool:
	var reach := tuning.num("world.interact_reach_tiles") + 0.5
	for e: Dictionary in g.favors.lying():
		var t: Vector2i = e["tile"]
		if g.outdoor_pos.distance_to(Vector2(t) + Vector2(0.5, 0.5)) <= reach:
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
	if g.in_town_room():
		return g.shops.person_near(g.town_inside, g.interior_pos, tuning.num("town.room_talk_reach_tiles"))
	if not g.in_town:
		return ""
	return g.town.person_near(g.town_pos, tuning.num("town.talk_reach_tiles"))


## Hands a favor's things to the person who asked: not a gift, and not
## counted against the week's gifts. Something only shown is handed back.
func _hand_over(person: String, item: String, want: Dictionary) -> void:
	var n := mini(g.backpack.count(item), int(want["left"]))
	if n <= 0:
		return
	var keep := bool(want["keep"])
	# Only what the step really counts for leaves the pack: the count is
	# checked first, and if it doesn't move the things come back.
	var key := str(want["key"])
	var was := int((g.jobs.known[key]["counts"] as Dictionary).get(str(want["i"]), 0))
	if not keep:
		g.backpack.remove(item, n)
	g.town.met[person] = true
	# Town Talk Spec: a hand-over gives friendship only through the favor's
	# reward (no talk points here any more); the day's chat stays theirs.
	g.jobs.event("give_to", {"person": person, "item": item, "n": n})
	if g.jobs.known.has(key) and int((g.jobs.known[key]["counts"] as Dictionary).get(str(want["i"]), 0)) == was and not g.jobs.is_done(key):
		if not keep:
			g.backpack.add(item, n)
		g.tell(g.boards._not_for_you(person, item))
		return
	var who := g.shops.first_name(person)
	var name := content.item_name(item).to_lower()
	if keep:
		g.tell(content.text("fv_shown", {"name": who, "item": name}))
	elif int(want["left"]) > n:
		g.tell(content.text("fv_handed_n", {"name": who, "n": n, "item": name, "have": n, "want": int(want["left"])}))
	else:
		g.tell(content.text("fv_handed", {"name": who, "item": name}))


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
	# Phase 7c: something left on a friend's step.
	if item != "" and person == "" and not g.in_town_room():
		var door := g.town.door_at(g.town_pos, tuning.num("town.talk_reach_tiles") + 0.5)
		if door != "":
			var left := g.people.leave_gift(door, item)
			if left != "":
				g.tell(left)
				return
	# Town Talk Spec: C on a townsperson does exactly what X does.
	if person != "" and content.has("townsfolk", person):
		_talk_to(person)
		return
	if person == "" or item == "":
		return
	_give_to(person, item)


## A gift's outcome: in the box (a right-click), else as a message.
func _gift_said(person: String, key: String, args: Dictionary, mood: String = "happy") -> void:
	if _gift_in_box and content.has("townsfolk", person):
		var dk := key.replace("town_gift_", "dr_gift_")
		var pk := dk + "_" + person
		var k := pk if content.has("text", pk) else (dk if content.has("text", dk) else key)
		_say(person, content.fill(content.text(k, args).replace("{ranger}", g.meet._call(person))), mood)
	else:
		g.tell(content.text(key, args))


## Gives something held to someone: a favor's thing, a bouquet, a book lent,
## or a gift.
## The bouquet (Phase 4b, romance): accepted only at 8 hearts. Reached from
## Give… (Town Talk) and from the held-item path.
func _give_bouquet(person: String) -> void:
	var key := g.life.give_bouquet(person)
	# Hester and Books: after the longest night, Hester doesn't deflect.
	if key == "romance_accept" and person == "hester" and g.life.flags.has("hester_ready"):
		key = "hq_bouquet_ready"
	if key != "":
		g.tell(content.text(key, {"name": g.shops.first_name(person)}))


func _give_to(person: String, item: String) -> void:
	if person == "gord":
		if content.has("foods", item):
			g.creatures.feed("gord", item)
		return
	# The bouquet (Phase 4b, romance).
	if item == "bouquet":
		_give_bouquet(person)
		return
	# Phase 7b: a book is lent, not given.
	if str(content.row("items", item).get("kind", "")) == "book" and content.has("townsfolk", person):
		var said := g.pastimes.lend(person, item)
		if said != "":
			g.tell(said)
		return
	var want := g.jobs.wants(person, item)
	# Something a favor pinned on the board asks of this person: take the
	# favor on and hand it over, rather than it going as a gift (tracker #60).
	if want.is_empty() and g.favors.take_for(person, item) != "":
		want = g.jobs.wants(person, item)
	if want.is_empty() and g.favors.claim(person, item) != "":
		want = g.jobs.wants(person, item)
	if not want.is_empty():
		_hand_over(person, item, want)
		return
	# A favor item is never an ordinary gift: it's kept, and they say why
	# (Talking and Favors spec: nothing is taken for nothing).
	if str(content.row("items", item).get("kind", "")) == "favor":
		g.tell(g.boards._not_for_you(person, item))
		return
	var res := g.town.give(person, item)
	if bool(res.get("ok", false)):
		g.wellbeing.on_contact(person)
		g.pastimes.moment("gift", {"friend": g.shops.first_name(person)})
	var who := town_called(person)
	if not res["ok"]:
		if res["reason"] in ["no", "limit"]:
			_gift_said(person, "town_gift_" + str(res["reason"]), {"name": who}, "neutral")
		return
	var key := "town_gift_birthday" if bool(res.get("birthday", false)) else "town_gift_" + str(res["taste"])
	_gift_said(person, key, {"name": who, "item": content.item_name(item).to_lower()}, "happy" if str(res["taste"]) in ["love", "like"] or bool(res.get("birthday", false)) else "neutral")


## Esme's reading is no longer on offer (the talk ended).
func drop_reading_offer() -> void:
	_reading_offer = false


# --- answers to what the game asks (O3c piece c2, from GameSession) --------



func _ch_favask(q: Dictionary, o: String) -> void:
	var p := str(q["arg"]).get_slice(":", 0)
	var id := str(q["arg"]).get_slice(":", 1)
	if o == "":
		cancel_talk()
		return
	var said := g.favors.answer(id, o == "yes")
	if o == "yes":
		g.tell(content.text("dr_favor_taken"))
	_say(p, said.get_slice("\"", 1) if said.contains("\"") else said, "happy" if o == "yes" else "neutral")


func _ch_spend(q: Dictionary, o: String) -> void:
	var p: String = q["arg"]
	var end := g.slow.respond(o) if o != "" else g.slow.skip()
	if end == "":
		_spend_beat(p)
	else:
		# A finished Spend time ends the conversation.
		g.convo.end()
		_say(p, end, "happy")


func _ch_pc_card(_q: Dictionary, o: String) -> void:
	if o == "":
		return
	var opts := []
	for id: String in g.town.met:
		if content.has("townsfolk", id):
			opts.append({"id": id, "label": g.shops.first_name(id)})
	opts.append({"id": "", "label": content.text("talk_bye")})
	g.ask_choice("pc_to:" + o, content.text("pc_to"), opts)


func _ch_research(_q: Dictionary, o: String) -> void:
	if o == "" and g.convo.active():
		cancel_talk()
	if o != "":
		_say("agnes", g.archive.ask(o))


func _ch_gift(q: Dictionary, o: String) -> void:
	if o != "":
		give_gift(q["arg"], o)
	elif g.convo.active():
		show_row()


func _ch_intro_name(q: Dictionary, o: String) -> void:
	if o == "":
		cancel_talk()
		return
	g.meet.answer_name(q["arg"], o)
	after_talk()


func _ch_reply(q: Dictionary, o: String) -> void:
	var p := str(q["arg"]).get_slice(":", 0)
	var r: Dictionary = _pending_reply
	_pending_reply = {}
	if o == "":
		cancel_talk()
		return
	for a: Dictionary in r.get("replies", []):
		if str(a["label"]) == o:
			if a.has("sets"):
				g.quill.on_reply_set(p, str(a["sets"]))
			_say(p, "\"" + str(a["answer"]) + "\"")


func _ch_grocer(_q: Dictionary, o: String) -> void:
	g.convo.last_line = ""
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
			_talk_to(who, true)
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
		"postcard":
			send_postcard()
			return "close"
		"skillbooks":
			_say("hester", g.quill.skill_pointer())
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
		if g.town_inside == Archive.PLACE:
			g.archive.on_read()
	return "close"


# --- answers to what the game asks (O3c piece c2, from GameSession) --------

var _pending_reply: Dictionary = {}  # a chat line's quick reply, offered once it's read


## The answers this owner gives to what the game asks (O3c piece c2: each
## owner registers its own; GameSession only asks each to).
func register_answers() -> void:
	var c := g.choices
	var l := g.lists
	var wallet := func() -> String: return "  ·  %dg" % g.park.money.wallet
	c.add("row", "convo", func(q: Dictionary, o: String) -> void: answer_row(q["arg"], o))
	c.add("favask", "favors", _ch_favask)
	c.add("talk", "talking", func(q: Dictionary, o: String) -> void: answer_talk(q["arg"], o))
	c.add("spend", "slow", _ch_spend)
	c.add("pc_card", "slow", _ch_pc_card)
	c.add("pc_to", "slow", func(q: Dictionary, o: String) -> void:
		if o != "":
			g.tell(g.slow.post(q["arg"], o)))
	c.add("callin", "slow", func(_q: Dictionary, o: String) -> void:
		if o != "":
			g.tell(g.slow.call_in(o)))
	c.add("research", "archive", _ch_research)
	c.add("oldmaps", "archive", func(_q: Dictionary, o: String) -> void:
		if o.begins_with("oldmap:"):
			g.tell(g.archive.study(o.substr(7))))
	c.add("gift", "town", _ch_gift)
	c.add("intro_name", "meet", _ch_intro_name)
	c.add("reply", "quill", _ch_reply)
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
