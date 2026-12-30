class_name DebugTools
extends RefCounted
## The lab's debug tools, in one place (O3b piece b3): the F1 panel and the
## tests use them through `session.debug` (`session.debug.skip_day()`).
## They reach into the game freely, which is why they live in
## scripts/debug/, out of the game's systems and out of the rule scans.
## In the game only the play-test start (main.gd) calls one.

var g: GameSession

## A build for friends (M2 piece 9): exported with the "friends" feature, so
## the lab's keys are off and F9 saves a file. The tests set it by hand.
static var friends: bool = OS.has_feature("friends")


## Whether the lab's own tools are on: F1, Playtest start, F9 to the tracker.
static func on() -> bool:
	return OS.is_debug_build() and not friends


func _init(session: GameSession) -> void:
	g = session

const PLAYTEST_ROUTES: Array[String] = ["cabin", "outlook", "pond", "tower"]
const PLAYTEST_SEEN := 10.0   # tiles of map seen either side of each trail walked
const PLAYTEST_SITES: Array[String] = ["old_cabin", "outlook", "kettle_pond", "static_tower"]
const PLAYTEST_TRAIL_JOBS: Array[String] = ["reopen_pond_trail", "stake_west", "stake_east"]


## Puts up a sign or marker anywhere, for tests and the debug panel.
func put_up(t: Vector2i, item: String, place_id: String = "") -> bool:
	if g.backpack.count(item) == 0:
		g.backpack.add(item, 1)
	if not g.backpack.has("hammer"):
		g.backpack.add("hammer", 1)
	return g.signs.put_up(t, item, place_id)


func finds_text() -> String:
	return g.content.text("msg_found_count", {"n": g.finds.finds_found.size()}) + " " + ", ".join(g.finds.finds_found.keys())


func site_step(site_id: String, step: String, done: bool) -> void:
	g.sites.site_overrides[site_id + ":" + step] = done


func open_site(site_id: String) -> void:
	for step: String in GameSession.SITE_STEPS + ["waits"]:
		g.sites.site_overrides[site_id + ":" + step] = true
	g.sites.open_site(site_id)


func set_skill(id: String, l: int) -> void:
	g.skills.set_level(id, l)


## Gives a specialty, raising the skill to its level if needed and replacing
## any earlier choice.
func choose_specialty(spec_id: String) -> bool:
	if not g.content.has("specialties", spec_id):
		return false
	var id: String = g.content.row("specialties", spec_id)["skill"]
	if g.skills.level(id) < g.skills.specialty_level():
		g.skills.set_level(id, g.skills.specialty_level())
	g.skills.chosen[id] = ""
	return g.skills.choose(id, spec_id)


func unlock_recipes() -> void:
	for r: Dictionary in g.content.rows("recipes"):
		g.crafting.recipes_known[r["id"]] = true
	for r: Dictionary in g.content.rows("ideas"):
		g.crafting.ideas_had[r["id"]] = true


func regrow_forage() -> void:
	g.forage.regrow_all()


func spawn_forage(t: Vector2i, forage_id: String) -> void:
	g.forage.add_spot(t, forage_id)


## How many places of each magical ingredient this save uses, and whether it
## has been found. Where they are is shown only with spoilers on.
func magic_text(spoilers: bool) -> String:
	var lines := PackedStringArray()
	for id: String in g.forage.magic_places:
		var used := g.forage.magic_used.values().count(id)
		var line := ContentDB.lab("lab_magic_places") % [id, used, "yes" if g.finds.finds_found.has(id) else "no"]
		if spoilers:
			var at := []
			for t: Vector2i in g.forage.magic_used:
				if g.forage.magic_at(t) == id:
					at.append("(%d, %d)" % [t.x, t.y])
			line += "  " + ", ".join(at)
		lines.append(line)
	return "\n".join(lines)


## Stands the ranger beside the nearest place of an ingredient (spoiler debug).
func go_to_magic(id: String) -> bool:
	var best := Vector2i(-1, -1)
	for t: Vector2i in g.forage.magic_used:
		if g.forage.magic_at(t) == id and (best.x < 0 or g.place.park_pos().distance_to(Vector2(t)) < g.place.park_pos().distance_to(Vector2(best))):
			best = t
	if best.x < 0:
		return false
	var dirs: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]
	var faces: Array[int] = [GameSession.FACING_UP, GameSession.FACING_LEFT, GameSession.FACING_RIGHT, GameSession.FACING_DOWN]
	for i in dirs.size():
		if not g.world.is_solid(best + dirs[i]):
			g.place.travel({"map": Place.PARK, "pos": Vector2(best + dirs[i]) + Vector2(0.5, 0.5), "facing": faces[i]}, "debug")
			break
	return true


func set_time(minute: int) -> void:
	g.clock.set_minute(minute)
	g.weather.check_change(g.clock.minute)


func skip_block() -> void:
	var starts: Array = g.tuning.value("weather.blocks")
	var b := g.weather.block_index(g.clock.minute)
	if b + 1 < starts.size():
		set_time(int(starts[b + 1]))
	else:
		skip_day()


func skip_day() -> void:
	g.clock.start_next_day()


func skip_season() -> void:
	var target := (g.clock.season + 1) % 4
	while g.clock.season != target:
		g.clock.start_next_day()


func fast(on: bool) -> void:
	g.clock.speed_multiplier = g.tuning.num("time.debug_fast_multiplier") if on else 1.0


func force_weather(id: String) -> void:
	g.weather.force_now(g.clock.minute, id)
	g.weather.check_change(g.clock.minute)


func set_next_weather(id: String) -> void:
	g.weather.set_next_block(g.clock.minute, id)


func set_needs(energy: float, warmth: float) -> void:
	g.needs.set_values(energy, warmth)


func drain(energy_on: bool, warmth_on: bool) -> void:
	g.needs.energy_drain_on = energy_on
	g.needs.warmth_drain_on = warmth_on


func teleport(spawn_name: String) -> void:
	g.place.travel({"map": Place.PARK, "pos": g.world.spawn(spawn_name)}, "debug")


func add_item(item: String, n: int = 1) -> int:
	return g.backpack.add(item, n)


func cabin_step(step: String, complete: bool) -> void:
	if complete:
		g.structures.debug_complete_step("test_cabin", step)
	else:
		g.structures.debug_undo_step("test_cabin", step)


## Completes, or undoes, every repair step of a building.
## Opens trail along a baked route as a ranger with a shovel and saw
## would: fells the snags standing in a gap, clears what is in the way and
## digs where the trail is missing, three tiles wide.
func open_route(route_name: String) -> void:
	for id: String in g.jobs.spot_ids():
		if bool(g.jobs.spot_row(id).get("blocks_dig", false)):
			g.jobs.spots_done[id] = true
	var pts := g.world.route(route_name)
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var n := maxi(1, ceili(a.distance_to(b) * 2.0))
		for k in n + 1:
			var p := a.lerp(b, float(k) / n)
			for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				var t := Vector2i(floori(p.x), floori(p.y)) + o
				if not g.land.obstacle_at(t).is_empty():
					clear_obstacle(t)
				if g.world.ground_at(t) != "trail" and g.world.ground_at(t) != "boards":
					if (g.tuning.value("trail.boardwalk_on") as Array).has(g.world.ground_at(t)):
						g.land._set_boardwalk(t, true)
					else:
						dig(t)


## Puts up a sign naming a place on the nearest good spot by a point.
func sign_near(at: Vector2, place: String) -> bool:
	for r in range(1, 9):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var t := Vector2i(at) + Vector2i(dx, dy)
				if g.signs.place_problem(t, "trail_sign") == "" and put_up(t, "trail_sign", place):
					return true
	return false


## A playtest start: a new game in which the First Days opening is done,
## and the old cabin, the scenic outlook, Kettle Pond and the static tower
## are found, mapped, joined by trail, repaired, signed and open. All of it
## is done in the world as a ranger would, so the park is as a player who
## got this far would find it. It ends on a fresh morning, the road to town
## open. Offered on the title screen of playtest (debug) builds.
func sites_open_start(new_seed: int = -1) -> void:
	g.new_game(new_seed)
	_first_days_done()
	# The trail out to each site, and the map of what was seen walking it.
	for r: String in PLAYTEST_ROUTES:
		open_route(r)
		for p: Vector2 in g.world.route(r):
			g.map.reveal_circle(p, PLAYTEST_SEEN)
	# Each site found, mapped, repaired, signed and opened.
	for id: String in PLAYTEST_SITES:
		var row := g.content.row("sites", id)
		g.sites.sites_found[id] = true
		g.map.mark_landmark(row["landmark"])
		if str(row["structure"]) != "":
			repair_all(row["structure"], true)
		sign_near(g.sites.site_door(id), row["landmark"])
		g.jobs.update(true)
		g.sites.open_site(id)
	# The trail jobs on the way, done by the digging above.
	for k: String in PLAYTEST_TRAIL_JOBS:
		if not g.jobs.is_done(k):
			if not g.jobs.is_active(k):
				g.jobs.add(k, "playtest")
			g.jobs.debug_finish(k)
	g.jobs.update(true)
	g.place.travel({"map": Place.PARK, "pos": g.door_front("ranger_station") + Vector2(0, 1)}, "debug")
	skip_day()
	# Their "done" cards were for the ranger who did the work, not for the
	# player starting here.
	g.jobs.cards.clear()
	g.first.skip_scenes()


## The First Days opening, done in the world: the pine cut, the park's sign
## up, the storm's mess cleared, the first can out. The park keeps the name
## it has before the sign is carved.
func _first_days_done() -> void:
	g.first.skip_greeting()
	if g.backpack.count("axe") == 0:
		g.backpack.add("axe")
		g.structures.chests["ranger_station"].remove("axe", 1)
	for i in g.tuning.integer("first_days.cuts"):
		g.jobs.work_spot(FirstDays.PINE)
	for id in ["fd_branch_1", "fd_branch_2", "fd_branch_3", "fd_leaves_1", "fd_leaves_2", "station_branch"]:
		g.jobs.work_spot(id)
	var beside: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i.ZERO]
	for off in beside:
		var t := Vector2i(g.jobs.spot_pos(FirstDays.SIGN_SPOT)) + off
		if g.signs.place_problem(t, "park_sign") == "":
			g.signs.put_up(t, "park_sign", "")
			break
	for off in beside:
		var t := Vector2i(g.jobs.spot_pos("gate_marker")) + off
		if g.park.place_problem(t) == "" and g.park.put_thing(t, "trash_can"):
			(g.structures.shelves["ranger_station"] as Inventory).remove("trash_can", 1)
			break
	for k: String in FirstDays.CHAIN:
		if not g.jobs.known.has(k):
			g.jobs.add(k, "playtest")
		g.jobs.debug_finish(k)
	g.first.skip_night()
	g.jobs.update(true)


func repair_all(structure_id: String, complete: bool) -> void:
	for st: Dictionary in g.content.row("structures", structure_id)["repair_steps"]:
		if complete:
			g.structures.debug_complete_step(structure_id, st["id"])
		else:
			g.structures.debug_undo_step(structure_id, st["id"])


func reveal_map() -> void:
	g.map.reveal_all()


func wipe_map() -> void:
	g.map.wipe()


## Clears or restores the obstacle covering a tile.
func clear_obstacle(t: Vector2i, on: bool = true) -> bool:
	if on:
		var ob := g.land.obstacle_at(t)
		if ob.is_empty():
			return false
		g.land._set_cleared(ob["origin"], ob["id"], true)
		return true
	for dx in range(0, 3):
		var o := t - Vector2i(dx, 0)
		if g.land.cleared.has(o):
			g.land._set_cleared(o, "", false)
			return true
	return false


## Digs, or undoes the digging of, one tile of trail.
func dig(t: Vector2i, on: bool = true) -> void:
	if on and g.land.can_dig(t):
		g.land._set_dug(t, true)
	elif not on and g.land.dug.has(t):
		g.land._set_dug(t, false)


func reload_tuning() -> bool:
	return g.tuning.reload()


func money(n: int) -> void:
	if n >= 0:
		g.park.money.earn(g.clock.absolute_day(), "budget", n)
	else:
		g.park.money.spend(g.clock.absolute_day(), "catalog", mini(-n, g.park.money.wallet))


## Skips to the morning of the next seventh day.
func skip_to_week_end() -> void:
	g.clock.start_next_day()
	while g.park.week_day() != g.tuning.integer("money.week_days"):
		g.clock.start_next_day()


func spawn_party(kind: String) -> Dictionary:
	var r := g.content.row("visitor_types", kind)
	var size := int(r["party"][0])
	var nights := int(r["nights"][1])
	var home := ""
	if nights > 0:
		var homes := g.park.visitors.camp_homes().keys()
		if homes.is_empty():
			return {}
		home = homes[0]
	return g.park.visitors.spawn(kind, size, home, nights)


func set_clean(pad: String, v: float) -> void:
	if g.park.pads.has(pad):
		g.park.pads[pad]["clean"] = v
		g.park.changed.emit()


func set_can(t: Vector2i, n: int) -> void:
	if g.park.things.has(t):
		g.park.things[t]["trash"] = n
		g.park.changed.emit()


func send_badger(place: String) -> bool:
	return g.park.send_badger(place)


func lose_party() -> bool:
	for p: Dictionary in g.park.visitors.parties:
		if p["state"] == "walk":
			var t := g.park.visitors._cur_tile(p)
			if t.x >= 0 and g.park.visitors.lose(p, t):
				return true
	return false


## Builds a facility at a pad at once, kit and all.
func build(pad: String) -> void:
	g.park.pads[pad] = {"state": "kit", "done": 0, "clean": 100.0}
	for i in int(g.park.fac_row(pad)["actions"]):
		g.park.build_action(pad)


## Runs the park for a number of days with the ranger doing nothing, and
## reports what happened.
func run_unattended(days: int) -> String:
	var start_wallet := g.park.money.wallet
	var visitors := 0
	var low := g.park.money.wallet
	for i in days:
		g.park.visitors.advance_to(float(g.tuning.integer("time.day_end_minute")))
		visitors += int(g.park.week["visitors"]) if g.park.week_day() == g.tuning.integer("money.week_days") - 0 else 0
		g.clock.start_next_day()
		low = mini(low, g.park.money.wallet)
	g.park.morning_lines = []
	return ContentDB.lab("lab_ran_days") % [days, start_wallet, g.park.money.wallet, low, g.park.visitors.parties.size(), g.park.badgers.size(), g.park.litter.size(), g.park.office.unread_cards().size(), g.park.office.letters.size()]


func set_hearts(person: String, hearts: int) -> void:
	g.town.met[person] = true
	g.town.friendship[person] = mini(hearts * g.tuning.integer("friendship.points_per_heart"), g.town.cap(person))


func play_event(id: String) -> void:
	if g.content.has("spoiler_heart_events", id):
		var who := str(g.life.row(id)["person"])
		if g.town.hearts(who) < int(g.life.row(id)["hearts"]):
			set_hearts(who, int(g.life.row(id)["hearts"]))
		g.life.start(id)


## Phase 6a debug tools (F1): mend the bridge; put the ranger in the canoe
## at the landing or the cart at the camp; jump to the melt, low water or
## the freeze.
func far_bank(what: String) -> String:
	match what:
		"bridge":
			g.jobs.spots_done["bridge_mend"] = true
			g.jobs.mark_dirty()
			g.jobs.refresh_spots()
			g.vehicles.update()
			return ContentDB.lab("lab_bridge_mended")
		"canoe", "cart":
			g.jobs.unlocks[what] = true
			g.place.ride("")
			g.vehicles.place_new()
			if g.place.in_town():
				g.visit.leave_town()
			if g.place.in_building():
				g.leave_building()
			if what == "canoe" and g.clock.season == 3:
				g.clock.season = 2
				g.finds._apply_seasons()
			g.vehicles.board(what)
			return ContentDB.lab("lab_in_the") % what
		"melt", "summer", "freeze":
			g.clock.season = {"melt": 0, "summer": 1, "freeze": 3}[what]
			g.clock.day = {"melt": 2, "summer": 10, "freeze": 20}[what]
			g.finds._apply_seasons()
			return ContentDB.lab("lab_season_set") % [g.clock.season_name(), g.clock.day]
	return ""


## Phase 6b debug tools (F1): go to a far-bank site or open it; set dawn,
## day, dusk or night; jump to the season's turning day (the Ring of Nine).
## Phase 6c's F1 tools: journal pages, a wandering sign, the review now,
## park status, a creature settled, the hidden things' days.
func year(what: String, arg: int = 0) -> String:
	match what:
		"page":
			g.year.take_page(arg)
			return "Page %d." % arg
		"pages":
			for n in range(1, g.tuning.integer("year.pages")):
				g.year.pages[str(n)] = g.clock.absolute_day()
				g.year.clue("ranger", "page_%d" % n)
			g._refresh_spot_rooms()
			g.far.changed.emit()
			return "Pages 1 to 8."
		"sign":
			g.year.wander_week = -1
			var was := g.year.wandered.size()
			g.year.call("_wander")
			return ContentDB.lab("lab_sign_wandered") if g.year.wandered.size() > was else ContentDB.lab("lab_no_sign_wandered")
		"review":
			g.clock.season = 3
			g.clock.day = g.tuning.integer("year.review_day")
			g.clock.set_minute(g.tuning.integer("year.review_minute"))
			g.year.reviews.erase(str(g.clock.year))
			g.year.deliver_review()
			return ContentDB.lab("lab_chief_review")
		"status":
			g.year.status = clampi(arg, 0, 4)
			g.year.status_day[str(g.year.status)] = g.clock.absolute_day()
			g.far.changed.emit()
			return "Status: %s." % g.year.status_name()
		"midsummer":
			g.clock.season = 1
			g.clock.day = g.tuning.integer("year.midsummer_day")
			g.clock.set_minute(g.tuning.integer("year.heron_from") + 5)
			g.finds._apply_seasons()
			g.sites.sites_open["beaver_ponds"] = true
			g.far.changed.emit()
			return ContentDB.lab("lab_midsummer_night")
		"bigfoot":
			g.clock.season = 3
			g.clock.day = g.tuning.integer("year.bigfoot_from_day")
			g.clock.set_minute(1320)
			g.finds._apply_seasons()
			g.facts.erase("bigfoot")
			g.place.travel({"map": Place.PARK, "pos": g.year.bigfoot_pos() + Vector2(0, 8)}, "debug")
			g.far.changed.emit()
			return ContentDB.lab("lab_deep_winter")
		"solstice":
			g.far.shadows_read["midwinter"] = true
			g._refresh_spot_rooms()
			return ContentDB.lab("lab_midwinter_shadow")
	return ""


## Settles a creature at once (its creature job finished), for F1 and tests.
func settle(c: String) -> String:
	if not g.content.has("creatures", c):
		return ContentDB.lab("lab_no_creature") % c
	var key := str(g.creatures.row(c).get("job", ""))
	if key == "":
		return ContentDB.lab("lab_no_job")
	if not g.jobs.known.has(key):
		g.jobs.add(key, "given")
	g.jobs.known[key]["finished"] = true
	g.jobs.mark_dirty()
	return "%s settled." % c


func far_site(site: String, what: String) -> String:
	match what:
		"go":
			if g.place.in_town():
				g.visit.leave_town()
			if g.place.in_building():
				g.leave_building()
			g.jobs.spots_done["bridge_mend"] = true
			g.vehicles.update()
			g.place.travel({"map": Place.PARK, "pos": g.sites.site_door(site) + Vector2(0, 1.5)}, "debug")
			g.sites.sites_found[site] = true
			g.jobs.mark_dirty()
			return "At %s." % site
		"open":
			g.sites.sites_found[site] = true
			open_site(site)
			return "Opened %s." % site
		"dawn", "day", "dusk", "night":
			var sun: Array = g.tuning.value("light.sun." + g.clock.season_name())
			var m: int = {"dawn": int(sun[0]) + 10, "day": 720, "dusk": int(sun[1]) + 10, "night": 1380}[what]
			g.clock.set_minute(m)
			g.wildlife.refresh_creatures()
			return "It's %s." % what
		"turning":
			g.clock.day = g.tuning.integer("far_sites.turning_day")
			var sun2: Array = g.tuning.value("light.sun." + g.clock.season_name())
			g.clock.set_minute(int(sun2[0]) + 10)
			return ContentDB.lab("lab_turning_day")
	return ""


func start_festival(id: String) -> void:
	var r := g.festivals.row(id)
	g.clock.season = int(r["season"])
	g.clock.day = int(r["day"])
	g.clock.set_minute(int(r["start"]))
	g.town_open = true
	if not g.place.in_town():
		g.visit.enter_town()
	if g.place.town_room() != "":
		g.visit.leave_town_room()
	g.festivals.attended.erase("%s:%d" % [id, g.clock.year])
	g.festivals.joined.erase("%s:%d" % [id, g.clock.year])
	var c: Array = r["center"]
	g.place.travel({"map": Place.TOWN, "pos": Vector2(float(c[0]) + 0.5, float(c[1]) + 0.5)}, "debug")
	g.festivals.update()


func finish_upgrade() -> void:
	if g.home.building == "":
		for u: Dictionary in g.home.upgrades_in_order():
			if not g.home.has(str(u["id"])):
				g.home.building = str(u["id"])
				break
	g.home.finish_now()
	g.home_life._after_home()


## Puts a townsperson where their routine has them now, without the walk.
func person_to_routine(person: String) -> void:
	if not g.town.people.has(person):
		g.town.place_everyone()
	var at := g.town.routine_place(person)
	var t: Vector2i = g.town.places.get(at, g.town.places["square_green"])
	g.town.people[person] = {"pos": Vector2(t) + Vector2(0.5, 0.5), "path": [], "facing": GameSession.FACING_DOWN, "goal": at}


func grow_crops() -> void:
	g.garden.grow_all()


func set_weekday(day: String) -> void:
	var want := Town.DAYS.find(day)
	while want >= 0 and g.town.weekday() != day:
		g.clock.start_next_day()


## Jumps to the next full moon's dusk.
func next_full_moon() -> void:
	g.clock.start_next_day()
	while not g.creatures.is_full_moon_day():
		g.clock.start_next_day()
	var sun: Array = g.tuning.value("light.sun." + g.clock.season_name())
	g.clock.set_minute(int(sun[1]) + 20)
	g.wildlife.morning()
	g.creatures.morning()
	g.wildlife.refresh_creatures()


func creature_hearts(c: String, n: int) -> void:
	g.creatures.points[c] = n * g.tuning.integer("creatures.points_per_heart")
	g.creatures.changed.emit()
	g.jobs.mark_dirty()


## Finishes the current step of a creature's job (adding the job first if
## it hasn't appeared). Returns what happened.
func creature_step(c: String) -> String:
	var key := str(g.creatures.row(c).get("job", ""))
	if not g.jobs.known.has(key):
		g.jobs.add(key, "given")
		return "Added " + key
	var f := g.creatures.current(c)
	if f == "":
		return ContentDB.lab("lab_no_step")
	var i := g.jobs.pages.next_step(key)
	var stp: Dictionary = g.jobs.def(key)["steps"][i]
	var want := int(stp.get("n", 1))
	if f == "trail":
		g.creatures.trail_laid = g.creatures.trail_spots().size()
		want = g.creatures.trail_laid
	if f == "burrows_filled":
		for t: Vector2i in g.creatures.burrows:
			g.creatures.filled[t] = true
		want = maxi(1, g.creatures.burrows.size())
	if str(stp["kind"]) == "have":
		g.backpack.add(str(stp["item"]), 1)
	if f == "bell_hung":
		g.creatures.bell_hung = true
	if f == "badgers_terms" and g.creatures.terms == "":
		g.creatures.terms = "beans"
	g.facts.put(f, maxi(g.creatures.fact(f), want))
	g.jobs.mark_dirty()
	g.jobs.update(true)
	return "Done: " + f


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## The game is let go (GameSession.release): the tools hold it no more.
func let_go() -> void:
	g = null
