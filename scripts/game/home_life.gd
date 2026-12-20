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
	g.structures.changed.emit(Home.STATION)


## The Home of the room the ranger is in: the station's, or a shelter's (6c).
func home_here() -> Home:
	return g.shelter_homes.get(g.location, g.home)


func _shelter_homes_dict() -> Dictionary:
	var out := {}
	for sh: String in g.shelter_homes:
		out[sh] = (g.shelter_homes[sh] as Home).to_dict()
	return out


## C in the station (or a shelter, 6c) with furniture held, or an empty hand.
func decorate(item: String) -> void:
	var args := {"what": content.text("home_way_door")}
	var h := home_here()
	var room := h.room_id
	if not h.carrying.is_empty() or item == "" or not content.has("furniture", item):
		var r0 := h.use_empty_hand()
		g.structures.changed.emit(room)
		if r0 != "" and r0 != "picked" and r0 != "lifted":
			g.tell(content.text(r0, args))
		return
	var why := h.place_held(item)
	g.structures.changed.emit(room)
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
	if not g.visit._reading_offer:
		return false
	g.visit.drop_reading_offer()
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
	var spot := g.festivals.spot_here(g.town_pos)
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
