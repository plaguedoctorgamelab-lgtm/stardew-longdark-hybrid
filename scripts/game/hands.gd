class_name Hands
extends RefCounted
## What the ranger does with X and the item in hand (O3c piece c1, from
## GameSession): the interact registry's outdoor and indoor handlers, using,
## eating, hammering, the radio and the stove.

var _s: WeakRef
## The game, held weakly as Park and Vehicles hold it, so it can be freed.
var g: GameSession:
	get:
		return null if _s == null else _s.get_ref()
var content: ContentDB
var tuning: Tuning
var world: WorldData
var _pending_site: String = ""
var radio_day: int = -1              # the day the ranger last heard the forecast
var shelf_seen: Dictionary = {}      # structure id -> the supply shelf as last looked at


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	world = session.world


# --- the item bar's two sides (Tools and Keys) -------------------------------------------

var _last_held: Dictionary = {}   # tools side or not -> what was held there last


func tools_up() -> bool:
	return g.selected_slot >= Inventory.BELT


## The places the bar shows now: the belt's pegs, or the pack's first slots.
func bar() -> Array:
	return range(Inventory.BELT, Inventory.BELT + g.backpack.belt_order.size()) if tools_up() else range(g.crafting.bar_slots())


## Those of them a number key or the wheel can hold: a lantern and a compass
## work by hanging there.
func bar_reach() -> Array:
	return bar().slice(0, g.crafting.bar_slots())


## Q: the bar turns over, from pack to tools or back, to what was held there.
func turn_bar() -> void:
	var now := tools_up()
	_last_held[now] = g.selected_slot
	g.selected_slot = int(_last_held.get(not now, 0 if now else Inventory.BELT))


func hold_at(i: int) -> void:
	if i in bar_reach():
		g.selected_slot = i


## The wheel: the next place along, past any bare peg.
func hold_next(by: int) -> void:
	var places := bar_reach()
	var i := places.find(g.selected_slot)
	for step in places.size():
		i = posmod(i + by, places.size())
		if not tools_up() or g.backpack.item_at(places[i]) != "":
			break
	g.selected_slot = places[i]


## How a favor item is named in the pack ("Teo's keys, for Teo"), or "".
func item_label(item: String) -> String:
	return g.favors.item_label(item) if g.favors != null else ""


## X outdoors (O3b b1): the registry asks each handler in its order, and the
## first that takes the press wins. The order is `_register_interacts`.
func interact() -> void:
	if g.pending_confirm != "":
		return
	if g.place.in_town():
		g.visit._interact_town()
		return
	if g.place.in_building():
		_interact_inside()
		return
	g.interacts.run({"pos": g.place.park_pos(), "reach": tuning.num("world.interact_reach_tiles"), "at_door": g.structure_at_door(g.place.park_pos()) != ""})


## What X reaches outdoors, in the order it is asked (O3b b1). The systems
## with their own `interact(pos, reach)` register it as it is; the rest are
## handled here until their sections move to their owners (b4, c1).
func _register_interacts() -> void:
	var r := g.interacts
	r.add("porch", "people", _ix_porch)   # Phase 7c: something left on the porch
	r.add("vehicle", "vehicles", _ix_vehicle)   # Phase 6a: out of the canoe or cart, or into one; the toll box; the ferry
	r.add("crate", "park", _ix_crate)   # Site Jobs Rework: a site's supply crate
	r.add_at("year", "year", g.year.interact, false)   # Phase 6c: pages, the signal lamp, a wisp lantern, the badgers
	r.add("mailbox", "favors", _ix_mailbox)
	r.add("pet", "pet", _ix_pet)   # a door comes first: a pet along waits by it
	r.add_at("regions", "regions", g.regions.interact, true)   # a new site's notice post, the Hum Stones, the bird hide
	r.add("bare_site", "sites", _ix_bare_site)   # tracker #68, #77: before the far bank's pieces on the same spots
	r.add_at("creatures", "creatures", g.creatures.interact, true)   # Phase 5b
	r.add_at("far", "far", g.far.interact, true)   # Phase 6b
	r.add("wildlife", "wildlife", _ix_wildlife)   # a night find, a feather
	r.add("garden", "garden", _ix_garden)
	r.add("door", "structures", _ix_door)
	r.add("camp", "camp", _ix_camp)
	r.add("landmark_first", "map", _ix_landmark_first)   # tracker #25: before forage or a sign beside a cairn
	r.add("job_spot", "jobs", _ix_job_spot)
	r.add("park_sign", "first", _ix_park_sign)   # First Days: the park's own sign
	r.add("tool_spot", "jobs", _ix_tool_spot)   # tracker #48
	r.add("shut", "regions", _ix_shut)   # a closed region's barrier says why
	r.add("visitor", "talking", _ix_visitor)   # tracker #124
	r.add("park", "park", func(_p: Dictionary) -> bool: return g.park_work._park_interact())
	r.add("gate", "world", _ix_gate)   # 0.11.2: before forage, or a full pack kept it shut
	r.add("lost", "session", func(_p: Dictionary) -> bool: return g.visit.pick_lost_near())
	r.add("pile", "session", _ix_pile)
	r.add("forage", "forage", _ix_forage)
	r.add("placed", "signs", _ix_placed)
	r.add("world_thing", "world", _ix_world_thing)   # a find, the gate, a landmark
	r.add("shut_water", "regions", _ix_shut_water)   # a closed region's river, after all there is to pick up
	r.add("clear", "land", _ix_clear)   # Tools and Keys: what's in the way, with the right tool
	r.add("pet_along", "pet", _ix_pet_along)   # tracker #224: a pet at your heels never takes the press


func _ix_porch(_p: Dictionary) -> bool:
	if not g.people.porch_in_reach():
		return false
	g.show_note(g.people.take_porch())
	return true


## The pet walking along with the ranger: last of all, when X has nothing
## else to do.
func _ix_pet_along(p: Dictionary) -> bool:
	if bool(p["at_door"]) or not g.pet.along or not g.pet.in_reach(p["pos"], p["reach"]):
		return false
	return g.pet.touch() != ""


## A log, a boulder or brush in reach: cleared with the tool it needs, off the
## belt, whatever is in hand. Never a standing tree, and never a dig.
func _ix_clear(p: Dictionary) -> bool:
	var ob := g.land.obstacle_in_reach()
	if ob.is_empty() or bool(p["at_door"]):
		return false
	_landed(str(content.row("obstacles", ob["id"])["tool"]), g.land.clear_obstacle())
	return true


func _ix_vehicle(p: Dictionary) -> bool:
	if g.place.riding != "":
		# The chain of logs is worked from the canoe: there's no bank to stand on.
		if g.place.riding == "canoe" and g.jobs.spot_row(g.jobs.spot_in_reach("x", p["pos"], p["reach"])).has("along") and _ix_job_spot(p):
			return true
		g.tell(g.vehicles.leave())
		return true
	var vk := g.vehicles.in_reach(p["pos"], p["reach"])
	if vk != "":
		# Region Development Spec: a parked vehicle has storage too.
		g.regions.vehicle_choice(vk)
		return true
	if Vector2(p["pos"]).distance_to(g.vehicles.toll_box_pos()) <= float(p["reach"]) + 0.5:
		g.tell(g.vehicles.pay_toll())
		return true
	var bank := g.vehicles.ferry_bank(p["pos"], p["reach"])
	if bank >= 0:
		g.tell(g.vehicles.cross_ferry(bank))
		return true
	return false


func _ix_crate(p: Dictionary) -> bool:
	for site: String in g.park.crates_near(p["pos"], float(p["reach"]) + 0.5):
		g.open_storage(content.text("sj_crate_title", {"place": g.park.dest_name(site)}), g.park.crate(site))
		return true
	return false


## The station's mailbox: letters from town (Phase 4, Townsfolk Favors).
func _ix_mailbox(p: Dictionary) -> bool:
	if not g.town_open or Vector2(p["pos"]).distance_to(g.visit.mailbox_pos()) > 1.5:
		return false
	g.weird.on_mailbox()
	var gifts := g.life.take_mail_gifts()
	if g.talking.town_news.take_gazette():
		gifts.append(content.text("gz_in_mail") + "\n\n" + g.talking.town_news.gazette_text())
	# Talking and Favors spec: a favor's letter is Take it or Leave it.
	if g.favors.next_letter() != "" and not g.favors.auto_take:
		if not gifts.is_empty():
			g.show_note("\n\n".join(PackedStringArray([content.text("fv_mailbox")]) + PackedStringArray(gifts)))
		g.boards.offer_letter()
		return true
	var had_mail := not g.favors.mailbox.is_empty()
	var mail := g.favors.read_mail()
	var parts := PackedStringArray([content.text("fv_mailbox")])
	parts.append_array(gifts)
	if had_mail or gifts.is_empty():
		parts.append(mail)
	g.show_note("\n\n".join(parts))
	return true


## The pet and its bowl (Phase 5a). A door comes first: a pet along waits
## by it and mustn't keep you out.
func _ix_pet(p: Dictionary) -> bool:
	if bool(p["at_door"]):
		return false
	var pos: Vector2 = p["pos"]
	var reach := float(p["reach"])
	var treat := g.selected_item() == "pet_treat"
	if g.pet.bowl_in_reach(pos, reach) and (g.pet.along and not treat or not g.pet.in_reach(pos, reach)):
		g.pet.fill_bowl()
		return true
	if g.pet.in_reach(pos, reach) and (treat or not g.pet.along):
		if treat and g.pet.give_treat():
			return true
		g.pet.touch()
		return true
	if g.pet.spare_in_reach(pos, reach):
		g.pet.swap()
		return true
	return false


## A site with no building and no post (the logging camp, the landing, the
## far bank's sites) is mapped and declared open at its spot or by its
## landmark (tracker #68, #77).
func _ix_bare_site(p: Dictionary) -> bool:
	var bare := "" if bool(p["at_door"]) else bare_site_in_reach(p["reach"])
	if bare == "":
		return false
	_interact_landmark(str(content.row("sites", bare)["landmark"]))
	return true


func _ix_wildlife(p: Dictionary) -> bool:
	var nf := g.wildlife.night_find_in_reach(p["pos"], p["reach"])
	if nf != "":
		g.wildlife.take_night_find(nf)
		return true
	var fe := g.wildlife.feather_in_reach(p["pos"], p["reach"])
	if fe >= 0:
		g.wildlife.take_feather(fe)
		return true
	return false


## The garden: pick what's ripe, clear what's withered, or see how it's doing.
func _ix_garden(_p: Dictionary) -> bool:
	var gt := g.garden.faced()
	if gt.x < 0:
		return false
	var picked := g.garden.pick(gt)
	if picked != "":
		g.tell(content.text("garden_picked", {"item": content.item_name(picked).to_lower()}))
		return true
	if g.garden.tiles.has(gt) and bool(g.garden.tiles[gt]["withered"]):
		g.tell(content.text(g.garden.dig(gt)))
		return true
	var st := g.garden.status_text(gt)
	if st != "":
		g.tell(st)
		return true
	return false


## A building's door: map its landmark, declare its site open, or go in.
func _ix_door(p: Dictionary) -> bool:
	var sid := g.structure_at_door(p["pos"])
	if sid == "":
		return false
	if _landmark_for_structure(sid) != "" and not g.map.is_landmark_mapped(_landmark_for_structure(sid)):
		g.surveys.map_location(_landmark_for_structure(sid))
		return true
	var site := g.sites.site_for_structure(sid)
	if site != "" and not g.sites.sites_open.has(site) and g.sites.site_ready(site):
		_pending_site = site
		g.pending_confirm = "open_site"
		g.ask_confirm("open_site", content.text("msg_open_site_confirm", {"name": content.text(content.row("sites", site)["name"])}))
		return true
	g.enter_building(sid)
	return true


func _ix_camp(p: Dictionary) -> bool:
	if g.camping.camp.is_empty():
		return false
	var pos: Vector2 = p["pos"]
	if pos.distance_to(Vector2(g.camping.camp["bed"]) + Vector2(0.5, 0.5)) <= float(p["reach"]):
		g.pending_confirm = "camp_sleep"
		g.ask_confirm("camp_sleep", content.text("msg_camp_sleep_confirm"))
		return true
	if pos.distance_to(Vector2(g.camping.camp["fire"]) + Vector2(0.5, 0.5)) <= float(p["reach"]):
		if g.camping.campfire_lit():
			g.open_cooking()
		else:
			g.camping.feed_campfire()
		return true
	return false


## A landmark still to map, or ready to declare open, comes first: forage
## or a sign beside a cairn must not take the press (tracker #25: the
## pond's cairn sits among reeds and was never mapped).
func _ix_landmark_first(p: Dictionary) -> bool:
	var lm := world.interactive_near(p["pos"], float(p["reach"]) + 0.5)
	if lm.is_empty() or not str(lm["interact"]).begins_with("landmark:"):
		return false
	var lid0 := str(lm["interact"]).substr(9)
	var site0 := site_for_landmark(lid0)
	if not g.map.is_landmark_mapped(lid0) or (site0 != "" and not g.sites.sites_open.has(site0) and g.sites.site_ready(site0)):
		if not (g.finds.seasonal_hidden.has(Vector2i(floori(lm["pos"].x), floori(lm["pos"].y))) or g.finds._hidden_near(lm["pos"])):
			_interact_landmark(lid0)
			return true
	return false


func _ix_job_spot(p: Dictionary) -> bool:
	var js := g.jobs.spot_in_reach("x", p["pos"], p["reach"])
	if js == "":
		return false
	work_job_spot(js)
	return true


func _ix_shut(p: Dictionary) -> bool:
	var line := g.regions.shut_line(p["pos"], p["reach"])
	if line == "":
		return false
	var lm := g.regions.shut_place(p["pos"], p["reach"])
	if lm != "":
		g.surveys.map_location(lm)
	g.tell(line)
	return true


func _ix_shut_water(_p: Dictionary) -> bool:
	var line := g.regions.shut_water()
	if line == "":
		return false
	g.tell(line)
	return true


func _ix_park_sign(_p: Dictionary) -> bool:
	if g.first.sign_in_reach().x < 0:
		return false
	g.first.read_sign()
	return true


## A spot that wants a tool: X uses it from the pack, or says which tool
## (tracker #48: the outlook's bench had an arrow but X did nothing).
func _ix_tool_spot(p: Dictionary) -> bool:
	for tool: String in ["hammer", "axe"]:
		var ts := g.jobs.spot_in_reach(tool, p["pos"], p["reach"])
		if ts != "" and g.park_work.litter_in_reach().x < 0:
			if g.backpack.has(tool):
				work_job_spot(ts)
			else:
				g.tell(content.text("msg_spot_needs_tool", {"tool": content.item_name(tool).to_lower()}))
			return true
	return false


## A visitor with a question (the "?" over them): X hears it (tracker #124).
func _ix_visitor(p: Dictionary) -> bool:
	var asker := g.talking.visitors.party_asking_near(p["pos"], tuning.num("talk.visitor_ask_tiles"))
	if asker.is_empty():
		return false
	g.show_note(g.talking.visitors.hear_question(asker))
	return true


## The town gate in reach comes before forage: stones beside it took every
## press when the pack was full, so the gate never opened (found by the
## Player Bot, 0.11.2). People and park things still come first.
func _ix_gate(p: Dictionary) -> bool:
	var lm := world.interactive_near(p["pos"], float(p["reach"]) + 0.5)
	if lm.is_empty() or str(lm["interact"]) != "gate":
		return false
	g.visit.use_gate()
	return true


func _ix_pile(_p: Dictionary) -> bool:
	var pile := g.ground.pile_in_reach()
	if pile.x < 0:
		return false
	g.open_storage(content.text("ui_pile"), g.ground.piles[pile])
	return true


func _ix_forage(_p: Dictionary) -> bool:
	var spot := g.forage.forage_in_reach()
	if spot.x >= 0:
		g.forage.pick_forage_around(spot)
		return true
	var source := g.forage.object_forage_in_reach()
	if source.x >= 0:
		g.forage.pick_object(source)
		return true
	return false


func _ix_placed(_p: Dictionary) -> bool:
	var sign_t := g.signs.placed_in_reach()
	if sign_t.x < 0:
		return false
	# Phase 6c: a sign that wandered is turned back; the elf stamp keeps one put.
	if g.year.turn_back(sign_t) or g.year.stamp_sign(sign_t):
		return true
	g.signs.read_placed(sign_t)
	return true


## Last: a find, the gate or a landmark under X, unless it is hidden.
func _ix_world_thing(p: Dictionary) -> bool:
	var obj := world.interactive_near(p["pos"], float(p["reach"]) + 0.5)
	if obj.is_empty():
		return false
	var what: String = obj["interact"]
	if g.finds.seasonal_hidden.has(Vector2i(floori(obj["pos"].x), floori(obj["pos"].y))) or g.finds._hidden_near(obj["pos"]):
		return true
	if what.begins_with("find:"):
		g.finds.discover(what.substr(5))
	elif what == "gate":
		g.visit.use_gate()
	elif what.begins_with("sign:"):
		g.tell(content.text("signpost_" + what.trim_prefix("sign:")))
	elif what.begins_with("landmark:"):
		_interact_landmark(what.substr(9))
	return true


## X at a landmark's post or cairn: map it, or declare its site open, or
## say its name.
func _interact_landmark(lid: String) -> void:
	if not g.map.is_landmark_mapped(lid):
		g.surveys.map_location(lid)
		return
	# A site with no building (the outlook, the pond) is declared open
	# here, at its post or cairn, as a building is at its door.
	var site := site_for_landmark(lid)
	if site != "" and not g.sites.sites_open.has(site) and g.sites.site_ready(site):
		_pending_site = site
		g.pending_confirm = "open_site"
		g.ask_confirm("open_site", content.text("msg_open_site_confirm", {"name": content.text(content.row("sites", site)["name"])}))
		return
	g.tell(content.text(content.row("landmarks", lid)["name"]))


## A found site with no building and no post of its own, in reach, still to
## map or ready to declare open: X there does it. Or "".
func bare_site_in_reach(reach: float) -> String:
	for r: Dictionary in content.rows("sites"):
		var id := str(r["id"])
		if str(r["structure"]) != "" or not g.sites.sites_found.has(id) or g.sites.sites_open.has(id):
			continue
		if _landmark_has_post(str(r["landmark"])):
			continue
		if g.place.park_pos().distance_to(g.sites.site_door(id)) > reach + 1.0 and g.place.park_pos().distance_to(g.sites.site_pos(id)) > reach + 1.5:
			continue
		if not g.map.is_landmark_mapped(str(r["landmark"])) or g.sites.site_ready(id):
			return id
	return ""


func _landmark_has_post(lid: String) -> bool:
	var types: Dictionary = world.meta.get("object_types", {})
	for k: String in types:
		if str(types[k].get("interact", "")) == "landmark:" + lid:
			return true
	return false


## The site a landmark belongs to, or "".
func site_for_landmark(landmark_id: String) -> String:
	for r: Dictionary in content.rows("sites"):
		if r["landmark"] == landmark_id:
			return r["id"]
	return ""


func _landmark_for_structure(structure_id: String) -> String:
	return structure_id if content.has("landmarks", structure_id) else ""


## The piece of furniture X would use now, or {} (outdoors, or none near).
func furniture_in_reach() -> Dictionary:
	if g.place.in_town_room():
		return (g.shops.rooms[g.place.town_room()] as InteriorLayout).furniture_near(g.place.pos(), tuning.num("shops.counter_reach_tiles"))
	if not g.place.in_building():
		return {}
	var layout: InteriorLayout = g.interiors[g.place.building()]
	return layout.furniture_near(g.place.pos(), tuning.num("world.interact_reach_tiles"))


## The name shown over the piece X would use (Interior Art Guide: "what am I
## looking at?"), or "" for a piece with no name to show.
func furniture_label(f: Dictionary) -> String:
	if f.is_empty():
		return ""
	var id := str(f.get("label", "furn_" + str(f["kind"])))
	return content.text(id) if content.has("text", id) else ""


func _interact_inside() -> void:
	var layout: InteriorLayout = g.interiors[g.place.building()]
	var f := layout.furniture_near(g.place.pos(), tuning.num("world.interact_reach_tiles"))
	if f.is_empty():
		return
	if g.year.interact_inside(f):
		return
	match str(f["kind"]):
		"bed":
			if g.park_work.bed_taken(g.place.building()):
				g.tell(content.text("msg_cabin_booked_note", {"party": g.park.visitors.booked_by}))
				return
			g.rest.request_sleep()
		"catalog":
			g.park_work.open_catalog()
		"staff_board":
			g.park_work.open_staff_board()
		"radio":
			# Hollowpine Woods: Cedar Knob's radio needs its aerial; once it
			# works, any tower's radio can report in (regions.radio).
			if g.regions.radio(g.place.building()):
				return
			tower_radio_listen(g.place.building())
		"radio_lake":
			if g.regions.radio(g.place.building()):
				return
			g.far.lake_forecast()
		"watch":
			g.regions.keep_watch()
			g.rest._check_collapse()
		"pump":
			g.regions.work_pump()
			g.rest._check_collapse()
		"job_spot":
			work_job_spot(str(f["id"]))
		"shelf":
			shelf_seen[g.place.building()] = str((g.structures.shelves[g.place.building()] as Inventory).to_array())
			g.open_storage(content.text("ui_shelf"), g.structures.shelves[g.place.building()])
		"chest":
			# The chest stays the ranger's while guests have the bed, so it can
			# be stocked for them (tracker #57).
			g.open_storage(content.text(str(f.get("label", "ui_chest"))), g.structures.chests[str(f.get("store", g.place.building()))])
		"trunk":
			var trunk: Inventory = g.home_life.home_here().trunks[str(f["id"])]
			g.open_storage(content.text("ui_trunk"), trunk)
		"stove":
			if g.structures.stove_lit(g.place.building()):
				g.open_cooking()
			else:
				feed_stove()
		"note_board":
			g.boards.read_note_board()
		"range":
			g.open_cooking()
		"pantry":
			g.food.pantry_x()
		"reading_chair":
			g.needs.add_energy(tuning.num("home.reading_chair_energy"))
			g.pass_minutes(tuning.integer("home.reading_chair_minutes"))
			g.tell(content.text("home_read_chair", {"n": tuning.integer("home.reading_chair_energy")}))
		"workbench":
			g.open_bench()
		"find":
			g.finds.discover(str(f["find"]))
		"exit":
			g.leave_building()


## A tower's radio, listened to: Static Tower's valve and dial, or the
## forecast and the quiet station ("Listen", once reporting in starts).
func tower_radio_listen(where: String) -> void:
	if where == "hemlock_tower":
		g.far.lake_forecast()
		return
	if where == "static_tower" and not g.jobs.unlocks.has("tower_forecast"):
		if g.jobs.is_active("tower_radio") and g.jobs.spot_open("tower_radio") and g.backpack.has("radio_valve"):
			work_job_spot("tower_radio")
		else:
			g.tell(content.text("jt_radio_hiss"))
		return
	# Phase 6b: Static Tower's dial, mended, tunes in the quiet station.
	if where == "static_tower" and g.jobs.is_active("piece_tower_dial") and g.jobs.spot_open("tower_dial"):
		work_job_spot("tower_dial")
		return
	if where == "static_tower" and g.jobs.unlocks.has("radio_dial"):
		use_radio()
		g.far.turn_dial()
		return
	use_radio()


func use_radio() -> PackedStringArray:
	radio_day = g.clock.absolute_day()
	# Fridays at seven: the Humdrum Hour.
	if g.talking.hour.hour_on():
		var hl := g.talking.hour.hour_lines()
		g.hear_radio(hl)
		if g.place.building() == "static_tower" and g.talking.hour.hour_called != g.talking.hour.week():
			var opts := []
			for r: Dictionary in content.rows("stories"):
				if g.talking.stories.has(str(r["id"])):
					opts.append({"id": str(r["id"]), "label": content.text(str(r["name"]))})
			if not opts.is_empty():
				opts.append({"id": "", "label": content.text("talk_bye")})
				g.ask_choice("callin", content.text("hh_callin_title"), opts)
		return hl
	var fc := g.weather.forecast(g.clock.absolute_day())
	var names := []
	for w: String in fc["blocks"]:
		names.append(content.text(g.weather.row(w)["name"]))
	var lines := PackedStringArray([
		content.text("radio_header"),
		content.text("radio_block_morning", {"weather": names[0]}),
		content.text("radio_block_afternoon", {"weather": names[1]}),
		content.text("radio_block_evening", {"weather": names[2]}),
		content.text("radio_tomorrow", {"weather": content.text(g.weather.row(fc["tomorrow"])["name"]).to_lower()}),
	])
	var lp := g.park.visitors.lost_party()
	if not lp.is_empty():
		lines.append(content.text("msg_lost_radio", {"party": g.park.visitors.party_name(lp), "place": g.park.visitors.lost_place_name()}))
	# A lost party not yet searched for: Take it or Leave it (left, they
	# still turn up at the gate by morning).
	if not lp.is_empty() and g.jobs.lost_offer >= 0 and not g.boards._searching_lost():
		g.boards.offer_lost_party("\n".join(lines))
		return lines
	g.hear_radio(lines)
	return lines


## With what's in hand if that burns, else firewood, else peat.
func feed_stove(fuel: String = "firewood") -> bool:
	if not g.place.in_building() or not g.structures.stove_minutes.has(g.place.building()):
		return false
	var was_lit := g.structures.stove_lit(g.place.building())
	var mult := g.camping.fire_burn_mult()
	if g.place.building() == "test_cabin" and g.jobs.unlocks.has("cabin_chimney"):
		mult *= tuning.num("jobs.chimney_burn_mult")
	# From the backpack, then the wood box, then the room's other boxes.
	var from: Array[Inventory] = [g.backpack]
	if g.place.building() == Home.STATION and g.structures.chests.has(FirstDays.WOOD_STORE):
		from.append(g.structures.chests[FirstDays.WOOD_STORE])
	from.append_array(g.crafting.stores_in_reach())
	var fed := func(what: String) -> bool:
		return from.any(func(inv: Inventory) -> bool: return g.structures.feed_stove(g.place.building(), inv, mult, what))
	if not fed.call(fuel) and not fed.call("firewood") and not fed.call("peat"):
		g.tell(content.text("msg_stove_no_wood"))
		return false
	g.tell(content.text("msg_stove_fed" if was_lit else "msg_stove_lit"))
	g.jobs.event("light", {"structure": g.place.building()})
	return true


## Works a small thing a job asks about: tidies it, chops it, opens it.
func work_job_spot(id: String, sure: bool = false) -> void:
	if g.wellbeing.is_day_off():
		g.tell(g.wellbeing.refusal_line())
		return
	var r := g.jobs.spot_row(id)
	var tool := str(r.get("action", ""))
	if tool in ["axe", "hammer"] and not g.backpack.has(tool):
		g.tell(content.text("jt_spot_need", {"what": content.item_name(tool).to_lower()}))
		return
	# Building a new piece uses things up, so it asks first (tracker #131).
	# Short of something, work_spot says what's missing instead.
	var needs: Dictionary = r.get("needs", {})
	if not sure and g.jobs.is_new_piece(id) and needs.keys().all(func(it: String) -> bool: return g.crafting.have(it) >= int(needs[it])):
		g.pending_confirm = "build_spot:" + id
		g.ask_confirm(g.pending_confirm, content.text("fx_build_confirm", {"verb": content.text(str(r.get("verb", "fb_verb_repair"))), "what": g.park_work._lower_first(g.jobs.piece_name(id)), "needs": g.jobs.needs_text(needs)}))
		return
	var text := g.jobs.work_spot(id)
	if text != "":
		g.tell(text)
	g.rest._check_collapse()


## Uses the held item.
## Puts on a piece of clothing from the backpack; what it replaces goes
## into the backpack in its place (Phase 4, 4a step 6).
## Puts on a piece from the backpack or the spare clothes. What comes off
## goes with the spare clothes, so it never needs room in the backpack.
func put_on(item: String) -> bool:
	if not g.wardrobe.is_clothing(item):
		return false
	if g.wardrobe.spare.has(item):
		pass
	elif g.backpack.count(item) > 0:
		g.backpack.remove(item, 1)
	else:
		return false
	g.wardrobe.put_on(item)
	g.tell(content.text("msg_put_on", {"item": content.item_name(item).to_lower()}))
	g.dressed()
	return true


## Hangs a piece of clothing from a backpack or chest slot on the gear
## wall's spare pegs, out of the pack (0.7.9). Returns false if it isn't
## clothing.
func hang_up(inv: Inventory, i: int) -> bool:
	var item := inv.item_at(i)
	if item == "" or not g.wardrobe.is_clothing(item):
		return false
	var n := int(inv.slot(i)["count"])
	inv.remove(item, n)
	for k in n:
		g.wardrobe.keep(item)
	g.dressed()
	return true


func use_item() -> void:
	if g.pending_confirm != "":
		return
	if g.place.in_town():
		g.visit._use_in_town()
		return
	var item := g.selected_item()
	# The camp radio: the forecast, and the Hour on Fridays, anywhere.
	if item == "camp_radio":
		use_radio()
		return
	# A book in hand: read it, choosing how long (tracker #82, #90, #91).
	if item != "" and str(content.row("items", item).get("kind", "")) == "book":
		g.home_life.read_book_item(item)
		return
	# Decorating the station (Phase 4b): set down, pick up, move.
	if (g.place.building() == Home.STATION or g.shelter_homes.has(g.place.building())) and (item == "" or content.has("furniture", item) or not g.home_life.home_here().carrying.is_empty()):
		g.home_life.decorate(item)
		return
	if item == "":
		return
	var row := content.row("items", item)
	if content.has("furniture", item) and not g.place.in_building():
		g.tell(content.text("home_only_station"))
		return
	# The garden: seeds, the watering can, the shovel on the plot.
	if not g.place.in_building() and g.garden.faced().x >= 0 and (row["kind"] == "seed" or item == "watering_can" or item == "shovel"):
		g.home_life.use_in_garden(item)
		return
	if row["kind"] == "clothing":
		put_on(item)
	elif row["kind"] == "food":
		eat(item)
	elif row["kind"] == "park_thing":
		g.park_work.place_park_thing()
	elif row["kind"] == "placeable" and row.has("lays"):
		g.land.lay_boardwalk()
	elif row["kind"] == "placeable":
		g.signs.begin_place()
	elif row["kind"] == "kit":
		g.crafting.set_up_kit()
	elif item == "letter_home":
		g.park.office.read_home_letter()
	elif row["kind"] == "page":
		g.finds.discover(str(row["find"]))
	elif item in ["hammer", "axe"] and not g.place.in_building() and g.jobs.spot_in_reach(item, g.place.park_pos(), tuning.num("clearing.reach_tiles")) != "":
		work_job_spot(g.jobs.spot_in_reach(item, g.place.park_pos(), tuning.num("clearing.reach_tiles")))
	elif item == "hammer" and not g.place.in_building() and g.regions.hum_stone_in_reach(g.place.park_pos(), tuning.num("world.interact_reach_tiles")) >= 0:
		# The Hum Stones: the hammer strikes one, as X does (tracker #156).
		g.regions.strike(g.regions.hum_stone_in_reach(g.place.park_pos(), tuning.num("world.interact_reach_tiles")))
	elif item == "hammer" and not g.land.obstacle_in_reach("hammer").is_empty():
		_landed(item, g.land.clear_obstacle())
	elif item == "hammer":
		if bool(hammer().get("ok", false)):
			g.tool_hit(item, g.place.park_tile() + g.facing_vector(), "hammer")
	elif item == "map":
		g.surveys.start_survey()
	elif item == "binoculars" and not g.place.in_building() and not g.place.in_town():
		var on := g.wildlife.toggle_binoculars()
		g.binoculars(on)
		g.tell(content.text("guide_binoculars_on" if on else "guide_binoculars_off"))
	elif item == "camera" and not g.place.in_building() and not g.place.in_town():
		g.photo(g.wildlife.take_photo())
	elif item == "axe":
		if not g.land.obstacle_in_reach("axe").is_empty():
			_landed(item, g.land.clear_obstacle())
		else:
			var r := g.land.chop()
			if bool(r.get("ok", false)):
				g.tool_hit(item, r["tile"], "fell")
	elif item == "saw":
		_landed(item, g.land.clear_obstacle())
	elif item == "shovel":
		var t := g.place.park_tile() + g.facing_vector()
		if bool(g.land.dig().get("ok", false)):
			g.tool_hit(item, t, "dirt")
	elif g.family_of(item) == "bedroll":
		g.camping.make_camp()
	elif item == "firewood" and g.park_work.fire_ring_in_reach().x >= 0:
		g.park_work.light_fire_ring(g.park_work.fire_ring_in_reach())
	elif item == "peat":
		if not feed_stove("peat"):
			g.tell(content.text("rs_peat_stoves"))
	elif item == "firewood":
		if g.place.in_building() and (g.interiors[g.place.building()] as InteriorLayout).find("stove").size() > 0:
			feed_stove()
		elif not g.camping.camp.is_empty() and g.place.park_pos().distance_to(Vector2(g.camping.camp["fire"]) + Vector2(0.5, 0.5)) <= tuning.num("world.interact_reach_tiles"):
			g.camping.feed_campfire()


## Tells the views a tool landed on an obstacle: what it was made of.
func _landed(tool: String, res: Dictionary) -> void:
	if not bool(res.get("ok", false)) or not res.has("origin"):
		return
	var id := str(res.get("id", ""))
	g.tool_hit(tool, res["origin"], "trunk" if id == "fallen_trunk" else ("stone" if id.contains("rock") or id.contains("boulder") else "brush"))


func eat(item: String, from: Inventory = null) -> bool:
	var inv := from if from != null else g.backpack
	# More Food: a box opens, a staple is for cooking, a meal to heat.
	if from == null and inv.has(item) and g.food.before_eat(item):
		return false
	if not content.has("foods", item) or not inv.remove(item, 1):
		return false
	var food := content.row("foods", item).duplicate()
	if bool(food.get("cooked", false)):
		var k := g.skills.value("cooked_food", 1.0)
		food["energy"] = float(food["energy"]) * k
		food["warmth"] = float(food["warmth"]) * k
	var e0 := g.needs.energy
	var w0 := g.needs.warmth
	g.needs.eat(food)
	# Say what it did (tracker #32: hot soup seemed not to warm at all).
	var gains: Array[String] = []
	if g.needs.warmth > w0 + 0.5:
		gains.append(content.text("msg_ate_warmth", {"n": roundi(g.needs.warmth - w0)}))
	if g.needs.energy > e0 + 0.5:
		gains.append(content.text("msg_ate_energy", {"n": roundi(g.needs.energy - e0)}))
	var line := content.text("msg_drank" if is_drink(item) else "msg_ate", {"item": content.item_name(item).to_lower()})
	if not gains.is_empty():
		line += " " + content.text("msg_ate_gains", {"gains": ", ".join(gains)})
	var said := meal_eaten(item, food)
	if said != "":
		line += " " + said
	g.tell(line)
	return true


## Whether the ranger has one of these anywhere: the pack or the station's
## chest.
func owns_item(item: String) -> bool:
	if g.backpack.has(item):
		return true
	var c: Variant = g.structures.chests.get("ranger_station")
	return c != null and (c as Inventory).count(item) > 0


## Phase 7: a proper meal, as Body and Heart notice it (A full life), or
## the meal buff (Just the job). Returns a line to add now and then.
func meal_eaten(item: String, food: Dictionary) -> String:
	var with_person := ""
	var near := g.visit.town_person_in_reach()
	if near != "" and content.has("townsfolk", near) and g.town.hearts(near) >= tuning.integer("wellbeing.friend_hearts") - 1:
		with_person = near
	var where := "indoors"
	if g.place.in_town() or g.place.in_town_room():
		where = "town"
	elif g.place.building() == Home.STATION:
		where = "home"
	elif not g.place.in_building():
		where = "outdoors"
	if with_person != "" and bool(food.get("meal", false)):
		g.pastimes.moment("friend_meal", {"friend": g.shops.first_name(with_person)})
	return g.wellbeing.on_eat(item, food, with_person, where)


func hammer() -> Dictionary:
	if g.home_life._day_off_refuses():
		return {"ok": false, "reason": "day_off"}
	if not g.place.in_building():
		# A sign or cairn in reach, not only the tile in front (tracker #56).
		var pt := g.signs.placed_in_reach()
		if pt.x >= 0:
			return {"ok": g.signs.take_down(pt), "reason": "took_down"}
		if g.camping.camp_in_reach():
			return {"ok": g.camping.pack_up_camp(), "reason": "packed_camp"}
		var th := g.park_work.thing_in_reach()
		if th.x >= 0:
			return {"ok": g.park_work.pick_up_park_thing(th), "reason": "picked_up"}
		var pad := g.park_work.pad_in_reach(tuning.num("facilities.reach_tiles"))
		if pad != "":
			return g.park_work.hammer_pad(pad)
	var target := ""
	for id in g.structures.ids():
		if not g.structures.is_open(id) and g.near_structure(id, tuning.num("repair.reach_tiles")):
			target = id
	if target == "":
		return {"ok": false, "reason": "nothing"}
	# Some buildings go up a part a day (Fire Watch Rock).
	var part_day := "part_day_" + target if bool(content.row("structures", target).get("part_a_day", false)) else ""
	if part_day != "" and int(g.facts.value(part_day, -1)) == g.clock.absolute_day() and not g.structures.mid_step(target):
		g.tell(content.text("msg_repair_tomorrow"))
		return {"ok": false, "reason": "tomorrow"}
	g.sites._crate_to_pack_for(target)
	var res := g.structures.repair_action(target, g.backpack)
	if not res["ok"]:
		g.tell(content.text("msg_repair_need_hammer" if res["reason"] == "no_tool" else "msg_repair_need_materials"))
		return res
	g.needs.spend(tuning.num("energy.repair_action") * g.skills.energy_for("repair"))
	g.skills.act("repair")
	if part_day != "" and res["step_finished"]:
		g.facts.put(part_day, g.clock.absolute_day())
	var step_name := content.text(g.structures.step_row(target, res["step"])["name"])
	if res["opened"]:
		g.tell(content.text("msg_cabin_repaired"))
	elif res["step_finished"]:
		g.tell(content.text("msg_repair_step_done", {"step": step_name}))
	else:
		g.tell(content.text("msg_repair_progress", {"step": step_name, "done": res["done"], "total": res["total"]}))
	g.home_life.work_minutes(tuning.integer("repair.minutes_per_action"))
	g.rest._check_collapse()
	return res


static func is_drink(item: String) -> bool:
	return item in GameSession.DRINKS


# --- answers to what the game asks (O3c piece c2, from GameSession) --------

func _ch_cooked_full(q: Dictionary, o: String) -> void:
	var item: String = q["arg"]
	if o == "eat" and g.crafting.bench_box() != null:
		eat(item, g.crafting.bench_box())
	elif g.crafting.bench_box() != null:
		g.tell(content.text("msg_crafted_to_box", {"item": content.item_name(item).to_lower()}))


## The answers this owner gives to what the game asks (O3c piece c2: each
## owner registers its own; GameSession only asks each to).
func register_answers() -> void:
	var cf := g.confirms
	var c := g.choices
	cf.add("build_spot", "jobs", func(q: Dictionary, yes: bool) -> void:
		if yes:
			work_job_spot(q["arg"], true))
	c.add("cooked_full", "food", _ch_cooked_full)
	c.add("specialty", "skills", func(q: Dictionary, o: String) -> void:
		if o != "":
			g.skills.choose_specialty(q["arg"].get_slice(":", 0), o))
	c.add("pantry", "food", func(_q: Dictionary, o: String) -> void:
		if o != "":
			g.food.answer(o))


## The site the "open it?" question was about, and it is asked no more.
func take_pending_site() -> String:
	var site := _pending_site
	_pending_site = ""
	return site


# --- the pack and a chest (O6b: the screen says which slot, this says no) ---------------

## One slot of a chest into the pack, or as much as fits.
func take_from_store(store: Inventory, i: int) -> void:
	var before := int(store.slot(i).get("count", 0))
	if before > 0 and not g.backpack.accepts(store.item_at(i)):
		g.tell(content.text("sk_heavy_stays"))
		return
	store.move_slot_to(i, g.backpack)
	if before > 0 and int(store.slot(i).get("count", 0)) == before:
		g.tell(content.text("msg_backpack_full"))


## Half of a stack to an empty slot beside it.
func split_stack(inv: Inventory, i: int) -> void:
	if inv.split(i) < 0 and int(inv.slot(i).get("count", 0)) > 1:
		g.tell(content.text("msg_backpack_full"))
