class_name ParkOffice
extends RefCounted
## The park's office (split from park.gd, M2 the park in spring): the staff and
## the board, the suggestion box, the Chief's letters and the weekly report,
## the ranger's notes, and what the ledger and the Log say about them. A part
## of the Park owner: session.park.office, saved in its block.

var tuning: Tuning
var content: ContentDB
var world: WorldData
var clock: GameClock
var _s: WeakRef
var park: Park:
	get:
		return s().park

# --- state (saved in the park's block) -----------------------------------------
var staff: Array = []           # {person, role, assigned: [keys], off: bool}
var board: Array = []           # person ids looking for work
var cards: Array = []           # {day, text, asks, read, pinned}
var letters: Array = []         # {day, text, read}
var notes: Array = []           # {day, text}
var last_week_mood: float = -1.0
var milestones: Dictionary = {}
var hints_used: Array = []
var oddballs_seen: Dictionary = {}   # 0.9.7: oddball -> the day the ranger first saw them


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
	oddballs_seen = {}
	staff = []
	board = []
	cards = []
	letters = []
	notes = []
	last_week_mood = -1.0
	milestones = {}
	hints_used = []


func to_dict() -> Dictionary:
	return {
		"oddballs_seen": oddballs_seen.duplicate(),
		"staff": staff.duplicate(true),
		"board": board.duplicate(),
		"cards": cards.duplicate(true),
		"letters": letters.duplicate(true),
		"notes": notes.duplicate(true),
		"last_week_mood": last_week_mood,
		"milestones": milestones.keys(),
		"hints_used": hints_used.duplicate(),
	}


func from_dict(d: Dictionary) -> void:
	oddballs_seen = {}
	for k: String in d["oddballs_seen"]:
		oddballs_seen[k] = int(d["oddballs_seen"][k])
	staff = (d["staff"] as Array).duplicate(true)
	board = (d["board"] as Array).duplicate()
	cards = (d["cards"] as Array).duplicate(true)
	letters = (d["letters"] as Array).duplicate(true)
	notes = (d["notes"] as Array).duplicate(true)
	last_week_mood = float(d["last_week_mood"])
	milestones = {}
	for k: Variant in d["milestones"]:
		milestones[str(k)] = true
	hints_used = (d["hints_used"] as Array).duplicate()


## A line in the ranger's notebook. `kind` picks its doodle and paper on
## the Log's notebook page: "strange", "badger", "found", "story", "heart".
func add_note(text: String, kind: String = "") -> void:
	notes.append({"day": park.today(), "text": text, "kind": kind})


func _pay_wages() -> void:
	var paid := 0
	var short := false
	for st: Dictionary in staff:
		var wage := int(content.row("staff_roles", st["role"])["wage"])
		if park.money.spend(park.today(), "wages", wage):
			st["off"] = false
			paid += wage
		else:
			st["off"] = true
			short = true
	if paid > 0:
		park.add_morning_line(content.text("msg_staff_paid", {"n": paid}))
	if short:
		park.add_morning_line(content.text("msg_staff_unpaid"))


func _staff_work() -> void:
	for st: Dictionary in staff:
		if not on_duty(st):
			continue
		var role := content.row("staff_roles", st["role"])
		if st["role"] == "custodian":
			if (st["assigned"] as Array).is_empty():
				_auto_assign(st)
			for key: String in st["assigned"]:
				park.pick_up_round(_place_of_key(key), tuning.num("upkeep.custodian_litter_tiles"))
				if key.begins_with("can:"):
					var t := Park._tparse(key.trim_prefix("can:"))
					if park.things.has(t):
						park.empty_can(t)
				elif park.pads.has(key) and park.built(key):
					park.clean_bathroom(key)
		elif st["role"] == "trail_crew":
			var n := int(role["litter"])
			for t: Vector2i in park.litter.keys():
				if n <= 0:
					break
				park.litter.erase(t)
				n -= 1
				park._check_clean(park.place_of(Vector2(t)))
			for t: Vector2i in park.diggings.keys():
				park.fill_digging(t)
			# Site Jobs Rework: a repair where a supply crate holds what it needs.
			var place := s().sites.crew_repair()
			if place != "":
				park.add_morning_line(content.text("msg_crew_repaired", {"place": place}))
	park.mark_changed()


func _write_cards(day: int) -> void:
	if park.events.is_empty():
		return
	# One card at most for each thing that happened (at each place).
	var cands := []
	var seen := {}
	for e: Dictionary in park.events:
		var key := str(e["type"]) + "|" + str(e.get("place", ""))
		if seen.has(key):
			continue
		seen[key] = true
		var rows := content.rows("suggestion_cards").filter(func(r: Dictionary) -> bool: return r["event"] == e["type"])
		for r: Dictionary in content.rows("spoiler_cards"):
			if r["event"] == e["type"] and park.rng.randf() < float(r["chance"]):
				rows = [r]
		if not rows.is_empty():
			cands.append([rows[park.rng.randi() % rows.size()], e])
	var most := tuning.integer("cards.most_per_day")
	var used := {}
	while not cands.is_empty() and used.size() < most:
		var i := park.rng.randi() % cands.size()
		var pair: Array = cands[i]
		cands.remove_at(i)
		var r: Dictionary = pair[0]
		if used.has(r["id"]):
			continue
		used[r["id"]] = true
		var e: Dictionary = pair[1]
		var text := content.text(r["text"], {"site": park.place_name(str(e.get("place", "gate"))), "n": int(e.get("n", 0))})
		cards.append({"day": day, "text": text, "asks": bool(r["asks"]), "read": false, "pinned": false, "event": str(e["type"]), "place": str(e.get("place", "gate"))})
		if str(park.week.get("best_card", "")) == "" or (not bool(r["asks"]) and park.rng.randf() < tuning.num("visitors.best_card_swap")):
			park.set_week("best_card", text)


func unread_cards() -> Array:
	return cards.filter(func(c: Dictionary) -> bool: return not bool(c["read"]))


func read_cards() -> Array:
	var out := unread_cards()
	for c: Dictionary in out:
		c["read"] = true
	return out


func pin_card(i: int) -> void:
	if i >= 0 and i < cards.size():
		cards[i]["pinned"] = true


func _refresh_board() -> void:
	var hired := {}
	for st: Dictionary in staff:
		hired[st["person"]] = true
	var pool := content.ids("staff_people").filter(func(id: String) -> bool: return not hired.has(id))
	var r := RandomNumberGenerator.new()
	r.seed = hash([s().seed_value, park.today(), "board"])
	board = []
	while not pool.is_empty() and board.size() < tuning.integer("staff.board_size"):
		var i := r.randi() % pool.size()
		board.append(pool[i])
		pool.remove_at(i)


const HOUR := 60     # minutes


## On the hour, each custodian on duty goes round the places they look after
## and picks some of the litter up (tracker #229: it only went overnight, and
## only right beside each can).
func rounds(minute: int) -> void:
	var hours: Array = tuning.value("upkeep.custodian_rounds")
	if minute % HOUR != 0 or minute < int(hours[0]) or minute > int(hours[1]):
		return
	for st: Dictionary in staff:
		if st["role"] != "custodian" or not on_duty(st):
			continue
		var theirs := {}
		for key: String in st["assigned"]:
			theirs[park.place_of(_place_of_key(key))] = true
		theirs.erase("")
		var left := tuning.integer("upkeep.custodian_round_litter")
		for t: Vector2i in park.litter.keys():
			if left > 0 and theirs.has(park.place_of(Vector2(t))):
				park.pick_up_round(Vector2(t), 0.0)
				left -= 1


## Whether someone is at work today: paid, started, and not on their day off.
func on_duty(st: Dictionary) -> bool:
	return not bool(st["off"]) and int(st.get("from", 0)) <= park.today() and not (s().wellbeing != null and s().wellbeing.staff_off(st))


func hire(person: String) -> bool:
	if not board.has(person):
		return false
	var row := content.row("staff_people", person)
	board.erase(person)
	var st := {"person": person, "role": row["suits"], "assigned": [], "off": false, "from": park.today() + 1}
	staff.append(st)
	if st["role"] == "custodian":
		_auto_assign(st)
	return true


func let_go(person: String) -> String:
	for i in staff.size():
		if staff[i]["person"] == person:
			staff.remove_at(i)
			return content.text(content.row("staff_people", person)["goodbye"])
	return ""


## What a custodian can look after: bathrooms and trash cans. [{key, label}]
func jobs_for_custodian() -> Array:
	var out := []
	for pad: String in park.built_pads("bathroom"):
		out.append({"key": pad, "label": content.text("fac_at", {"name": content.text("facility_bathroom"), "place": park.pad_place(pad)})})
	for t: Vector2i in park.things_with("trash"):
		var pl := park.place_of(Vector2(t))
		out.append({"key": "can:" + Park._tkey(t), "label": content.text("thing_at", {"name": content.text("item_trash_can"), "place": park.place_name(pl if pl != "" else park.visitors._nearest_place_name(Vector2(t)))})})
	return out


## Where a thing a custodian looks after stands.
func _place_of_key(key: String) -> Vector2:
	if key.begins_with("can:"):
		return Vector2(Park._tparse(key.trim_prefix("can:")))
	return park.pad_center(key)


## A custodian takes on what nobody looks after, the nearest to the gate first.
func _auto_assign(st: Dictionary) -> void:
	var taken := {}
	for o: Dictionary in staff:
		for k: String in o["assigned"]:
			taken[k] = true
	var most := int(content.row("staff_roles", "custodian")["jobs"])
	var gate := Vector2(park.gate_node())
	var near := jobs_for_custodian()
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return gate.distance_squared_to(_place_of_key(a["key"])) < gate.distance_squared_to(_place_of_key(b["key"])))
	for j: Dictionary in near:
		if (st["assigned"] as Array).size() >= most:
			break
		if not taken.has(j["key"]):
			(st["assigned"] as Array).append(j["key"])


func toggle_assign(person: String, key: String) -> void:
	for st: Dictionary in staff:
		if st["person"] != person:
			continue
		var a: Array = st["assigned"]
		if a.has(key):
			a.erase(key)
		elif a.size() < int(content.row("staff_roles", "custodian")["jobs"]):
			a.append(key)


func _milestone(id: String) -> void:
	if milestones.has(id):
		return
	milestones[id] = true
	for r: Dictionary in content.rows("chief_letters"):
		if r["kind"] == "praise" and r.get("trigger", "") == id:
			_send_letter(content.text(r["text"]))


## 0.9.7: an oddball in sight of the ranger is seen, once, for the Log's
## "Seen in the park" page; all of them is a badge.
func spot_oddballs(at: Vector2, reach: float) -> String:
	for p: Dictionary in park.visitors.parties:
		if str(p["kind"]) != "oddball" or oddballs_seen.has(str(p.get("oddball", ""))):
			continue
		if (p["pos"] as Vector2).distance_to(at) <= reach:
			oddballs_seen[str(p["oddball"])] = park.today()
			return str(p["oddball"])
	return ""


func all_oddballs_seen() -> bool:
	return content.rows("oddballs").all(func(o: Dictionary) -> bool: return oddballs_seen.has(str(o["id"])))


## The Chief's hints that still make sense: one with a "when" only while it
## holds (#287: nothing about the river once it is crossed).
func hints_now() -> Array:
	return content.rows("chief_letters").filter(func(r: Dictionary) -> bool: return r["kind"] == "hint" and s().conditions.test(str(r.get("when", ""))))


func _send_letter(text: String) -> void:
	if park.rng.randf() < tuning.num("chief.hint_share"):
		var hints := hints_now().filter(func(r: Dictionary) -> bool: return not hints_used.has(r["id"]))
		if hints.is_empty():
			hints_used = []
			hints = hints_now()
		var h: Dictionary = hints[park.rng.randi() % hints.size()]
		hints_used.append(h["id"])
		text += "\n\n" + content.text(h["text"])
	letters.append({"day": park.today(), "text": text, "read": false})
	if not park._in_morning:
		park.say(content.text("msg_letter"))
	elif not park.morning_lines.has(content.text("msg_letter")):
		park.add_morning_line(content.text("msg_letter"))


func _check_praise() -> void:
	if park.week_day() != tuning.integer("money.week_days"):
		return
	var last := park.today() - 1
	var tot := park.money.totals(last - tuning.integer("money.week_days") + 1, last)
	var earned := 0
	for src: String in tot:
		if not src in ["budget", "refund"] and int(tot[src]) > 0:
			earned += int(tot[src])
	if earned >= tuning.integer("chief.praise_week"):
		_milestone("week_500")


func _check_grumbles() -> void:
	if bool(park.week["grumbled"]):
		return
	for pad: String in park.week["filthy"]:
		if int(park.week["filthy"][pad]) >= tuning.integer("chief.filthy_days") and park.built(pad):
			park.set_week("grumbled", true)
			_send_letter(content.text("chief_grumble_bathroom", {"site": park.pad_place(pad)}))
			return
	if int(park.week["badger_nights"]) >= tuning.integer("chief.badger_nights"):
		park.set_week("grumbled", true)
		_send_letter(content.text("chief_grumble_badgers"))


func mood_word(m: float) -> String:
	if m < 0.0:
		return content.text("mood_none")
	for w: String in ["mood_great", "mood_good", "mood_ok"]:
		if m >= tuning.num("visitors.words_from." + w):
			return content.text(w)
	return content.text("mood_poor")


func _weekly_report() -> void:
	var last := park.today() - 1
	var first := last - tuning.integer("money.week_days") + 1
	var tot := park.money.totals(first, last)
	var inc := 0
	var out := 0
	var lines := PackedStringArray()
	for r: Dictionary in content.rows("income_sources"):
		var v := int(tot.get(r["id"], 0))
		if v == 0:
			continue
		if v > 0:
			inc += v
		else:
			out -= v
		lines.append(content.text("ledger_line", {"name": content.text(r["name"]), "sign": "+" if v > 0 else "-", "n": absi(v)}))
	var m := -1.0
	if int(park.week["mood_n"]) > 0:
		m = float(park.week["mood_sum"]) / int(park.week["mood_n"])
	var lines_ids := content.rows("chief_letters").filter(func(r: Dictionary) -> bool: return r["kind"] == ("report_line" if int(park.week["visitors"]) > 0 else "report_line_quiet"))
	var line := content.text(lines_ids[park.rng.randi() % lines_ids.size()]["text"])
	var gate_line: String = s().gate_camp.report_line() if s().gate_camp != null else ""
	if gate_line != "":
		line = gate_line + "

" + line
	var card := str(park.week.get("best_card", ""))
	var text := content.text("chief_report", {"visitors": int(park.week["visitors"]), "income": inc, "spending": out, "lines": "\n".join(lines), "mood": mood_word(m), "card": card if card != "" else content.text("card_none"), "line": line})
	if int(park.week["bath_days"]) >= tuning.integer("money.week_days") and int(park.week["dirty_days"]) == 0:
		_milestone("clean_week")
	_send_letter(text)
	last_week_mood = m
	park._reset_week()


## A letter from home: it is signed as every one of them is.
func from_home(l: Dictionary) -> bool:
	return str(l["text"]).ends_with(content.text("family_sign"))


## Who a letter is from, for its heading on the note board: home, the Chief,
## or only a letter when it is the bookshop's, which says for itself.
func letter_from(l: Dictionary) -> String:
	if from_home(l):
		return "home"
	return "letter" if s().quill.wrote(str(l["text"])) else "chief"


## The letters from home read so far, oldest first.
func home_letters() -> Array:
	return letters.filter(func(l: Dictionary) -> bool: return bool(l["read"]) and from_home(l))


## C on a letter from home: the newest not yet read, else the newest.
func read_home_letter() -> void:
	var mine := letters.filter(from_home)
	if mine.is_empty():
		s().tell(content.text("msg_letter_home_none"))
		return
	var l: Dictionary = mine[-1]
	for x: Dictionary in mine:
		if not bool(x["read"]):
			l = x
	s().show_note(open_letter(l))


## A letter's words as it is opened, read from now on. The first from home
## says where they are kept.
func open_letter(l: Dictionary) -> String:
	l["read"] = true
	var text := str(l["text"])
	if from_home(l) and not bool(s().facts.value("home_letters_told", false)):
		s().facts.put("home_letters_told", true)
		text += "\n\n" + content.text("letter_home_kept")
	return text


func unread_letters() -> Array:
	return letters.filter(func(l: Dictionary) -> bool: return not bool(l["read"]))


func ledger_lines() -> PackedStringArray:
	var out := PackedStringArray([content.text("ledger_wallet", {"n": park.money.wallet}), ""])
	var t := park.today()
	var wd := park.week_day()
	var spans := [["ledger_today", t, t], ["ledger_this_week", t - wd + 1, t], ["ledger_last_week", t - wd - tuning.integer("money.week_days") + 1, t - wd]]
	for sp: Array in spans:
		out.append(content.text(sp[0]))
		var tot := park.money.totals(int(sp[1]), int(sp[2]))
		var any := false
		var sum := 0
		for r: Dictionary in content.rows("income_sources"):
			var v := int(tot.get(r["id"], 0))
			if v == 0:
				continue
			any = true
			sum += v
			out.append(content.text("ledger_line", {"name": content.text(r["name"]), "sign": "+" if v > 0 else "-", "n": absi(v)}))
		if any:
			out.append(content.text("ledger_total", {"sign": "+" if sum >= 0 else "-", "n": absi(sum)}))
		else:
			out.append(content.text("ledger_none"))
		out.append("")
	return out


func park_lines() -> PackedStringArray:
	var out := PackedStringArray([content.text("park_title"), ""])
	out.append(content.text("park_visitors", {"n": park.visitors.visitors_in_park(), "parties": park.visitors.parties.size()}))
	var coming := 0
	for a: Dictionary in park.visitors.schedule:
		coming += int(a["size"])
	out.append(content.text("park_arriving", {"n": coming}))
	var vs := park.visitors.visitable_sites()
	var names: PackedStringArray = []
	for id: String in vs:
		names.append(park.place_name(id))
	out.append(content.text("park_sites", {"list": ", ".join(names)}) if not names.is_empty() else content.text("park_sites_none"))
	out.append(content.text("park_badgers", {"n": park.badgers.size()}))
	var sn: PackedStringArray = []
	for st: Dictionary in staff:
		sn.append(content.text(content.row("staff_people", st["person"])["name"]))
	out.append(content.text("park_staff", {"list": ", ".join(sn)}) if not sn.is_empty() else content.text("park_staff_none"))
	var mode := content.text("rent_for_rent" if park.rent_mode == "rent" else "rent_ranger_only")
	if park.visitors.cabin_booked():
		mode += ", " + content.text("park_cabin_booked")
	out.append(content.text("park_cabin", {"mode": mode}))
	var fl := PackedStringArray()
	for r: Dictionary in park.pad_rows():
		var st := park.pad_state(r["id"])
		if st == "" or bool(r.get("built", false)):
			continue
		var state := ""
		match st:
			"ordered":
				state = content.text("fac_state_ordered")
			"kit":
				state = content.text("fac_state_kit")
			"building":
				state = content.text("fac_state_building", {"done": int(park.pads[r["id"]]["done"]), "total": int(park.fac_row(r["id"])["actions"])})
			"built":
				state = content.text("fac_state_built")
				if r["facility"] == "bathroom":
					state = content.text("bath_" + park.bath_state(r["id"]))
		fl.append(content.text("park_facility", {"name": content.text(park.fac_row(r["id"])["name"]), "place": park.place_name(r["site"]), "state": state}))
	if not fl.is_empty():
		out.append("")
		out.append(content.text("park_facilities"))
		out.append_array(fl)
	return out


func card_lines() -> PackedStringArray:
	var out := PackedStringArray()
	for c: Dictionary in cards:
		if bool(c["read"]):
			out.append(content.text("cards_line", {"day": _day_label(int(c["day"])), "text": c["text"]}))
	if out.is_empty():
		out.append(content.text("cards_none"))
	return out


func letter_lines() -> PackedStringArray:
	var out := PackedStringArray()
	for l: Dictionary in letters:
		if bool(l["read"]):
			out.append(str(l["text"]))
			out.append("")
	if out.is_empty():
		out.append(content.text("letters_none"))
	return out


func note_lines() -> PackedStringArray:
	var out := PackedStringArray()
	for n: Dictionary in notes:
		out.append(content.text("notes_line", {"day": _day_label(int(n["day"])), "text": n["text"]}))
	if out.is_empty():
		out.append(content.text("notes_none"))
	return out


func _day_label(day: int) -> int:
	return day + 1


## Lines for the job list: a lost party, and cards pinned from the box.
func job_extra_lines() -> PackedStringArray:
	var out := PackedStringArray()
	var lp := park.visitors.lost_party()
	if not lp.is_empty():
		out.append(content.text("job_lost_title"))
		out.append(content.text("job_lost_line", {"party": park.visitors.party_name(lp), "place": park.visitors.lost_place_name()}))
	var pins := cards.filter(func(c: Dictionary) -> bool: return bool(c["pinned"]))
	if not pins.is_empty():
		out.append(content.text("job_pinned_title"))
		for c: Dictionary in pins:
			out.append(content.text("job_pinned", {"text": c["text"]}))
	return out


## A letter from the Chief (or anyone) arrives for the station's desk.
func add_letter(text: String, read: bool = false) -> void:
	letters.append({"day": park.today(), "text": text, "read": read})


## A card for the board: {day, text, asks, read, pinned}.
func add_card(card: Dictionary) -> void:
	cards.append(card)
