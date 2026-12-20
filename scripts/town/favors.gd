class_name Favors
extends RefCounted
## Where Townsfolk Favors come from (Phase 4, reworked by the Talking and
## Favors spec, stage 1). The jobs system holds the favors themselves; this
## keeps the three ways they reach the ranger, and every one is a choice:
##   the town notice board: notes read one at a time, each Take it or
##     Leave it. A note left stays up about a week, then its writer takes
##     it down and is kind about it;
##   asked in person: "I'll see what I can do" takes it, "Not now" leaves
##     it on offer for a week;
##   the station's mailbox: a letter, Take it or Leave it.
## One favor per person: while someone waits on one favor, none of their
## other notes go up and they don't ask for another.
## A favor's lost thing is put out in the park as its note goes up, so it
## can be found before the favor is taken ("Someone's keys"). It glints when
## the ranger is near and is picked up like a rock. Parcels wait on Dot's
## shelf at the post office until collected.

const LOST_THINGS := ["song_notebook", "lost_mitten", "lost_keys", "lost_locket", "lost_glasses", "wild_mint", "cedar_bough", "weathervane"]
const VERSION := 2

var _s: WeakRef
var board: Array = []            # notes pinned up: {"id"} or {"tpl", "blanks"}, with "up": the day pinned
var declined: Dictionary = {}    # favor id -> day the ranger said "not now"
var mailbox: Array = []          # favor ids in letters not yet read
var mailed: Dictionary = {}      # favor id -> true: its letter has come
var lost: Dictionary = {}        # offer key -> {item, x, y, cx, cy, found}: a favor's lost thing
var taken_down: Dictionary = {}  # person -> {"id", "day", "season"}: a note they took down, not yet mentioned
var down_day: Dictionary = {}    # offer key -> day its note came down: it stays down a while
var cubby_key: bool = false      # Dot's parcel cubby key
var auto_take: bool = false      # tests: notes and letters are taken as they come, as before
var repair_note: String = ""     # said once after an older save is mended
var rng := RandomNumberGenerator.new()
var _older: bool = false


func _init(session: GameSession) -> void:
	_s = weakref(session)


func s() -> GameSession:
	return _s.get_ref() as GameSession


## The favors offered this way, the retired ones left out (they stay only so
## games under way can finish them).
func _rows(offer: String) -> Array:
	return s().content.rows("town_favors").filter(func(r: Dictionary) -> bool: return str(r["offer"]) == offer and not bool(r.get("retired", false)))


func _taken(id: String) -> bool:
	return s().jobs.known.has(id) and not (s().jobs.known[id] as Dictionary).is_empty()


# --- whose favor -----------------------------------------------------------------

## The person a favor (by job key) is for: the one who asked.
func person_of(key: String) -> String:
	var g := s()
	if not g.jobs.known.has(key):
		return ""
	var st: Dictionary = g.jobs.known[key]
	if bool(st["tpl"]):
		return str((st["blanks"] as Dictionary).get("person", ""))
	if g.content.has("town_favors", key):
		return str(g.content.row("town_favors", key)["from"])
	return ""


## The person a note on the board, or any offer, is from.
func person_of_offer(o: Dictionary) -> String:
	if o.has("id"):
		return str(s().content.row("town_favors", str(o["id"]))["from"])
	return str((o.get("blanks", {}) as Dictionary).get("person", ""))


func offer_key(o: Dictionary) -> String:
	if o.has("id"):
		return str(o["id"])
	return "tpl:%s:%s" % [o["tpl"], str((o["blanks"] as Dictionary).get("_at", ""))]


## The open favor this person is waiting on, or "".
func open_favor_of(person: String) -> String:
	var g := s()
	for k: String in g.jobs.order:
		if g.jobs.is_active(k) and str(g.jobs.def(k)["type"]) == "townsfolk" and person_of(k) == person:
			return k
	return ""


func _has_note_up(person: String) -> bool:
	for o: Dictionary in board:
		if person_of_offer(o) == person:
			return true
	return false


## Whether this person may ask the ranger something new now: one favor per
## person (tuned), and nothing of theirs already on the board.
func _free(person: String, ignore_board: bool = false) -> bool:
	var g := s()
	var most := g.tuning.integer("favors.open_per_person")
	var n := 0
	for k: String in g.jobs.order:
		if g.jobs.is_active(k) and str(g.jobs.def(k)["type"]) == "townsfolk" and person_of(k) == person:
			n += 1
	if n >= most:
		return false
	return ignore_board or not _has_note_up(person)


# --- each morning ----------------------------------------------------------------

func morning() -> void:
	var g := s()
	if not g.town_open:
		return
	rng.seed = hash([g.seed_value, g.clock.absolute_day(), "favors"])
	_prune_lost()
	_take_down_old()
	_stock_board(g.tuning.integer("favors.notes_per_day") + (g.tuning.integer("favors.rain_extra_notes") if g.current_weather() in ["rain", "storm"] else 0))
	for r: Dictionary in _rows("mail"):
		var id := str(r["id"])
		if mailed.has(id) or _taken(id) or not g.conditions.test(str(r["appears"])) or not _free(str(r["from"])):
			continue
		mailed[id] = true
		mailbox.append(id)
		_put_out_for({"id": id})
	# Things lost for favors someone will ask in person are out already, so
	# they can be found first.
	for r: Dictionary in _rows("ask"):
		var id := str(r["id"])
		if not _taken(id) and g.conditions.test(str(r["appears"])):
			_put_out_for({"id": id})
	if auto_take:
		read_board()


## Notes left up too long come down; their writers are kind about it.
## A note whose lost thing is still out stays up until it's found.
func _take_down_old() -> void:
	var g := s()
	var days := g.tuning.integer("favors.note_days")
	for o: Dictionary in board.duplicate():
		var age := g.clock.absolute_day() - int(o.get("up", g.clock.absolute_day()))
		var gone_season := o.has("season") and str(o["season"]) != g.clock.season_name()
		var key := offer_key(o)
		if lost.has(key) and not gone_season:
			continue
		if age >= days or gone_season:
			board.erase(o)
			down_day[key] = g.clock.absolute_day()
			taken_down[person_of_offer(o)] = {"key": key, "day": g.clock.absolute_day(), "season": str(o.get("season", ""))}
			_take_back_lost(key)


func _on_board(id: String) -> bool:
	for o: Dictionary in board:
		if str(o.get("id", "")) == id:
			return true
	return false


## Pins up to n new notes, never past the board's limit, never two from one
## person, and never from someone already waiting on a favor.
func _stock_board(n: int) -> void:
	var g := s()
	var most := g.tuning.integer("favors.board_max")
	var added := 0
	var cands := []
	for r: Dictionary in _rows("board"):
		var id := str(r["id"])
		if not _taken(id) and not _on_board(id) and not _resting(id) and g.conditions.test(str(r["appears"])) and _free(str(r["from"])):
			cands.append({"id": id})
	var keys := {}
	for o: Dictionary in board:
		keys[offer_key(o)] = true
	for t: Dictionary in g.content.rows("job_templates"):
		if str(t["type"]) != "townsfolk":
			continue
		for b: Dictionary in g.jobs.candidates(str(t["id"])):
			var o := {"tpl": str(t["id"]), "blanks": b}
			var key := offer_key(o)
			if not g.jobs.is_active(key) and not keys.has(key) and not _resting(key) and _free(str(b.get("person", ""))):
				cands.append(o)
	# Hand-written notes first, in a steady order; templates shuffled.
	while added < n and board.size() < most and not cands.is_empty():
		var hand := cands.filter(func(o: Dictionary) -> bool: return o.has("id"))
		var pick: Dictionary = hand[0] if not hand.is_empty() else cands[rng.randi() % cands.size()]
		cands.erase(pick)
		var who := person_of_offer(pick)
		if not _free(who):
			continue
		pick["up"] = g.clock.absolute_day()
		if pick.has("id"):
			var season := _season_of(str(g.content.row("town_favors", str(pick["id"]))["appears"]))
			if season != "":
				pick["season"] = season
		board.append(pick)
		_put_out_for(pick)
		added += 1


## A note taken down stays down for a while before it can go up again.
func _resting(key: String) -> bool:
	return down_day.has(key) and s().clock.absolute_day() - int(down_day[key]) < s().tuning.integer("favors.down_days")


## "season:spring" in a favor's condition: the note goes when spring does.
func _season_of(cond: String) -> String:
	var i := cond.find("season:")
	if i < 0:
		return ""
	return cond.substr(i + 7).get_slice(" ", 0)


# --- the board -------------------------------------------------------------------

## The notes on the board, for its list: [{id, label}], last "Back".
func board_options() -> Array:
	var g := s()
	var out := []
	for i in board.size():
		var o: Dictionary = board[i]
		out.append({"id": str(i), "label": g.content.text("fv_note_line", {"name": _offer_name(o), "who": g.shops.first_name(person_of_offer(o))})})
	out.append({"id": "", "label": g.content.text("ui_leave_it")})
	return out


func _offer_def(o: Dictionary) -> Dictionary:
	var g := s()
	if o.has("id"):
		return g.content.row("town_favors", str(o["id"]))
	return g.jobs._fill_template(g.content.row("job_templates", str(o["tpl"])), o["blanks"])


func _offer_name(o: Dictionary) -> String:
	var n := str(_offer_def(o)["name"])
	return s().content.text(n) if s().content.has("text", n) else n


## A note read close: the favor card, then Take it or Leave it.
func note_text(o: Dictionary) -> String:
	return card_text(o) + "\n\n" + s().content.text("fv_take_or_leave")


## Townsfolk Talk Spec (0.10.36): the favor card, the same however a favor
## comes (asked in person, the town board, a letter): its name and whose it
## is, their note, the steps, the rewards, how long a note stays up.
func card_text(o: Dictionary) -> String:
	var g := s()
	var d := _offer_def(o)
	var parts := PackedStringArray()
	var who := person_of_offer(o)
	var full := str(g.content.row("townsfolk", who)["name"]) if g.content.has("townsfolk", who) else g.shops.first_name(who)
	parts.append(g.content.text("ts_card_head", {"name": _offer_name(o), "who": full}))
	var note := ""
	if o.has("id"):
		note = g.content.text(str(d["note"]))
	else:
		var notes: Array = d.get("notes", [])
		if not notes.is_empty():
			note = g.content.text(str(notes[int((o["blanks"] as Dictionary).get("_note", 0)) % notes.size()]), o["blanks"])
	if note != "":
		parts.append(note)
	var steps := PackedStringArray()
	if o.has("id"):
		for i in (d.get("steps", []) as Array).size():
			var k := "fvs_%s_%d" % [str(o["id"]), i]
			if g.content.has("text", k):
				steps.append("%d. %s" % [i + 1, g.content.text(k)])
	if not steps.is_empty():
		parts.append("\n".join(steps))
	# A company favor names its time and place.
	if o.has("id") and g.ledger.is_company(str(o["id"])):
		parts.append(g.content.text("tt_meet_card", {"when": g.ledger.meet_words(str(o["id"]))}))
	var rw := reward_words(d.get("rewards", []), who)
	if rw != "":
		parts.append(g.content.text("fv_note_rewards", {"rewards": rw}))
	if o.has("season"):
		parts.append(g.content.text("fv_note_until", {"season": g.content.text("season_" + str(o["season"]))}))
	# One page in the talk box (a blank line there turns the page).
	return "\n".join(parts)


## What's said when a favor is taken: "New favor: Settle It. First: Ask
## Marge about the flood."
func taken_words(id: String) -> String:
	var g := s()
	var k := "fvs_%s_0" % id
	var first := g.content.text(k) if g.content.has("text", k) else ""
	return g.content.text("ts_new_favor" if first != "" else "ts_new_favor_plain", {"favor": _offer_name({"id": id}), "step": first})


## A favor's rewards in plain words: friendship as hearts, never numbers.
func reward_words(rewards: Array, person: String) -> String:
	var g := s()
	var out := PackedStringArray()
	for r: Dictionary in rewards:
		match str(r.get("kind", "")):
			"friendship":
				var who := str(r.get("person", person)).replace("{person}", person)
				out.append(Hearts.gain_words(g, int(r.get("n", 0)), who))
			"money":
				out.append(g.content.text("fv_rw_money", {"n": int(r.get("n", 0))}))
			"recipe":
				out.append(g.content.text("fv_rw_recipe"))
			"rumor":
				out.append(g.content.text("fv_rw_rumor"))
			"thing", "item":
				out.append(g.content.text("fv_rw_thing"))
	return ", ".join(out)


## Takes the note at index i: it comes off the board onto the clipboard.
func take_note(i: int) -> String:
	var g := s()
	if i < 0 or i >= board.size():
		return ""
	var o: Dictionary = board[i]
	var key := _take_offer(o, "board")
	board.remove_at(i)
	if key == "":
		return ""
	return g.content.text("fv_taken_on", {"name": str(g.jobs.def(key)["name"])})


## Leaves the note at index i where it is: it stays up a while.
func leave_note(i: int) -> String:
	var g := s()
	if i < 0 or i >= board.size():
		return ""
	return g.content.text("fv_note_left")


func _take_offer(o: Dictionary, source: String) -> String:
	var g := s()
	var key := ""
	if o.has("id"):
		if g.jobs.add(str(o["id"]), source):
			key = str(o["id"])
	else:
		key = g.jobs.draw(str(o["tpl"]), o["blanks"])
	if key != "":
		_join_lost(key)
		_on_taken(key)
		g.weird.on_favor(str(g.jobs.known[key]["id"]))
	return key


## Old behaviour, kept for tests: every note on the board taken at once.
func read_board() -> String:
	var g := s()
	var names: PackedStringArray = []
	for o: Dictionary in board:
		var key := _take_offer(o, "board")
		if key != "":
			names.append(str(g.jobs.def(key)["name"]))
	board.clear()
	if names.is_empty():
		return g.content.text("fv_board_none")
	return g.content.text("fv_board_new", {"n": names.size(), "names": ", ".join(names)})


## The notes waiting on the board, for its picture.
func notes_up() -> int:
	return board.size()


## A note on the board that wants this item from this person: takes it on
## (as choosing it would) and returns its key, or "".
func take_for(person: String, item: String) -> String:
	var g := s()
	for o: Dictionary in board.duplicate():
		for stp: Dictionary in _offer_def(o)["steps"]:
			if str(stp["kind"]) != "give_to" or str(stp["person"]) != person or str(stp["item"]) != item:
				continue
			var key := _take_offer(o, "board")
			board.erase(o)
			if key != "":
				g.tell(g.content.text("fv_taken_on", {"name": str(g.jobs.def(key)["name"])}))
			return key
	return ""


## The "my note came down" line has been told: it isn't said again.
func note_down_told(person: String) -> void:
	taken_down.erase(person)


## What someone says, once, about a note of theirs that came down. Only
## looks: the talk list is worked out more than once per talk (M0 fix 5,
## T13), so the note is cleared by note_down_told() once the line is told.
func note_down_line(person: String) -> String:
	if not taken_down.has(person):
		return ""
	var g := s()
	var e: Dictionary = taken_down[person]
	var key := "fv_down_" + person
	var line := g.content.text(key) if g.content.has("text", key) else g.content.text("fv_down_any")
	if str(e.get("season", "")) != "":
		line += " " + g.content.text("fv_down_next", {"season": g.content.text("season_" + str(e["season"]))})
	return line


# --- asked in person -------------------------------------------------------------

## A favor this person would ask for now, or "".
func ask_offer(person: String) -> String:
	var g := s()
	if not _free(person, true):
		return ""
	for r: Dictionary in _rows("ask"):
		var id := str(r["id"])
		if str(r["from"]) != person or _taken(id):
			continue
		if declined.has(id) and g.clock.absolute_day() < int(declined[id]) + g.tuning.integer("favors.not_now_days"):
			continue
		if g.conditions.test(str(r["appears"])):
			return id
	return ""


## Someone waiting on a favor, who'd ask another once it's done: says so.
func another_waiting(person: String) -> String:
	var g := s()
	var open := open_favor_of(person)
	if open == "":
		return ""
	for r: Dictionary in _rows("ask"):
		if str(r["from"]) == person and not _taken(str(r["id"])) and g.conditions.test(str(r["appears"])):
			return g.content.text("fv_another_later", {"thing": str(g.jobs.def(open)["name"])})
	return ""


func answer(id: String, yes: bool) -> String:
	var g := s()
	var who := g.shops.first_name(str(g.content.row("town_favors", id)["from"]))
	if yes:
		_take_offer({"id": id}, "asked")
		return taken_words(id)
	declined[id] = g.clock.absolute_day()
	return g.content.text("fv_ask_no", {"name": who})


# --- the mailbox -----------------------------------------------------------------

## The next letter, as its note with Take it or Leave it; "" when none.
func next_letter() -> String:
	if mailbox.is_empty():
		return ""
	return str(mailbox[0])


func letter_text(id: String) -> String:
	var g := s()
	var r := g.content.row("town_favors", id)
	# Townsfolk Talk Spec (0.10.36): a letter is the favor card too.
	return g.content.text("fv_letter_head", {"who": g.shops.first_name(str(r["from"])), "name": g.content.text(str(r["name"]))}) + "\n\n" + card_text({"id": id}) + "\n\n" + g.content.text("fv_take_or_leave")


func answer_letter(id: String, yes: bool) -> String:
	var g := s()
	mailbox.erase(id)
	if not yes:
		return g.content.text("fv_letter_left")
	var key := _take_offer({"id": id}, "mail")
	return g.content.text("fv_taken_on", {"name": str(g.jobs.def(key)["name"])}) if key != "" else ""


## Old behaviour, kept for tests: every letter taken at once.
func read_mail() -> String:
	var g := s()
	if mailbox.is_empty():
		return g.content.text("fv_mail_none")
	var parts: PackedStringArray = []
	var names: PackedStringArray = []
	for id: String in mailbox:
		if _take_offer({"id": id}, "mail") != "":
			names.append(str(g.jobs.def(id)["name"]))
			parts.append(str(g.jobs.def(id)["note"]))
	mailbox.clear()
	parts.append(g.content.text("fv_mail_new", {"n": names.size(), "names": ", ".join(names)}))
	return "\n\n".join(parts)


# --- taking a favor on -----------------------------------------------------------

func _on_taken(key: String) -> void:
	var g := s()
	# Town Talk Spec: a company favor books its appointment when taken.
	if g.ledger.is_company(key):
		g.ledger.book_meet(key)
	for stp: Dictionary in g.jobs.def(key)["steps"]:
		if str(stp["kind"]) == "collect" and not cubby_key:
			cubby_key = true
			g.tell(g.content.text("fv_cubby_key_sent"))


# --- lost things -----------------------------------------------------------------

## Puts an offer's lost thing out on a trail tile, glinting, if it has one.
func _put_out_for(o: Dictionary) -> void:
	var g := s()
	var key := offer_key(o)
	if lost.has(key) and bool(lost[key]["found"]) and _lost_stale(key):
		lost.erase(key)
	if lost.has(key):
		return
	for stp: Dictionary in _offer_def(o)["steps"]:
		if str(stp["kind"]) != "find_thing":
			continue
		var t := _lost_tile(key)
		# A thing lost at a place (the weathervane on the tower): beside it.
		var at := str(stp.get("at", ""))
		if g.content.has("landmarks", at):
			t = _tile_near(g.world.landmark_pos(at))
		if t.x < 0:
			return
		rng.seed = hash([g.seed_value, key, "off"])
		var off := Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-4.0, 4.0))
		lost[key] = {"item": str(stp["item"]), "x": t.x, "y": t.y, "cx": float(t.x) + 0.5 + off.x, "cy": float(t.y) + 0.5 + off.y, "found": false}
		g.ground.mark_changed()
		return


## Kept for older callers: a taken favor's lost thing is out.
func put_out_lost(key: String) -> void:
	if s().jobs.known.has(key):
		_join_lost(key)


## A taken favor learns where its lost thing is (for the map's rough
## circle), and a thing already found counts as found.
func _join_lost(key: String) -> void:
	var g := s()
	if not lost.has(key):
		var st: Dictionary = g.jobs.known[key]
		var o := {"id": key} if not bool(st["tpl"]) else {"tpl": str(st["id"]), "blanks": st["blanks"]}
		_put_out_for(o)
	if not lost.has(key):
		return
	var e: Dictionary = lost[key]
	var b: Dictionary = g.jobs.known[key]["blanks"]
	b["lost_x"] = int(e["x"])
	b["lost_y"] = int(e["y"])
	b["lost_cx"] = float(e["cx"])
	b["lost_cy"] = float(e["cy"])
	g.jobs.drop_def(key)
	if bool(e["found"]):
		g.jobs.event("pick", {"item": str(e["item"])})


func _take_back_lost(key: String) -> void:
	if lost.has(key) and not bool(lost[key]["found"]):
		lost.erase(key)
		s().ground.mark_changed()


## The lost thing lying on this tile, by its offer key, or "".
func lost_at(t: Vector2i) -> String:
	for key: String in lost:
		var e: Dictionary = lost[key]
		if not bool(e["found"]) and int(e["x"]) == t.x and int(e["y"]) == t.y:
			return key
	return ""


## Lost things still lying out: [{tile, item}].
func lying() -> Array:
	var out := []
	for key: String in lost:
		var e: Dictionary = lost[key]
		if not bool(e["found"]):
			out.append({"tile": Vector2i(int(e["x"]), int(e["y"])), "item": str(e["item"])})
	return out


## Picks the lost thing up: into the pack, or it stays (glinting) if full.
func pick_lost(key: String) -> bool:
	var g := s()
	var e: Dictionary = lost[key]
	if g.backpack.add(str(e["item"]), 1) > 0:
		g.tell(g.content.text("msg_no_room"))
		return false
	e["found"] = true
	g.ground.mark_changed()
	g.jobs.event("pick", {"item": str(e["item"])})
	g.weird.on_found(str(e["item"]))
	return true


## Whose favor item this is: {person, key, taken}. person is "" when the
## owner isn't known yet ("Someone's keys").
func owner_of(item: String) -> Dictionary:
	var g := s()
	if str(g.content.row("items", item).get("kind", "")) != "favor":
		return {}
	for k: String in g.jobs.order:
		if not g.jobs.is_active(k) or str(g.jobs.def(k)["type"]) != "townsfolk":
			continue
		for stp: Dictionary in g.jobs.def(k)["steps"]:
			if str(stp["kind"]) == "give_to" and str(stp["item"]) == item:
				return {"person": str(stp["person"]), "key": k, "taken": true}
	# Tracker #168/#169: a finished favor's found thing is forgotten, so
	# Marge's old keys can't claim the keys found for Wren.
	for key: String in lost:
		var e: Dictionary = lost[key]
		if str(e["item"]) == item and bool(e["found"]) and not _lost_stale(key):
			return {"person": "", "key": key, "taken": false, "owner": _offer_person_by_key(key)}
	return {"person": "", "key": "", "taken": false}


## Is this kind of thing already lost or held for someone else's favor?
func thing_out(item: String, except_key: String = "") -> bool:
	for key: String in lost:
		if key != except_key and str(lost[key]["item"]) == item and not _lost_stale(key):
			return true
	return false


## A lost thing whose favor is already finished (kept by older builds).
func _lost_stale(key: String) -> bool:
	var g := s()
	return g.jobs.known.has(key) and bool(g.jobs.known[key].get("finished", false))


## A favor is done: its found thing is forgotten, so the same person can
## lose something again later, and it never names the next owner's thing.
func forget_lost(key: String) -> void:
	if lost.has(key) and bool(lost[key]["found"]):
		lost.erase(key)


## Older saves kept finished favors' lost things: drop them.
func _prune_lost() -> void:
	for key: String in lost.keys():
		if bool(lost[key]["found"]) and _lost_stale(key):
			lost.erase(key)


func _offer_person_by_key(key: String) -> String:
	var g := s()
	if key.begins_with("tpl:"):
		return key.get_slice(":", 2)
	if g.content.has("town_favors", key):
		return str(g.content.row("town_favors", key)["from"])
	return ""


## A found thing given back to its owner before the favor was taken: the
## favor joins part-done. Returns the job key, or "".
func claim(person: String, item: String) -> String:
	var o := owner_of(item)
	if o.is_empty() or bool(o.get("taken", false)) or str(o.get("owner", "")) != person:
		return ""
	var key := str(o["key"])
	var offer := {"id": key}
	if key.begins_with("tpl:"):
		offer = {}
		for b: Dictionary in board:
			if offer_key(b) == key:
				offer = b
		if offer.is_empty():
			var tid := key.get_slice(":", 1)
			for b: Dictionary in s().jobs.candidates(tid):
				if str(b.get("_at", "")) == person:
					offer = {"tpl": tid, "blanks": b}
		if offer.is_empty():
			return ""
	board.erase(offer)
	mailbox.erase(key)
	return _take_offer(offer, "asked")


## How a favor item is named in the pack: "Teo's keys, for Teo", or
## "Someone's keys" before the owner is known.
func item_label(item: String) -> String:
	var g := s()
	var o := owner_of(item)
	if o.is_empty():
		return ""
	var thing := g.content.text("fv_thing_" + item) if g.content.has("text", "fv_thing_" + item) else g.content.item_name(item).to_lower()
	if str(o["person"]) == "":
		return g.content.text("fv_label_someone", {"thing": thing})
	var to := g.shops.first_name(str(o["person"]))
	var from := g.shops.first_name(person_of(str(o["key"])))
	if item == "parcel" or from != to:
		return g.content.text("fv_label_for", {"thing": g.content.item_name(item), "name": to})
	return g.content.text("fv_label_own", {"thing": thing, "name": to})


## The nearest open tile to a point.
func _tile_near(p: Vector2) -> Vector2i:
	var g := s()
	for r in range(1, 6):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var t := Vector2i(floori(p.x), floori(p.y)) + Vector2i(dx, dy)
				if g.world.in_bounds(t) and not g.world.is_solid(t) and not g.ground.piles.has(t):
					return t
	return Vector2i(-1, -1)


## A trail tile on the park road or a trail to an open site.
func _lost_tile(key: String) -> Vector2i:
	var g := s()
	rng.seed = hash([g.seed_value, key])
	var routes: Array[String] = ["fork"]
	var by_site := {"old_cabin": "cabin", "outlook": "outlook", "kettle_pond": "pond", "static_tower": "tower"}
	for id: String in g.sites.sites_open:
		if by_site.has(id):
			routes.append(by_site[id])
	var used := {}
	for k: String in lost:
		used[Vector2i(int(lost[k]["x"]), int(lost[k]["y"]))] = true
	for attempt in 30:
		var pts := g.world.route(routes[rng.randi() % routes.size()])
		if pts.size() < 2:
			continue
		var p := pts[rng.randi_range(1, pts.size() - 1)]
		for r in range(0, 4):
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var t := Vector2i(floori(p.x), floori(p.y)) + Vector2i(dx, dy)
					if g.world.ground_at(t) == "trail" and not g.world.is_solid(t) and not g.ground.piles.has(t) and not used.has(t):
						return t
	return Vector2i(-1, -1)


# --- mending older saves ---------------------------------------------------------

## A save from before 0.10.11: favor things taken on a day off without the
## favor moving go back in the station chest, lost things left in piles
## glint instead, and every stuck favor can be finished again.
func repair() -> void:
	if not _older:
		return
	_older = false
	var g := s()
	var chest: Inventory = g.structures.chests["ranger_station"]
	var mended := false
	# Lost things put out in piles the old way.
	for t: Vector2i in g.ground.piles.keys():
		var inv: Inventory = g.ground.piles[t]
		for item: String in LOST_THINGS:
			if inv.count(item) <= 0:
				continue
			for k: String in g.jobs.order:
				if g.jobs.is_active(k) and not lost.has(k) and _wants_found(k, item):
					inv.remove(item, 1)
					lost[k] = {"item": item, "x": t.x, "y": t.y, "cx": float(t.x) + 0.5, "cy": float(t.y) + 0.5, "found": false}
	g.ground.tidy_piles()
	for k: String in g.jobs.order:
		if not g.jobs.is_active(k) or str(g.jobs.def(k)["type"]) != "townsfolk":
			continue
		var steps: Array = g.jobs.def(k)["steps"]
		for i in steps.size():
			var stp: Dictionary = steps[i]
			if bool(g.jobs.check(k, i)["done"]):
				continue
			if str(stp["kind"]) == "find_thing":
				var item := str(stp["item"])
				var out := lost.has(k) and not bool(lost[k]["found"])
				if not out and not _held_anywhere(item):
					chest.add(item, 1)
					mended = true
				if not out:
					(g.jobs.known[k]["counts"] as Dictionary)[str(i)] = 1
			break
	if mended:
		repair_note = g.content.text("fv_repaired")


func _wants_found(k: String, item: String) -> bool:
	for stp: Dictionary in s().jobs.def(k)["steps"]:
		if str(stp["kind"]) == "find_thing" and str(stp["item"]) == item:
			return true
	return false


func _held_anywhere(item: String) -> bool:
	var g := s()
	if g.backpack.has(item):
		return true
	for id: String in g.structures.chests:
		if (g.structures.chests[id] as Inventory).has(item):
			return true
	return false


# --- saving ----------------------------------------------------------------------

func to_dict() -> Dictionary:
	var l := {}
	for k: String in lost:
		l[k] = (lost[k] as Dictionary).duplicate()
	return {"v": VERSION, "board": board.duplicate(true), "declined": declined.duplicate(), "mailbox": mailbox.duplicate(), "mailed": mailed.keys(),
		"lost": l, "taken_down": taken_down.duplicate(true), "cubby_key": cubby_key, "down_day": down_day.duplicate()}


func from_dict(d: Dictionary) -> void:
	board = (d.get("board", []) as Array).duplicate(true)
	declined = {}
	for k: String in d.get("declined", {}):
		declined[k] = int(d["declined"][k])
	mailbox = []
	for id: Variant in d.get("mailbox", []):
		mailbox.append(str(id))
	mailed = {}
	for id: Variant in d.get("mailed", []):
		mailed[str(id)] = true
	lost = {}
	for k: String in d.get("lost", {}):
		var e: Dictionary = d["lost"][k]
		lost[k] = {"item": str(e["item"]), "x": int(e["x"]), "y": int(e["y"]), "cx": float(e["cx"]), "cy": float(e["cy"]), "found": bool(e["found"])}
	taken_down = (d.get("taken_down", {}) as Dictionary).duplicate(true)
	cubby_key = bool(d.get("cubby_key", false))
	down_day = {}
	for k: String in d.get("down_day", {}):
		down_day[k] = int(d["down_day"][k])
	_older = not d.is_empty() and int(d.get("v", 1)) < VERSION
	# An older save's board had no days: its notes count from today.
	for o: Dictionary in board:
		if not o.has("up") and s() != null and s().clock != null:
			o["up"] = s().clock.absolute_day()


func new_game() -> void:
	from_dict({})


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## Dot hands over the parcel cubby key.
func give_cubby_key() -> void:
	cubby_key = true


## The line said once after an older save is mended, taken.
func take_repair_note() -> String:
	var n := repair_note
	repair_note = ""
	return n
