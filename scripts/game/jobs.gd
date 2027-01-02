class_name Jobs
extends RefCounted
## The jobs module (jobs spec, 19 November 2026). The only thing that decides
## what a job is. Jobs are content data: hand-written jobs (jobs, spoiler_jobs),
## templates filled from the park (job_templates), typed steps (job_steps) and
## rewards (rewards). Progress is worked out from the world; a step that stays
## done is recorded the first time it is true and never undone. The Jobs page,
## the pinned note, the map, the toasts and the cards all read from here or
## listen to the five signals.

signal job_added(key: String, source: String)
signal step_done(key: String, step: int)
signal step_undone(key: String, step: int)
signal job_done(key: String)
signal job_retired(key: String)
signal toast(icon: String, color: Color, text: String, sound: String)
signal noticed_now(key: String)
signal spots_changed
signal spot_worked(id: String)   # a spot worked (each cut of the pine too): its little effect plays

const TYPE_ORDER: Array[String] = ["exploring", "upkeep", "trail", "visitor", "townsfolk", "creature"]

var _s: WeakRef
var known: Dictionary = {}          # key -> job state, see _new_state
var order: Array[String] = []       # keys, in the order they were added
var spots_done: Dictionary = {}     # spot id -> true
var unlocks: Dictionary = {}        # unlock id -> true: catalog, catalog_bench ...
var rewards: JobRewards              # what finishing one gives
var step_checks: JobSteps            # whether a step is done
var templates: JobTemplates          # where the template ones fit
var pages: JobPages                  # what the screens read
var travel_open: Dictionary = {}    # travel place id -> true
var seen_landmarks: Dictionary = {} # landmark id -> true: come within finding distance
var noticed_seen: Dictionary = {}   # noticeable id -> true
var more_given: Dictionary = {}     # something-more id -> true
var pinned: String = ""             # the job the player pinned, or ""
var working: String = ""            # the job last made progress on
var cards: Array = []               # finishing and season cards waiting to be shown
var draws_today: Dictionary = {}    # type -> day last drawn
var _rows: Dictionary = {}          # hand-written job id -> row
var _tpl: Dictionary = {}           # template id -> row
var _spots: Dictionary = {}         # spot id -> row
var _piece_jobs: Dictionary = {}    # new piece's spot id -> [job ids that build it]
var _defs: Dictionary = {}          # key -> filled definition, cached
var _dirty: bool = true
var _since: float = 0.0
var rng := RandomNumberGenerator.new()
# Talking and Favors spec: what the Chief asks is a choice. His upkeep and
# trail jobs, and the template ones, are pinned on the station note board,
# Take it or Leave it; a note left stays up until the season turns. The
# radio's lost party is Take it or Leave it too.
var offers: Array = []              # {"id"} or {"tpl", "blanks"}, with "day"
var lost_offer: int = -1            # the lost party offered on the radio, or -1
var auto_take: bool = false         # tests: offers are taken as they come, as before


func _init(session: GameSession) -> void:
	_s = weakref(session)
	rewards = JobRewards.new(session)
	step_checks = JobSteps.new(session)
	templates = JobTemplates.new(session)
	pages = JobPages.new(session)
	var c := session.content
	for r: Dictionary in c.rows("jobs") + c.rows("spoiler_jobs") + c.rows("town_favors") + c.rows("creature_jobs"):
		_rows[r["id"]] = r
	for r: Dictionary in c.rows("job_templates"):
		_tpl[r["id"]] = r
	for r: Dictionary in c.rows("job_spots") + c.rows("spoiler_job_spots"):
		_spots[r["id"]] = r
	spots_changed.connect(sync_blocks)
	# A new piece (nothing there until it's built, and it takes things) only
	# shows once a job asks for it (tracker #131: a dock went up at the pond
	# while the ranger was picking up litter, before any job wanted one).
	for k: String in _rows:
		for stp: Dictionary in _rows[k].get("steps", []):
			var sp := str(stp.get("spot", ""))
			if sp == "" or not _spots.has(sp) or not is_new_piece(sp):
				continue
			if not _piece_jobs.has(sp):
				_piece_jobs[sp] = []
			(_piece_jobs[sp] as Array).append(k)


## Spots marked "blocks" (the fire road's gate, tracker #167) are solid
## until they are done. Called whenever spots change and after a load.
func sync_blocks() -> void:
	var g := s()
	if g == null or g.world == null:
		return
	var changed := false
	for id: String in _spots:
		var r: Dictionary = _spots[id]
		if not bool(r.get("blocks", false)) or str(r.get("where", "")) != "outdoor":
			continue
		var on := not spots_done.has(id) and g.conditions.test(str(r.get("shows", "")))
		for y in int(r["size"][1]):
			for x in int(r["size"][0]):
				var t := Vector2i(int(r["pos"][0]) + x, int(r["pos"][1]) + y)
				if g.world.is_blocked(t) != on:
					g.world.set_blocked(t, on)
					changed = true
	# Visitors' trail network walks through an open gate, never a shut one.
	if changed and g.park != null and g.park.net != null:
		g.park.net.mark_dirty()


## A spot that is nothing until built and takes things to build.
func is_new_piece(id: String) -> bool:
	var r: Dictionary = _spots.get(id, {})
	return not r.is_empty() and str(r.get("sprite", "")) == "" and str(r.get("sprite_done", "")) != "" \
			and not (r.get("needs", {}) as Dictionary).is_empty()


## Whether a new piece has been asked for: a job that builds it is under
## way or done. Spots that aren't new pieces are always asked for.
func piece_asked(id: String) -> bool:
	if not _piece_jobs.has(id):
		return true
	for k: String in _piece_jobs[id]:
		if known.has(k):
			return true
	return false


## A new piece's name, from the job that builds it ("A dock for Kettle Pond").
func piece_name(id: String) -> String:
	if not _piece_jobs.has(id):
		return id
	return _t(str(_rows[str(_piece_jobs[id][0])]["name"]))


func s() -> GameSession:
	return _s.get_ref()


func _t(id: String, args: Dictionary = {}) -> String:
	return s().content.text(id, args)


# --- starting, saving --------------------------------------------------------------

func new_game() -> void:
	known = {}
	order = []
	spots_done = {}
	unlocks = {}
	travel_open = {}
	seen_landmarks = {}
	noticed_seen = {}
	more_given = {}
	pinned = ""
	working = ""
	cards = []
	draws_today = {}
	offers = []
	lost_offer = -1
	_defs = {}
	_dirty = true
	update(true)
	spots_changed.emit()


func to_dict() -> Dictionary:
	var jobs := []
	for k: String in order:
		jobs.append(known[k])
	return {"jobs": jobs, "spots": spots_done.keys(), "unlocks": unlocks.keys(), "travel": travel_open.keys(),
		"seen": seen_landmarks.keys(), "noticed": noticed_seen.keys(), "more": more_given.keys(),
		"pinned": pinned, "working": working, "draws": draws_today.duplicate(), "offers": offers.duplicate(true), "lost_offer": lost_offer}


func from_dict(d: Dictionary) -> void:
	known = {}
	order = []
	_defs = {}
	for e: Variant in d["jobs"]:
		var st: Dictionary = (e as Dictionary).duplicate(true)
		var k := str(st["key"])
		known[k] = st
		order.append(k)
	spots_done = _set_of(d["spots"])
	unlocks = _set_of(d["unlocks"])
	travel_open = _set_of(d["travel"])
	seen_landmarks = _set_of(d["seen"])
	noticed_seen = _set_of(d["noticed"])
	more_given = _set_of(d["more"])
	# A job let go on loading (SaveSystem.drop_unknown) is let go here too.
	pinned = str(d["pinned"]) if known.has(str(d["pinned"])) else ""
	working = str(d["working"]) if known.has(str(d["working"])) else ""
	draws_today = (d["draws"] as Dictionary).duplicate()
	offers = (d["offers"] as Array).duplicate(true)
	lost_offer = int(d["lost_offer"])
	cards = []
	_dirty = true


## The spots were loaded: the solid ones, the rooms and the views follow.
func mark_spots() -> void:
	spots_changed.emit()


func _set_of(a: Variant) -> Dictionary:
	var out := {}
	for v: Variant in a:
		out[str(v)] = true
	return out


# --- definitions -------------------------------------------------------------------

## The job's definition, with any template blanks filled: {id, key, type,
## giver, name, note, size, steps, rewards, more, season, handy, noticed}.
func def(key: String) -> Dictionary:
	if _defs.has(key):
		return _defs[key]
	if not known.has(key):
		return {}
	var st: Dictionary = known[key]
	var d := {}
	if bool(st.get("tpl", false)):
		d = _fill_template(_tpl[st["id"]], st.get("blanks", {}))
	else:
		var r: Dictionary = _rows[st["id"]]
		d = r.duplicate(true)
		d["name"] = _t(r["name"])
		d["note"] = _t(r["note"])
		d["giver"] = str(r.get("giver", s().content.row("job_types", r["type"])["giver"]))
		# A Townsfolk Favor is signed by the person who asked.
		if r.has("from"):
			d["giver_name"] = str(s().content.row("townsfolk", r["from"])["name"])
	d["key"] = key
	_defs[key] = d
	return d


func _fill_template(r: Dictionary, blanks: Dictionary) -> Dictionary:
	var d := r.duplicate(true)
	var args := {}
	for b: String in blanks:
		args[b] = blanks[b]
	d["name"] = _t(r["name"], args)
	var notes: Array = r["notes"]
	var pick := int(blanks.get("_note", 0)) % notes.size()
	d["note"] = _t(notes[pick], args)
	d["giver"] = str(r.get("giver", "")) if str(r.get("giver", "")) != "" else str(s().content.row("job_types", r["type"])["giver"])
	if blanks.has("_giver"):
		d["giver_name"] = str(blanks["_giver"])
	d["steps"] = _fill(d["steps"], args)
	# The rewards' blanks too: "friendship with {person}" stopped a parcel
	# favor dead as it paid (tracker #71).
	if d.has("rewards"):
		d["rewards"] = _fill(d["rewards"], args)
	d["season"] = "template"
	return d


func _fill(v: Variant, args: Dictionary) -> Variant:
	if v is String:
		var sv := v as String
		if sv.begins_with("{") and sv.ends_with("}") and args.has(sv.substr(1, sv.length() - 2)):
			return args[sv.substr(1, sv.length() - 2)]
		# A blank inside a longer string ("place:{site_id}") is filled in
		# as text (tracker #16, #24: these were left unfilled, so the job
		# looked nowhere and never counted a can or bench).
		for a: String in args:
			sv = sv.replace("{" + a + "}", str(args[a]))
		return sv
	if v is Array:
		var out := []
		for e: Variant in v:
			out.append(_fill(e, args))
		return out
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = _fill(v[k], args)
		return out
	return v


func step_label(key: String, i: int) -> String:
	var d := def(key)
	var stp: Dictionary = d["steps"][i]
	var args := {}
	if known.has(key):
		args = (known[key].get("blanks", {}) as Dictionary).duplicate()
	if str(stp.get("at", "")) == "busiest":
		args["place"] = s().park.place_name(busiest_for(key))
	# Town Talk Spec: a company favor's step says when and where.
	if str(stp["kind"]) in ["spend", "trip"] and s().ledger.is_company(key):
		var pl := s().ledger.appointment(key)
		if not pl.is_empty():
			return _t(stp["label"], args) + " (" + s().ledger.meet_words(key, pl) + ")"
	return _t(stp["label"], args)


func type_row(key: String) -> Dictionary:
	return s().content.row("job_types", def(key)["type"])


func type_color(type_id: String) -> Color:
	return Color.html("#" + str(s().content.row("job_types", type_id)["color"]))


func giver_name(key: String) -> String:
	var d := def(key)
	if d.has("giver_name"):
		return str(d["giver_name"])
	return _t(s().content.row("givers", d["giver"])["name"])


func giver_how(key: String) -> String:
	return str(s().content.row("givers", def(key)["giver"])["how"])


# --- adding jobs ---------------------------------------------------------------------

func _new_state(id: String, tpl: bool, blanks: Dictionary, source: String) -> Dictionary:
	var g := s()
	return {"key": "", "id": id, "tpl": tpl, "blanks": blanks, "source": source, "day": g.clock.absolute_day(),
		"season": g.clock.season, "year": g.clock.year, "steps_done": {}, "broken": {}, "counts": {}, "q": {}, "base": {}, "live": {},
		"finished": false, "fin_day": -1, "fin_season": -1, "paid": false, "given": [], "new": true, "noticed": source == "noticed"}


## Adds a hand-written job by id. False if it is already known.
func add(id: String, source: String) -> bool:
	if known.has(id) or not _rows.has(id):
		return false
	var st := _new_state(id, false, {}, source)
	st["key"] = id
	_put(st)
	var r: Dictionary = _rows[id]
	_on_add(id, r.get("on_add", []))
	return true


func _put(st: Dictionary) -> void:
	var k: String = st["key"]
	known[k] = st
	order.append(k)
	_defs.erase(k)
	_take_base(k)
	_dirty = true
	var d := def(k)
	if bool(st["noticed"]):
		toast.emit(type_row(k)["icon"], type_color(d["type"]), _t("jt_noted", {"name": d["name"]}), "pencil")
		noticed_now.emit(k)
	else:
		toast.emit(type_row(k)["icon"], type_color(d["type"]), _t("jt_new_job", {"name": d["name"]}), "paper")
	job_added.emit(k, str(st["source"]))
	s().first.on_job_added(k)
	spots_changed.emit()


## What a job sets going when it appears (D3 actions): a rumor on the map,
## litter to pick up.
func _on_add(key: String, on_add: Array) -> void:
	s().actions.do_all(on_add, {"job": key})


## Records the counts a step measures from: things already standing, so
## "2 more trash cans" means more.
func _take_base(key: String) -> void:
	var d := def(key)
	var st: Dictionary = known[key]
	for i in (d["steps"] as Array).size():
		var stp: Dictionary = d["steps"][i]
		if stp["kind"] == "place" and bool(stp.get("more_than_now", false)):
			st["base"][str(i)] = step_checks._count_placed(key, stp)


func is_active(key: String) -> bool:
	return known.has(key) and not bool(known[key]["finished"])


func is_done(key: String) -> bool:
	return known.has(key) and bool(known[key]["finished"])


# --- conditions ---------------------------------------------------------------------

## The condition heads the jobs own (D3: read by session.conditions).
func register_conditions(c: Conditions) -> void:
	c.register("job_done", "jobs", func(a: String) -> bool: return is_done(a))
	c.register("job_active", "jobs", func(a: String) -> bool: return is_active(a))
	c.register("not_done", "jobs", func(a: String) -> bool: return not is_done(a))
	c.register("favor", "jobs", func(a: String) -> bool: return known.has(a))
	c.register("spot_done", "jobs", func(a: String) -> bool: return spots_done.has(a))
	# Site Jobs Rework: "days_since:spot,n": n days or more since a spot was done.
	c.register("days_since", "jobs", func(a: String) -> bool:
		var dp := a.split(",")
		return dp.size() == 2 and spots_done.has(dp[0]) and s().facts.has("day:" + dp[0]) \
				and s().clock.absolute_day() - int(s().facts.value("day:" + dp[0])) >= int(dp[1]))
	# "step_open:job,i": the job is on the clipboard and step i isn't done.
	c.register("step_open", "jobs", func(a: String) -> bool:
		var parts := a.split(",")
		return parts.size() == 2 and is_active(parts[0]) and not bool(step_checks.check(parts[0], int(parts[1]))["done"]))
	c.register("rain_recent", "jobs", func(_a: String) -> bool: return s().facts.has("rain_day") and int(s().facts.value("rain_day")) >= s().clock.absolute_day() - 1)
	c.register("scouts_camped", "jobs", func(_a: String) -> bool: return not _scout_party().is_empty())
	c.register("site_open_any_building", "jobs", func(_a: String) -> bool: return not _open_buildings().is_empty())
	# The opening is over: the gate survey (or the tests' old first job).
	c.register("start_done", "jobs", func(_a: String) -> bool: return is_done("station_shipshape") or is_done("fd_survey"))


## Stock delivered for a job is used once the job is done, so it can't be
## taken back out of the chest (tracker #59).
func _use_up_stock(d: Dictionary) -> void:
	var g := s()
	for stp: Dictionary in d.get("steps", []):
		if str(stp["kind"]) != "deliver" or stp.has("spot") or not stp.has("chest") or bool(stp.get("keep", false)):
			continue
		var chests: Array[String] = []
		if str(stp["chest"]) == "open_buildings":
			chests = _open_buildings()
		else:
			chests.append(str(stp["chest"]))
		for c in chests:
			if not g.structures.chests.has(c):
				continue
			var inv: Inventory = g.structures.chests[c]
			for it: String in stp["items"]:
				var n := mini(inv.count(it), int(stp["items"][it]))
				if n > 0:
					inv.remove(it, n)


func _open_buildings() -> Array[String]:
	var g := s()
	var out: Array[String] = []
	for id in g.structures.ids():
		if id != "ranger_station" and g.structures.is_open(id):
			out.append(id)
	return out


func _scout_party() -> Dictionary:
	for p: Dictionary in s().park.visitors.parties:
		if str(p["kind"]) == "scout_troop" and str(p.get("home", "")) != "" and not bool(p.get("gone", false)):
			return p
	return {}


# --- places ----------------------------------------------------------------------------

## A place named in job data, in tiles, or Vector2.INF when it is not known.
func _where(key: String, at: String) -> Vector2:
	var g := s()
	if at.begins_with("spot:"):
		return spot_pos(at.trim_prefix("spot:"))
	if at.begins_with("spawn:"):
		return g.world.spawn(at.trim_prefix("spawn:"))
	if at.begins_with("place:"):
		var pl := at.trim_prefix("place:")
		if pl != "gate" and not g.content.has("sites", pl):
			return Vector2.INF
		return g.park.place_spot(pl)
	if at.begins_with("pad:"):
		return g.park.pad_center(at.trim_prefix("pad:"))
	if at.begins_with("point_xy:"):
		var xy := at.trim_prefix("point_xy:").split(",")
		return Vector2(float(xy[0]) + 0.5, float(xy[1]) + 0.5)
	if at.begins_with("point:"):
		return _point(at.trim_prefix("point:"), 0)
	if at == "scout_camp":
		if known.has(key) and (known[key]["blanks"] as Dictionary).has("camp_x"):
			return Vector2(float(known[key]["blanks"]["camp_x"]), float(known[key]["blanks"]["camp_y"]))
		var p := _scout_party()
		if p.is_empty():
			return Vector2.INF
		var home := g.park.place_spot(g.park.visitors._home_place(p))
		if known.has(key):
			known[key]["blanks"]["camp_x"] = home.x
			known[key]["blanks"]["camp_y"] = home.y
		return home
	if at == "lost":
		var lost: Dictionary = g.park.visitors.lost
		if lost.is_empty():
			return Vector2.INF
		return lost["center"] as Vector2
	if at == "busiest":
		return g.park.place_spot(busiest_for(key))
	return Vector2.INF


## The busiest place, chosen once when a job first asks and kept, so the
## step can name it and it doesn't move under the ranger (tracker #62).
func busiest_for(key: String) -> String:
	if not known.has(key):
		return _busiest()
	var b: Dictionary = known[key].get("blanks", {})
	if not b.has("busiest"):
		b["busiest"] = _busiest()
		known[key]["blanks"] = b
	return str(b["busiest"])


func _point(name: String, idx: int) -> Vector2:
	var pts: Dictionary = s().world.meta.get("trail_job_points", {})
	if not pts.has(name):
		return Vector2.INF
	var v: Array = pts[name]
	if v.size() > 0 and v[0] is Array:
		v = v[idx]
	return Vector2(float(v[0]) + 0.5, float(v[1]) + 0.5)


func _busiest() -> String:
	var g := s()
	var best := "gate"
	var most := -1
	for id: String in g.sites.open_in_reach():
		var n := 0
		for t: Vector2i in g.park.things:
			if g.park.place_of(Vector2(t)) == id:
				n += 1
		if n > most:
			most = n
			best = id
	return best


func gap(name: String) -> Dictionary:
	return (s().world.meta.get("trail_job_gaps", {}) as Dictionary).get(name, {})


# --- spots ----------------------------------------------------------------------------

func spot_row(id: String) -> Dictionary:
	return _spots.get(id, {})


func spot_ids() -> Array:
	return _spots.keys()


func spot_pos(id: String) -> Vector2:
	var r := spot_row(id)
	if r.is_empty():
		return Vector2.INF
	if str(r["where"]) != "outdoor":
		return s().door_front(r["where"])
	var p: Variant = r.get("pos", [0, 0])
	if r.has("pos_before") and not s().conditions.test(str(r["pos_before"]["until"])):
		p = r["pos_before"]["pos"]
	if p is String:
		var parts := (p as String).split(":")
		return _point(parts[1], int(parts[2]))
	return Vector2(float(p[0]) + float(r["size"][0]) / 2.0, float(p[1]) + 0.5)


func spot_tile(id: String) -> Vector2i:
	var p := spot_pos(id)
	var r := spot_row(id)
	if p is Vector2 and r.has("size"):
		return Vector2i(floori(p.x - float(r["size"][0]) / 2.0), floori(p.y))
	return Vector2i(floori(p.x), floori(p.y))


## Whether a spot is shown in the world now: not done (or done with a
## picture of after), and its condition holds.
func spot_shown(id: String) -> bool:
	var r := spot_row(id)
	if r.is_empty():
		return false
	if spots_done.has(id) and str(r.get("sprite_done", "")) == "":
		return false
	if not spots_done.has(id) and not piece_asked(id):
		return false
	return s().conditions.test(str(r.get("shows", "")))


## Whether a spot is there to work on now.
func spot_open(id: String) -> bool:
	return not spots_done.has(id) and spot_shown(id) and str(spot_row(id).get("action", "")) != ""


func spot_sprite(id: String) -> String:
	var r := spot_row(id)
	if spots_done.has(id):
		# The sugar shack, steaming while the sap boils (Hollowpine Woods).
		if r.has("sprite_busy") and s().regions.busy(id):
			return str(r["sprite_busy"])
		for look: Array in r.get("grown", []):   # what was planted, by its age and the season
			if s().conditions.test(str(look[0])):
				return str(look[1])
		return str(r.get("sprite_done", ""))
	# A spot worked in several goes (the downed pine): a picture for each.
	if r.has("stages"):
		var st: Array = r["stages"]
		return str(st[clampi(hits_on(id), 0, st.size() - 1)])
	if r.has("sprite_winter") and s().clock.season_name() == "winter":
		return str(r["sprite_winter"])
	if r.has("sprite_autumn") and s().clock.season_name() == "autumn":
		return str(r["sprite_autumn"])
	return str(r.get("sprite", ""))


## The land changed under the spots (a region opened): what blocks, and what
## the world draws, are looked at again.
func refresh_spots() -> void:
	spots_changed.emit()


## How far past the hand a spot still counts.
func spot_slack() -> float:
	return s().tuning.num("world.spot_slack_tiles")


## The outdoor spot in reach for an action ("x", "axe" or "hammer"), or "".
func spot_in_reach(action: String, pos: Vector2, reach: float) -> String:
	var best := ""
	var best_d := reach + spot_slack()
	for id: String in _spots:
		var r: Dictionary = _spots[id]
		if str(r["where"]) != "outdoor" or str(r.get("action", "")) != action or not spot_open(id):
			continue
		var d := pos.distance_to(s().regions._nearest_on(id, pos) if r.has("along") else spot_pos(id))
		if d <= best_d:
			best_d = d
			best = id
	return best


## Works a spot: tidies it, chops it, knocks it open. Returns the text to
## say, or "" if it could not be done.
func work_spot(id: String) -> String:
	var g := s()
	var r := spot_row(id)
	if r.is_empty() or spots_done.has(id):
		return ""
	# A gate bolted on one side (the Station Road gate opens from the woods,
	# to its west): from_side is the way to stand from it.
	if r.has("from_side") and not g.place.in_building() \
			and (g.place.park_pos() - spot_pos(id)).dot(Vector2(float(r["from_side"][0]), float(r["from_side"][1]))) <= 0.0:
		g.tell(_t("hw_gate_other_side"))
		return ""
	# Not yet: it waits for something, and says so (the last place's key).
	if r.has("waits") and not g.conditions.test(str(r["waits"])):
		g.tell(_t(str(r["waits_text"])))
		return ""
	if bool(r.get("by_rail", false)) and g.vehicles.rail_refusal(id, r.get("gives", {})) != "":
		g.tell(g.vehicles.rail_refusal(id, r.get("gives", {})))
		return ""
	var needs := step_checks.spot_needs(r)
	# Say everything it takes and what's short, not just the first thing
	# missing (tracker #69: the sawmill took its things without a word).
	var short := {}
	for it: String in needs:
		if g.crafting.have(it) < int(needs[it]):
			short[it] = int(needs[it]) - g.crafting.have(it)
	if not short.is_empty():
		if r.has("shut"):
			g.tell(_t(str(r["shut"])))
			return ""
		g.tell(_t("jt_spot_short", {"short": needs_text(short, "jt_n_more")}))
		return ""
	# First Days: some spots take several goes (the pine's four cuts),
	# each with its own effort and time.
	if r.has("energy"):
		g.needs.spend(float(r["energy"]))
	spot_worked.emit(id)
	if int(r.get("hits", 1)) > 1 and hits_on(id) + 1 < int(r["hits"]):
		s().facts.put("hits:" + id, hits_on(id) + 1)
		_dirty = true
		spots_changed.emit()
		if int(r.get("minutes", 0)) > 0:
			g.pass_minutes(int(r["minutes"]))
		return _t(str(r.get("hit_text", "fd_cut")), {"n": hits_on(id), "total": int(r["hits"])})
	for it: String in needs:
		g.crafting._take(it, int(needs[it]))
	spots_done[id] = true
	s().facts.put("day:" + id, g.clock.absolute_day())
	if r.has("hits"):
		s().facts.put("hits:" + id, int(r["hits"]))
	var gives: Dictionary = r.get("gives", {})
	var into: Inventory = g.regions.railcar_bed if str(r.get("gives_to", "")) == "railcar" else g.structures.chests.get(str(r.get("gives_to", "")), null)
	for it: String in gives:
		if into != null:
			into.add(it, int(gives[it]))
			g.pickup_shown(it, int(gives[it]))
		else:
			# What won't fit lands where the ranger stands, never lost.
			var left := g.backpack.add(it, int(gives[it]))
			if left > 0:
				g.ground.to_ground(it, left)
	var text := _t(str(r["done_text"])) if str(r.get("done_text", "")) != "" else ""
	if not needs.is_empty():
		text = (text + " " if text != "" else "") + _t("jt_spot_used", {"needs": needs_text(needs)})
	_dirty = true
	spots_changed.emit()
	if int(r.get("minutes", 0)) > 0:
		g.pass_minutes(int(r["minutes"]))
	update()
	return text


## How many goes a spot has had (the pine's cuts so far).
func hits_on(id: String) -> int:
	return int(s().facts.value("hits:" + id, 0))


## A job row's name, before the job is known.
func _name_of_row(id: String) -> String:
	return _t(str(_rows[id]["name"])) if _rows.has(id) else id


## "6 nails and 3 roofing" for a {item: n} list.
func needs_text(items: Dictionary, each: String = "jt_n_of_item") -> String:
	var parts: Array[String] = []
	for it: String in items:
		parts.append(_t(each, {"n": int(items[it]), "item": s().content.item_name(it).to_lower()}))
	if parts.size() <= 1:
		return "".join(parts)
	return ", ".join(parts.slice(0, parts.size() - 1)) + " " + _t("ui_and") + " " + parts[-1]


## Whether a spot that blocks digging stands on a tile.
func spot_blocks_dig(t: Vector2i) -> bool:
	for id: String in _spots:
		var r: Dictionary = _spots[id]
		if bool(r.get("blocks_dig", false)) and not spots_done.has(id) and spot_tile(id) == t:
			return true
	return false


## What the shut thing standing on a tile says (its text's id), or "".
func shut_at(t: Vector2i) -> String:
	for id: String in _spots:
		var r: Dictionary = _spots[id]
		if bool(r.get("blocks", false)) and r.has("shut") and spot_shown(id) and not spots_done.has(id) \
				and Rect2i(int(r["pos"][0]), int(r["pos"][1]), int(r["size"][0]), int(r["size"][1])).has_point(t):
			return str(r["shut"])
	return ""


# --- events -----------------------------------------------------------------------------

## Something happened that a step counts: litter picked up, a bathroom
## cleaned, a badger shooed, a survey done, a stove lit, a party talked to,
## a can emptied. data: {pos, pad, place, structure, party}.
func event(kind: String, data: Dictionary) -> void:
	# Phase 7: on a day off no park job is given, finished or rewarded.
	# Townsfolk Favors aren't park jobs: they work fully on a day off
	# (Talking and Favors spec, tracker #102 and #103).
	var rest := s() != null and s().wellbeing != null and s().wellbeing.is_rest_day()
	for k: String in order:
		if not is_active(k):
			continue
		var d := def(k)
		# Tracker #154: litter picked on a day off is gone, so it still
		# counts; the job finishes on the next working day.
		if rest and str(d["type"]) != "townsfolk" and kind != "pick_up":
			continue
		for i in (d["steps"] as Array).size():
			var stp: Dictionary = d["steps"][i]
			if not _event_matches(k, stp, kind, data):
				continue
			# A favor's steps are done one after another: telling Wren
			# what Bev said only counts once Bev has said it.
			if str(d["type"]) == "townsfolk" and not _earlier_done(k, i) and not _any_order_ok(d, i):
				continue
			if str(d["type"]) == "townsfolk" and bool(step_checks.check(k, i)["done"]):
				continue
			var key := str(i)
			if kind == "clean" and data.has("pad"):
				key = str(i) + ":" + str(data["pad"])
			elif kind == "light" and data.has("structure"):
				key = str(i) + ":" + str(data["structure"])
			known[k]["counts"][key] = int(known[k]["counts"].get(key, 0)) + int(data.get("n", 1))
			working = k
	_dirty = true
	update()


func _event_matches(key: String, stp: Dictionary, kind: String, data: Dictionary) -> bool:
	match str(stp["kind"]):
		"pick_up":
			if kind != "pick_up":
				return false
			var at := _where(key, str(stp["at"]))
			return at != Vector2.INF and (data["pos"] as Vector2).distance_to(at) <= float(stp["r"])
		"clean":
			if kind != "clean" or not stp.has("bathroom"):
				return false
			return str(stp["bathroom"]) == "all" or str(stp["bathroom"]) == str(data.get("pad", ""))
		"shoo":
			return kind == "shoo" and str(data.get("place", "")) == str(stp["place"])
		"empty":
			return kind == "empty" and str(data.get("place", "")) == str(stp["place"])
		"survey":
			if kind != "survey":
				return false
			# A favor may want a clear day, or the work done before dusk.
			if stp.has("weather") and s().current_weather() != str(stp["weather"]):
				return false
			if stp.has("before") and s().clock.minute >= int(stp["before"]):
				return false
			var at := _where(key, str(stp["at"]))
			return at != Vector2.INF and (data["pos"] as Vector2).distance_to(at) <= float(stp["r"])
		"light":
			return kind == "light"
		"talk_to":
			# Talking and Favors: a favor's talk step is asked about.
			if stp.has("topic") and str(data.get("topic", "")) != str(stp["topic"]):
				return false
			if stp.has("person"):
				return kind == "talk" and str(stp["person"]) == str(data.get("person", ""))
			return kind == "talk" and (str(stp["party"]) == str(data.get("party", "")))
		"give_to":
			return kind == "give_to" and str(stp["person"]) == str(data.get("person", "")) and str(stp["item"]) == str(data.get("item", ""))
		"collect", "help":
			# A pickup names its favor: it ticks that favor's step only.
			if data.has("key") and str(data["key"]) != key:
				return false
			return kind == str(stp["kind"]) and str(stp["place"]) == str(data.get("place", ""))
		# Talking and Favors: company favors finish with Spend time, an
		# invitation, or a park trip.
		"spend":
			return kind == "spend" and str(stp["person"]) == str(data.get("person", ""))
		"trip":
			return kind == "spend" and str(data.get("kind", "")) == "trip" and str(stp["person"]) == str(data.get("person", ""))
		"find_thing":
			return kind == "pick" and str(stp["item"]) == str(data.get("item", ""))
		"stock_woodpile", "clear_ash":
			return kind == str(stp["kind"])
	return false


## An asking-around favor: its asks in any order, the telling last.
func _any_order_ok(d: Dictionary, i: int) -> bool:
	return bool(d.get("any_order", false)) and i < (d["steps"] as Array).size() - 1


func _earlier_done(key: String, i: int) -> bool:
	for j in i:
		if not bool(step_checks.check(key, j)["done"]):
			return false
	return true


# --- the tick ---------------------------------------------------------------------------

func mark_dirty() -> void:
	_dirty = true


## Called each frame by the session: checks jobs a few times a second, or at
## once when something changed.
func process(real_delta: float) -> void:
	_since += real_delta
	if _dirty or _since >= 0.5:
		update()


## Works everything out: new jobs, noticed jobs, steps done and undone, jobs
## finished. force skips the wait.
func update(_force: bool = false) -> void:
	_since = 0.0
	_dirty = false
	var g := s()
	if g == null:
		return
	_watch_landmarks()
	if g.wellbeing != null and g.wellbeing.is_rest_day():
		# Favors still finish and pay on a day off; park jobs wait.
		for k: String in order.duplicate():
			if is_active(k) and (str(def(k)["type"]) == "townsfolk" or bool(def(k).get("day_off", false))):
				_update_job(k)
		return
	g.first.release()
	_appear()
	_notice()
	_lost_party()
	g.first.watch()
	for k: String in order.duplicate():
		if is_active(k):
			_update_job(k)


func _watch_landmarks() -> void:
	var g := s()
	if g.place.in_building():
		return
	var r := g.tuning.num("sites.find_radius_tiles")
	for lm: String in ["broken_bridge"]:
		if not seen_landmarks.has(lm) and g.place.park_pos().distance_to(g.world.landmark_pos(lm)) <= r:
			seen_landmarks[lm] = true


## Adds the hand-written jobs whose time has come. Seasonal jobs appear only
## on a season's first morning (the season's turn).
func _appear(season_turn: bool = false) -> void:
	for id: String in _rows:
		var r: Dictionary = _rows[id]
		if known.has(id) or bool(r.get("noticed", false)) or r.has("offer"):
			continue
		var season := str(r.get("season", "until_done"))
		if season not in ["until_done", "template"]:
			if not season_turn or s().facts.has("retired:%s:%d" % [id, s().clock.year]):
				continue
		if s().conditions.test(str(r["appears"])):
			if _goes_on_board(id):
				_offer({"id": id})
			elif not s().first.hold_back(id):
				add(id, "given")


## The Chief's upkeep and trail jobs go on the station note board; the
## first job, and the story's exploring jobs, join at once.
func _goes_on_board(id: String) -> bool:
	if auto_take or id == "station_shipshape" or id in FirstDays.CHAIN:
		return false
	var r: Dictionary = _rows[id]
	return str(r.get("giver", "")) == "chief" and str(r["type"]) in ["upkeep", "trail"]


func _offer(o: Dictionary) -> void:
	var k := _offer_key(o)
	for e: Dictionary in offers:
		if _offer_key(e) == k:
			return
	o["day"] = s().clock.absolute_day()
	offers.append(o)
	var d := _offer_def(o)
	toast.emit(str(s().content.row("job_types", str(d["type"]))["icon"]), type_color(str(d["type"])), _t("jt_offer_pinned", {"name": _name_words(d)}), "paper")


func _offer_key(o: Dictionary) -> String:
	return str(o["id"]) if o.has("id") else "tpl:%s:%s" % [o["tpl"], str((o["blanks"] as Dictionary).get("_at", ""))]


## A job's name as words: hand-written rows hold a text id.
func _name_words(d: Dictionary) -> String:
	var n := str(d["name"])
	return _t(n) if s().content.has("text", n) else n


func _offer_def(o: Dictionary) -> Dictionary:
	if o.has("id"):
		return _rows[str(o["id"])]
	return _fill_template(_tpl[str(o["tpl"])], o["blanks"])


## The station board's notes, for its list.
func offer_options() -> Array:
	var out := []
	for i in offers.size():
		out.append({"id": str(i), "label": _t("jt_offer_line", {"name": _name_words(_offer_def(offers[i]))})})
	if lost_offer >= 0 and not s().park.visitors.lost.is_empty():
		out.append({"id": "lost", "label": _t("jt_offer_lost", {"party": s().park.visitors.party_name(s().park.visitors.lost_party())})})
	out.append({"id": "", "label": _t("ui_leave_it")})
	return out


## A note read close: what it asks, its rewards, Take it or Leave it.
func offer_text(i: int) -> String:
	var o: Dictionary = offers[i]
	var d := _offer_def(o)
	var parts := PackedStringArray([_t("jt_offer_head", {"name": _name_words(d), "who": giver_name_of(d)})])
	var note := ""
	if o.has("id"):
		note = _t(str(d.get("note", "")))
	else:
		var notes: Array = d.get("notes", [])
		if not notes.is_empty():
			note = _t(str(notes[int((o["blanks"] as Dictionary).get("_note", 0)) % notes.size()]), o["blanks"])
	if note != "":
		parts.append(note)
	parts.append(_t("fv_take_or_leave"))
	return "\n\n".join(parts)


func giver_name_of(d: Dictionary) -> String:
	var gid := str(d.get("giver", "chief"))
	var c := s().content
	return _t(str(c.row("givers", gid)["name"])) if c.has("givers", gid) else _t("jt_giver_chief_short")


func answer_offer(i: int, yes: bool) -> String:
	if i < 0 or i >= offers.size():
		return ""
	if not yes:
		return _t("fv_note_left")
	var o: Dictionary = offers[i]
	offers.remove_at(i)
	if o.has("id"):
		add(str(o["id"]), "given")
	else:
		draw(str(o["tpl"]), o["blanks"])
	return ""


## The lost party on the radio: Take it adds the search.
func answer_lost_offer(yes: bool) -> String:
	if not yes or s().park.visitors.lost.is_empty():
		return _t("jt_lost_left") if not yes else ""
	var p := s().park.visitors.lost_party()
	var key := "tpl:find_lost:%d" % int(s().park.visitors.lost["party"])
	if known.has(key):
		return ""
	var st := _new_state("find_lost", true, {"party": s().park.visitors.party_name(p), "place": s().park.visitors.lost_place_name(), "_note": 0}, "given")
	st["key"] = key
	_put(st)
	return ""


## The ranger jots a job down for themselves (First Days: "Desk's a mess",
## on first coming into the station after the day-1 chain).
func note_down(id: String) -> bool:
	if known.has(id) or not _rows.has(id):
		return false
	var st := _new_state(id, false, {}, "noticed")
	st["key"] = id
	_put(st)
	return true


func _notice() -> void:
	var g := s()
	if g.place.in_building():
		return
	if g.is_night() and not g.lantern_lit():
		return
	for n: Dictionary in g.content.rows("noticeables"):
		var nid: String = n["id"]
		if noticed_seen.has(nid) or known.has(str(n["job"])):
			continue
		var pos := Vector2.INF
		if n.has("spot"):
			pos = spot_pos(str(n["spot"]))
		else:
			pos = Vector2(float(n["pos"][0]) + 0.5, float(n["pos"][1]) + 0.5)
		if pos == Vector2.INF or g.place.park_pos().distance_to(pos) > float(n.get("radius", g.tuning.num("jobs.notice_radius_tiles"))):
			continue
		if not s().conditions.test(str(n.get("condition", ""))):
			continue
		noticed_seen[nid] = true
		var id := str(n["job"])
		var st := _new_state(id, false, {}, "noticed")
		st["key"] = id
		_put(st)
		_on_add(id, n.get("on_add", []))


## The radio's lost party is a Visitor Request: it appears with the party
## lost, and is retired (not failed) when they turn up at the gate.
func _lost_party() -> void:
	var g := s()
	var lost: Dictionary = g.park.visitors.lost
	var active := ""
	for k: String in order:
		if is_active(k) and bool(known[k]["tpl"]) and str(known[k]["id"]) == "find_lost":
			active = k
	if lost.is_empty():
		lost_offer = -1
	if not lost.is_empty() and active == "" and not auto_take:
		lost_offer = int(lost["party"])
	elif not lost.is_empty() and active == "":
		var p := g.park.visitors.lost_party()
		var key := "tpl:find_lost:%d" % int(lost["party"])
		if known.has(key):
			return
		var st := _new_state("find_lost", true, {"party": g.park.visitors.party_name(p), "place": g.park.visitors.lost_place_name(), "_note": 0}, "given")
		st["key"] = key
		_put(st)
	elif lost.is_empty() and active != "":
		var st: Dictionary = known[active]
		if int(st["counts"].get("1", 0)) == 0:
			retire(active)


func _update_job(k: String) -> void:
	var st: Dictionary = known[k]
	var d := def(k)
	if _made_pointless(k):
		_finish_half(k)
		return
	var n_steps := (d["steps"] as Array).size()
	var all := true
	for i in n_steps:
		var stp: Dictionary = d["steps"][i]
		var kind := str(stp["kind"])
		var c := step_checks.check(k, i)
		var was := (st["steps_done"] as Dictionary).has(str(i)) or (st["broken"] as Dictionary).has(str(i)) == false and (st.get("live", {}) as Dictionary).has(str(i))
		var stays := _stays(kind)
		var ok := bool(c["done"])
		if kind == "open" and not step_checks._others_done(k, i):
			ok = ok and false
		# Count toasts at each quarter.
		if not ok and int(c["total"]) > 1:
			var most := s().tuning.integer("jobs.count_toasts")
			var q := int(floor(float(c["n"]) * float(most) / float(c["total"])))
			var lastq := int(st["q"].get(str(i), 0))
			if q > lastq and q < most:
				st["q"][str(i)] = q
				working = k
				toast.emit(type_row(k)["icon"], type_color(d["type"]), _t("jt_count_toast", {"step": step_label(k, i), "done": c["n"], "total": c["total"]}), "")
		if not st.has("live"):
			st["live"] = {}
		var live: Dictionary = st["live"]
		if ok:
			if not live.has(str(i)) and not (st["steps_done"] as Dictionary).has(str(i)):
				live[str(i)] = true
				st["broken"].erase(str(i))
				if stays:
					st["steps_done"][str(i)] = true
				working = k
				if n_steps > 1:
					toast.emit("mark_tick", type_color(d["type"]), _t("jt_step_done", {"step": step_label(k, i)}), "chime")
				step_done.emit(k, i)
			elif stays:
				st["steps_done"][str(i)] = true
		else:
			all = false
			if live.has(str(i)) and not stays:
				live.erase(str(i))
				st["broken"][str(i)] = true
				toast.emit("mark_undone", Color(0.85, 0.5, 0.15), _t("jt_step_undone", {"step": step_label(k, i)}), "low")
				step_undone.emit(k, i)
	if all:
		_finish(k)


## A template job the world has done for the ranger (a custodian cleaned the
## bathroom, the cans were emptied, the litter picked up): its need has gone
## and the ranger did none of it.
func _made_pointless(k: String) -> bool:
	var st: Dictionary = known[k]
	if not bool(st["tpl"]) or not (st["counts"] as Dictionary).is_empty() or not (st["steps_done"] as Dictionary).is_empty():
		return false
	var tid := str(st["id"])
	var check_id := str(_tpl[tid]["check"])
	if check_id not in ["bath_grubby", "cans_full", "litter_near"]:
		return false
	for b: Dictionary in templates.candidates(tid):
		if str(b.get("_at", "")) == str(st["blanks"].get("_at", "")):
			return false
	return true


## Finishes a job done by someone else: half its money, and a line naming who.
func _finish_half(k: String) -> void:
	var g := s()
	var st: Dictionary = known[k]
	var money := 0
	for r: Dictionary in def(k).get("rewards", []):
		if str(r["kind"]) == "money":
			money += int(r["n"])
	var n := roundi(money * g.tuning.num("jobs.half_pay_share"))
	st["finished"] = true
	st["paid"] = true
	st["fin_day"] = g.clock.absolute_day()
	st["fin_season"] = g.clock.season
	if n > 0:
		g.park.money.earn(g.park.today(), "jobs", n)
	var line := _t("jt_template_retired_half", {"who": _t("jt_staff"), "n": n})
	st["given"] = [{"icon": "reward_money", "text": line}]
	toast.emit(type_row(k)["icon"], type_color(def(k)["type"]), def(k)["name"] + ": " + line, "")
	if pinned == k:
		pinned = ""
	job_done.emit(k)


func _stays(kind: String) -> bool:
	var c := s().content
	if c.has("job_steps", kind):
		return bool(c.row("job_steps", kind)["stays_done"])
	return true


# --- finishing and rewards --------------------------------------------------------------

func _finish(k: String) -> void:
	var g := s()
	var st: Dictionary = known[k]
	st["finished"] = true
	st["fin_day"] = g.clock.absolute_day()
	st["fin_season"] = g.clock.season
	st["new"] = true
	if pinned == k:
		pinned = ""
	if working == k:
		working = ""
	var card := {"kind": "done", "key": k, "lines": [], "more": "", "unlocked": [], "map": []}
	if not bool(st["paid"]):
		st["paid"] = true
		var d := def(k)
		_use_up_stock(d)
		var before := order.duplicate()
		for r: Dictionary in d.get("rewards", []):
			var line := _give(k, r, card)
			if line != "":
				var ic := _reward_icon(str(r["kind"]))
				if str(r["kind"]) == "friendship":
					ic = "heart:%d" % Hearts.gain_quarters(g, int(r["n"]))
				card["lines"].append({"icon": ic, "text": line})
		# Jobs that wait on this one appear now, so the card can list them.
		_appear()
		var more_id := str(d.get("more", ""))
		if str(d.get("check", "")) == "badger_at":
			more_id = "more_badger" if not s().facts.has("badger_more") else ""
			s().facts.put("badger_more", true)
		if more_id != "" and not more_given.has(more_id) and s().content.has("spoiler_more", more_id):
			more_given[more_id] = true
			var mr := s().content.row("spoiler_more", more_id)
			card["more"] = _t(mr["text"])
			s().actions.do_all(mr.get("effects", []), {"text": card["more"]})
		for nk: String in order:
			if not before.has(nk):
				(card["unlocked"] as Array).append(def(nk)["name"])
		st["given"] = card["lines"].duplicate(true)
		st["more_text"] = card["more"]
		if str(d.get("done_note", "")) != "":
			card["note"] = _t(d["done_note"])
	cards.append(card)
	spots_changed.emit()
	job_done.emit(k)


func _reward_icon(kind: String) -> String:
	var c := s().content
	return str(c.row("rewards", kind)["icon"]) if c.has("rewards", kind) else "reward_things"


## Gives one reward and says what it gave (D3: done by session.actions).
func _give(k: String, r: Dictionary, card: Dictionary) -> String:
	return s().actions.do(r, {"job": k, "card": card})


## What the rewards write (job_rewards.gd, a part of this owner).
func open_travel(place: String) -> void:
	travel_open[place] = true


func unlock(what: String) -> void:
	unlocks[what] = true


## Takes a job off the clipboard at the season's turn (or a lost party found
## by others). Nothing done is lost: it simply goes.
func retire(k: String) -> void:
	if not known.has(k):
		return
	var st: Dictionary = known[k]
	if not bool(st["tpl"]):
		s().facts.put("retired:%s:%d" % [st["id"], s().clock.year], true)
	known.erase(k)
	order.erase(k)
	_defs.erase(k)
	if pinned == k:
		pinned = ""
	if working == k:
		working = ""
	spots_changed.emit()
	job_retired.emit(k)


# --- mornings, seasons, templates -------------------------------------------------------

## Each morning: the season's turn on its first day, then template jobs
## topped up to their targets.
func morning(first_of_season: bool) -> void:
	var g := s()
	# Phase 7: a day off holds the morning's new jobs (and a season's turn)
	# until the next working morning.
	if g.wellbeing != null and g.wellbeing.is_rest_day():
		if first_of_season:
			s().facts.put("held_season_turn", true)
		s().facts.put("held_morning", true)
		return
	if s().facts.has("held_season_turn"):
		s().facts.erase("held_season_turn")
		first_of_season = true
	s().facts.erase("held_morning")
	if first_of_season and g.clock.absolute_day() > 1:
		_season_turn()
	# First Days: the spring upkeep job waits for day 3 of the first spring.
	elif g.first.on and g.clock.year == 1 and g.clock.absolute_day() + 1 == g.tuning.integer("first_days.spring_upkeep_day"):
		_appear(true)
	_draw_templates()
	update(true)


## Phase 7: today stopped being a day off (the weekly page chose another
## day): the morning that was held happens now.
func release_held() -> void:
	if s().facts.has("held_morning"):
		morning(false)


func _season_turn() -> void:
	var g := s()
	var retired := 0
	for k: String in order.duplicate():
		if not is_active(k):
			continue
		var st: Dictionary = known[k]
		var started := not (st["steps_done"] as Dictionary).is_empty() or not (st.get("live", {}) as Dictionary).is_empty()
		var d := def(k)
		var season := str(d.get("season", "until_done"))
		if started:
			continue
		if bool(st["tpl"]) and str(st["id"]) != "find_lost":
			retire(k)
			retired += 1
		elif season not in ["until_done", "template"] and season != g.clock.season_name():
			retire(k)
			retired += 1
	# 0.11.0: a finished "every_year" job (Sugaring Off) comes back each
	# time its season comes round.
	for k: String in known.keys():
		var d := def(k)
		if bool(d.get("every_year", false)) and bool(known[k].get("finished", false)) \
				and str(d.get("season", "")) == g.clock.season_name():
			known.erase(k)
			order.erase(k)
	# Notes left on the station board go when the season turns.
	offers.clear()
	var before := order.size()
	_appear(true)
	cards.append({"kind": "season", "season": g.clock.season_name(), "retired": retired, "new": maxi(0, order.size() - before)})


func _draw_templates() -> void:
	var g := s()
	# First Days: none until the opening is over, and none in the first
	# week (its jobs come from going out, not the morning's letter).
	if not g.conditions.test("start_done") or g.first.cap_on():
		return
	rng.seed = hash([g.seed_value, g.clock.absolute_day()])
	for typ: String in ["upkeep", "trail"]:
		var target := g.tuning.integer("jobs.template_target_" + typ)
		var have := 0
		for k: String in order:
			if is_active(k) and bool(known[k]["tpl"]) and def(k)["type"] == typ:
				have += 1
		var on_board := {}
		for o: Dictionary in offers:
			if o.has("tpl"):
				on_board[_offer_key(o)] = true
				if str(_tpl[str(o["tpl"])]["type"]) == typ:
					have += 1
		var per_morning := g.tuning.integer("jobs.templates_per_morning")
		var drawn := 0
		while have < target and drawn < per_morning:
			var cands := []
			for tid: String in _tpl:
				var r: Dictionary = _tpl[tid]
				if r["type"] != typ or bool(r.get("card", false)) or str(r["check"]) == "lost_party":
					continue
				for b: Dictionary in templates.candidates(tid):
					var key := "tpl:%s:%s" % [tid, str(b.get("_at", ""))]
					if not is_active(key) and not on_board.has(key):
						cands.append([tid, b, key])
			if cands.is_empty():
				break
			var pick: Array = cands[rng.randi() % cands.size()]
			if auto_take:
				draw(pick[0], pick[1])
			else:
				_offer({"tpl": pick[0], "blanks": pick[1]})
			have += 1
			drawn += 1


## Adds a template job now with its blanks. Returns its key, or "".
func draw(tid: String, blanks: Dictionary) -> String:
	var key := "tpl:%s:%s" % [tid, str(blanks.get("_at", ""))]
	if is_active(key):
		return ""
	if known.has(key):
		known.erase(key)
		order.erase(key)
	var b := blanks.duplicate()
	b["_note"] = rng.randi() % maxi(1, (_tpl[tid]["notes"] as Array).size())
	var st := _new_state(tid, true, b, "given")
	st["key"] = key
	_put(st)
	return key


## Takes a card on as a job ("Take this on"). Returns the job's key or "".
func take_card(card: Dictionary) -> String:
	var t := templates.card_template(card)
	if t.is_empty():
		return ""
	card["taken"] = true
	return draw(str(t["tid"]), t["blanks"])


# --- reading for the screens ----------------------------------------------------------

func toggle_pin(k: String) -> void:
	pinned = "" if pinned == k else k


## Takes the next card waiting to be shown, or {}.
func take_card_to_show() -> Dictionary:
	if cards.is_empty():
		return {}
	# The season's card first.
	for i in cards.size():
		if str(cards[i]["kind"]) == "season":
			var c: Dictionary = cards[i]
			cards.remove_at(i)
			return c
	var c: Dictionary = cards[0]
	cards.remove_at(0)
	return c


func mark_seen(k: String) -> void:
	if known.has(k):
		known[k]["new"] = false


# --- debug --------------------------------------------------------------------------------

func debug_finish(k: String) -> void:
	if not is_active(k):
		return
	var d := def(k)
	for i in (d["steps"] as Array).size():
		known[k]["steps_done"][str(i)] = true
		if not known[k].has("live"):
			known[k]["live"] = {}
		known[k]["live"][str(i)] = true
	_finish(k)


func debug_reset(k: String) -> void:
	if not known.has(k):
		return
	var st: Dictionary = known[k]
	st["steps_done"] = {}
	st["broken"] = {}
	st["counts"] = {}
	st["q"] = {}
	st["live"] = {}
	st["finished"] = false
	st["paid"] = false


func debug_lines(spoilers: bool) -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in order:
		var d := def(k)
		if bool(known[k]["noticed"]) and not spoilers:
			out.append(ContentDB.lab("lab_noticed_hidden"))
			continue
		out.append("%s  %s  %d/%d" % [k, "DONE" if is_done(k) else "", pages.steps_done_count(k), (d["steps"] as Array).size()])
	return out


## A job spot done for good (a site's crate filled): the flags redraw.
func mark_spot_done(id: String) -> void:
	spots_done[id] = true
	mark_dirty()
	spots_changed.emit()


## A landmark seen (mapped) by the ranger.
func see_landmark(landmark_id: String) -> void:
	seen_landmarks[landmark_id] = true


## The job spots' flags redraw (a spot's state changed outside the jobs).
func mark_spots_changed() -> void:
	spots_changed.emit()


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## A filled definition is worked out again when next asked.
func drop_def(key: String) -> void:
	_defs.erase(key)


## These jobs are dropped from the list, and unpinned if pinned.
func forget(keys: Array) -> void:
	for k: String in keys:
		if known.has(k):
			known.erase(k)
			order.erase(k)
	if pinned in keys:
		pinned = ""
