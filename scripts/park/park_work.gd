class_name ParkWork
extends RefCounted
## The ranger's work on the park (O3c piece c1, from GameSession): litter,
## cans, bathrooms, fire rings, placing and building park things, the catalog
## and the staff board. The park itself runs in Park.

var _s: WeakRef
## The game, held weakly as Park and Vehicles hold it, so it can be freed.
var g: GameSession:
	get:
		return null if _s == null else _s.get_ref()
var content: ContentDB
var tuning: Tuning
var world: WorldData
var box_offer: bool = false          # pinning cards is offered once the box's note closes


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	world = session.world


## Whether a building's bed and chest are a renter's tonight.
func bed_taken(structure_id: String) -> bool:
	return structure_id == "test_cabin" and g.park.cabin_booked()


func _dist_to_rect(r: Rect2i) -> float:
	var rf := Rect2(Vector2(r.position), Vector2(r.size))
	var closest := Vector2(clampf(g.place.park_pos().x, rf.position.x, rf.end.x), clampf(g.place.park_pos().y, rf.position.y, rf.end.y))
	return closest.distance_to(g.place.park_pos())


## The pad in reach that the ranger can see: a stake, a kit or a facility.
func pad_in_reach(reach: float) -> String:
	if g.place.in_building():
		return ""
	var best := ""
	var best_d := reach
	for r: Dictionary in g.park.pad_rows():
		var id: String = r["id"]
		if not g.park.pad_shown(id) and not g.park.built(id):
			continue
		var d := _dist_to_rect(g.park.pad_rect(id))
		if r["facility"] == "tower_lookout":
			d = g.place.park_pos().distance_to(g.door_front(r["site"] if not content.has("sites", r["site"]) else content.row("sites", r["site"])["structure"]))
		if d <= best_d:
			best_d = d
			best = id
	return best


func thing_in_reach() -> Vector2i:
	if g.place.in_building():
		return Vector2i(-1, -1)
	var front := g.place.park_tile() + g.facing_vector()
	if g.park.things.has(front):
		return front
	var best := Vector2i(-1, -1)
	var best_d := tuning.num("world.interact_reach_tiles")
	for t: Vector2i in g.park.things:
		var d := g.place.park_pos().distance_to(Vector2(t) + Vector2(0.5, 0.5))
		if d <= best_d:
			best_d = d
			best = t
	return best


## Something small X would pick up or open here: litter, a stone pile,
## forage (tracker #160: these come before an idle badger stone).
func pickup_in_reach() -> bool:
	return litter_in_reach().x >= 0 or g.ground.pile_in_reach().x >= 0 or g.forage.forage_in_reach().x >= 0 or g.forage.object_forage_in_reach().x >= 0


func litter_in_reach() -> Vector2i:
	if g.place.in_building():
		return Vector2i(-1, -1)
	var best := Vector2i(-1, -1)
	var best_d := tuning.num("upkeep.litter_reach_tiles")
	var c := g.place.park_tile()
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var t := c + Vector2i(dx, dy)
			if not g.park.litter.has(t):
				continue
			var d := g.place.park_pos().distance_to(Vector2(t) + Vector2(0.5, 0.5))
			if d <= best_d:
				best_d = d
				best = t
	return best


func fire_ring_in_reach() -> Vector2i:
	var t := thing_in_reach()
	if t.x >= 0 and g.park.things[t]["id"] == "fire_ring":
		return t
	return Vector2i(-1, -1)


func rent_sign_tile() -> Vector2i:
	var r := content.row("sites", "old_cabin")
	return Vector2i(int(r["rent_sign"][0]), int(r["rent_sign"][1]))


## X near something of the park's. Returns true if it did something.
func _park_interact() -> bool:
	var reach := tuning.num("world.interact_reach_tiles")
	# A lost party first: they are what matters most.
	var lp := g.park.lost_party()
	if not lp.is_empty() and g.place.park_pos().distance_to(lp["pos"]) <= tuning.num("visitors.lost_find_reach_tiles"):
		g.jobs.event("talk", {"party": "lost"})
		var tip := g.park.find_lost()
		g.skills.act("find_lost_party")
		g.talking.on_event("lost_found")
		g.talking.set_flag("lost_found")
		g.tell(content.text("msg_found_party", {"n": tip}))
		return true
	var bi := g.park.badger_near(g.place.park_pos(), tuning.num("badgers.reach_tiles"))
	if bi >= 0:
		shoo_badger(bi)
		return true
	# The scouts' troop leader, for their litter badge.
	if g.jobs.is_active("scouts_badge"):
		for p: Dictionary in g.park.parties:
			if str(p["kind"]) == "scout_troop" and g.place.park_pos().distance_to(p["pos"]) <= tuning.num("visitors.lost_find_reach_tiles"):
				g.jobs.event("talk", {"party": "scout_troop"})
				g.tell(content.text("jt_talk_scouts"))
				return true
	var lt := litter_in_reach()
	if lt.x >= 0:
		pick_litter(lt)
		return true
	# Gate Campground: its fire, woodpile, board and pump.
	if g.gate_camp.interact():
		return true
	var th := thing_in_reach()
	if th.x >= 0:
		var id: String = g.park.things[th]["id"]
		if id == "trash_can":
			empty_can(th)
		elif id == "fire_ring":
			if int(g.park.things[th]["lit"]) <= 0:
				light_fire_ring(th)
		elif id == "bench":
			pass
		elif id == "free_library":
			g.tell(g.pastimes.use_library())
		return true
	if g.structures.is_open("test_cabin") and g.place.park_pos().distance_to(Vector2(rent_sign_tile()) + Vector2(0.5, 0.5)) <= reach:
		g.pending_confirm = "rent_sign"
		g.ask_confirm("rent_sign", content.text("msg_rent_sign", {"mode": content.text("rent_for_rent" if g.park.rent_mode == "rent" else "rent_ranger_only")}))
		return true
	var pad := pad_in_reach(reach)
	if pad != "":
		var fac: String = g.park.pad_row(pad)["facility"]
		var name := content.text(g.park.fac_row(pad)["name"]).to_lower()
		match g.park.pad_state(pad):
			"":
				g.tell(content.text("msg_pad_here", {"name": name}))
			"ordered":
				g.tell(content.text("msg_pad_ordered", {"name": name}))
			"kit", "building":
				g.tell(content.text("msg_build_progress", {"name": name, "done": int(g.park.pads[pad]["done"]), "total": int(g.park.fac_row(pad)["actions"])}))
			"built":
				if fac == "kiosk":
					open_gift_shelf()
				elif fac == "suggestion_box":
					read_box()
				elif fac == "bathroom":
					clean_bathroom(pad)
				else:
					g.tell(content.text(g.park.fac_row(pad)["name"]))
		return true
	return false


func open_gift_shelf() -> void:
	if g.park.gift_shelf.size() > 0 and not g.crafting.ideas_had.has("gift_shelf"):
		var empty := true
		for i in g.park.gift_shelf.size():
			if g.park.gift_shelf.item_at(i) != "":
				empty = false
		if empty:
			g.crafting.have_idea("gift_shelf")
			g.tell(content.text("msg_gift_ideas"))
	g.open_storage(content.text("ui_gift_shelf"), g.park.gift_shelf)
	g.tell(content.text("msg_gift_shelf_how"))


func read_box() -> String:
	var got := g.park.read_cards()
	if got.is_empty():
		g.tell(content.text("msg_box_empty") + " " + content.text("msg_box_how"))
		return ""
	var texts: PackedStringArray = []
	for c: Dictionary in got:
		texts.append(str(c["text"]))
	var text := "\n\n".join(texts)
	box_offer = got.any(func(c: Dictionary) -> bool: return bool(c["asks"]) and not g.jobs.card_template(c).is_empty())
	g.show_note(text)
	return text


## After reading the box: offers to pin cards that ask for something.
func offer_pins() -> bool:
	box_offer = false
	var opts := []
	var offered := 0
	for i in range(g.park.cards.size() - 1, -1, -1):
		var c: Dictionary = g.park.cards[i]
		if bool(c["asks"]) and not bool(c.get("taken", false)) and bool(c["read"]) and not g.jobs.card_template(c).is_empty() and offered < tuning.integer("jobs.cards_offer_most"):
			opts.append({"id": str(i), "label": content.text("ui_box_pin", {"text": c["text"]})})
			offered += 1
	if opts.is_empty():
		return false
	g.pending_confirm = "pin_card"
	g.ask_choice("pin_card", content.text("ui_box_pin_title"), opts)
	return true


func clean_bathroom(pad: String) -> void:
	var bi := -1
	for i in g.park.badgers.size():
		if str(g.park.badgers[i].get("nap", "")) == pad and int(g.park.badgers[i]["away_until"]) <= g.clock.absolute_day():
			bi = i
	if bi >= 0:
		g.tell(content.text("msg_bathroom_badger"))
		shoo_badger(bi)
		return
	g.park.clean_bathroom(pad)
	g.jobs.event("clean", {"pad": pad})
	g.needs.spend(tuning.num("upkeep.clean_energy"))
	g.tell(content.text("msg_bathroom_cleaned"))
	g.home_life.work_minutes(tuning.integer("upkeep.clean_minutes"))
	g.rest._check_collapse()


func empty_can(t: Vector2i) -> void:
	if int(g.park.things[t]["trash"]) <= 0 and not bool(g.park.things[t]["tipped"]):
		g.tell(content.text("msg_can_empty"))
		return
	g.park.empty_can(t)
	g.jobs.event("empty", {"place": g.park.place_of(Vector2(t))})
	g.needs.spend(tuning.num("upkeep.empty_energy"))
	g.tell(content.text("msg_can_emptied"))
	g.home_life.work_minutes(tuning.integer("upkeep.empty_minutes"))
	g.rest._check_collapse()


func pick_litter(t: Vector2i) -> void:
	var found := g.park.pick_litter(t)
	g.sites._note_litter_picked()
	g.jobs.event("pick_up", {"pos": Vector2(t) + Vector2(0.5, 0.5)})
	g.needs.spend(tuning.num("upkeep.litter_energy"))
	if found != "":
		g.tell(content.text("msg_belonging", {"thing": found}))
	else:
		g.tell(content.text("msg_litter_picked"))
	g.rest._check_collapse()


func shoo_badger(i: int) -> void:
	var b: Dictionary = g.park.badgers[i]
	if not g.park.met_badger:
		g.park.badger_met()
		g.park.add_note(content.text("note_first_badger", {"place": g.park.place_name(b["place"])}), "badger")
		g.tell(content.text("msg_badger_first"))
	g.park.shoo(i)
	g.jobs.event("shoo", {"place": str(b["place"])})
	g.needs.spend(tuning.num("badgers.shoo_energy"))
	if g.park.met_badger:
		g.tell(content.text("msg_badger_shooed"))
	g.home_life.work_minutes(tuning.integer("badgers.shoo_minutes"))
	g.rest._check_collapse()


func light_fire_ring(t: Vector2i) -> bool:
	if not g.backpack.remove("firewood", 1):
		g.tell(content.text("msg_fire_ring_cold"))
		return false
	g.park.feed_fire_ring(t, g.camping.fire_minutes_per_firewood())
	g.park.mark_changed()
	g.tell(content.text("msg_fire_ring_lit"))
	return true


## Puts down the held bench, trash can, picnic table or fire ring in front.
func place_park_thing() -> bool:
	if g.place.in_building():
		return false
	var item := g.selected_item()
	var id := g.park.thing_for_item(item)
	var t := Vector2i(-1, -1)
	var why := ""
	for c: Vector2i in g.signs.place_tiles():
		var w := "msg_place_bad_spot" if not g.camping.camp.is_empty() and (g.camping.camp["bed"] == c or g.camping.camp["fire"] == c) else g.park.place_problem(c)
		if w == "":
			t = c
			break
		if why == "":
			why = w
	if t.x < 0:
		g.tell(content.text(why))
		return false
	if not g.backpack.remove(item, 1):
		return false
	var said := g.jobs.placed_feedback(t, id)
	g.park.put_thing(t, id)
	g.land_changed_at(t)
	g.tell(content.text("msg_thing_placed", {"name": content.item_name(item).to_lower()}))
	for line in said:
		g.tell(line)
	g.home_life.work_minutes(tuning.integer("signs.put_up_minutes"))
	return true


func pick_up_park_thing(t: Vector2i) -> bool:
	var id: String = g.park.things[t]["id"]
	var item: String = content.row("placeables", id)["item"]
	if g.backpack.room_for(item) < 1:
		g.tell(content.text("msg_backpack_full"))
		return false
	g.park.pick_up_thing(t)
	g.backpack.add(item, 1)
	g.land_changed_at(t)
	g.tell(content.text("msg_thing_picked_up", {"name": content.item_name(item).to_lower()}))
	return true


## The hammer at a pad: build its kit, or offer to take the facility down.
func hammer_pad(pad: String) -> Dictionary:
	var name := content.text(g.park.fac_row(pad)["name"]).to_lower()
	var st := g.park.pad_state(pad)
	if st == "built":
		if bool(g.park.pad_row(pad).get("built", false)):
			return {"ok": false, "reason": "fixed"}
		g.pending_confirm = "take_down:" + pad
		g.ask_confirm(g.pending_confirm, content.text("msg_take_down_confirm", {"name": name, "n": g.park.refund_for(pad)}))
		return {"ok": true, "reason": "confirm"}
	if st != "kit" and st != "building":
		g.tell(content.text("msg_pad_here", {"name": name}))
		return {"ok": false, "reason": "no_kit"}
	var res := g.park.build_action(pad)
	g.needs.spend(tuning.num("facilities.energy_per_action") * g.skills.energy_for("repair"))
	g.skills.act("repair")
	if res["built"]:
		g.tell(content.text("msg_built", {"name": name}))
	else:
		g.tell(content.text("msg_build_progress", {"name": name, "done": res["done"], "total": res["total"]}))
	g.home_life.work_minutes(tuning.integer("facilities.minutes_per_action"))
	g.rest._check_collapse()
	return res


func _lower_first(t: String) -> String:
	return t.left(1).to_lower() + t.substr(1)


## Old saves: a new piece built before any job asked for it comes down,
## and what it took goes back in the pack (tracker #131).
func _hand_back_unasked() -> void:
	var down := g.jobs.take_down_unasked()
	for id: String in down:
		var needs: Dictionary = down[id]
		for it: String in needs:
			var left := g.backpack.add(it, int(needs[it]))
			if left > 0:
				g.ground.add_to_pile(Vector2i(floori(g.place.park_pos().x), floori(g.place.park_pos().y)), it, left)
		var said := content.text("fx_piece_returned", {"what": g.jobs.piece_name(id), "needs": g.jobs.needs_text(needs)})
		g.tell(said.left(1).to_upper() + said.substr(1))


func _take_down_facility(pad: String) -> void:
	var name := content.text(g.park.fac_row(pad)["name"]).to_lower()
	var n := g.park.take_down(pad)
	g.tell(content.text("msg_taken_down_fac", {"name": name, "n": n}))


func open_catalog() -> void:
	if not g.jobs.unlocks.has("catalog"):
		g.tell(content.text("jt_catalog_locked"))
		return
	g.ask_list("catalog", content.text("ui_catalog", {"wallet": g.park.money.wallet}), g.park.catalog_options())


func staff_options() -> Array:
	var out := []
	for st: Dictionary in g.park.staff:
		var pr := content.row("staff_people", st["person"])
		var role := content.text(content.row("staff_roles", st["role"])["name"])
		out.append({"id": "go:" + str(st["person"]), "label": content.text("ui_staff_hired", {"name": content.text(pr["name"]), "role": role, "status": content.text("ui_staff_off" if bool(st["off"]) else "ui_staff_working")})})
		if st["role"] == "custodian":
			out.append({"id": "assign:" + str(st["person"]), "label": content.text("ui_staff_assign", {"name": content.text(pr["name"]), "n": (st["assigned"] as Array).size(), "most": int(content.row("staff_roles", "custodian")["jobs"])})})
	for pid: String in g.park.board:
		var pr := content.row("staff_people", pid)
		var role := content.row("staff_roles", pr["suits"])
		out.append({"id": "hire:" + pid, "label": content.text("ui_staff_hire", {"name": content.text(pr["name"]), "role": content.text(role["name"]).to_lower(), "wage": int(role["wage"]), "line": content.text(pr["line"])})})
	if out.is_empty():
		out.append({"id": "", "label": content.text("ui_staff_none"), "enabled": false})
	return out


func open_staff_board() -> void:
	g.ask_list("staff", content.text("ui_staff_board"), staff_options())


func assign_options(person: String) -> Array:
	var st := {}
	for o: Dictionary in g.park.staff:
		if o["person"] == person:
			st = o
	var out := []
	for j: Dictionary in g.park.jobs_for_custodian():
		var on := (st.get("assigned", []) as Array).has(j["key"])
		out.append({"id": str(j["key"]), "label": content.text("ui_assign_line", {"mark": content.text("ui_assign_on" if on else "ui_assign_off"), "name": j["label"]})})
	return out


## The rough circle on the map around a lost party, or {}.
func lost_hint() -> Dictionary:
	if g.park.lost.is_empty():
		return {}
	return {"center": g.park.lost["center"], "radius": tuning.num("visitors.lost_rumor_radius"), "text": content.text("msg_lost_hint")}


# --- answers to what the game asks (O3c piece c2, from GameSession) --------



func _cf_rent_sign(_q: Dictionary, yes: bool) -> void:
	if not yes:
		return
	g.park.toggle_rent_mode()
	g.tell(content.text("msg_rent_now", {"mode": content.text("rent_for_rent" if g.park.rent_mode == "rent" else "rent_ranger_only")}))


func _ls_catalog_dest(_q: Dictionary, o: String) -> String:
	g.park.set_deliver_to("" if o == "station" else o)
	return "catalog"


func _ls_catalog(_q: Dictionary, o: String) -> String:
	if o == "dest":
		return "catalog_dest"
	var why := g.park.order(o)
	if why != "":
		g.tell(content.text(why, {"name": ""}))
	else:
		var r := content.row("catalog", o.split("@")[0])
		g.tell(content.text("msg_ordered", {"name": content.text(r["name"])}))
	return ""


func _ls_staff(_q: Dictionary, o: String) -> String:
	if o.begins_with("hire:"):
		var pid := o.substr(5)
		if g.park.hire(pid):
			g.tell(content.text("msg_staff_hired", {"name": content.text(content.row("staff_people", pid)["name"])}))
	elif o.begins_with("go:"):
		var bye := g.park.let_go(o.substr(3))
		if bye != "":
			g.show_note(bye)
	elif o.begins_with("assign:"):
		return o
	return ""


func _ls_assign(q: Dictionary, o: String) -> String:
	g.park.toggle_assign(q["arg"], o)
	return ""


func _ls_assign_title(q: Dictionary) -> String:
	var pr := content.row("staff_people", q["arg"])
	return content.text("ui_assign_title", {"name": content.text(pr["name"]), "most": int(content.row("staff_roles", "custodian")["jobs"])})


## The answers this owner gives to what the game asks (O3c piece c2: each
## owner registers its own; GameSession only asks each to).
func register_answers() -> void:
	var cf := g.confirms
	var c := g.choices
	var l := g.lists
	cf.add("take_down", "park", func(q: Dictionary, yes: bool) -> void:
		if yes:
			_take_down_facility(q["arg"]))
	cf.add("rent_sign", "park", _cf_rent_sign)
	c.add("gate_fire", "gate_camp", func(_q: Dictionary, o: String) -> void:
		if o != "":
			g.gate_camp.answer(o))
	l.add("catalog_dest", "park", _ls_catalog_dest, func(_q: Dictionary) -> Array: return g.park.dest_options(),
		func(_q: Dictionary) -> String: return content.text("ui_catalog_dest_title"))
	l.add("catalog", "park", _ls_catalog, func(_q: Dictionary) -> Array: return g.park.catalog_options(),
		func(_q: Dictionary) -> String: return content.text("ui_catalog", {"wallet": g.park.money.wallet}))
	l.add("staff", "park", _ls_staff, func(_q: Dictionary) -> Array: return staff_options(),
		func(_q: Dictionary) -> String: return content.text("ui_staff_board"))
	l.add("assign", "park", _ls_assign, func(q: Dictionary) -> Array: return assign_options(q["arg"]), _ls_assign_title)
