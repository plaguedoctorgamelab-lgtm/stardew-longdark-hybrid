class_name BotSteps
extends RefCounted
## Player Bot Spec, Stage 3: how a player does each kind of job step, using
## only the bot's verbs. One solver per step kind used on the main chain.
## A step kind with no solver fails the run and names the kind: that's how a
## new kind of step gets noticed.
##
## A solver does the work and returns; the runner then asks the game whether
## the step ticked. Where to go comes from the game's own "show on map"
## (Jobs.step_pos / map_pos), as the player's clipboard would show it.

const KINDS := ["find_thing", "find", "clear", "deliver", "named", "place", "clean", "meet", "survey",
		"go_to", "repair", "dig", "join_trail", "map", "open", "sign", "pick_up", "read", "pack",
		"lay_trail", "wait_at", "light", "stock_woodpile", "clear_ash", "empty", "shoo", "settle", "keep", "furnish", "watch", "follow"]

var bot: Bot
var s: GameSession
var tries := {}   # "key#i" -> attempts


func _init(b: Bot) -> void:
	bot = b
	s = b.s


func has_solver(kind: String) -> bool:
	return KINDS.has(kind)


## Works on step i of job k. Returns false if the run failed.
func work(k: String, i: int) -> bool:
	var stp: Dictionary = s.jobs.def(k)["steps"][i]
	var kind := str(stp["kind"])
	var tk := "%s#%d" % [k, i]
	tries[tk] = int(tries.get(tk, 0)) + 1
	if not has_solver(kind):
		return bot.fail("no solver for step kind '%s' (%s step %d)" % [kind, k, i])
	bot.act("step %s #%d %s (try %d)" % [k, i, kind, tries[tk]])
	if not _fetch_needs(k):
		return bot.ok()
	# The trip for supplies took the evening: bed first, the step tomorrow.
	if bot.bed_late():
		tries[tk] -= 1
		return true
	if _done(k, i):
		return true   # gathering for the job was the step
	# Something to find that's in the station's shelf or chest: take it.
	if kind == "find_thing" and _fetch(str(stp["item"]), 1):
		return true
	for sp: String in (stp.get("spots", []) as Array) + ([stp["spot"]] if stp.has("spot") else []):
		if bool(s.jobs.spot_row(sp).get("by_rail", false)) and not s.jobs.spots_done.has(sp):
			return _by_rail(k, i, sp)
	# Spots to clean or clear: by hand or with a tool, as each spot says.
	if kind in ["clean", "clear"] and stp.has("spots"):
		for sp: String in stp["spots"]:
			if s.jobs.spots_done.has(sp) or str(s.jobs.spot_row(sp).get("where", "outdoor")) != "outdoor":
				continue
			# One a day (the last place's spans): the next waits till tomorrow.
			if s.jobs.spot_row(sp).has("waits") and not s.conditions.test(str(s.jobs.spot_row(sp)["waits"])):
				not_today[k] = s.clock.absolute_day()
				tries[tk] = 0
				return true
			var by := str(s.jobs.spot_row(sp).get("action", ""))
			if by == "x" and kind == "clear":
				return _x_at(k, i, s.jobs.spot_pos(sp))
			if by in ["hammer", "axe", "saw", "shovel"]:
				return _tool_at(k, i, stp, by)
			break
	match kind:
		"furnish":
			return _furnish(k, i, str(stp["structure"]))
		"find":
			return _find(k, i, stp)
		"map", "open":
			if stp.has("site"):
				return _site_x(k, i, stp)
			return _go_x(k, i, stp)
		"sign":
			return _sign(k, i, stp)
		"find_thing", "pick_up", "read":
			# The clipboard says where in words ("by the woodpile"): the spot
			# that gives it.
			for r: Dictionary in s.content.rows("job_spots"):
				if (r.get("gives", {}) as Dictionary).has(str(stp.get("item", "-"))) and s.jobs.spot_shown(str(r["id"])):
					return _x_at(k, i, s.jobs.spot_pos(str(r["id"])))
			return _go_x(k, i, stp)
		"repair":
			if stp.has("structure") and not stp.has("spot"):
				return _repair_structure(k, i, str(stp["structure"]))
			if stp.has("spot") and s.jobs.spot_row(str(stp["spot"])).has("furniture"):
				return _x_indoors(k, i, s.jobs.spot_row(str(stp["spot"])))
			if str(s.jobs.spot_row(str(stp.get("spot", ""))).get("action", "")) == "x" if stp.has("spot") else false:
				return _x_at(k, i, s.jobs.spot_pos(str(stp["spot"])))
			return _tool_at(k, i, stp, str(stp.get("tool", "hammer")))
		"clear":
			return _tool_at(k, i, stp, str(stp.get("tool", "axe")))
		"dig", "join_trail", "lay_trail":
			return _dig(k, i, stp)
		"deliver":
			return _deliver(k, i, stp)
		"named":
			return _named()
		"place":
			return _place(k, i, stp)
		"clean", "empty", "shoo", "clear_ash", "stock_woodpile":
			var went := _go_x(k, i, stp)
			# The old signal: lit as soon as it's clean, so its nights count.
			return _keep(k, i) if went and k == "open_last_signal" and s.jobs.spots_done.has("signal_clean") else went
		"keep":
			return _keep(k, i)
		"meet", "wait_at":
			return _meet(k, i, stp)
		"survey":
			return _survey(k, i, stp)
		"go_to":
			return _go(k, i)
		"pack":
			return _pack(k)
		"light":
			return _light(k, i, stp)
		"settle":
			return _settle(k, i, stp)
		"follow":
			return _follow_lights(k)
		"watch":
			return _watch(k, i, str(stp["structure"]))
	return bot.fail("no solver for step kind '%s'" % kind)


## Along the rails, left or right held, until the spot is in reach.
func _drive_to(at: Vector2, spot: String) -> bool:
	var stuck := 0
	bot.act("by rail to " + spot)
	while not s.vehicles.railcar_near(at):
		if not bot.ok() or s.place.riding != "railcar":
			return false   # it fell asleep at the lever, and woke somewhere else
		var was := bot.pos().x
		bot.d.step(Vector2(signf(at.x - was), 0), bot.DT)
		bot.after_frame()
		stuck = stuck + 1 if is_equal_approx(bot.pos().x, was) else 0
		if stuck > 60:
			return bot.fail("the railcar can't get to " + spot)
	return true


## A heavy load: the railcar driven alongside, then X at the spot.
func _by_rail(k: String, i: int, spot: String) -> bool:
	var at := s.jobs.spot_pos(spot)
	if not s.vehicles.railcar_near(at):
		if s.place.riding != "railcar":
			if not bot.go_near("park", s.vehicles.railcar_pos, "the railcar"):
				return false
			bot.hold_nothing()
			face(s.vehicles.railcar_pos)
			bot.x("the railcar")
			bot.d.choose("ride")
		if s.place.riding != "railcar":
			bot.act("couldn't get on the railcar: " + bot._last_message())
			return true
		if not _drive_to(at, spot):
			return false
		bot.x("off the railcar")
	if not bot.go_near("park", at, k):
		return false
	bot.hold_nothing()
	face(at)
	bot.x(spot)
	bot.d.close_all()
	bot.act("%s: %s" % [spot, bot._last_message()])
	if s.jobs.spots_done.has(spot):
		tries.erase("%s#%d" % [k, i])
	return true


## A house made a home: the crate opened, then each piece put down in it.
func _furnish(k: String, i: int, id: String) -> bool:
	if s.jobs.spot_open("siding_crate"):
		return _x_at(k, i, s.jobs.spot_pos("siding_crate")) if bot.space() == "park" else bot.go("park", s.jobs.spot_pos("siding_crate"), 1.5, k)
	# What didn't fit in the pack is on the ground by the crate.
	for t: Vector2i in s.ground.piles:
		var pile: Inventory = s.ground.piles[t]
		if not pile.slots.any(func(x: Dictionary) -> bool: return s.content.has("furniture", str(x.get("item", "")))) or Vector2(t).distance_to(s.jobs.spot_pos("siding_crate")) > 6.0:
			continue
		if not bot.go("park", Vector2(t) + Vector2(0.5, 0.5), 0.8, "what lies by the crate"):
			return false
		bot.hold_nothing()
		bot.x("the pile")
		_make_room()
		for x: Dictionary in pile.slots.duplicate(true):
			if s.content.has("furniture", str(x.get("item", ""))):
				bot.d.take(str(x["item"]))
		bot.d.close_all()
		break
	var home: Home = s.shelter_homes[id]
	var lay: InteriorLayout = s.interiors[id]
	for slot in s.backpack.size():
		var item := s.backpack.item_at(slot)
		if not s.content.has("furniture", item):
			continue
		var had := home.placed.size()
		for y in range(3, 9):
			for x in range(1, 11):
				if home.placed.size() == had and not lay.is_solid(Vector2i(x, y)) and not lay.doors.has(Vector2i(x, y)) and bot.ok():
					if bot.go("inside:" + id, Vector2(x + 0.5, y + 0.5), 0.3, "a place for the " + item) and bot.hold(item):
						bot.c("put down the " + item)
	return true


var not_today := {}   # job -> day it can't go further


## The old signal kept lit: filled when it's dry, then left to burn.
func _keep(k: String, i: int) -> bool:
	tries.erase("%s#%d" % [k, i])
	if str(s.jobs.def(k)["steps"][i]["kind"]) == "keep":
		not_today[k] = s.clock.absolute_day()
	if s.regions.signal_burning() or not s.backpack.has("lamp_oil"):
		return bot.ok()
	var at := s.jobs.spot_pos("signal_clean")
	if not bot.go_near("park", at, k):
		return false
	bot.hold_nothing()
	face(at)
	bot.x("fill the signal")
	bot.d.close_all()
	return true


## A site's last step, which takes days: the bird log (a sit in the hide a
## day) and the Hum Stones (a rainy evening, lowest note to highest).
func _settle(k: String, i: int, stp: Dictionary) -> bool:
	var site := str(stp["site"])
	var today := s.clock.absolute_day()
	tries.erase("%s#%d" % [k, i])
	match site:
		"bird_blind":
			var before := s.far.fact("bird_log")
			if not bot.go_near("park", s.jobs.spot_pos("bird_blind_hide"), k):
				return false
			face(s.jobs.spot_pos("bird_blind_hide"))
			bot.x("sit in the hide (%d days in the log)" % before)
			bot.d.close_all()
			if s.far.fact("bird_log") > before:
				dug += 1
			not_today[k] = today
		"hum_stones":
			if not s.weather.today[2] in ["rain", "storm"] or s.regions.humming() and bot.bed_late():
				not_today[k] = today
			elif bot.late():
				return true   # cold: a fire first, and the night goes on
			elif not s.regions.humming():
				bot.go_near("park", s.sites.site_door(site), k)
				bot.wait_until(mini(s.clock.minute + 30, 23 * 60))
				if bot.bed_late():
					not_today[k] = today
			else:
				for p in 5:
					var at: Vector2 = s.regions._hum_pos(site, s.regions.stone_with_pitch(p))
					if not bot.go("park", at, 0.9, k):
						return false
					face(at)
					bot.x("stone %d" % p)
				if not _done(k, i):
					not_today[k] = today
		"star_tarn":
			# A page a clear night, three nights: the day spent in the warm.
			if s.current_weather() != "clear" or s.creatures.is_full_moon_day() or s.regions.tarn_night == today:
				not_today[k] = today
				return true
			var shore: Vector2 = s.regions.spot(site) + Vector2(0.0, -1.5)
			if not _rest_until_time_for(shore):
				return false
			if not bot.go_near("park", shore, k):
				return false
			bot.wait_until(21 * 60 + 5)
			var pages := s.far.fact("star_chart")
			face(shore)
			bot.x("copy the stars (%d pages)" % pages)
			bot.d.close_all()
			if s.far.fact("star_chart") > pages:
				dug += 1
			not_today[k] = today
		"trailhead":
			if not s.far.hikers_late():
				if not _x_at(k, i, s.jobs.spot_pos("register_box")):
					return false
				if not s.far.lost.is_empty() and not s.far.hikers_late():
					not_today[k] = today   # somebody else is lost first, it says
			if s.far.hikers_late():
				var about := s.far.lost_hint()
				# Seen from a little way off, as on the screen; then up to them.
				var seen := func() -> bool: return s.far.lost.is_empty() or bot.pos().distance_to(s.far._v(s.far.lost["pos"])) < 9.0
				if not _search(about["center"], float(about["radius"]), "the late hikers", seen):
					return false
				if seen.call() and not s.far.lost.is_empty():
					var at := s.far._v(s.far.lost["pos"])
					if not bot.go_near("park", at, "the late hikers"):
						return false
					face(at)
					bot.x("walk them home")
					bot.d.close_all()
				elif bot.late():
					not_today[k] = today   # too dark to go on looking: tomorrow
		"trapper_shack":
			for n in 6:
				if _done(k, i):
					break
				if not _to_furniture(site, s.interiors[site].find("pump")):
					return false
				bot.x("the pump")
		"moose_lick":
			if s.clock.minute < 15 * 60 or s.regions.lick_moose() or not bot.late():
				if not bot.go_near("park", s.jobs.spot_pos("lick_seat"), k):
					return false
				var sun: Array = s.tuning.value("light.sun." + s.clock.season_name())
				bot.wait_until(int(sun[1]))
				if not bot.go_near("park", s.jobs.spot_pos("lick_seat"), k):
					return false
				face(s.jobs.spot_pos("lick_seat"))
				bot.x("sit and watch")
				bot.d.close_all()
			if not _done(k, i):
				not_today[k] = today
		"peat_cutting":
			if today - int(s.facts.value("day:peat_stack", today)) < 2:
				not_today[k] = today
				return true
			if not bot.go_near("park", s.jobs.spot_pos("peat_stack"), k):
				return false
			face(s.jobs.spot_pos("peat_stack"))
			bot.x("the peat")
		_:
			return bot.fail("no way known to settle %s" % site)
	return true


func _done(k: String, i: int) -> bool:
	s.jobs.update(true)
	return s.jobs.is_done(k) or bool(s.jobs.step_checks.check(k, i)["done"])


## Where the step happens, as the map shows it, in the park.
func _where(k: String, i: int) -> Vector2:
	var p := s.jobs.pages.step_pos(k, i)
	if p == Vector2.INF:
		p = s.jobs.pages.map_pos(k, i)
	return p


## Turn to face a point (a tap of the direction key).
func face(target: Vector2) -> void:
	var to := target - bot.pos()
	if to.length() < 0.01:
		return
	var dir := Vector2(signf(to.x), 0) if absf(to.x) > absf(to.y) else Vector2(0, signf(to.y))
	bot.d.step(dir, 0.0001)


func _go(k: String, i: int) -> bool:
	var p := _where(k, i)
	if p == Vector2.INF:
		return bot.fail("%s step %d has no place on the map" % [k, i])
	var stp: Dictionary = s.jobs.def(k)["steps"][i]
	return bot.go("park", p, maxf(0.8, float(stp.get("r", 2)) - 0.5), k)


## Find a place from the rumor's circle on the map: walk to its middle,
## then round the circle until it's found.
func _find(k: String, i: int, stp: Dictionary) -> bool:
	var lm := str(stp.get("landmark", ""))
	if stp.has("site"):
		lm = str(s.content.row("sites", stp["site"])["landmark"])
	var center := Vector2.INF
	var radius := 4.0
	for h: Dictionary in MapScreen.hints(s):
		if str(h.get("id", "")) == lm:
			center = h["center"]
			radius = float(h.get("radius", 4.0))
	# A place seen from a lookout is marked on the map itself.
	if center == Vector2.INF and s.map.sighted.has(lm):
		center = s.world.landmark_pos(lm)
	if center == Vector2.INF:
		center = _where(k, i)
	if center == Vector2.INF:
		return bot.fail("%s step %d: nothing on the map says where %s is" % [k, i, lm])
	return _search(center, radius, k, func() -> bool: return _done(k, i))


## Walks to the middle of a circle on the map, then round it, until `found`.
func _search(center: Vector2, radius: float, why: String, found: Callable) -> bool:
	var pts: Array[Vector2] = [center]
	for n in 8:
		pts.append(center + Vector2.from_angle(TAU * n / 8.0) * radius * 0.6)
	for p: Vector2 in pts:
		if bot.late():
			return true
		if not bot.try_go_near("park", p, why):
			if not bot.ok():
				return false
			continue
		bot.idle(0.5)
		if found.call():
			return true
	return true


## The day of a night's work is spent in the warm, till it's time to set off.
func _rest_until_time_for(target: Vector2) -> bool:
	bot.night_work = true
	var home := bot.home()
	var leave := bot.leave_for(target, 21 * 60)
	if s.clock.minute < leave and bot.space() != "inside:" + home and bot.pos().distance_to(target) < 60.0 and bot.space() == "park":
		return true   # close by already
	if s.clock.minute < leave:
		if not _to_furniture(home, s.interiors[home].find("bed")):
			return false
		bot.wait_until(bot.leave_for(target, 21 * 60))
	return true


## River and Swamp's night place: there by nine, then up to each light in turn.
func _follow_lights(k: String) -> bool:
	var today := s.clock.absolute_day()
	if not _rest_until_time_for(s.sites.site_door("lantern_hummock")):
		return false
	if not bot.go_near("park", s.sites.site_door("lantern_hummock"), k):
		return false
	bot.wait_until(21 * 60 + 5)
	var nights := s.far.fact("hummock_nights")
	for leg in 12:
		if not s.regions.lights_out():
			break
		if not bot.go("park", s.regions.light_pos(), 2.5, k):
			return false
		bot.idle(0.2)
	bot.d.close_all()
	if s.far.fact("hummock_nights") > nights:
		dug += 1
	not_today[k] = today
	return true


## A shift on watch: X at the desk, a look at a time, and the radio when
## there's smoke.
func _watch(k: String, i: int, building: String) -> bool:
	if s.clock.minute > 17 * 60:
		not_today[k] = s.clock.absolute_day()   # not by lamplight
		return true
	var lay: InteriorLayout = s.interiors[building]
	var called := false
	for n in 10:
		if _done(k, i):
			return true
		var smoke := not called and bot._last_message() in [s.content.text("ss_watch_smoke"), s.content.text("ss_watch_call_first")]
		if not _to_furniture(building, lay.find("radio" if smoke else "watch")):
			return false
		if smoke:
			face(Vector2(lay.furniture_rect(lay.find("radio")).get_center()))
		bot.x("call it in" if smoke else "a look from the watch desk")
		called = called or smoke
		bot.d.close_all()
	return true


## Something a place in the park gives (the planting's crate of starts).
func _from_a_spot(item: String) -> bool:
	for r: Dictionary in s.content.rows("job_spots"):
		var id := str(r["id"])
		if not (r.get("gives", {}) as Dictionary).has(item) or str(r.get("action", "")) != "x" or r.has("by_rail") \
				or str(r.get("where", "")) != "outdoor" or not s.jobs.spot_open(id):
			continue
		if not bot.go_near("park", s.jobs.spot_pos(id), item):
			return false
		bot.hold_nothing()
		face(s.jobs.spot_pos(id))
		bot.x("the %s, for %s" % [id, item])
		bot.d.close_all()
		return s.backpack.has(item)
	return false


var south_now := false    # set by the runner: Skull Lake South is next
var swamp_now := false    # and River and Swamp after it
var by_canoe := false     # and it's gone to down the river


var _station_only := false   # packing at the station: no trips to other chests
var _loaded := false         # packed for Skull Lake South
var _load_day := -1
var _load_tries := 0


## Packs at the station for all of Skull Lake South at once, as a player does
## for a place a day's walk away. True while there's still a crate to wait for.
func load_up() -> bool:
	if _loaded or not south_now or by_canoe:
		return false
	if _load_day == s.clock.absolute_day():
		return true
	_load_day = s.clock.absolute_day()
	_load_tries += 1
	var need := {}
	for k: String in GoldenPath.SOUTH_WAY:
		if s.jobs.is_done(k):
			continue
		var lists: Array = []   # {item: how many}, from the tables: its job may not have come yet
		for stp: Dictionary in s.content.row("jobs", k)["steps"]:
			lists.append(stp.get("items", {}))
			if str(stp["kind"]) == "sign":
				lists.append({"trail_sign": 1})
			for sp: String in (stp.get("spots", []) as Array) + ([stp["spot"]] if stp.has("spot") else []):
				if not s.jobs.spots_done.has(sp):
					lists.append(s.jobs.spot_row(sp).get("needs", {}))
			if str(stp["kind"]) == "repair" and stp.has("structure"):
				for rs: Dictionary in s.content.row("structures", str(stp["structure"]))["repair_steps"]:
					lists.append(rs["materials"])
		for n: Dictionary in lists:
			for it: String in n:
				if not it in ["firewood", "berry_start", "ford_stone"]:
					need[it] = int(need.get(it, 0)) + int(n[it])
	_station_only = true
	var short := []
	for it: String in need:
		for n in 4:
			var miss := int(need[it]) - s.backpack.count(it)
			if miss <= 0 or not _fetch(it, miss):
				break
		if s.backpack.count(it) < int(need[it]):
			short.append("%s %d of %d" % [it, s.backpack.count(it), need[it]])
	_station_only = false
	_loaded = short.is_empty() or _load_tries >= 4
	bot.act("packing for the south, try %d: %s" % [_load_tries, "all in" if short.is_empty() else "short of %s" % [short]])
	return not _loaded


## The way into Skull Lake South, with the hooked pole: the log jam on foot,
## or the chain of logs from the canoe. No job says so; the map's hint and the
## barrier do. False when there's nothing to do about it now.
func open_south() -> bool:
	if not south_now or s.regions.is_open("skull_lake_south") and s.place.riding != "canoe":
		return false
	if load_up():
		return false
	if not s.regions.is_open("skull_lake_south") and not s.backpack.has("log_pole") and not _fetch("log_pole", 1):
		return false
	if bot.late():
		return false
	if not by_canoe:
		var jam := Vector2(1205.5, 1042.0)
		if not bot.go_near("park", jam, "the log jam"):
			return bot.ok()
		bot.hold_nothing()
		bot.d.step(Vector2(0, 1), 0.0001)
		_pole("the log jam")
		return true
	if not s.jobs.unlocks.has("canoe"):
		return false
	if s.place.riding != "canoe":
		if not bot.go_near("park", s.vehicles.canoe_pos, "the canoe"):
			return bot.ok()
		bot.hold_nothing()
		face(s.vehicles.canoe_pos)
		bot.x("the canoe")
		bot.d.choose("ride")
		if s.place.riding != "canoe":
			bot.act("couldn't get in the canoe: " + bot._last_message())
			return true
	if not s.regions.is_open("skull_lake_south"):
		if not bot.walk_to(Vector2(912.5, 1043.5), 0.6, "down the river"):
			return bot.ok()
		bot.d.step(Vector2(0, 1), 0.0001)
		_pole("the chain of logs")
		if not s.regions.is_open("skull_lake_south"):
			return true
	if bot.walk_to(Vector2(906.5, 1190.5), 3.0, "to the landing"):
		bot.x("ashore")
		bot.act("ashore at %s: %s" % [bot.tile(), bot._last_message()])
	return true


func _pole(what: String) -> void:
	bot.x(what)
	if s.pending_confirm.begins_with("build_spot"):
		bot.d.confirm(true)
	bot.d.close_all()
	bot.act("%s: %s" % [what, bot._last_message()])


var dug := 0   # trail tiles dug, for the stall check
var _sought := {}   # landmark -> day last looked for


## Sites lead to sites (0.11.64): walks to a place the map hints at that isn't
## found yet, as a player does with nothing left on the clipboard. Each is
## looked for once a day. False when the map shows nothing new.
func follow_map() -> bool:
	var today := s.clock.absolute_day()
	var shown: Array = []
	for lm: String in s.map.sighted:
		shown.append({"id": lm, "center": s.world.landmark_pos(lm), "radius": 4.0})
	shown.append_array(MapScreen.hints(s))
	for h: Dictionary in shown:
		var lm := str(h.get("id", ""))
		for r: Dictionary in s.content.rows("sites"):
			var id := str(r["id"])
			if str(r["landmark"]) != lm or not _on_the_way(id) or s.sites.sites_found.has(id) or int(_sought.get(lm, -1)) == today:
				continue
			_sought[lm] = today
			bot.act("the map hints at %s" % lm)
			_search(h["center"], float(h.get("radius", 4.0)), lm, func() -> bool: return s.sites.sites_found.has(id))
			return true
	return false


## Whether the bot looks for a site: over the river, only the main way's.
func _on_the_way(id: String) -> bool:
	var region := s.regions.region_at(s.sites.site_pos(id))
	if region == "skull_lake_south":
		return south_now and s.regions.is_open(region) and GoldenPath.SOUTH_WAY.has("open_" + id)
	if region == "river_and_swamp":
		return swamp_now and GoldenPath.SWAMP_WAY.has("open_" + id)
	if region != "skull_lake_north":
		return true
	if by_canoe:
		return false
	return GoldenPath.FAR_WAY.has("open_" + id) or id == "river_landing"


## A site's map and opening: X at its building's door, or at its marker
## post or cairn; yes to "Declare it open?".
func _site_x(k: String, i: int, stp: Dictionary) -> bool:
	var row := s.content.row("sites", str(stp["site"]))
	var lm := str(row["landmark"])
	var p := Vector2.INF
	if str(row.get("structure", "")) != "":
		p = s.door_front(str(row["structure"]))
	else:
		p = landmark_object(lm)
	if p == Vector2.INF:
		return bot.fail("%s step %d: no marker for %s" % [k, i, lm])
	if not bot.go_near("park", p, k):
		return false
	bot.hold_nothing()
	# It didn't take from there last time: right up to it.
	if int(tries.get("%s#%d" % [k, i], 0)) > 1:
		bot.soft_routes = true   # the marker itself can't be stood on
		bot.go("park", p, 0.5, k)
		bot.soft_routes = false
	for n in 3:
		face(p)
		bot.x("%s %s" % [stp["kind"], lm])
		if s.pending_confirm != "" and s.pending_confirm != "sleep":
			bot.act("yes: " + s.pending_confirm)
			bot.d.confirm(true)
		bot.d.close_all()
		if _done(k, i):
			return true
	return true


## Where X reaches a landmark's post or cairn: its object's middle.
func landmark_object(lm: String) -> Vector2:
	var w := s.world
	var c0 := w.chunk_of(Vector2i(w.landmark_pos(lm)))
	var best := Vector2.INF
	var want := "landmark:" + lm
	for cy in range(c0.y - 2, c0.y + 3):
		for cx in range(c0.x - 2, c0.x + 3):
			var cc := Vector2i(cx, cy)
			for o: Array in w.objects_in_chunk(cc):
				var ot := w.object_type(str(o[2]))
				if str(ot.get("interact", "")) != want:
					continue
				var size: Array = ot["size"]
				best = Vector2(cc.x * w.chunk_size + int(o[0]) + float(size[0]) / 2.0, cc.y * w.chunk_size + int(o[1]) + float(size[1]) / 2.0)
	return best if best != Vector2.INF else w.landmark_pos(lm)


## A trail sign naming the site, put up near it.
func _sign(k: String, i: int, stp: Dictionary) -> bool:
	if not stp.has("site"):
		return _place(k, i, {"thing": "trail_sign", "r": stp.get("r", 2)})
	var lm := str(s.content.row("sites", str(stp["site"]))["landmark"])
	if not s.backpack.has("trail_sign") and not _fetch("trail_sign", 1):
		if bot.ok() and not bot.tomorrow:
			bot.act("no trail sign yet: one is ordered")
			not_today[k] = s.clock.absolute_day()
		return false
	var center := s.sites.site_pos(str(stp["site"]))
	var r := maxf(1.5, s.tuning.num("sites.sign_distance_tiles") - 1.5)
	if not bot.go("park", center, r, k) and not bot.ok():
		return false
	# A sign wants trail, or the ground beside it: the nearest such to the site.
	var by := _sign_ground(center)
	if by.x >= 0:
		bot.go("park", Vector2(by) + Vector2(0.5, 0.5), 0.6, k)
	bot.hold("trail_sign")
	# It didn't take there last time: nearer the site, on each side in turn.
	var ways: Array[Vector2i] = [Vector2i.ZERO]
	if int(tries.get("%s#%d" % [k, i], 0)) > 1:
		bot.go_near("park", s.sites.site_door(str(stp["site"])), k)
		ways = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]
	for w: Vector2i in ways:
		if w != Vector2i.ZERO:
			bot.d.step(Vector2(w), 0.0001)
		bot.c("put up the sign")
		if str(bot.d.pending_choice.get("kind", "")) == "sign_place":
			bot.act("it names " + lm)
			bot.d.choose(lm)
		bot.d.close_all()
		if _done(k, i) or not s.backpack.has("trail_sign"):
			break
	return true


func _sign_ground(center: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var r := int(s.tuning.num("sites.sign_distance_tiles")) - 2
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var t := Vector2i(center) + Vector2i(dx, dy)
			if (best.x < 0 or center.distance_to(Vector2(t)) < center.distance_to(Vector2(best))) and center.distance_to(Vector2(t)) <= r \
					and s.signs.near_trail(t) and s.signs.place_problem(t, "trail_sign") == "":
				best = t
	return best


## Walk to a spot and press X on it until the step is done.
func _x_at(k: String, i: int, p: Vector2) -> bool:
	if not bot.go_near("park", p, k):
		return false
	bot.hold_nothing()
	for n in 4:
		face(p)
		bot.x("the spot for %s" % k)
		if s.pending_confirm.begins_with("build_spot"):
			bot.act("yes: " + s.pending_confirm)
			bot.d.confirm(true)
		bot.d.close_all()
		if _done(k, i):
			break
	return true


## A spot that is a piece of furniture in a building: go in to it, and X.
func _x_indoors(k: String, i: int, row: Dictionary) -> bool:
	var where := str(row["where"])
	var lay: InteriorLayout = s.interiors[where]
	for f: Dictionary in lay.furniture:
		if str(f["kind"]) != str(row["furniture"]) and str(f["id"]) != str(row["furniture"]):
			continue
		var r := lay.furniture_rect(f)
		if not _to_furniture(where, f):
			return false
		face(Vector2(r.position) + Vector2(r.size) / 2.0)
		# Up close, till X would use this piece and not the stove beside it.
		for n in 12:
			if str(lay.furniture_near(bot.pos(), s.tuning.num("world.interact_reach_tiles")).get("id", "")) == str(f["id"]):
				break
			bot.d.step(Vector2.UP)
		bot.x("the %s for %s" % [row["furniture"], k])
		if str(bot.d.pending_choice.get("kind", "")).begins_with("rg_radio"):
			bot.d.choose("listen")   # a tower's radio asks what for first
		bot.d.close_all()
		return true
	return bot.fail("no %s in %s for %s" % [row["furniture"], where, k])


## Walk to the step's spot, face it and press X; then C if X did nothing.
func _go_x(k: String, i: int, stp: Dictionary) -> bool:
	var p := _where(k, i)
	if p == Vector2.INF:
		return bot.fail("%s step %d (%s) has no place on the map" % [k, i, stp["kind"]])
	if not bot.go_near("park", p, k):
		return false
	bot.hold_nothing()
	for n in 12:
		face(p)
		bot.x(str(stp["kind"]))
		bot.d.close_all()
		if _done(k, i) or _where(k, i) != p:
			return true
	return true


## Hold a tool, go to the spot, face it and press C until the spot is done.
func _tool_at(k: String, i: int, stp: Dictionary, tool: String) -> bool:
	if not s.backpack.has(tool):
		return bot.fail("%s step %d needs the %s, which isn't in the pack" % [k, i, tool])
	# Building a piece: short of something, it waits for the morning's crate.
	if stp.has("spot"):
		var needs: Dictionary = s.jobs.spot_row(str(stp["spot"])).get("needs", {})
		for it: String in needs:
			for n in 3:
				if s.crafting.have(it) >= int(needs[it]) or not _fetch(it, int(needs[it]) - s.backpack.count(it)):
					break
			if s.crafting.have(it) < int(needs[it]):
				bot.act("%d of %d %s for %s" % [s.crafting.have(it), needs[it], it, stp["spot"]])
				not_today[k] = s.clock.absolute_day()
		if int(not_today.get(k, -1)) == s.clock.absolute_day():
			return bot.ok()
	for target_round in 12:
		var p := _where(k, i)
		if p == Vector2.INF:
			return true
		if not bot.go_near("park", p, k):
			return false
		# The obstacle there says which tool cuts it (trunks want the saw).
		var use := tool
		var ob: Dictionary = s.land.obstacle_at(Vector2i(p.floor()))
		if not ob.is_empty():
			use = str(s.content.row("obstacles", ob["id"]).get("tool", tool))
			if not s.backpack.has(use) and not _fetch(use, 1):
				return bot.fail("%s step %d needs the %s" % [k, i, use])
		bot.hold(use)
		for n in 30:
			if bot.late():
				return true
			face(p)
			bot.c(use)
			bot.idle(0.3)
			if _done(k, i) or _where(k, i) != p:
				break
		if _done(k, i):
			return true
	return true


## A building's repair: each step's materials fetched, then the hammer at
## the door until it's open.
func _repair_structure(k: String, i: int, id: String) -> bool:
	var st := s.structures
	# Everything the repair still needs, together: what's short is ordered, and
	# if not one step can be done with what's in hand, it waits for the crate.
	var need := {}
	for step: String in st.steps_remaining(id):
		var mats: Dictionary = st.step_materials(id, step)
		for it: String in mats:
			need[it] = int(need.get(it, 0)) + int(mats[it])
	for it: String in need:
		for n in 3:
			var short := int(need[it]) - s.backpack.count(it)
			if short <= 0 or not _fetch(it, short):
				break
		if s.backpack.count(it) < int(need[it]):
			bot.act("%d of %d %s for the %s" % [s.backpack.count(it), need[it], it, id])
	# A building that goes up a part a day: today's part is done.
	if int(s.facts.value("part_day_" + id, -1)) == s.clock.absolute_day() and not st.mid_step(id):
		not_today[k] = s.clock.absolute_day()
		tries["%s#%d" % [k, i]] = 0
		return bot.ok()
	if st.choose_step(id, s.backpack) == "":
		not_today[k] = s.clock.absolute_day()
		return bot.ok()
	var door := s.door_front(id)
	if not bot.go("park", door, 1.0, "repair " + id):
		return false
	bot.hold("hammer")
	for n in 40:
		if st.is_open(id) or bot.late():
			break
		face(door - Vector2(0, 1))
		bot.c("hammer the " + id)
		bot.idle(0.2)
		if int(s.facts.value("part_day_" + id, -1)) == s.clock.absolute_day() and not st.mid_step(id):
			not_today[k] = s.clock.absolute_day()
			tries["%s#%d" % [k, i]] = 0
			break
		if not st.is_open(id) and st.choose_step(id, s.backpack) == "":
			bot.act("out of materials for " + id + ": " + bot._last_message())
			break
	return true


## Dig the gaps in a trail with the shovel: stand on the trail's end, face
## the next tile toward the far end, dig, step on, as a player would.
func _dig(k: String, i: int, stp: Dictionary) -> bool:
	if not s.backpack.has("shovel") and not _fetch("shovel", 1):
		return bot.fail("%s step %d needs the shovel" % [k, i])
	for round_n in 6:
		if _done(k, i) or bot.late():
			return true
		var gp := {}
		if str(stp["kind"]) == "join_trail" and stp.has("site"):
			gp = s.sites.trail_gap(str(stp["site"]))
		elif stp.has("gap"):
			gp = s.jobs.gap(str(stp["gap"]))
		if gp.is_empty():
			var gaps := s.jobs.pages.dig_gaps()
			if gaps.is_empty():
				return true
			gp = gaps[0]
		var a := Vector2i(int(gp["a"][0]), int(gp["a"][1])) if gp["a"] is Array else Vector2i(gp["a"])
		var b := Vector2i(int(gp["b"][0]), int(gp["b"][1])) if gp["b"] is Array else Vector2i(gp["b"])
		if not _dig_line(a, b, k):
			return bot.ok()
	return true


func _is_trail(t: Vector2i) -> bool:
	return s.world.ground_at(t) in ["trail", "boards"] or s.land.dug.has(t)


## From a (on the trail) to b, digging each tile on the way.
func _dig_line(a: Vector2i, b: Vector2i, k: String) -> bool:
	var cur := a
	if not bot.go("park", Vector2(cur) + Vector2(0.5, 0.5), 0.6, "the trail's end"):
		return false
	bot.hold("shovel")
	# Round trees and rocks, as a player digs: the way there, square by square.
	var way: Array[Vector2i] = []
	var last := cur
	for t: Vector2i in bot.plan(Vector2(b) + Vector2(0.5, 0.5), 1.0) + ([b] as Array[Vector2i]):
		if t.x != last.x and t.y != last.y:
			way.append(Vector2i(t.x, last.y))
		if t != last:
			way.append(t)
		last = t
	for nxt: Vector2i in way:
		if not bot.ok() or bot.late():
			return true
		if not _is_trail(nxt):
			if s.world.is_solid(nxt):
				bot.act("can't dig on from %s toward %s" % [cur, b])
				return true
			bot.go("park", Vector2(cur) + Vector2(0.5, 0.5), 0.3, "stand to dig")
			bot.d.step(Vector2(nxt - cur), 0.0001)
			bot.c("dig %s" % nxt)
			dug += 1
			if not _is_trail(nxt):
				bot.act("%s won't dig: %s" % [nxt, bot._last_message()])
				return true
		if not bot.go("park", Vector2(nxt) + Vector2(0.5, 0.5), 0.6, "step on"):
			return false
		cur = nxt
	return true


## Loose things on the ground (stones): the nearest ones, picked with X.
func _gather(item: String, n: int) -> bool:
	if bot.space() != "park" and not bot.go("park", bot.s.place.park_pos(), 2.0, "out to gather"):
		return false
	var today := s.clock.absolute_day()
	var at: Array[Vector2i] = []
	for t: Vector2i in s.forage.spots:
		if str(s.content.row("forage", s.forage.spots[t]).get("item", "")) == item and s.forage.has_ground(t, today):
			at.append(t)
	var from := Vector2i(bot.pos().floor())
	at.sort_custom(func(a: Vector2i, c: Vector2i) -> bool: return from.distance_squared_to(a) < from.distance_squared_to(c))
	var want := s.backpack.count(item) + n
	for t: Vector2i in at.slice(0, 25):
		if s.backpack.count(item) >= want or bot.late() or not bot.ok():
			break
		if s.forage.has_ground(t, today) and bot.try_go_near("park", Vector2(t) + Vector2(0.5, 0.5), item):
			bot.hold_nothing()
			face(Vector2(t) + Vector2(0.5, 0.5))
			bot.x("pick up " + item)
	return s.backpack.count(item) >= want


## Gather what the step asks and put it in the chest it names.
func _deliver(k: String, i: int, stp: Dictionary) -> bool:
	var items: Dictionary = stp.get("items", {})
	var chest := str(stp.get("chest", ""))
	for it: String in items:
		if s.backpack.count(it) < 1 and not _fetch(it, int(items[it])):
			# Out of season, say: tried again tomorrow, as a player would.
			bot.act("%s step %d needs %d %s and there's none to get" % [k, i, int(items[it]), it])
			not_today[k] = s.clock.absolute_day()
			return bot.ok()
	var building := chest
	var store := chest
	if chest.begins_with("ranger_station"):
		building = "ranger_station"
	building = s.jobs.pages.building_of(building)
	if not s.interiors.has(building):
		return bot.fail("%s step %d delivers to %s, which has no inside" % [k, i, chest])
	var lay: InteriorLayout = s.interiors[building]
	var f := {}
	for row: Dictionary in lay.furniture:
		if str(row["kind"]) == "chest" and str(row.get("store", building)) == store:
			f = row
	if f.is_empty():
		return bot.fail("no chest for %s in %s" % [store, building])
	if not _to_furniture(building, f):
		return false
	bot.x("open " + store)
	if bot.d.storage.get("inventory") != s.structures.chests[store]:
		return bot.fail("X by %s didn't open %s" % [f["id"], store])
	for it: String in items:
		var put := bot.d.store(it, int(items[it]))
		bot.act("put %d %s in %s" % [put, it, store])
	bot.d.close_all()
	return true


## Walk to a piece of furniture inside a building.
func to_furniture(building: String, f: Dictionary) -> bool:
	return _to_furniture(building, f)


func _to_furniture(building: String, f: Dictionary) -> bool:
	var lay: InteriorLayout = s.interiors[building]
	var r := lay.furniture_rect(f)
	# Stand right in front of it (below, as the player does), so X opens
	# this piece and not the one beside it.
	var spot := Vector2(-1, -1)
	for dx in range(r.size.x):
		for t: Vector2i in [Vector2i(r.position.x + dx, r.end.y), Vector2i(r.position.x + dx, r.position.y - 1)]:
			if spot.x < 0 and not lay.is_solid(t) and not lay.doors.has(t):
				spot = Vector2(t) + Vector2(0.5, 0.5)
	if spot.x < 0:
		spot = Vector2(r.position) + Vector2(r.size) / 2.0
		if not bot.go("inside:" + building, spot, Vector2(r.size).length() / 2.0 + 0.9, str(f["id"])):
			return false
	elif not bot.go("inside:" + building, spot, 0.2, str(f["id"])):
		return false
	bot.hold_nothing()
	var near := lay.furniture_near(bot.pos(), s.tuning.num("world.interact_reach_tiles"))
	if str(near.get("id", "")) != str(f["id"]):
		# Something else is nearer here: try the other tiles beside it.
		for t: Vector2i in _tiles_round(lay.furniture_rect(f)):
			var at := Vector2(t) + Vector2(0.5, 0.5)
			if bot.standable(t) and str(lay.furniture_near(at, s.tuning.num("world.interact_reach_tiles")).get("id", "")) == str(f["id"]) and not bot.plan(at, 0.2).is_empty():
				return bot.go("inside:" + building, at, 0.2, str(f["id"]))
		bot.act("X would reach %s, not %s" % [near.get("id", "nothing"), f["id"]])
	return true


func _tiles_round(r: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(r.position.y - 1, r.end.y + 1):
		for x in range(r.position.x - 1, r.end.x + 1):
			if not r.has_point(Vector2i(x, y)):
				out.append(Vector2i(x, y))
	return out


## The Make sheet: the carving recipe; the card asks the name.
func _named() -> bool:
	for r: Dictionary in s.content.rows("recipes"):
		if str(r["id"]).begins_with("carve_") and s.crafting.craft_problem(str(r["id"])) == "":
			bot.d.craft(str(r["id"]))
			bot.after_frame()
			return true
	return bot.fail("nothing to carve on the Make sheet (%s)" % s.crafting.craft_problem("carve_park_sign"))


func _place(k: String, i: int, stp: Dictionary) -> bool:
	var thing := str(stp["thing"])
	if not s.backpack.has(thing) and not _fetch(thing, 1):
		# It comes from the catalog, which the bot can't order from: the job is
		# set aside (golden.gd skips a step with six tries).
		bot.act("%s step %d places a %s, and there's none to get" % [k, i, thing])
		tries["%s#%d" % [k, i]] = 6
		return false
	var p := _where(k, i)
	if p == Vector2.INF:
		return bot.fail("%s step %d has no place" % [k, i])
	if not bot.go("park", p, maxf(0.8, float(stp.get("r", 2)) - 1.0), k):
		return false
	bot.hold(thing)
	bot.c("place " + thing)
	# A thing to set down may ask where: C again sets it.
	bot.idle(0.2)
	if not _done(k, i) and s.pending_confirm != "sign_place":
		bot.c("set it down")
	# A sign asks which place it names: the first one does.
	if s.pending_confirm == "sign_place":
		var opts: Array = bot.d.pending_choice.get("options", [])
		if not opts.is_empty():
			bot.act("it names %s" % opts[0]["id"])
			bot.d.choose(str(opts[0]["id"]))
	bot.d.close_all()
	return true


func _meet(k: String, i: int, stp: Dictionary) -> bool:
	if stp.has("person"):
		if not bot.talk_with(str(stp["person"])):
			return false
		return true
	return _meet_wait(k, i, stp)


func _meet_wait(k: String, i: int, stp: Dictionary) -> bool:
	var p := _where(k, i)
	if p == Vector2.INF:
		p = s.visit.gate_front()
	if not bot.go("park", p, 2.0, k):
		return false
	for n in 240:
		bot.idle(1.0)
		if _done(k, i) or bot.late():
			return true
		# They come over and talk: say bye once they've said their piece.
		if s.convo != null and not bot.d.said.is_empty():
			var who := str(bot.d.said[-1].get("person", ""))
			bot.d.said.clear()
			if who != "":
				var row := bot.d.talk_row(who)
				if not row.is_empty():
					bot.d.talk(who, str(row[0]["id"]))
		if s.pending_confirm != "":
			bot.d.confirm(true)
	return true


func _survey(k: String, i: int, stp: Dictionary) -> bool:
	var p := _where(k, i)
	if p == Vector2.INF:
		return bot.fail("%s step %d has no survey point" % [k, i])
	if not bot.go("park", p, maxf(0.6, float(stp.get("r", 3)) - 1.5), k):
		return false
	if not bot.hold("map"):
		return bot.fail("surveying needs the map")
	bot.c("survey")
	for n in 120:
		bot.idle(0.5)
		if _done(k, i) or s.surveys.survey_steps_left <= 0:
			break
	bot.d.close_all()
	return true


func _light(k: String, i: int, stp: Dictionary) -> bool:
	# One building's stove: walk in to it and press X, as a player does.
	if s.interiors.has(str(stp.get("structure", ""))):
		var building := str(stp["structure"])
		if not _to_furniture(building, (s.interiors[building] as InteriorLayout).find("stove")):
			return false
		bot.x("light the stove")
		bot.d.close_all()
		return true
	return _go_x(k, i, stp)


## Pack what the job needs from the station's shelf and chest.
func _pack(k: String) -> bool:
	return _fetch_needs(k, true)


# --- getting things --------------------------------------------------------------

## The job's materials: anything short is fetched from the station first.
func _fetch_needs(k: String, all: bool = false) -> bool:
	var need: Dictionary = s.jobs.step_checks.needs(k)
	for it: String in need:
		var want := int(need[it]) if typeof(need[it]) in [TYPE_INT, TYPE_FLOAT] else 1
		if s.backpack.count(it) < want and not _fetch(it, want - s.backpack.count(it)):
			bot.act("couldn't get %d %s for %s" % [want, it, k])
	return bot.ok()


## Gets n of a thing: from the station's shelf or chest, else made on the
## Make sheet (its inputs fetched first). False if neither works.
func _fetch(item: String, n: int) -> bool:
	# Trees are nearer than any chest, down south.
	if item == "firewood" and south_now and bot.space() == "park":
		bot.cut_firewood(s.backpack.count(item) + n)
		if s.backpack.count(item) >= n:
			return true
	if _take_from_station(item, n):
		return true
	if _from_a_spot(item):
		return true
	if _make(item, n):
		return true
	if not s.content.has("catalog", item) and s.content.has("forage", item):
		return _gather(item, n)
	if _from_town(item, n):
		return true
	_order(item, n)
	return false


## What only the Outfitters sells (rope). The bot doesn't shop in town: the
## coins are paid without the trip, and the log says so.
func _from_town(item: String, n: int) -> bool:
	if s.content.has("catalog", item):
		return false
	for row: Dictionary in s.content.row("shops", "outfitters")["sells"]:
		var cost := int(row.get("price", 0)) * n
		if str(row.get("item", "")) != item or row.has("count") or s.park.money.wallet < cost:
			continue
		s.park.money.wallet -= cost
		s.backpack.add(item, n)
		bot.act("bought %d %s for %d (setup: the trip to town isn't played)" % [n, item, cost])
		return true
	return false


var _ordered_day := {}   # item -> day ordered


## The catalog desk in the station: order supplies (they come in the next
## morning). Once a day per thing.
func _order(item: String, n: int) -> void:
	if not s.content.has("catalog", item) or int(_ordered_day.get(item, -1)) == s.clock.absolute_day():
		return
	var row := s.content.row("catalog", item)
	if str(row.get("kind", "")) != "supply":
		return
	var lay: InteriorLayout = s.interiors["ranger_station"]
	var desk := lay.find("catalog")
	if desk.is_empty() or not _to_furniture("ranger_station", desk):
		return
	bot.x("the catalog desk")
	if str(bot.d.pending_list.get("kind", "")) != "catalog":
		bot.act("the catalog didn't open: " + bot._last_message())
		bot.d.close_all()
		return
	var per := maxi(1, int(row.get("count", 1)))
	var times := ceili(float(n) / float(per)) + (2 if per == 1 else 0)
	var bought := 0
	for t in times:
		if s.park.money.wallet < int(row.get("price", 0)):
			break
		var before := s.park.money.wallet
		bot.d.choose_list(item)
		bot.d.pending_list = {"kind": "catalog"}
		if s.park.money.wallet < before:
			bought += 1
	_ordered_day[item] = s.clock.absolute_day()
	bot.act("ordered %d x %s from the catalog" % [bought, item])
	bot.d.close_all()


## The Make sheet (K): a recipe that makes this, its inputs fetched first.
func _make(item: String, n: int, depth: int = 0) -> bool:
	if depth > 2:
		return false
	for r: Dictionary in s.content.rows("recipes"):
		var res: Dictionary = r.get("result", {})
		if str(res.get("item", "")) != item or not s.crafting.recipes_known.has(str(r["id"])):
			continue
		if str(r.get("station", "anywhere")) != "anywhere":
			continue
		var made := 0
		var times := ceili(float(n) / float(maxi(1, int(res.get("count", 1)))))
		for t in times:
			for inp: String in r["inputs"]:
				var want := int(r["inputs"][inp])
				if s.backpack.count(inp) < want:
					if not _take_from_station(inp, want - s.backpack.count(inp)) and not _make(inp, want - s.backpack.count(inp), depth + 1):
						break
			if s.crafting.craft_problem(str(r["id"])) != "":
				break
			bot.act("make %s" % r["id"])
			bot.d.craft(str(r["id"]))
			made += 1
		return made > 0 and s.backpack.count(item) > 0
	return false


## Takes up to n of a thing kept in the building the ranger is in (its chests
## and wood box), with no trip elsewhere.
func take_here(id: String, item: String, n: int) -> int:
	var got := 0
	var lay: InteriorLayout = s.interiors[id]
	for row: Dictionary in lay.furniture:
		if got >= n:
			break
		var st := str(row.get("store", id))
		if not str(row["kind"]) in ["chest", "shelf", "wood_box"]:
			continue
		var box: Variant = s.structures.shelves.get(st) if str(row["kind"]) == "shelf" else s.structures.chests.get(st)
		if box == null or (box as Inventory).count(item) == 0 or not _to_furniture(id, row):
			continue
		bot.d.storage = {}
		bot.x("open the " + str(row["kind"]))
		if not bot.d.storage.is_empty():
			got += bot.d.take(item, n - got)
		bot.d.close_all()
	bot.act("took %d %s from %s" % [got, item, id])
	return got


## Takes n of a thing from the station's shelf or chest. False if there's none.
func _take_from_station(item: String, n: int) -> bool:
	# The station first, then any open building whose chest holds it (the
	# saw waits in the old cabin's chest).
	var st := ""
	var where := ""
	var order: Array[String] = ["ranger_station"]
	for id: String in s.structures.ids():
		if not _station_only and id != "ranger_station" and s.structures.is_open(id) and s.interiors.has(id):
			order.append(id)
	for id: String in order:
		if s.structures.shelves.has(id) and (s.structures.shelves[id] as Inventory).count(item) > 0:
			st = id
			where = "shelf"
		elif s.structures.chests.has(id) and (s.structures.chests[id] as Inventory).count(item) > 0:
			st = id
			where = "chest"
		if st != "":
			break
	if where == "":
		return false
	var lay: InteriorLayout = s.interiors[st]
	var f := {}
	for row: Dictionary in lay.furniture:
		if str(row["kind"]) == where and str(row.get("store", st)) == st:
			f = row
	if f.is_empty() or not _to_furniture(st, f):
		return false
	bot.x("open the " + where)
	var got := bot.d.take(item, n)
	if got == 0 and where == "shelf":
		# The supply shelf is where orders come: what's put away goes in the
		# chest (0.11.85: postcards and sticks filled it, and no order fitted).
		bot.d.close_all()
		var made := false
		for row: Dictionary in lay.furniture:
			if not made and str(row["kind"]) == "chest" and str(row.get("store", st)) == st and _to_furniture(st, row):
				bot.x("open the chest")
				made = _make_room()
				bot.d.close_all()
		if made and _to_furniture(st, f):
			bot.x("open the shelf")
			got = bot.d.take(item, n)
	elif got == 0 and _make_room():
		got = bot.d.take(item, n)
	bot.act("took %d %s from the %s" % [got, item, where])
	bot.d.close_all()
	return got > 0


## A full pack, with a shelf or chest open: put away what's only being
## carried about (postcards, forage and armfuls of sticks), as a player does.
## A pack nearly full: what isn't needed goes in the chest of the building it
## woke in.
func tidy_pack() -> void:
	var here := s.place.building()
	if here == "" or s.backpack.slots.count({}) >= 5:
		return
	for row: Dictionary in (s.interiors[here] as InteriorLayout).furniture:
		if str(row["kind"]) == "chest" and str(row.get("store", here)) == here and _to_furniture(here, row):
			bot.x("open the chest")
			_make_room()
			bot.d.close_all()
			return


func _make_room() -> bool:
	var put := 0
	for i in s.backpack.size():
		var it := s.backpack.item_at(i)
		if it.begins_with("pc_") or it == "sticks" or s.content.has("forage", it):
			put += bot.d.store(it, maxi(0, s.backpack.count(it) - (20 if it == "sticks" else 0)))
	bot.act("put away %d things to make room" % put)
	return put > 0
