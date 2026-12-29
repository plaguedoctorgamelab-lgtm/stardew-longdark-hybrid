class_name ParkVisitors
extends RefCounted
## The park's visitors (split from park.gd, M2 the park in spring): who comes
## today and why, each party's walk through the day, the lost, and who books
## the cabin. A part of the Park owner: session.park.visitors, saved in its block.

var tuning: Tuning
var content: ContentDB
var world: WorldData
var clock: GameClock
var _s: WeakRef
var park: Park:
	get:
		return s().park

# --- state (saved in the park's block) -----------------------------------------
var parties: Array = []         # party records, see _new_party
var schedule: Array = []        # today's arrivals still to come: {minute, kind, size, home, nights}
var carry: Array = []           # arrivals turned away by a full park: they come tomorrow
var booked_day: int = -1        # the day whose night the cabin is booked for
var booked_by: String = ""      # who booked it, as shown on the door
var lost: Dictionary = {}       # {party, center, place, since}
var sim_day: int = 0
var sim_minute: float = 0.0
var next_id: int = 1
var oddball_week: int = -1           # the week an oddball last came
var _junction_tiles: Dictionary = {}
var _junction_version: int = -1
var _speed: float = 0.0
var _net_seen: int = -1


func _init(session: GameSession) -> void:
	_s = weakref(session)
	tuning = session.tuning
	content = session.content
	world = session.world
	clock = session.clock


func s() -> GameSession:
	return _s.get_ref()


# --- a new game, saving and loading (keys in the park's block) --------------------

func new_game() -> void:
	oddball_week = -1
	parties = []
	schedule = []
	carry = []
	booked_day = -1
	booked_by = ""
	lost = {}
	next_id = 1


func to_dict() -> Dictionary:
	var ps := []
	for p: Dictionary in parties:
		var c := p.duplicate(true)
		c.erase("path")
		c.erase("pi")
		c["pos"] = [p["pos"].x, p["pos"].y]
		c["legs"] = []
		for l: Dictionary in p["legs"]:
			var lc := l.duplicate()
			lc["to"] = [l["to"].x, l["to"].y]
			c["legs"].append(lc)
		c["rested"] = (p["rested"] as Dictionary).keys()
		c["seen"] = (p["seen"] as Dictionary).keys()
		ps.append(c)
	var lo := {}
	if not lost.is_empty():
		lo = lost.duplicate()
		lo["center"] = [lost["center"].x, lost["center"].y]
	return {
		"oddball_week": oddball_week,
		"parties": ps,
		"schedule": schedule.duplicate(true),
		"carry": carry.duplicate(true),
		"booked_day": booked_day,
		"booked_by": booked_by,
		"lost": lo,
		"sim_day": sim_day,
		"sim_minute": sim_minute,
		"next_id": next_id,
	}


func from_dict(d: Dictionary) -> void:
	oddball_week = int(d["oddball_week"])
	parties = []
	for c: Dictionary in d["parties"]:
		var p := c.duplicate(true)
		p["pos"] = Park._v2(c["pos"])
		p["wait"] = float(c["wait"])
		var legs := []
		for l: Dictionary in c["legs"]:
			var lc := l.duplicate()
			lc["to"] = Park._v2i(l["to"])
			legs.append(lc)
		p["legs"] = legs
		var rested := {}
		for k: Variant in c["rested"]:
			rested[str(k)] = true
		p["rested"] = rested
		var seen := {}
		for k: Variant in c["seen"]:
			seen[str(k)] = true
		p["seen"] = seen
		p["path"] = PackedVector2Array()
		p["pi"] = 0
		parties.append(p)
	schedule = (d["schedule"] as Array).duplicate(true)
	carry = (d["carry"] as Array).duplicate(true)
	booked_day = int(d["booked_day"])
	booked_by = str(d["booked_by"])
	lost = {}
	var lo: Dictionary = d["lost"]
	if not lo.is_empty():
		lost = lo.duplicate()
		lost["center"] = Park._v2(lo["center"])
		lost["party"] = int(lo["party"])
		if party(lost["party"]).is_empty():
			lost = {}   # they were let go on loading (SaveSystem.drop_unknown)
	sim_day = int(d["sim_day"])
	sim_minute = float(d["sim_minute"])
	next_id = int(d["next_id"])


func dusk_minute() -> int:
	var sun: Array = tuning.value("light.sun." + clock.season_name())
	return int(sun[1])


func deadline() -> float:
	return float(mini(tuning.integer("visitors.latest_return"), dusk_minute()))


func travel(a: Vector2i, b: Vector2i) -> float:
	return park.net.minutes(a, b, park.speed())


func dwell(act: String) -> float:
	return float((tuning.value("visitors.dwell_minutes") as Dictionary).get(act, tuning.integer("visitors.dwell_minutes.visit")))


## Whether a party starting at `from` at minute t0 can visit a place and be
## back by the deadline.
func in_reach(from: Vector2i, place: String, t0: float, act: String = "visit") -> bool:
	var n := park.place_node(place)
	if n.x < 0 or from.x < 0:
		return false
	var go := travel(from, n)
	if go == INF:
		return false
	return t0 + go * 2.0 + dwell(act) <= deadline()


## The sites a party could visit from a starting tile at minute t0.
func sites_in_reach(from: Vector2i, t0: float) -> Array:
	var out := []
	for r: Dictionary in park.sites():
		var id: String = r["id"]
		if park.site_ready(id) and in_reach(from, id, t0):
			out.append(id)
	return out


## Where campers can stay: built campgrounds visitors can walk to, and the
## cabin when it is booked. {home key -> trail tile}
func camp_homes() -> Dictionary:
	var out := {}
	var g := park.gate_node()
	for pad: String in park.built_pads("campground") + park.built_pads("campground_big"):
		if park.fac_closed(pad):
			continue
		if park._gate(pad) and not s().gate_camp.has_room():
			continue
		var n := park.pad_node(pad)
		if n.x >= 0 and travel(g, n) != INF:
			out[pad] = n
	return out


func cabin_node() -> Vector2i:
	return park.net.nearest(s().door_front("test_cabin"), tuning.num("visitors.door_reach_tiles"))


## The sites some party could visit: in a day's reach of the gate, or of a
## campground or the cabin for rent.
func visitable_sites() -> Array:
	var g := park.gate_node()
	if g.x < 0:
		return []
	var start := tuning.num("visitors.arrive_from")
	var found := {}
	for id: String in sites_in_reach(g, start):
		found[id] = true
	var homes := camp_homes()
	if park.rent_mode == "rent" and s().structures.is_open("test_cabin"):
		homes["cabin"] = cabin_node()
	for h: String in homes:
		for id: String in sites_in_reach(homes[h], tuning.num("visitors.camp_day_start")):
			found[id] = true
	return found.keys()


func facility_appeal(place: String) -> float:
	var a := 0.0
	for r: Dictionary in park.pad_rows():
		if r["site"] == place and park.built(r["id"]):
			a += float(park.fac_row(r["id"])["appeal"])
	return a


func site_appeal(place: String) -> float:
	var a := 1.0 + facility_appeal(place) + facility_appeal("gate") * tuning.num("visitors.gate_appeal_share")
	a -= park.mess(place) * tuning.num("upkeep.mess_appeal")
	return maxf(tuning.num("visitors.least_appeal"), a)


## How many visitors to expect today, before rounding.
func expected_visitors() -> float:
	var vs := visitable_sites()
	if vs.is_empty():
		return 0.0
	var appeal := 0.0
	for id: String in vs:
		appeal += site_appeal(id)
	var n := tuning.num("visitors.base_per_site") * appeal
	n *= float((tuning.value("visitors.season") as Dictionary)[clock.season_name()])
	if (tuning.value("visitors.busy_days") as Array).has(park.week_day()):
		n *= tuning.num("visitors.busy_multiplier")
	n *= float((tuning.value("visitors.weather_multiplier") as Dictionary).get(s().weather.today[0], 1.0))
	if park.office.last_week_mood >= 0.0:
		n *= 1.0 + (park.office.last_week_mood - 0.5) * tuning.num("visitors.mood_effect")
	# Phase 4b: festival weekends bring twice the visitors, the week before more.
	if s().festivals != null:
		n *= s().festivals.visitor_mult()
	# Phase 6c: each step of park status brings more.
	if s().year != null:
		n *= s().year.visitor_mult()
	return n


## The latest a day party can arrive and still reach some site and get back.
func latest_day_start() -> int:
	var lo := tuning.integer("visitors.arrive_from")
	var hi := tuning.integer("visitors.arrive_until")
	var g := park.gate_node()
	var best := lo
	for r: Dictionary in park.sites():
		var n := park.place_node(r["id"])
		if not park.site_ready(r["id"]) or n.x < 0:
			continue
		var t := travel(g, n)
		if t == INF:
			continue
		best = maxi(best, floori(deadline() - t * 2.0 - dwell("visit")))
	return clampi(best, lo, hi)


## Which kinds of party the park can host today.
func eligible_kinds() -> Array:
	var g := park.gate_node()
	var start := tuning.num("visitors.arrive_from")
	var out := []
	var hike := not sites_in_reach(g, start).is_empty()
	var camps := not camp_homes().is_empty()
	for r: Dictionary in content.rows("visitor_types"):
		var ok := false
		match str(r.get("needs", "")):
			"":
				ok = hike
			"picnic":
				ok = not picnic_places(g, start).is_empty()
			"camp", "campground":
				ok = camps
			"campground_big":
				ok = camp_homes().keys().any(func(k: String) -> bool: return str(park.pad_row(k)["facility"]) == "campground_big")
			"dock":
				ok = not dock_pads(g, start).is_empty()
			"tour":
				ok = sites_in_reach(g, start).size() >= 2
			"creature_hint":
				ok = hike and s().creatures.shown_count() > 0
		if ok and r.has("season") and str(r["season"]) != s().clock.season_name():
			ok = false
		if ok and str(r["id"]) == "oddball":
			ok = hike and oddball_week != int(park.today() / tuning.integer("money.week_days"))
		if ok and r.has("most_at_once"):
			var n := 0
			for p: Dictionary in parties:
				if p["kind"] == r["id"]:
					n += 1
			ok = n < int(r["most_at_once"])
		if ok:
			out.append(r["id"])
	return out


func picnic_places(from: Vector2i, t0: float) -> Array:
	var out := []
	for place: String in park.place_ids():
		if not park.site_ready(place):
			continue
		var has := not park.built_pads("picnic_area", place).is_empty()
		if not has:
			for t: Vector2i in park.things_with("picnic"):
				if park._in_area(place, Vector2(t)) and park.place_spot(place).distance_to(Vector2(t)) <= tuning.num("visitors.site_reach_tiles") * 2.0:
					has = true
					break
		if has and (place == "gate" or in_reach(from, place, t0, "picnic")):
			out.append(place)
	return out


## The trail tile a picnic at a place is had from: beside its tables, or the
## place itself when a picnic table of the ranger's own stands there (tracker
## #218: families had theirs on the gate they came in by).
func picnic_node(place: String) -> Vector2i:
	for pad: String in park.built_pads("picnic_area", place):
		var n := park.pad_node(pad)
		if n.x >= 0:
			return n
	return park.place_node(place)


func dock_pads(from: Vector2i, t0: float) -> Array:
	var out := []
	for pad: String in park.built_pads("dock"):
		var n := park.pad_node(pad)
		if n.x >= 0 and from.x >= 0 and travel(from, n) != INF and t0 + travel(from, n) * 2.0 + dwell("fish") <= deadline():
			out.append(pad)
	return out


func visitors_in_park() -> int:
	var n := 0
	for p: Dictionary in parties:
		if p["state"] != "done":
			n += int(p["size"])
	return n


## Works out today's arrivals: how many, then which parties, each with a time.
func _plan_arrivals() -> void:
	schedule = []
	var latest := latest_day_start()
	for a: Dictionary in carry:
		a["minute"] = park.rng.randi_range(tuning.integer("visitors.arrive_from"), latest)
		if park._gate(str(a.get("home", ""))):
			a["minute"] = park.rng.randi_range(tuning.integer("gate_camp.arrive_from"), tuning.integer("gate_camp.arrive_until"))
		schedule.append(a)
	carry = []
	var e := expected_visitors()
	var n := floori(e)
	if park.rng.randf() < e - n:
		n += 1
	var kinds := eligible_kinds()
	if kinds.is_empty():
		return
	var per_day := {}
	while n > 0:
		var kind := _pick_kind(kinds, n, per_day)
		if kind == "":
			break
		var r := content.row("visitor_types", kind)
		var size := mini(park.rng.randi_range(int(r["party"][0]), int(r["party"][1])), n)
		if bool(r.get("leader", false)):
			size = mini(size + 1, n)
		n -= size
		per_day[kind] = int(per_day.get(kind, 0)) + 1
		var nights := park.rng.randi_range(int(r["nights"][0]), int(r["nights"][1]))
		var home := ""
		if nights > 0:
			home = _pick_home(r)
			if home == "":
				n += size
				kinds.erase(kind)
				continue
			var fn: Array = park.fac_row(home).get("nights", [])
			if fn.size() == 2 and str(r.get("needs", "")) != "campground_big":
				nights = park.rng.randi_range(int(fn[0]), int(fn[1]))
		var at_min := park.rng.randi_range(tuning.integer("visitors.arrive_from"), latest)
		# Gate Campground spec: campers here come in the afternoon, stay a
		# night, and one party in four a second.
		if park._gate(home):
			at_min = park.rng.randi_range(tuning.integer("gate_camp.arrive_from"), tuning.integer("gate_camp.arrive_until"))
			nights = 2 if park.rng.randf() < tuning.num("gate_camp.second_night_chance") else 1
		schedule.append({"minute": at_min, "kind": kind, "size": size, "home": home, "nights": nights})
	schedule.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["minute"]) < int(b["minute"]))


## The next party's kind, by weight, from those that still fit in n visitors;
## "" when none does.
func _pick_kind(kinds: Array, n: int, per_day: Dictionary) -> String:
	var choices := []
	var total := 0.0
	for k: String in kinds:
		var r := content.row("visitor_types", k)
		if int(r["party"][0]) > n:
			continue
		if r.has("most_per_day") and int(per_day.get(k, 0)) >= int(r["most_per_day"]):
			continue
		choices.append(k)
		total += float(r["weight"])
	if choices.is_empty():
		return ""
	var pick := park.rng.randf() * total
	for k: String in choices:
		pick -= float(content.row("visitor_types", k)["weight"])
		if pick <= 0.0:
			return k
	return choices[-1]


## Where a camping party of this kind stays; "" when nowhere has room.
func _pick_home(r: Dictionary) -> String:
	# The big campground has room for three parties: three times the chance.
	var homes_w := []
	for hk: String in camp_homes():
		if park._gate(hk) and not s().gate_camp.has_room():
			continue
		for i in int(park.pad_row(hk).get("parties", park.fac_row(hk).get("parties", 1))):
			homes_w.append(hk)
	if str(r.get("needs", "")) == "campground_big":
		homes_w = homes_w.filter(func(k: String) -> bool: return str(park.pad_row(k)["facility"]) == "campground_big")
	return "" if homes_w.is_empty() else homes_w[park.rng.randi() % homes_w.size()]


## Makes a party at the gate and charges its fees.
func spawn(kind: String, size: int, home: String = "", nights: int = 0) -> Dictionary:
	var g := park.gate_node()
	if g.x < 0:
		return {}
	var r := content.row("visitor_types", kind)
	var p := {
		"id": next_id, "kind": kind, "size": size, "home": home, "nights": nights,
		"guide": 1 if bool(r.get("guide", false)) else 0,
		"pos": Vector2(g) + Vector2(0.5, 0.5), "legs": [], "leg": 0,
		"path": PackedVector2Array(), "pi": 0, "state": "walk", "wait": 0.0,
		"mood": 0, "trash": 0, "rested": {}, "seen": {}, "dest": "", "picked": 0,
		"look": park.rng.randi(), "arrived": park.today(), "lost": false,
	}
	next_id += 1
	if kind == "oddball":
		var odd: Array = content.rows("oddballs").map(func(o: Dictionary) -> String: return str(o["id"]))
		p["oddball"] = odd[park.rng.randi() % odd.size()]
		oddball_week = int(park.today() / tuning.integer("money.week_days"))
		park.add_event({"type": "oddball_" + str(p["oddball"]), "place": "gate"})
	parties.append(p)
	# Fees at the kiosk.
	var day := sim_day
	park.money.earn(day, "entrance", _price("entrance") * size)
	if r.has("week_fee"):
		park.money.earn(day, "camping", int(r["week_fee"]))
	var gear := 0
	var maps := 0
	var mapped := 0
	for sr: Dictionary in park.sites():
		if s().map.is_landmark_mapped(sr["landmark"]):
			mapped += 1
	for i in size:
		if park.rng.randf() < tuning.num("visitors.gear_rent_share"):
			gear += 1
		if mapped >= tuning.integer("visitors.map_sites_needed") and park.rng.randf() < tuning.num("visitors.map_buy_share"):
			maps += 1
	park.money.earn(day, "gear", _price("gear") * gear)
	park.money.earn(day, "park_map", _price("park_map") * maps)
	if str(r["plan"]) == "tour":
		park.money.earn(day, "tour", _price("tour") * size)
	park.set_week("visitors", int(park.week["visitors"]) + size)
	park.office._milestone("first_visitors")
	if nights > 0:
		park.office._milestone("first_campers")
	_plan_first_day(p)
	_use_bathrooms(p, "gate")
	return p


func _price(source: String) -> int:
	return int(content.row("income_sources", source)["price"])


func party_name(p: Dictionary) -> String:
	var kind := str(p["kind"])
	var id := ("party_one_" if int(p["size"]) == 1 else "party_") + kind
	if not content.has("text", id):
		id = "party_of"
	return content.text(id, {"n": int(p["size"]), "kind": content.text(content.row("visitor_types", kind)["name"])})


## What a party is doing where it stands ("picnic", "wake"...), or "" on the way.
func doing(p: Dictionary) -> String:
	var legs: Array = p["legs"]
	if str(p["state"]) != "dwell" or int(p["leg"]) >= legs.size():
		return ""
	return str((legs[int(p["leg"])] as Dictionary)["act"])


func party(id: int) -> Dictionary:
	for p: Dictionary in parties:
		if int(p["id"]) == id:
			return p
	return {}


func _home_node(p: Dictionary) -> Vector2i:
	var h := str(p["home"])
	if h == "":
		return park.gate_node()
	if h == "cabin":
		return cabin_node()
	return park.pad_node(h)


func _leg(to: Vector2i, act: String, ref: String = "") -> Dictionary:
	return {"to": to, "act": act, "ref": ref}


func _choose(options: Array) -> String:
	if options.is_empty():
		return ""
	var total := 0.0
	for o: String in options:
		total += site_appeal(o)
	var pick := park.rng.randf() * total
	for o: String in options:
		pick -= site_appeal(o)
		if pick <= 0.0:
			return o
	return options[-1]


## The first day's plan, made at the gate.
func _plan_first_day(p: Dictionary) -> void:
	var r := content.row("visitor_types", p["kind"])
	var g := park.gate_node()
	var now := sim_minute
	var legs := []
	match str(r["plan"]):
		"hike":
			var site := _choose(sites_in_reach(g, now))
			if site != "":
				legs.append(_leg(park.place_node(site), "visit", site))
				if not park.built_pads("tower_lookout", site).is_empty():
					legs.append(_leg(park.place_node(site), "lookout", site))
				p["dest"] = site
		"picnic":
			var opts := picnic_places(g, now)
			var place: String = opts[park.rng.randi() % opts.size()] if not opts.is_empty() else ""
			if place != "":
				if place != "gate":
					legs.append(_leg(park.place_node(place), "visit", place))
				legs.append(_leg(picnic_node(place), "picnic", place))
				p["dest"] = place
		"fish":
			var docks := dock_pads(g, now)
			if not docks.is_empty():
				var pad: String = docks[park.rng.randi() % docks.size()]
				legs.append(_leg(park.pad_node(pad), "fish", pad))
				p["dest"] = park.pad_row(pad)["site"]
		"tour":
			legs = _tour_legs(p, g, now)
		"camp":
			var home := _home_node(p)
			legs.append(_leg(home, "pitch", str(p["home"])))
			var arrive := now + travel(g, home) + dwell("pitch")
			var site := "" if park._gate(str(p["home"])) else _choose(sites_in_reach(home, arrive))
			if site != "":
				legs.append(_leg(park.place_node(site), "visit", site))
				p["dest"] = site
			legs.append(_leg(home, "camp", str(p["home"])))
			p["legs"] = legs
			p["leg"] = 0
			_start_leg(p)
			return
	legs.append(_leg(g, "home"))
	p["legs"] = legs
	p["leg"] = 0
	_start_leg(p)


## A tour: the nearest site, then the nearest from there, while there is time
## to be back.
func _tour_legs(p: Dictionary, g: Vector2i, now: float) -> Array:
	var legs := []
	var at := g
	var t := now
	var left := sites_in_reach(g, now)
	while not left.is_empty():
		var best := ""
		var best_t := INF
		for site: String in left:
			var tt := travel(at, park.place_node(site))
			if tt < best_t:
				best_t = tt
				best = site
		left.erase(best)
		var n := park.place_node(best)
		if t + best_t + dwell("visit") + travel(n, g) > deadline():
			continue
		legs.append(_leg(n, "visit", best))
		t += best_t + dwell("visit")
		at = n
		if p["dest"] == "":
			p["dest"] = best
	return legs


## A camping party's plan for a morning at camp.
func _plan_camp_day(p: Dictionary) -> void:
	var home := _home_node(p)
	var start := tuning.num("visitors.cabin_day_start" if p["home"] == "cabin" else "visitors.camp_day_start")
	var gate := park._gate(str(p["home"]))
	if gate:
		# Up and away between 7:00 and 10:00; a second night's party has a day out first.
		start = float(park.rng.randi_range(tuning.integer("gate_camp.wake_from"), tuning.integer("gate_camp.wake_until")))
	var legs := [_leg(home, "wake")]
	var site := "" if gate and int(p["nights"]) <= 0 else _choose(sites_in_reach(home, start))
	if site != "":
		legs.append(_leg(park.place_node(site), "visit", site))
		p["dest"] = site
	if int(p["nights"]) > 0:
		legs.append(_leg(home, "camp", str(p["home"])))
	else:
		legs.append(_leg(park.gate_node(), "home"))
	p["legs"] = legs
	p["leg"] = 0
	p["rested"] = {}
	p["pos"] = Vector2(home) + Vector2(0.5, 0.5)
	p["state"] = "dwell"
	p["wait"] = maxf(0.0, start - sim_minute)
	p["path"] = PackedVector2Array()


func _cur_tile(p: Dictionary) -> Vector2i:
	var pos: Vector2 = p["pos"]
	var t := Vector2i(floori(pos.x), floori(pos.y))
	if park.net.has(t):
		return t
	return park.net.nearest(pos, tuning.num("visitors.home_reach_tiles"))


func _start_leg(p: Dictionary) -> void:
	var legs: Array = p["legs"]
	while int(p["leg"]) < legs.size():
		var l: Dictionary = legs[int(p["leg"])]
		var from := _cur_tile(p)
		var path: PackedVector2Array = park.net.path(from, l["to"]) if from.x >= 0 else PackedVector2Array()
		if path.is_empty() and from != l["to"]:
			# Out of reach now (a trail was broken): head straight home instead.
			if l["act"] != "home" and l["act"] != "camp":
				p["leg"] = int(p["leg"]) + 1
				continue
			p["state"] = "done"
			return
		p["path"] = path
		p["pi"] = 0
		p["state"] = "walk"
		return
	p["state"] = "done"


func _replan_path(p: Dictionary) -> void:
	if p["state"] != "walk":
		return
	var legs: Array = p["legs"]
	if int(p["leg"]) >= legs.size():
		p["state"] = "done"
		return
	var from := _cur_tile(p)
	var path: PackedVector2Array = park.net.path(from, legs[int(p["leg"])]["to"]) if from.x >= 0 else PackedVector2Array()
	p["path"] = path
	p["pi"] = 0
	if path.is_empty():
		_start_leg(p)


func _next_leg(p: Dictionary) -> void:
	p["leg"] = int(p["leg"]) + 1
	_start_leg(p)


## Runs the park up to a minute of today.
func advance_to(minute: float) -> void:
	if sim_day != park.today():
		return
	var step := tuning.num("visitors.step_minutes")
	var guard := tuning.integer("visitors.most_steps")
	while sim_minute < minute - tuning.num("visitors.step_slack_minutes") and guard > 0:
		guard -= 1
		var dt := minf(step, minute - sim_minute)
		var before := _round()
		sim_minute += dt
		_tick(dt)
		if _round() != before:
			_ten_minutes()


## Which round of the day it is: every ten minutes, _ten_minutes runs.
func _round() -> int:
	return floori(sim_minute / tuning.num("visitors.round_minutes"))


func _tick(dt: float) -> void:
	while not schedule.is_empty() and float(schedule[0]["minute"]) <= sim_minute:
		var a: Dictionary = schedule.pop_front()
		if visitors_in_park() + int(a["size"]) > tuning.integer("visitors.most_in_park"):
			# Full: they come tomorrow instead.
			carry.append(a)
			continue
		spawn(a["kind"], int(a["size"]), str(a["home"]), int(a["nights"]))
	if park.net.version != _net_seen:
		_net_seen = park.net.version
		for p: Dictionary in parties:
			_replan_path(p)
	for p: Dictionary in parties:
		_update(p, dt)
	var done := parties.filter(func(p: Dictionary) -> bool: return p["state"] == "done")
	if not done.is_empty():
		for p: Dictionary in done:
			_leave(p)
		parties = parties.filter(func(p: Dictionary) -> bool: return p["state"] != "done")


func _ten_minutes() -> void:
	if sim_day == park.today():
		park.office.rounds(int(sim_minute))
	if s().gate_camp != null and sim_day == park.today():
		s().gate_camp.ten_minutes(int(sim_minute))
	for t: Vector2i in park.things_with("fire"):
		if int(park.things[t]["lit"]) > 0:
			park.things[t]["lit"] = maxi(0, int(park.things[t]["lit"]) - tuning.integer("visitors.round_minutes"))
			if int(park.things[t]["lit"]) == 0:
				park.mark_changed()
	# Storms send day parties home and campers to their tents.
	var w := s().weather.current(int(sim_minute))
	if (tuning.value("visitors.storm_weathers") as Array).has(w):
		for p: Dictionary in parties:
			if bool(p.get("storm", false)) or p["state"] in ["lost", "camp", "done"]:
				continue
			p["storm"] = true
			if p["home"] == "":
				p["legs"] = [_leg(park.gate_node(), "home")]
			else:
				p["legs"] = [_leg(_home_node(p), "camp", str(p["home"]))]
			p["leg"] = 0
			_start_leg(p)
			if park.events.filter(func(e: Dictionary) -> bool: return e["type"] == "weather").is_empty():
				park.add_event({"type": "weather", "place": "gate"})


func _update(p: Dictionary, dt: float) -> void:
	match str(p["state"]):
		"walk":
			_walk(p, park.speed() * dt)
		"dwell", "rest":
			p["wait"] = float(p["wait"]) - dt
			if float(p["wait"]) <= 0.0:
				if p["state"] == "rest":
					p["state"] = "walk"
				else:
					_next_leg(p)


func _walk(p: Dictionary, budget: float) -> void:
	var path: PackedVector2Array = p["path"]
	var pos: Vector2 = p["pos"]
	while budget > 0.0:
		var pi: int = p["pi"]
		if pi >= path.size():
			p["pos"] = pos
			_arrive(p)
			return
		var to := path[pi]
		var d := pos.distance_to(to)
		if d <= budget:
			pos = to
			budget -= d
			p["pi"] = pi + 1
			p["pos"] = pos
			if _passed(p, Vector2i(floori(to.x), floori(to.y))):
				return
		else:
			pos += (to - pos) / d * budget
			budget = 0.0
	p["pos"] = pos


## Called at each tile walked. Returns true if the party stopped.
func _passed(p: Dictionary, t: Vector2i) -> bool:
	var mood: Dictionary = tuning.value("visitors.mood")
	# A bench on the way: a rest, and a happier party.
	var br := tuning.num("visitors.bench_reach_tiles")
	for bt: Vector2i in park.things_with("rest"):
		var k := "b" + Park._tkey(bt)
		if not (p["rested"] as Dictionary).has(k) and (Vector2(bt) + Vector2(0.5, 0.5)).distance_to(p["pos"]) <= br:
			p["rested"][k] = true
			p["mood"] = int(p["mood"]) + int(mood["bench"])
			park.add_event({"type": "bench", "place": park.place_of(Vector2(bt))})
			p["state"] = "rest"
			p["wait"] = tuning.num("visitors.bench_rest_minutes")
			return true
	# A nice find on the way.
	var fr := tuning.num("visitors.find_reach_tiles")
	for fid: String in world.meta.get("finds", {}):
		if (p["seen"] as Dictionary).has(fid):
			continue
		if Park._v2(world.meta["finds"][fid]).distance_to(p["pos"]) <= fr:
			p["seen"][fid] = true
			p["mood"] = int(p["mood"]) + int(mood["find"])
			if fid == "rusted_truck" and p["kind"] == "scout_troop":
				park.add_event({"type": "scouts_road", "place": "static_tower"})
	# Scouts on their litter badge pick up what they pass.
	if bool(content.row("visitor_types", p["kind"]).get("litter_badge", false)) and int(p["picked"]) < tuning.integer("upkeep.scout_litter_per_day"):
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var lt := t + Vector2i(dx, dy)
				if park.litter.has(lt) and int(p["picked"]) < tuning.integer("upkeep.scout_litter_per_day"):
					park.litter.erase(lt)
					p["picked"] = int(p["picked"]) + 1
					park.mark_changed()
	# A wrong turn at an unsigned junction in fog, at night or in a storm.
	if lost.is_empty() and _is_junction(t) and not (p["seen"] as Dictionary).has("j" + Park._tkey(t)):
		p["seen"]["j" + Park._tkey(t)] = true
		if _wrong_turn(p, t):
			return true
	return false


func _is_junction(t: Vector2i) -> bool:
	if _junction_version != park.net.version:
		_junction_version = park.net.version
		_junction_tiles = {}
		for j: Vector2i in park.net.junctions():
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					_junction_tiles[j + Vector2i(dx, dy)] = j
	return _junction_tiles.has(t)


func _bad_light() -> bool:
	var w := s().weather.current(int(sim_minute))
	if (tuning.value("visitors.wrong_turn_weathers") as Array).has(w):
		return true
	return Daylight.is_night(tuning, clock.season_name(), int(sim_minute))


func _wrong_turn(p: Dictionary, t: Vector2i) -> bool:
	if not _bad_light() or p["state"] != "walk":
		return false
	var dest := _dest_landmark(p)
	var r := tuning.num("visitors.pointer_sign_reach_tiles")
	for st: Vector2i in s().signs.placed:
		if str(s().signs.placed[st]["place"]) == dest and Vector2(st).distance_to(Vector2(t)) <= r:
			return false
	var chance := tuning.num("visitors.wrong_turn_chance")
	if dest != "" and dest != "ranger_station" and s().map.is_landmark_mapped(dest):
		chance *= tuning.num("visitors.mapped_wrong_turn_multiplier")
	if park.rng.randf() >= chance:
		return false
	return lose(p, t)


func _dest_landmark(p: Dictionary) -> String:
	var legs: Array = p["legs"]
	if int(p["leg"]) >= legs.size():
		return ""
	var l: Dictionary = legs[int(p["leg"])]
	if l["act"] == "home":
		return "ranger_station"
	var place := str(l["ref"])
	if content.has("sites", place):
		return content.row("sites", place)["landmark"]
	if p["dest"] != "" and content.has("sites", p["dest"]):
		return content.row("sites", p["dest"])["landmark"]
	return ""


## Sends a party astray a little way off the trail near t. At most one party
## is lost at a time.
func lose(p: Dictionary, t: Vector2i) -> bool:
	if not lost.is_empty():
		return false
	var spot := _off_trail_spot(t)
	if spot.x < 0:
		return false
	p["state"] = "lost"
	p["lost"] = true
	p["pos"] = Vector2(spot) + Vector2(0.5, 0.5)
	p["path"] = PackedVector2Array()
	p["mood"] = int(p["mood"]) + int((tuning.value("visitors.mood") as Dictionary)["lost"])
	var r := tuning.num("visitors.lost_rumor_radius")
	var off := Vector2(park.rng.randf_range(-r, r), park.rng.randf_range(-r, r)) / 2.0
	lost = {"party": int(p["id"]), "center": Vector2(t) + off, "place": _nearest_place_name(Vector2(t)), "since": sim_day}
	park.say(content.text("msg_lost_radio", {"party": party_name(p), "place": lost_place_name()}))
	return true


func _nearest_place_name(p: Vector2) -> String:
	var best := "gate"
	var best_d := INF
	for place: String in park.place_ids():
		var d := park.place_spot(place).distance_to(p)
		if d < best_d:
			best_d = d
			best = place
	return best


func lost_place_name() -> String:
	if lost.is_empty():
		return ""
	var pl := str(lost["place"])
	return park.place_name(pl)


func _off_trail_spot(t: Vector2i) -> Vector2i:
	var range_t: Array = tuning.value("visitors.lost_off_trail_tiles")
	for attempt in tuning.integer("visitors.lost_tries"):
		var a := park.rng.randf() * TAU
		var d := park.rng.randf_range(float(range_t[0]), float(range_t[1]))
		var c := t + Vector2i(roundi(cos(a) * d), roundi(sin(a) * d))
		if world.is_solid(c) or park.net.has(c):
			continue
		if world.ground_at(c) in ["grass", "tall_grass", "forest_floor"]:
			return c
	return Vector2i(-1, -1)


func lost_party() -> Dictionary:
	if lost.is_empty():
		return {}
	return party(int(lost["party"]))


## The ranger reaches the lost party: they follow back to the trail and go home.
func find_lost() -> int:
	var p := lost_party()
	if p.is_empty():
		return 0
	lost = {}
	p["lost"] = false
	var tip := park.rng.randi_range(int(tuning.value("visitors.tip")[0]), int(tuning.value("visitors.tip")[1]))
	park.money.earn(park.today(), "tips", tip)
	park.add_event({"type": "found", "place": "gate"})
	park.office._milestone("first_found")
	var back: Vector2i = park.net.nearest(p["pos"], tuning.num("visitors.lost_back_tiles"))
	if back.x >= 0:
		p["pos"] = Vector2(back) + Vector2(0.5, 0.5)
	if p["home"] == "":
		p["legs"] = [_leg(park.gate_node(), "home")]
	else:
		p["legs"] = [_leg(_home_node(p), "camp", str(p["home"]))]
	p["leg"] = 0
	_start_leg(p)
	return tip


func _arrive(p: Dictionary) -> void:
	var legs: Array = p["legs"]
	if int(p["leg"]) >= legs.size():
		p["state"] = "done"
		return
	var l: Dictionary = legs[int(p["leg"])]
	var act: String = l["act"]
	var ref: String = l["ref"]
	var mood: Dictionary = tuning.value("visitors.mood")
	var kmood: Dictionary = content.row("visitor_types", p["kind"]).get("mood", {})
	var wait := 0.0
	match act:
		"visit":
			_arrive_at_site(p, ref, int(mood["reach"]))
			wait = dwell("visit")
		"lookout":
			wait = dwell("lookout")
		"picnic":
			if park.raid_today.has(ref):
				p["mood"] = int(p["mood"]) + int(mood["badger"])
				park.add_event({"type": "badger_picnic", "place": ref})
				park.raid_today.erase(ref)
			else:
				p["mood"] = int(p["mood"]) + int(kmood.get("picnic", mood["picnic"]))
				park.add_event({"type": "picnic", "place": ref})
			p["trash"] = int(p["trash"]) + int(p["size"])
			_use_bathrooms(p, ref)
			_drop_trash(p, ref)
			wait = dwell("picnic")
		"fish":
			park.money.earn(sim_day, "fishing", _price("fishing") * int(p["size"]))
			var site: String = park.pad_row(ref)["site"]
			park.add_event({"type": "fished", "place": site})
			park.add_event({"type": "fished:" + site, "place": site})
			p["mood"] = int(p["mood"]) + int(mood["reach"])
			_use_bathrooms(p, site)
			_drop_trash(p, site)
			wait = dwell("fish")
		"pitch":
			if park._gate(str(p["home"])):
				s().gate_camp.pitch(p)
			park.add_event({"type": "camped", "place": _home_place(p)})
			_use_bathrooms(p, _home_place(p))
			wait = dwell("pitch")
		"camp":
			_arrive_at_camp(p)
			return
		"home":
			_drop_trash(p, "gate")
			_use_bathrooms(p, "gate")
			p["state"] = "done"
			return
	p["state"] = "dwell"
	p["wait"] = wait


func _arrive_at_site(p: Dictionary, ref: String, pleased: int) -> void:
	p["mood"] = int(p["mood"]) + pleased
	park.add_event({"type": "reached", "place": ref})
	if p["kind"] == "tour_group":
		park.add_event({"type": "toured", "place": ref})
	p["trash"] = int(p["trash"]) + ceili(int(p["size"]) * tuning.num("visitors.trash_per_visitor") / 2.0)
	_use_bathrooms(p, ref)
	_drop_trash(p, ref)
	if (p["rested"] as Dictionary).is_empty() and ref != "gate" and travel(park.gate_node(), park.place_node(ref)) > tuning.num("visitors.long_walk_minutes") and p["home"] == "":
		park.add_event({"type": "want_bench", "place": ref})


## Back at camp for the evening.
func _arrive_at_camp(p: Dictionary) -> void:
	_use_bathrooms(p, _home_place(p))
	_drop_trash(p, _home_place(p))
	if int(p["picked"]) > 0:
		park.add_event({"type": "scout_litter", "place": _home_place(p), "n": int(p["picked"])})
		p["picked"] = 0
	if p["kind"] == "scout_troop" and not bool(p.get("sang", false)):
		p["sang"] = true
		park.add_event({"type": "singalong", "place": _home_place(p)})
	p["state"] = "camp"


func _home_place(p: Dictionary) -> String:
	var h := str(p["home"])
	if h == "cabin":
		return "old_cabin"
	if h == "":
		return "gate"
	return park.pad_row(h)["site"]


## The party uses a place's bathroom, if it has one open and not filthy.
func _use_bathrooms(p: Dictionary, place: String) -> void:
	var baths := park.built_pads("bathroom", place).filter(func(pad: String) -> bool: return not park._badger_napping(pad))
	if baths.is_empty():
		if p["kind"] == "family" and place != "gate" and park.site_ready(place):
			park.add_event({"type": "want_bathroom", "place": place})
		return
	var pad: String = baths[0]
	for b: String in baths:
		if float(park.pads[b]["clean"]) > float(park.pads[pad]["clean"]):
			pad = b
	var st := park.bath_state(pad)
	var mood: Dictionary = tuning.value("visitors.mood")
	if st == "filthy":
		p["mood"] = int(p["mood"]) + int(mood["dirty_bathroom"])
		park.add_event({"type": "bathroom_filthy", "place": place})
		return
	var uses := 0
	for i in int(p["size"]):
		if park.rng.randf() < tuning.num("visitors.bathroom_use_share"):
			uses += 1
	if uses == 0:
		return
	park.pads[pad]["clean"] = maxf(0.0, float(park.pads[pad]["clean"]) - tuning.num("upkeep.bathroom_per_visit") * wear_share() * uses)
	if st == "grubby":
		p["mood"] = int(p["mood"]) + int(mood["dirty_bathroom"])
		park.add_event({"type": "bathroom_grubby", "place": place})
	elif not bool(p.get("clean_used", false)):
		p["clean_used"] = true
		p["mood"] = int(p["mood"]) + int(mood["clean_bathroom"])
		park.add_event({"type": "bathroom_clean", "place": place})


## How fast the park wears: gentler in the first spring, so early upkeep
## feels small and easy (tracker #190).
func wear_share() -> float:
	if clock.year == 1 and clock.season == 0:
		return tuning.num("upkeep.first_spring_share")
	return 1.0


## The chance a visitor with no can nearby drops a piece of trash.
func litter_chance() -> float:
	return tuning.num("upkeep.litter_chance") * wear_share()


## Puts the party's trash in a can with room nearby, or drops some of it.
func _drop_trash(p: Dictionary, place: String) -> void:
	if int(p["trash"]) <= 0:
		return
	var at: Vector2 = p["pos"]
	var reach := tuning.num("upkeep.can_reach_tiles")
	var cap := tuning.integer("upkeep.can_capacity")
	for t: Vector2i in park.things_with("trash"):
		if int(p["trash"]) <= 0:
			break
		var th: Dictionary = park.things[t]
		if bool(th["tipped"]) or (Vector2(t) + Vector2(0.5, 0.5)).distance_to(at) > reach:
			continue
		var put := mini(int(p["trash"]), cap - int(th["trash"]))
		if put > 0:
			th["trash"] = int(th["trash"]) + put
			p["trash"] = int(p["trash"]) - put
			park.mark_changed()
	if int(p["trash"]) <= 0:
		return
	var dropped := 0
	for i in int(p["trash"]):
		if park.rng.randf() < litter_chance():
			if park._drop_litter_near(Vector2i(floori(at.x), floori(at.y))):
				dropped += 1
	p["trash"] = 0
	if not bool(p.get("carried", false)):
		p["carried"] = true
		p["mood"] = int(p["mood"]) + int((tuning.value("visitors.mood") as Dictionary)["no_trash_can"])
		park.add_event({"type": "no_trash_can", "place": place})
	if dropped > 0:
		park.add_event({"type": "litter", "place": place})


## Visitors this week (the park's count), for templates that want a place
## people come to.
func visits_week(_place: String) -> int:
	return int(park.week.get("visitors", 0))


## A party leaves the park: a last look at the gift shelf, and its mood counted.
func _leave(p: Dictionary) -> void:
	if int(lost.get("party", -1)) == int(p["id"]):
		lost = {}
	var stocked := []
	for i in park.gift_shelf.size():
		if park.gift_shelf.item_at(i) != "":
			stocked.append(park.gift_shelf.item_at(i))
	for i in int(p["size"]):
		if stocked.is_empty():
			break
		if park.rng.randf() < tuning.num("visitors.shelf_buy_share"):
			var item: String = stocked[park.rng.randi() % stocked.size()]
			park.gift_shelf.remove(item, 1)
			var price := int(content.row("items", item).get("sell", 0))
			park.money.earn(sim_day, "gift_shelf", price)
			# Say so (tracker #53: a sale at the kiosk went by unseen).
			park.say(content.text("msg_shelf_sold", {"item": content.item_name(item).to_lower(), "n": price}))
			if park.gift_shelf.count(item) == 0:
				stocked.erase(item)
	var span := tuning.num("visitors.mood_span")
	var m := (clampf(float(p["mood"]), -span, span) + span) / (span * 2.0)
	park.set_week("mood_sum", float(park.week["mood_sum"]) + m * int(p["size"]))
	park.set_week("mood_n", int(park.week["mood_n"]) + int(p["size"]))


## Runs yesterday to its end, out of sight; then night().
func finish_day() -> void:
	var end := tuning.num("time.day_end_minute")
	var step := tuning.num("visitors.step_minutes")
	while sim_minute < end:
		var dt := minf(step * tuning.num("visitors.unseen_step_mult"), end - sim_minute)
		var before := _round()
		sim_minute += dt
		_tick(dt)
		if _round() != before:
			_ten_minutes()


## Phase 7: the weekly page made today the day off: nobody more arrives.
func close_today() -> void:
	if s().wellbeing.park_closed():
		schedule = []
		park.mark_changed()


## Phase 7: today is a working day after all: the day's visitors are planned.
func reopen_today() -> void:
	if schedule.is_empty():
		_plan_arrivals()
		park.mark_changed()


func _book_cabin() -> void:
	if park.rent_mode != "rent" or not s().structures.is_open("test_cabin"):
		return
	if booked_day == park.today():
		return
	var home := cabin_node()
	if home.x < 0 or travel(park.gate_node(), home) == INF:
		return
	if park.rng.randf() >= tuning.num("visitors.cabin_book_chance"):
		return
	var r := content.row("visitor_types", "campers")
	var size := park.rng.randi_range(int(r["party"][0]), int(r["party"][1]))
	booked_day = park.today()
	var fake := {"size": size, "kind": "campers"}
	booked_by = party_name(fake)
	park.money.earn(park.today(), "cabin_rent", _price("cabin_rent"))
	schedule.append({"minute": park.rng.randi_range(tuning.integer("visitors.arrive_from"), tuning.integer("visitors.arrive_until")), "kind": "campers", "size": size, "home": "cabin", "nights": 1})
	schedule.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["minute"]) < int(b["minute"]))
	park.add_morning_line(content.text("msg_cabin_booked", {"party": booked_by}))


func cabin_booked() -> bool:
	return booked_day == park.today()


## Everyone still out goes home or to bed.
func night(day: int) -> void:
	var price_camp := _price("camping")
	if s().gate_camp != null:
		s().gate_camp.night(day, parties.filter(func(q: Dictionary) -> bool: return park._gate(str(q["home"])) and q["state"] != "lost" and q["state"] != "done"))
	for p: Dictionary in parties:
		if p["state"] == "lost":
			continue
		if p["home"] == "":
			p["state"] = "done"
			continue
		# Campers spend the night at camp.
		if p["home"] != "cabin":
			park.money.earn(day, "camping", price_camp)
		park.add_event({"type": "camp_night:" + str(p["home"]), "place": _home_place(p)})
		p["pos"] = Vector2(_home_node(p)) + Vector2(0.5, 0.5)
		p["state"] = "camp"
		p["nights"] = int(p["nights"]) - 1
		p["storm"] = false
	# Anyone lost and not found turns up at the gate at 6:00, sheepish and fine.
	var lp := lost_party()
	if not lp.is_empty():
		lp["state"] = "done"
		park.add_event({"type": "lost_home", "place": "gate"})
		park.add_morning_line(content.text("msg_lost_home"))
		lost = {}
	for p: Dictionary in parties.filter(func(q: Dictionary) -> bool: return q["state"] == "done"):
		_leave(p)
	parties = parties.filter(func(q: Dictionary) -> bool: return q["state"] != "done")
	schedule = []


## The morning: who is camping plans the day, then who comes today.
func plan_day() -> void:
	for p: Dictionary in parties:
		if p["state"] == "camp":
			_plan_camp_day(p)
	# Phase 7: the ranger's day off with nobody to cover: the gate is shut,
	# no visitors come and nothing is earned.
	if s().wellbeing != null and s().wellbeing.park_closed():
		schedule = []
	else:
		_plan_arrivals()
		_book_cabin()


func begin_day() -> void:
	sim_day = park.today()
	sim_minute = float(clock.minute)
