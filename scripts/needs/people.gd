class_name People
extends RefCounted
## Phase 7c, the people (docs/Phase 7 Spec.md, stage three):
## - townsfolk kindness: things left on the porch, things made for the
##   ranger, small acts in passing (about one a week once there are a few
##   friends, more from closer friends, and some when they notice the
##   ranger's been low); invitations (supper, cards, a walk, fishing,
##   shooting stars, a picnic with a partner on the day off), met with
##   understanding when missed; more of them in winter;
## - the ranger's kindness back: something left on a friend's step, a
##   friend had over on the porch, a book lent (Pastimes); remembered;
## - first names: close friends always, everyone on the day off;
## - the Chief's letters (welcome, seasons, a note of care with an extra
##   day off, good weeks noticed, the odd parcel) and letters from home
##   (each season and the birthday, about the ranger's real year; parcels);
##   writing home; the family's sayings join the weekly quotes;
## - the pet's comfort (play, walks, greeting the ranger home, the cat's own
##   pictures); staff and visitor moments;
## - memories of what helped; the seasonal check-in; the yearly review's
##   new section; the rare moments; the book club.
## Letters and kindness come in both ways to play; anything that reads the
## ranger's mood is A full life only. The surprises' words are spoiler rows.

var _s: WeakRef
var tuning: Tuning
var content: ContentDB
var _rng := RandomNumberGenerator.new()

var porch: Array = []            # waiting on the porch: {person, item, count, note}
var given: Dictionary = {}       # kindness id -> absolute day it happened
var left_gifts: Dictionary = {}  # person -> item the ranger left on their step
var missed: Dictionary = {}      # person -> invitation kind missed
var sent: Dictionary = {}        # letter key -> true (once-only letters, season keys)
var family_letters: int = 0
var replied: bool = true         # written home since the last letter
var memories: Array = []         # {what, friend}
var season_aim: Dictionary = {}  # {aim, key}
var season_minutes: Dictionary = {}  # activity -> minutes this season
var season_summary: Dictionary = {}  # last season, for the season page
var season_due: bool = false
var year_page_due: bool = false
var rare: Dictionary = {}        # rare key -> year (or count)
var good_weeks: int = 0
var greeted_day: int = -1
var away_since: int = -1         # absolute minute the ranger last left the station
var staff_day: int = -1


func _init(session: GameSession) -> void:
	_s = weakref(session)
	tuning = session.tuning
	content = session.content


func s() -> GameSession:
	return _s.get_ref()


func w(key: String) -> float:
	return tuning.num("people." + key)


func new_game() -> void:
	porch = []
	given = {}
	left_gifts = {}
	missed = {}
	sent = {}
	family_letters = 0
	replied = true
	memories = []
	season_aim = {}
	season_minutes = {}
	season_summary = {}
	season_due = false
	year_page_due = false
	rare = {}
	good_weeks = 0
	greeted_day = -1
	away_since = -1
	staff_day = -1
	_rng.seed = s().seed_value + 707


# --- who's who ------------------------------------------------------------------------------

func _first(person: String) -> String:
	return s().shops.first_name(person) if content.has("townsfolk", person) else ""


func friends(hearts: int = -1) -> Array[String]:
	var g := s()
	if hearts < 0:
		hearts = tuning.integer("people.friend_hearts")
	var out: Array[String] = []
	for p: String in g.town.met:
		if content.has("townsfolk", p) and g.town.hearts(p) >= hearts:
			out.append(p)
	out.sort()
	return out


func partner() -> String:
	for p: String in s().life.dating:
		return p
	return ""


## A close friend or the partner calls the ranger by name every day; on the
## day off, everyone does (A full life). Others say "Ranger".
func uses_first_name(person: String) -> bool:
	var g := s()
	if not g.wellbeing.is_full():
		return true
	return g.wellbeing.is_day_off() or g.town.hearts(person) >= tuning.integer("people.friend_hearts") or g.life.dating.has(person)


func _pick_weighted(people: Array[String]) -> String:
	var g := s()
	var total := 0.0
	for p: String in people:
		total += 1.0 + g.town.hearts(p)
	var r := _rng.randf() * total
	for p: String in people:
		r -= 1.0 + g.town.hearts(p)
		if r <= 0.0:
			return p
	return people[-1] if not people.is_empty() else ""


# --- the morning ------------------------------------------------------------------------

## Each morning: invitations missed yesterday, letters, kindness, a new
## invitation now and then, the season's turn. Returns lines for waking.
func morning() -> Array[String]:
	var g := s()
	var d := g.clock.absolute_day()
	var out: Array[String] = []
	# Friends' invitations are plans in the ledger (O4b b2): one missed
	# yesterday is let go, and mentioned kindly.
	for inv: Dictionary in g.ledger.invites():
		if int(inv["day"]) < d:
			missed[str(inv["person"])] = TownLedger.invite_kind_of(inv)
			g.ledger.drop(inv)
	if g.wellbeing.is_full():
		_memories(d)
	out.append_array(_letters(d))
	var k := _kindness(d)
	if k != "":
		out.append(k)
	var i := _invite(d)
	if i != "":
		out.append(i)
	if g.clock.day == 1 and d >= g.clock.days_per_season():
		_season_turn()
	if g.wellbeing.is_full():
		out.append_array(_rare_morning(d))
		if g.pet.kind != "" and _rng.randf() < w("pet_bed_chance"):
			var l := g.wellbeing.pick("pet", "bed", {"pet": pet_name()})
			if l != "":
				out.append(l)
	if g.clock.weekday() == 0 and not g.park.sites().is_empty() and _rng.randf() < w("visitor_card_chance"):
		(g.structures.chests[Home.STATION] as Inventory).add("thank_you_card", 1)
		var l := g.wellbeing.pick("visitor", "card")
		if l != "":
			out.append(l)
	return out


func pet_name() -> String:
	var g := s()
	return g.pet.name if g.pet.name != "" else content.text("wb_your_" + g.pet.kind) if g.pet.kind != "" else ""


# --- kindness from townsfolk --------------------------------------------------------------

func _kindness(d: int) -> String:
	var g := s()
	var fr := friends()
	if fr.size() < tuning.integer("people.kindness_friends"):
		return ""
	var noticing := g.wellbeing.is_full() and g.wellbeing.face in ["tired", "low"]
	var chance := w("kindness_chance") + (w("notice_chance") if noticing else 0.0)
	if _rng.randf() >= chance:
		return ""
	var person := _pick_weighted(fr)
	var choices: Array = []
	for r: Dictionary in content.rows("people_kindness"):
		if str(r["person"]) != person or str(r["kind"]) == "invite":
			continue
		if bool(r.get("notice", false)) and not noticing:
			continue
		var season := str(r.get("season", ""))
		if season != "" and season != g.clock.season_name():
			continue
		var last := int(given.get(str(r["id"]), -999))
		if str(r["kind"]) == "made" and last >= 0:
			continue
		if d - last < tuning.integer("people.kindness_repeat_days"):
			continue
		choices.append(r)
	if choices.is_empty():
		return ""
	return give(choices[_rng.randi_range(0, choices.size() - 1)])


## A kindness happens: left on the porch, or a small act. Returns the line.
func give(r: Dictionary) -> String:
	var g := s()
	given[str(r["id"])] = g.clock.absolute_day()
	var note := content.fill(str(r["note"]))
	if str(r["kind"]) == "passing":
		return note
	porch.append({"person": str(r["person"]), "item": str(r["item"]), "count": int(r.get("count", 1)), "note": note})
	return content.text("pt_porch_gift")


## X at the station's door: what's on the porch, with its notes.
func take_porch() -> String:
	var g := s()
	if porch.is_empty():
		return ""
	var parts: Array[String] = []
	for p: Dictionary in porch:
		var left := g.backpack.add(str(p["item"]), int(p["count"]))
		if left > 0:
			(g.structures.chests[Home.STATION] as Inventory).add(str(p["item"]), left)
		var who := _first(str(p["person"]))
		parts.append((content.text("pt_porch_take", {"name": who}) + "\n" if who != "" else "") + str(p["note"]))
		g.pastimes.moment("gift_received", {"friend": who})
		g.wellbeing.on_contact(str(p["person"]))
	porch = []
	return "\n\n".join(parts)


func porch_in_reach() -> bool:
	var g := s()
	return not porch.is_empty() and not g.place.in_building() and not g.place.in_town() and g.place.park_pos().distance_to(g.door_front(Home.STATION)) <= w("porch_reach")


# --- kindness from the ranger ---------------------------------------------------------------

## C at a townsperson's door with something to give: left on the step,
## remembered. Returns the line, or "" if it can't be left here.
func leave_gift(place: String, item: String) -> String:
	var g := s()
	var who := g.town.residents(place)
	if who.is_empty():
		return ""
	var kind := str(content.row("items", item).get("kind", ""))
	if not (content.has("foods", item) or kind in ["forage", "keepsake"] or item == "bouquet"):
		return ""
	if not g.backpack.remove(item, 1):
		return ""
	var person: String = who[0]
	left_gifts[person] = item
	g.wellbeing.on_kindness()
	g.pastimes.moment("gift", {"friend": _first(person)})
	return content.text("pt_left_gift", {"item": content.item_name(item).to_lower(), "name": _first(person)})


# --- talking ------------------------------------------------------------------------------

## What someone says first, in A full life: a greeting by name on the day
## off or from a close friend. "" when nothing.
func greeting(person: String) -> String:
	var g := s()
	if not g.wellbeing.is_full() or not content.has("townsfolk", person):
		return ""
	if g.wellbeing.is_day_off() and _rng.randf() < w("greet_chance"):
		return g.wellbeing.pick("greet", "day_off")
	if g.town.hearts(person) >= tuning.integer("people.friend_hearts") and _rng.randf() < w("greet_close_chance"):
		return g.wellbeing.pick("greet", "close")
	return ""


## Lines added after what someone says: a missed plan, thanks for a gift on
## the step, the odd memory of the last ranger.
func on_talk(person: String) -> Array[String]:
	var g := s()
	var out: Array[String] = []
	if missed.has(person):
		var l := g.wellbeing.pick("missed", str(missed[person]))
		missed.erase(person)
		if l != "":
			out.append(l)
	if left_gifts.has(person):
		var l := g.wellbeing.pick("thanks", "any", {"item": content.item_name(str(left_gifts[person])).to_lower()})
		left_gifts.erase(person)
		if l != "":
			out.append(l)
	if g.town.marked(person, "last_ranger_bench") and not rare.has("lr_bench") and g.town.hearts(person) >= tuning.integer("people.bench_hearts") and int(g.pastimes.tries.get("sat_water", 0)) > 0:
		rare["lr_bench"] = g.clock.year
		out.append(g.wellbeing.pick("last_ranger", "bench"))
	return out


# --- invitations --------------------------------------------------------------------------

func _invite(d: int) -> String:
	var g := s()
	for inv: Dictionary in g.ledger.invites():
		if int(inv["day"]) == d:
			return ""
	var p := partner()
	var off := g.wellbeing.is_day_off()
	# The partner sometimes asks to share the day off.
	if p != "" and off and _rng.randf() < w("picnic_chance"):
		return _add_invite(p, "picnic", d)
	var fr := friends(tuning.integer("people.invite_hearts"))
	if fr.is_empty():
		return ""
	var chance := w("invite_chance")
	if g.clock.season == 3:
		chance *= w("winter_invites")
	if off:
		chance *= w("day_off_invites")
	# The first day off has something warm in it: someone asks the ranger along.
	if off and not sent.has("first_day_off"):
		sent["first_day_off"] = true
		chance = 1.0
	if _rng.randf() >= chance:
		return ""
	var person := _pick_weighted(fr)
	var kind := "walk"
	if content.has("people_kindness", person + "_invite"):
		kind = str(content.row("people_kindness", person + "_invite")["invite"])
	return _add_invite(person, kind, d)


## A friend asks the ranger along: booked in the ledger, from the kind's
## first minute.
func _add_invite(person: String, kind: String, d: int) -> String:
	s().ledger.book_invite(person, kind, d, int(invite_kind(kind)["from"]))
	return s().wellbeing.pick("invite", kind, {"name": _first(person)})


## The invitation that can be taken up here and now, or {}.
func invite_now() -> Dictionary:
	var g := s()
	var here := g.pastimes.places_here()
	for inv: Dictionary in g.ledger.invites():
		if int(inv["day"]) != g.clock.absolute_day():
			continue
		var k := invite_kind(TownLedger.invite_kind_of(inv))
		if g.clock.minute >= int(k["from"]) and g.clock.minute < int(k["to"]) and here.has(str(k["place"])):
			return inv
	return {}


## What a friend's invitation of this kind is: its scene, hours, length,
## meal and place (the friend_invites table; O1 moved it out of this file).
func invite_kind(kind: String) -> Dictionary:
	return content.row("friend_invites", kind)


func invite_label(inv: Dictionary) -> String:
	return content.text("pt_invite_" + TownLedger.invite_kind_of(inv), {"name": _first(str(inv["person"]))})


## The book club: on the day off, on the green, once the ranger knows a few
## readers' tastes.
func book_club_on() -> bool:
	var g := s()
	# Hester and Books: three book chats bring Hester's nudge.
	return g.wellbeing.is_day_off() and (g.pastimes.tastes_known.size() >= tuning.integer("people.book_club_readers") or g.quill.club_nudged)


## The friend to have over: the closest not seen today.
func friend_to_host() -> String:
	var g := s()
	var best := ""
	var hi := -1
	for p: String in friends():
		if (g.wellbeing.today["contacts"] as Dictionary).has(p):
			continue
		# Town Talk Spec: Pip visits only before dusk.
		if g.town.marked(p, "child") and Daylight.is_night(tuning, g.clock.season_name(), g.clock.minute):
			continue
		if g.town.hearts(p) > hi:
			hi = g.town.hearts(p)
			best = p
	return best


## A social or pet activity was spent: friendship, a meal, the moment, a
## line. Returns the line, or "".
func on_activity(id: String, a: Dictionary) -> String:
	var g := s()
	var mins := int(a["done"])
	match id:
		"invite":
			var inv: Dictionary = a.get("invite", {})
			if inv.is_empty():
				return ""
			var person := str(inv["person"])
			g.ledger.keep_invite(inv)
			g.wellbeing.on_contact(person)
			if g.life.dating.has(person):
				g.wellbeing.on_contact(person)
			var k := invite_kind(TownLedger.invite_kind_of(inv))
			if bool(k["meal"]):
				g.wellbeing.on_shared_meal(person)
				g.pastimes.moment("friend_meal", {"friend": _first(person)})
			else:
				g.pastimes.moment("talk", {"friend": _first(person)})
			return ""
		"book_club":
			var n := 0
			for p: String in g.pastimes.tastes_known:
				if n < 3:
					g.wellbeing.on_contact(p)
					n += 1
			g.pastimes.moment("book_club")
			return ""
		"have_friend_over":
			var p := str(a.get("friend", ""))
			if p == "":
				return ""
			g.wellbeing.on_contact(p)
			g.wellbeing.on_kindness()
			g.ledger.keep_visit(p, mins)
			g.pastimes.moment("talk", {"friend": _first(p)})
			return g.wellbeing.pick("host", "any", {"name": _first(p)})
		"pet_play", "pet_walk":
			if g.pet.kind != "" and _rng.randf() < w("pet_rare_chance") and int(rare.get("pet_rare", 0)) < 2:
				rare["pet_rare"] = int(rare.get("pet_rare", 0)) + 1
				return g.wellbeing.pick("pet_rare", "any", {"pet": pet_name()})
			return g.wellbeing.pick("pet", "after_play", {"pet": pet_name()}) if _rng.randf() < 0.5 else ""
		"write_home":
			replied = true
			g.pastimes.moment("wrote_home")
			return content.text("pt_wrote_home")
	return ""


# --- letters -----------------------------------------------------------------------------

func _letter_rows(from: String, kind: String) -> Array:
	return content.rows("ranger_letters").filter(func(r: Dictionary) -> bool: return str(r["from"]) == from and str(r["kind"]) == kind)


func _row_text(rows: Array, args: Dictionary = {}) -> String:
	if rows.is_empty():
		return ""
	return content.fill(str(rows[_rng.randi_range(0, rows.size() - 1)]["text"]).format(args))


## A letter to the station: in the Log's letters, and said on waking.
func _post(text: String, sign: String) -> void:
	var g := s()
	g.park.office.add_letter(text + "\n\n" + content.text(sign), false)


## Day one: the Chief's welcome.
func welcome() -> void:
	if sent.has("welcome"):
		return
	sent["welcome"] = true
	_post(_row_text(_letter_rows("chief", "welcome")), "chief_sign")
	s().park.add_morning_line(content.text("msg_letter"))


func _letters(d: int) -> Array[String]:
	var g := s()
	var out: Array[String] = []
	var key := "%d:%d" % [g.clock.year, g.clock.season]
	# The Chief's seasonal letter, on each season's first day.
	if g.clock.day == 1 and d > 0 and not sent.has("season:" + key):
		sent["season:" + key] = true
		var t := _row_text(_letter_rows("chief", "season_" + g.clock.season_name()))
		if g.wellbeing.is_full() and _days_off_last_season() >= tuning.integer("people.days_off_praise"):
			t += "\n\n" + _row_text(_letter_rows("chief", "days_off"))
		_post(t, "chief_sign")
		out.append(content.text("msg_letter"))
	if g.wellbeing.is_full():
		# A note of care, when the face has been low a while: at most once a
		# season, and with it an extra day off tomorrow.
		var low := 0
		for e: Array in g.wellbeing.mean_history.slice(maxi(0, g.wellbeing.mean_history.size() - 7)):
			if g.wellbeing.face_for(float(e[1])) == "low":
				low += 1
		if low >= tuning.integer("people.care_low_mornings") and not sent.has("care:" + key):
			sent["care:" + key] = true
			_post(_row_text(_letter_rows("chief", "care")) + "\n\n" + _row_text(_letter_rows("chief", "extra_off")), "chief_sign")
			g.wellbeing.set_extra_off(d + 1)
			out.append(content.text("msg_letter"))
		# Six good weeks in a row: noticed.
		if g.clock.weekday() == 0 and g.wellbeing.mean_history.size() > 0:
			if float(g.wellbeing.mean_history[-1][1]) >= w("good_week_mean"):
				good_weeks += 1
			else:
				good_weeks = 0
			if good_weeks >= 6:
				good_weeks = 0
				_post(_row_text(_letter_rows("chief", "good_weeks")), "chief_sign")
				out.append(content.text("msg_letter"))
	# A parcel from the Chief, about twice a year.
	if _rng.randf() < w("parcel_chance"):
		var rows := _letter_rows("chief", "parcel")
		var r: Dictionary = rows[_rng.randi_range(0, rows.size() - 1)]
		for it: String in r["items"]:
			(g.structures.chests[Home.STATION] as Inventory).add(it, 1)
		_post(content.fill(str(r["text"])), "chief_sign")
		out.append(content.text("msg_letter"))
	# From home: each season (its third day) and on the birthday.
	if g.clock.day == tuning.integer("people.family_day") and not sent.has("family:" + key):
		sent["family:" + key] = true
		_family_letter(_row_text(_letter_rows("family", "season"), {"news": _news()}))
		out.append(content.text("pt_letter_home"))
		if _rng.randf() < w("family_parcel_chance"):
			out.append(_family_parcel())
	if is_birthday() and not sent.has("birthday:%d" % g.clock.year):
		sent["birthday:%d" % g.clock.year] = true
		_family_letter(_row_text(_letter_rows("family", "birthday")))
		(g.structures.chests[Home.STATION] as Inventory).add("birthday_card", 1)
		out.append(content.text("pt_letter_home"))
		# Closer friends leave something small together.
		var fr := friends()
		if fr.size() >= 2:
			var names: Array[String] = []
			for p: String in fr.slice(0, 4):
				names.append(_first(p))
			porch.append({"person": "", "item": "berry_pie", "count": 1, "note": content.text("pt_birthday_note", {"names": ", ".join(names)})})
			out.append(content.text("pt_porch_gift"))
	return out


func _family_letter(text: String) -> void:
	var g := s()
	family_letters += 1
	replied = false
	g.park.office.add_letter(text + "\n\n" + content.text("family_sign"), false)
	(g.structures.chests[Home.STATION] as Inventory).add("letter_home", 1)


func _family_parcel() -> String:
	var g := s()
	var rows := _letter_rows("family", "parcel")
	var r: Dictionary = rows[_rng.randi_range(0, rows.size() - 1)]
	for it: String in r["items"]:
		(g.structures.chests[Home.STATION] as Inventory).add(it, 1)
		if it == "recipe_card_family":
			# More Food: the family's recipes come one letter at a time.
			for rid: String in ["pancakes", "chicken_noodle_soup", "potato_hash"]:
				if not g.crafting.recipes_known.has(rid) and g.content.has("recipes", rid):
					g.crafting.learn_recipe(rid)
					break
	return content.fill(str(r["text"]))


## Something real from the ranger's year, for a letter from home.
func _news() -> String:
	var g := s()
	var opts: Array[String] = []
	if not g.sites.sites_open.is_empty():
		opts.append("site")
	if not friends().is_empty():
		opts.append("friend")
	if not g.pastimes.hobbies.is_empty():
		opts.append("hobby")
	if not g.festivals.attended.is_empty():
		opts.append("festival")
	if g.pet.kind != "":
		opts.append("pet")
	opts.append("heron")
	var k := opts[_rng.randi_range(0, opts.size() - 1)]
	var hobby := ""
	for h: String in g.pastimes.hobbies:
		hobby = str(content.row("hobbies", h)["person"])
	var fest := ""
	for a: String in g.festivals.attended:
		fest = g.festivals.name_of(a.get_slice(":", 0))
	var args := {"friend": _first(friends()[0]) if not friends().is_empty() else "", "hobby": hobby, "festival": fest, "pet": pet_name()}
	return content.fill(str(content.row("ranger_letters", "family_news_" + k)["text"]).format(args))


## The ranger's birthday: day ten of their favourite season (summer if none).
func is_birthday() -> bool:
	var g := s()
	var fav := g.wellbeing.favorite_season if g.wellbeing.favorite_season >= 0 else 1
	return g.clock.season == fav and g.clock.day == tuning.integer("people.birthday_day")


func _days_off_last_season() -> int:
	return int(season_summary.get("days_off", 0))


# --- memories of what helped --------------------------------------------------------------

## When the face has come back up from tired or low, remember what came
## before: the activity spent most on, or a meal with a friend.
func _memories(d: int) -> void:
	var g := s()
	var wb := g.wellbeing
	var mh := wb.mean_history
	if mh.size() < 4:
		return
	var then := Wellbeing.FACES.find(wb.face_for(float(mh[-4][1])))
	var now := Wellbeing.FACES.find(wb.face)
	if then > Wellbeing.FACES.find("tired") or now - then < 2:
		return
	var totals := {}
	var friend := ""
	for day: Dictionary in wb.days.slice(maxi(0, wb.days.size() - 3)):
		for id: String in day["f"].get("pleasures", {}):
			totals[id] = int(totals.get(id, 0)) + int(day["f"]["pleasures"][id])
		if str(day["f"].get("friend_meal", "")) != "":
			friend = str(day["f"]["friend_meal"])
	var best := ""
	var hi := 0
	for id: String in totals:
		if int(totals[id]) > hi and content.has("wellbeing_activities", id):
			hi = int(totals[id])
			best = id
	var m := {}
	if friend != "":
		m = {"what": "friend", "friend": friend}
	elif best != "":
		m = {"what": best, "friend": ""}
	if m.is_empty():
		return
	memories.append(m)
	while memories.size() > 5:
		memories.pop_front()


## The check-in's memory line, when the ranger is tired or low and
## something helped before; "" otherwise.
func memory_line() -> String:
	var g := s()
	if memories.is_empty() or not g.wellbeing.face in ["tired", "low"]:
		return ""
	var m: Dictionary = memories[-1]
	var what := str(m["what"])
	if what == "invite" or what == "have_friend_over":
		what = "walk"
	return g.wellbeing.pick("memory", what, {"friend": _first(str(m["friend"])), "pet": pet_name()})


# --- the seasons and the year ---------------------------------------------------------------

func on_pastime(id: String, minutes: int) -> void:
	season_minutes[id] = int(season_minutes.get(id, 0)) + minutes


## A season's first morning: what helped most last season, and the aim's
## result, for the season page (A full life).
func _season_turn() -> void:
	var g := s()
	var best := ""
	var hi := 0
	for id: String in season_minutes:
		if int(season_minutes[id]) > hi:
			hi = int(season_minutes[id])
			best = id
	var days_off := int(g.wellbeing.days_off_taken)
	g.wellbeing.reset_days_off()
	var last_season := (g.clock.season + 3) % 4
	season_summary = {"best": best, "season": last_season, "days_off": days_off, "aim": str(season_aim.get("aim", "")),
		"aim_did": season_aim.has("aim") and int(season_minutes.get(str(season_aim["aim"]), 0)) >= tuning.integer("people.aim_minutes")}
	season_minutes = {}
	season_aim = {}
	season_due = g.wellbeing.is_full()


## The season page's lines, in the ranger's words.
func season_lines() -> Array[String]:
	var g := s()
	var out: Array[String] = []
	var sname := content.text("season_" + GameClock.SEASONS[int(season_summary.get("season", 0))]).to_lower()
	var best := str(season_summary.get("best", ""))
	if best != "" and content.has("text", "pt_phrase_" + best):
		var what := content.text("pt_phrase_" + best)
		var l := g.wellbeing.pick("season", "helped", {"what": what, "season": sname})
		if l != "":
			out.append(l)
	else:
		var l := g.wellbeing.pick("season", "quiet", {"season": sname})
		if l != "":
			out.append(l)
	var aim := str(season_summary.get("aim", ""))
	if aim != "":
		var l := g.wellbeing.pick("season", "aim_did" if bool(season_summary["aim_did"]) else "aim_not", {"aim": content.text("pt_aim_" + aim), "season": sname})
		if l != "":
			out.append(l)
	return out


## What could be done more of this season: activities in season, not social.
func aim_options() -> Array[String]:
	var g := s()
	var out: Array[String] = []
	for r: Dictionary in content.rows("wellbeing_activities"):
		var seasons: Array = r.get("seasons", [])
		if bool(r.get("social", false)) or str(r["id"]) in ["nap", "wash"]:
			continue
		if not seasons.is_empty() and not seasons.has(g.clock.season_name()):
			continue
		if str(r.get("needs", "")) in ["pet", "dog"] and g.pet.kind == "":
			continue
		out.append(str(r["id"]))
	return out.slice(0, 6)


## The journal page that is due to come up by itself: "season" first, then
## "year", then "weekly", or "" (O6b).
func page_due() -> String:
	if season_due:
		return "season"
	if year_page_due:
		return "year"
	return "weekly" if s().wellbeing.weekly_due else ""


## A journal page was closed: what was left on it is kept, and it is no
## longer due. `left`: {intent, quote, lines}.
func page_closed(kind: String, left: Dictionary) -> void:
	var g := s()
	match kind:
		"weekly":
			if str(left.get("quote", "")) != "":
				g.wellbeing.use_quote(str(left["quote"]))
			g.wellbeing.weekly_done(str(left.get("intent", "")))
		"season":
			if season_due:   # closed without choosing
				choose_aim("")
		"year":
			set_year_page_due(false)
		"evening":
			g.rest.finish_evening(left.get("lines", []))


func choose_aim(id: String) -> void:
	var g := s()
	season_aim = {} if id == "" else {"aim": id, "key": "%d:%d" % [g.clock.year, g.clock.season]}
	season_due = false


## The yearly review's new section (A full life): the Chief on the ranger's
## year, and a few moments from the journal.
func year_section() -> String:
	var g := s()
	if not g.wellbeing.is_full():
		return ""
	var parts: Array[String] = [content.text("wb_year_title").to_upper(), _row_text(_letter_rows("chief", "year_open"))]
	# The same words whenever the review is read again.
	var rng := RandomNumberGenerator.new()
	rng.seed = g.seed_value * 13 + g.clock.year
	var picks: Array = []
	for e: Dictionary in g.pastimes.entries:
		for l: Variant in e["lines"]:
			picks.append(str(l))
	if not picks.is_empty():
		var chosen: Array[String] = []
		for k in mini(3, picks.size()):
			chosen.append("\"" + str(picks[rng.randi_range(0, picks.size() - 1)]) + "\"")
		parts.append("\n".join(chosen))
	var weeks := g.clock.days_per_season() * 4 / 7
	var off := int(g.wellbeing.days_off_year)
	if off * 4 >= weeks * 3:
		parts.append(_row_text(_letter_rows("chief", "year_days_off_most")))
	elif off * 2 >= weeks:
		parts.append(_row_text(_letter_rows("chief", "year_days_off_some")))
	if friends().size() >= 2:
		parts.append(_row_text(_letter_rows("chief", "year_friends")))
	for h: String in g.pastimes.hobbies:
		parts.append(_row_text(_letter_rows("chief", "year_hobby"), {"hobby": h}))
		break
	var good := g.wellbeing.mean_history.is_empty() or float(g.wellbeing.mean_history[-1][1]) >= 0.0
	parts.append(_row_text(_letter_rows("chief", "year_close_good" if good else "year_close_plain")))
	return "\n\n".join(parts.filter(func(p: String) -> bool: return p != ""))


# --- rare moments -------------------------------------------------------------------------

func _rare_morning(d: int) -> Array[String]:
	var g := s()
	var out: Array[String] = []
	var y := g.clock.year
	var fav := g.wellbeing.favorite_season
	if fav == g.clock.season and int(rare.get("fav", 0)) != y:
		var ok := false
		match fav:
			3:
				ok = g.weather.today.has("snow")
			_:
				ok = g.weather.today.has("clear")
		if ok:
			rare["fav"] = y
			out.append(g.wellbeing.pick("rare", "fav_first_" + g.clock.season_name()))
	if g.clock.season == 3 and g.clock.day >= 21 and int(rare.get("good_year", 0)) != y:
		var tot := 0.0
		for e: Array in g.wellbeing.mean_history:
			tot += float(e[1])
		if not g.wellbeing.mean_history.is_empty() and tot / g.wellbeing.mean_history.size() >= w("good_year_mean"):
			rare["good_year"] = y
			out.append(g.wellbeing.pick("rare", "good_year"))
	var n := 0
	for e: Dictionary in g.pastimes.entries:
		n += (e["lines"] as Array).size()
	if n >= 100 and not rare.has("hundred"):
		rare["hundred"] = y
		out.append(g.wellbeing.pick("rare", "hundred_moments"))
	if g.wellbeing.extra_off == d - 1 and g.wellbeing.extra_off >= 0:
		out.append(g.wellbeing.pick("rare", "fresh_after_chief"))
	return out


## A rare drift line while sitting a while: once or twice a year.
func rare_drift(place: String) -> String:
	var g := s()
	var key := "drift:%d" % g.clock.year
	if int(rare.get(key, 0)) >= 2 or _rng.randf() >= w("rare_drift_chance"):
		return ""
	rare[key] = int(rare.get(key, 0)) + 1
	var night := Daylight.is_night(tuning, g.clock.season_name(), g.clock.minute)
	return g.wellbeing.pick("rare", "sit_night" if night else "sit_water")


# --- the pet, staff ---------------------------------------------------------------------------

## Coming home to the station: the pet meets the ranger at the door, once a
## day after a while away (A full life).
func on_location(loc: String) -> String:
	var g := s()
	var now := g.clock.absolute_day() * 1440 + g.clock.minute
	if loc != Home.STATION:
		if away_since < 0:
			away_since = now
		return ""
	var away := now - away_since
	away_since = -1
	if not g.wellbeing.is_full() or g.pet.kind == "" or greeted_day == g.clock.absolute_day() or away < 120:
		return ""
	greeted_day = g.clock.absolute_day()
	return g.wellbeing.pick("pet", "greet", {"pet": pet_name()})


## Late in a hard day, a staff member sends the ranger home (A full life).
func staff_line() -> String:
	var g := s()
	if not g.wellbeing.is_full() or g.park.office.staff.is_empty() or staff_day == g.clock.absolute_day():
		return ""
	if not g.wellbeing.face in ["tired", "low"] or g.place.in_building() or g.place.in_town():
		return ""
	staff_day = g.clock.absolute_day()
	var st: Dictionary = g.park.office.staff[0]
	var who := str(content.row("staff_people", str(st["person"])).get("name", "")) if content.has("staff_people", str(st["person"])) else ""
	return g.wellbeing.pick("staff", "tired", {"name": who.get_slice(" ", 0) if who != "" else content.text("wb_staff")})


# --- saving --------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"porch": porch.duplicate(true), "given": given.duplicate(), "left": left_gifts.duplicate(),
		"missed": missed.duplicate(), "sent": sent.keys(), "family_letters": family_letters, "replied": replied, "memories": memories.duplicate(true),
		"aim": season_aim.duplicate(), "season_minutes": season_minutes.duplicate(), "summary": season_summary.duplicate(), "season_due": season_due,
		"year_page_due": year_page_due, "rare": rare.duplicate(), "good_weeks": good_weeks}


func from_dict(d: Dictionary) -> void:
	new_game()
	for e: Dictionary in d["porch"]:
		porch.append({"person": str(e["person"]), "item": str(e["item"]), "count": int(e["count"]), "note": str(e["note"])})
	for k: String in d["given"]:
		given[k] = int(d["given"][k])
	for k: String in d["left"]:
		left_gifts[k] = str(d["left"][k])
	for k: String in d["missed"]:
		missed[k] = str(d["missed"][k])
	for k: Variant in d["sent"]:
		sent[str(k)] = true
	family_letters = int(d["family_letters"])
	replied = bool(d["replied"])
	for e: Dictionary in d["memories"]:
		memories.append({"what": str(e["what"]), "friend": str(e["friend"])})
	season_aim = (d["aim"] as Dictionary).duplicate()
	for k: String in d["season_minutes"]:
		season_minutes[k] = int(d["season_minutes"][k])
	season_summary = (d["summary"] as Dictionary).duplicate()
	season_due = bool(d["season_due"])
	year_page_due = bool(d["year_page_due"])
	for k: String in d["rare"]:
		rare[k] = int(d["rare"][k])
	good_weeks = int(d["good_weeks"])


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## A rare line has been said (its year or count).
func mark_rare(key: String, value: int) -> void:
	rare[key] = value


## The year's page is due in the journal (or has been shown).
func set_year_page_due(due: bool) -> void:
	year_page_due = due
