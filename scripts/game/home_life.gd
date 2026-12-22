class_name HomeLife
extends RefCounted
## Phase 4b's life there (O3c piece c1, from GameSession): homes, decorating,
## the garden, readings, festivals.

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


## After the station's upgrades change: the second room's extra footprint is
## solid outside, and the room is rebuilt.
func _after_home() -> void:
	var p: Dictionary = world.structure_placement(Home.STATION)
	var w := int(p["size"][0])
	var most := int(g.home.upgrade("second_room").get("outside_width", 4))
	for x in range(w, w + most):
		for y in int(p["size"][1]):
			world.set_blocked(Vector2i(int(p["pos"][0]) + x, int(p["pos"][1]) + y), x < w + g.home.extra_width())
	# The living wing on the station's left (0.9.3) is always there.
	var wing := int(content.row("structures", Home.STATION).get("wing_tiles", 0))
	for x in range(-wing, 0):
		for y in int(p["size"][1]):
			world.set_blocked(Vector2i(int(p["pos"][0]) + x, int(p["pos"][1]) + y), true)
	g.structures.mark_changed(Home.STATION)


## The Home of the room the ranger is in: the station's, or a shelter's (6c).
func home_here() -> Home:
	return g.shelter_homes.get(g.place.building(), g.home)


## The ranger left a building: what they were carrying round a home of theirs
## is put down where it was.
func on_left(map: String) -> void:
	if map == Home.STATION or g.shelter_homes.has(map):
		(g.shelter_homes.get(map, g.home) as Home).drop_carrying()


func to_dict() -> Dictionary:
	var out := {}
	for sh: String in g.shelter_homes:
		out[sh] = (g.shelter_homes[sh] as Home).to_dict()
	return {"shelters": out}


func from_dict(d: Dictionary) -> void:
	for sh: String in g.shelter_homes:
		if sh in d["shelters"]:
			(g.shelter_homes[sh] as Home).from_dict(d["shelters"][sh])
		else:
			(g.shelter_homes[sh] as Home).new_game()   # a shelter added since


## C in the station (or a shelter, 6c) with furniture held, or an empty hand.
func decorate(item: String) -> void:
	var args := {"what": content.text("home_way_door")}
	var h := home_here()
	var room := h.room_id
	if not h.carrying.is_empty() or item == "" or not content.has("furniture", item):
		var r0 := h.use_empty_hand()
		g.structures.mark_changed(room)
		if r0 != "" and r0 != "picked" and r0 != "lifted":
			g.tell(content.text(r0, args))
		return
	var why := h.place_held(item)
	g.structures.mark_changed(room)
	if why != "":
		g.tell(content.text(why, args))
		return
	var key := "home_surface" if bool(content.row("furniture", item).get("surface", false)) else "home_placed"
	g.tell(content.text(key, {"item": content.item_name(item).to_lower()}))


## C on the garden plot with seeds, the watering can or the shovel.
func use_in_garden(item: String) -> void:
	var gt := g.garden.faced()
	var kind := str(content.row("items", item)["kind"])
	var res := ""
	if kind == "seed":
		res = g.garden.plant(gt, item)
	elif item == "watering_can":
		res = g.garden.water(gt)
		if res == "garden_watered":
			g.tool_hit(item, gt, "water")
	else:
		res = g.garden.dig(gt)
		if res == "garden_dug" or res == "garden_cleared":
			g.needs.spend(tuning.num("trail.energy"))
			g.tool_hit(item, gt, "dirt")
	if res == "":
		return
	var cid := g.garden.crop_for_seed(item)
	var season := content.text("season_" + str(g.garden.crop(cid)["season"])) if cid != "" else ""
	g.tell(content.text(res, {"item": content.item_name(item).to_lower(), "season": season}))


## After Esme's line at her open caravan: a reading, as a yes or no.
func offer_reading() -> bool:
	if not g.talking._reading_offer:
		return false
	g.talking.drop_reading_offer()
	if g.fortune.read_today():
		g.tell(g.fortune.line("already"))
		return false
	g.pending_confirm = "fortune"
	g.ask_confirm("fortune", g.fortune.line("offer"))
	return true


func read_fortune() -> void:
	g.weird.on_reading()
	var r := g.fortune.reading()
	if r.is_empty():
		g.tell(g.fortune.line("already" if g.fortune.read_today() else "shut"))
		return
	if bool(r.get("cant_afford", false)):
		g.tell(content.text("fortune_cant_afford"))
		return
	g.show_fortune(r)


## The Social page: a sweetheart's row asks about just being friends.
func ask_just_friends(person: String) -> void:
	if not g.life.dating.has(person):
		return
	g.pending_confirm = "friends:" + person
	g.ask_confirm(g.pending_confirm, content.text("romance_friends_ask", {"name": g.shops.first_name(person)}))


## X at the festival's spots: the activity, the stall or the supper table.
func _interact_festival() -> bool:
	var spot := g.festivals.spot_here(g.place.street_pos())
	match spot:
		"activity":
			var a := g.festivals.activity()
			if a.has("text"):
				g.show_note(str(a["text"]) + "\n\n" + g.festivals.whats_next())
			elif not a.is_empty():
				g.ask_choice(str(a["kind"]), str(a["title"]), a["options"])
			return true
		"stall":
			g.ask_list("fstall", content.text("fest_stall_title") + "  ·  %dg" % g.park.money.wallet, g.festivals.stall_options())
			return true
		"supper":
			g.show_note(g.festivals.supper())
			return true
		"apples":
			var ap := g.festivals.apples()
			if ap.has("text"):
				g.show_note(str(ap["text"]))
			else:
				g.ask_choice(str(ap["kind"]), str(ap["title"]), ap["options"])
			return true
	if spot.begins_with("sweets:"):
		g.tell(g.festivals.sweets(int(spot.get_slice(":", 1))))
		return true
	return false


## The festival's activity answered: the judges, the wish, the winner, the
## fire. A lantern's colour asks for the wish next.
func answer_festival(kind: String, option: String) -> void:
	var text := g.festivals.choose(kind, option)
	# Once the activity's done, say what's left to do (tracker #113).
	if text != "" and kind != "fest:colour" and kind != "fest:apples":
		text += "\n\n" + g.festivals.whats_next()
	if text != "":
		g.show_note(text)
	if kind == "fest:colour":
		var a := g.festivals.activity()
		if a.has("kind"):
			g.ask_choice(str(a["kind"]), str(a["title"]), a["options"])


# --- answers to what the game asks (O3c piece c2, from GameSession) --------

var _pastime_pick: String = ""


## C with a book: read that book, if it can be read here, for as long as
## chosen. Says why not otherwise.
func read_book_item(item: String) -> void:
	var id := g.pastimes.book_of_item(item)
	if id == "":
		return
	if g.pastimes.finished_books.has(id):
		g.tell(content.text("pt_book_finished_already", {"book": content.row("ranger_books", id)["title"]}))
		return
	g.pastimes.set_prefer_book(id)
	var why := g.pastimes.problem("read")
	if why != "":
		g.tell(content.text("pt_cant_read_here", {"why": content.text(why)}))
		return
	_pastime_pick = "read"
	g.ask_choice("pastime_len", content.text("pt_how_long", {"what": content.text("pt_read_book", {"book": content.row("ranger_books", id)["title"]})}), g.pastimes.length_options())


## Asks how long for one pastime (the gate campground's fire).
func request_pastime_id(id: String) -> void:
	if g.pastimes.is_active():
		return
	var why := g.pastimes.problem(id)
	if why != "":
		g.tell(content.text("msg_gc_sit_none") if id == "sit_gate_fire" else content.text("pt_cant_now"))
		return
	_pastime_pick = id
	g.ask_choice("pastime_len", content.text("pt_how_long", {"what": content.text("pt_" + id)}), g.pastimes.length_options())


## Phase 7b: T, pass some time quietly: what can be done here and now.
func request_pastime() -> void:
	if g.pastimes.is_active():
		return
	var opts := g.pastimes.options()
	if opts.is_empty() or not bool((opts[0] as Dictionary).get("enabled", true)):
		g.tell(content.text("pt_nothing_here"))
		return
	g.ask_choice("pastime", content.text("pt_title"), opts)


## Phase 7b: a job done: a short line in A full life, and a moment.
func _on_job_done_7b(key: String) -> void:
	g.pastimes.moment("job", {"job": str(g.jobs.def(key).get("name", ""))})
	var l := g.wellbeing.completion_line()
	if l != "" and g.wellbeing.is_full() and g.park.visitors_in_park() > 0 and randf() < tuning.num("people.meaning_chance"):
		l = g.wellbeing.pick("completion_meaning", "any")
	if l != "":
		g.tell(l)


## Phase 7b: cooking at a fire: a little time in A full life, the cooking
## hobby, and a moment for the journal.
func _cooked_7b(r: Dictionary) -> void:
	var item := str(r["result"]["item"])
	if not content.has("foods", item):
		return
	if g.wellbeing.is_full():
		g.pass_minutes(tuning.integer("pastimes.cook_meal_minutes" if bool(content.row("foods", item).get("meal", false)) else "pastimes.cook_minutes"))
	g.pastimes.moment("meal_made", {"meal": content.item_name(item).to_lower()})
	var h := g.pastimes.try_hobby("cooking")
	if h != "":
		g.tell.call_deferred(h)


func _cf_friends(q: Dictionary, yes: bool) -> void:
	if yes and g.life.end_dating(q["arg"]):
		g.tell(content.text("romance_friends", {"name": g.shops.first_name(q["arg"])}))


func _ch_pastime(_q: Dictionary, o: String) -> void:
	_pastime_pick = o
	if o != "":
		g.ask_choice("pastime_len", content.text("pt_how_long", {"what": content.text("pt_" + o)}), g.pastimes.length_options())


func _ch_pastime_len(_q: Dictionary, o: String) -> void:
	if o != "" and _pastime_pick != "":
		if not g.pastimes.begin(_pastime_pick, g.pastimes.minutes_for(o)):
			g.tell(content.text("pt_cant_now"))
	_pastime_pick = ""


func _ls_fstall(_q: Dictionary, o: String) -> String:
	if o == "back":
		return "close"
	g.festivals.buy(o.get_slice(":", 1))
	return ""


func _ls_home(_q: Dictionary, o: String) -> String:
	if o == "back":
		return "shop:carpentry"
	var up := o.get_slice(":", 1)
	var why := g.home.order(up)
	if why == "home_cant_afford":
		g.tell(g.home.order_problem_text(up))
	elif why != "":
		g.tell(content.text(why))
	else:
		g.tell(content.text("home_ordered", {"name": content.text("home_" + up)}))
		g.structures.mark_changed(Home.STATION)
	return ""


func _ls_yr_stall(_q: Dictionary, o: String) -> String:
	if o == "back":
		return "close"
	g.year.stall_sell(o)
	return "yr_stall"


## The answers this owner gives to what the game asks (O3c piece c2: each
## owner registers its own; GameSession only asks each to).
func register_answers() -> void:
	var cf := g.confirms
	var c := g.choices
	var l := g.lists
	var wallet := func() -> String: return "  ·  %dg" % g.park.money.wallet
	cf.add("yr_answer", "year", func(_q: Dictionary, yes: bool) -> void: g.year.answer_light(yes))
	cf.add("fest_leave", "festivals", func(_q: Dictionary, yes: bool) -> void:
		if yes:
			g.festivals.leave()
		else:
			g.festivals.stay())
	cf.add("fortune", "fortune", func(_q: Dictionary, yes: bool) -> void:
		if yes:
			read_fortune())
	cf.add("friends", "life", _cf_friends)
	c.add("fest", "festivals", func(q: Dictionary, o: String) -> void:
		if o != "":
			answer_festival(q["kind"], o))
	c.add("pet", "pet", func(_q: Dictionary, o: String) -> void:
		if o != "":
			g.pet.choose(o))
	c.add("pastime", "pastimes", _ch_pastime)
	c.add("pastime_len", "pastimes", _ch_pastime_len)
	l.add("fstall", "festivals", _ls_fstall, func(_q: Dictionary) -> Array: return g.festivals.stall_options(),
		func(_q: Dictionary) -> String: return content.text("fest_stall_title") + wallet.call())
	l.add("home", "home", _ls_home, func(_q: Dictionary) -> Array: return g.home.order_options(),
		func(_q: Dictionary) -> String: return content.text("home_menu") + wallet.call())
	l.add("yr_stall", "year", _ls_yr_stall, func(_q: Dictionary) -> Array: return g.year.stall_options(),
		func(_q: Dictionary) -> String: return content.text("town_saturday_title") + wallet.call())


# --- a day off and the work's time, Phase 7 (O3c piece c2, from GameSession) ---



func _say_turn_back() -> void:
	var tb := g.wellbeing.turn_back_line()
	if tb != "":
		g.tell(tb)


## Phase 7: work out in the park on a day off is turned down with a line.
## True when it is.
func _day_off_refuses() -> bool:
	var r := g.wellbeing.work_refusal()
	if r == "":
		return false
	g.tell(r)
	return true


## A piece of work's time: Phase 7's Mind and fresh focus (A full life only).
func work_minutes(minutes: int) -> void:
	g.pass_minutes(g.wellbeing.work_minutes(minutes))
