class_name Pastimes
extends RefCounted
## Phase 7b, the pleasures (docs/Phase 7 Spec.md, stage two):
## - passing time: a quiet activity chosen where it suits (T), how long (a
##   little while, an hour, or until a set time), then a still vignette
##   while the clock runs on; stop at any moment, or skip to the end;
## - the ranger's own books, read a chapter an hour; lending them to
##   townsfolk, whose tastes slip out in talk; skill books help once;
##   cookbooks teach a recipe; the little free library box at a campground;
## - hobbies, found by trying and noticed by the journal;
## - the evening journal: three small moments from the day, before bed;
## - recipes learned from townsfolk, and cooking that takes a little time.
## Everything here is a pleasure: in Just the job it's an optional comfort,
## and only A full life's threads notice it (Wellbeing).

signal started
signal finished(line: String)
signal drifted(line: String)     # a line that drifts by meanwhile

const PLACES: Array[String] = ["home", "shelter", "porch", "water", "view", "meadow", "outdoors", "town", "garden", "camp", "ice", "bath", "gate_fire"]
const WATER: Array[String] = ["lake", "shallows", "deep_water", "ice"]
const JOURNAL_GROUPS := {
	"nature": ["water", "view", "meadow", "birds", "stars", "rain", "snow", "swim", "skate", "garden"],
	"people": ["friend_meal", "talk", "gift", "lent", "festival", "gift_received", "book_club"],
	"work": ["job", "mapped", "site_opened"],
	"small": ["book_done", "wash", "meal_made", "hobby", "wrote_home", "mb_late", "mb_meal"],
}

var _s: WeakRef
var tuning: Tuning
var content: ContentDB
var _rng := RandomNumberGenerator.new()

var active: Dictionary = {}         # the activity under way: {id, place, left, done, vignette, touch, drift, since, book}
var chapters: Dictionary = {}       # book id -> chapters read (halves count)
var finished_books: Dictionary = {} # book id -> absolute day finished
var lent: Array = []                # {person, book, back}
var verdicts: Dictionary = {}       # person -> [book id, loved]: said when next talked to
var tastes_known: Dictionary = {}   # person -> true
var library_stock: Array = []       # book ids waiting in the little free library
var library_week: int = -1
var tries: Dictionary = {}          # hobby -> times tried
var hobbies: Dictionary = {}        # hobby -> absolute day the journal noticed it
var practised: Dictionary = {}      # hobby -> absolute day last practised
var moments: Array = []             # today's small moments: {cat, args}
var entries: Array = []             # the journal: {day, lines}
var written_day: int = -1
var taught: Dictionary = {}         # person -> true: their recipe is learned
var _wait: float = 0.0           # seconds of play since the last step
var _offer: Array = []              # tonight's offered lines, kept while the page is open
var prefer_book: String = ""        # the book picked up to read (C with it in hand)
var intro_told: bool = false        # the T tip has been shown (tracker #83)


func _init(session: GameSession) -> void:
	_s = weakref(session)
	tuning = session.tuning
	content = session.content


func s() -> GameSession:
	return _s.get_ref()


## The "book_done" condition head (D3): a book the ranger has finished.
func register_conditions(c: Conditions) -> void:
	c.register("book_done", "pastimes", func(a: String) -> bool: return finished_books.has(a))


func w(key: String) -> float:
	return tuning.num("pastimes." + key)


func new_game() -> void:
	active = {}
	intro_told = false
	prefer_book = ""
	chapters = {}
	finished_books = {}
	lent = []
	verdicts = {}
	tastes_known = {}
	library_stock = []
	library_week = -1
	tries = {}
	hobbies = {}
	practised = {}
	moments = []
	entries = []
	written_day = -1
	taught = {}
	_offer = []
	_rng.seed = s().seed_value + 77


# --- where the ranger is -----------------------------------------------------------------

## The kinds of place here, for quiet activities.
func places_here() -> Array[String]:
	var g := s()
	var out: Array[String] = []
	if g.place.in_town():
		if not g.place.in_town_room():
			out.append("town")
		elif g.place.town_room() == MooseBeaver.PLACE:
			out.append(MooseBeaver.PLACE)
		return out
	if g.place.in_building():
		if g.place.building() == Home.STATION:
			out.append("home")
		elif bool(content.row("structures", g.place.building()).get("has_bed", false)):
			out.append("shelter")
		return out
	var p := g.place.park_pos()
	var t := g.place.park_tile()
	out.append("outdoors")
	if p.distance_to(g.door_front(Home.STATION)) <= w("porch_tiles"):
		out.append("porch")
	if g.garden.in_plot(t) or _near_plot(t):
		out.append("garden")
	if g.ground_here() == "ice":
		out.append("ice")
	var r := int(w("water_tiles"))
	var wet := false
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if WATER.has(g.world.ground_at(t + Vector2i(dx, dy))):
				wet = true
	if wet:
		out.append("water")
	if g.on_outlook():
		out.append("view")
	if g.ground_here() in ["grass", "tall_grass"] and g.region_banner.region_at(p) == "lantern_meadows":
		out.append("meadow")
	if g.camping.near_warm_camp() or g.camping.near_lit_fire():
		out.append("camp")
	if g.gate_camp != null and g.gate_camp.can_sit(p):
		out.append("gate_fire")
	for pad: String in g.park.built_pads("bathroom"):
		if p.distance_to(g.park.pad_center(pad)) <= w("bath_tiles"):
			out.append("bath")
	return out


func _near_plot(t: Vector2i) -> bool:
	var g := s()
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if g.garden.in_plot(t + d):
			return true
	return false


func row(id: String) -> Dictionary:
	return content.row("wellbeing_activities", id)


## The book the ranger would read now: one already started first.
func book_to_read() -> String:
	var g := s()
	if prefer_book != "" and not finished_books.has(prefer_book) and g.crafting.have(str(book_row(prefer_book)["item"])) > 0:
		return prefer_book
	var best := ""
	for r: Dictionary in content.rows("ranger_books"):
		var id := str(r["id"])
		if finished_books.has(id) or g.crafting.have(str(r["item"])) <= 0:
			continue
		if chapters.has(id):
			return id
		if best == "":
			best = id
	return best


## Why an activity can't be done here and now, or "".
func problem(id: String) -> String:
	var g := s()
	var r := row(id)
	var here := places_here()
	var place := _place_for(r, here)
	if place == "":
		return "pt_why_place"
	# Phase 7c: the people's activities.
	match id:
		"invite":
			if g.people.invite_now().is_empty():
				return "pt_why_place"
		"book_club":
			if not g.people.book_club_on():
				return "pt_why_place"
		"have_friend_over":
			if g.people.friend_to_host() == "":
				return "pt_why_friend"
	var seasons: Array = r.get("seasons", [])
	if not seasons.is_empty() and not seasons.has(g.clock.season_name()):
		return "pt_why_season"
	var m := g.clock.minute
	if m < int(r.get("from", 0)) or m >= int(r.get("to", 99999)):
		return "pt_why_time"
	var night := Daylight.is_night(tuning, g.clock.season_name(), m)
	if bool(r.get("night", false)) and not night:
		return "pt_why_night"
	var sky := g.current_weather()
	if bool(r.get("clear_sky", false)) and sky != "clear":
		return "pt_why_sky"
	if bool(r.get("warm_weather", false)) and sky in ["rain", "storm", "fog", "snow", "blizzard"]:
		return "pt_why_weather"
	match str(r.get("needs", "")):
		"book":
			if book_to_read() == "":
				return "pt_why_book"
		"pet":
			if g.pet.kind == "":
				return "pt_why_pet"
		"dog":
			if g.pet.kind != "dog":
				return "pt_why_dog"
		"":
			pass
		var item:
			if not g.backpack.has(item):
				return "pt_why_" + item
	if id == "sit_while" and place == "home" and g.clock.season != 3:
		return "pt_why_place"
	return ""


func _place_for(r: Dictionary, here: Array[String]) -> String:
	for p: String in r["places"]:
		if here.has(p):
			return p
	return ""


## The quiet activities, for the list: those that can be done now first.
func options() -> Array:
	var out := []
	var later := []
	for r: Dictionary in content.rows("wellbeing_activities"):
		var id := str(r["id"])
		var why := problem(id)
		var label := content.text("pt_" + id)
		if id == "read" and why == "":
			var b := book_to_read()
			label = content.text("pt_read_book", {"book": content.row("ranger_books", b)["title"]})
		elif id == "invite" and why == "":
			label = s().people.invite_label(s().people.invite_now())
		elif id == "have_friend_over":
			label = content.text("pt_have_friend_over", {"name": s().people._first(s().people.friend_to_host())}) if why == "" else content.text("pt_have_friend_over", {"name": content.text("pt_a_friend")})
		elif id in ["pet_play", "pet_walk"]:
			label = content.text("pt_" + id, {"pet": s().people.pet_name() if s().pet.kind != "" else content.text("pt_the_pet")})
		if why == "":
			out.append({"id": id, "label": label})
		elif why != "pt_why_place":
			later.append({"id": id, "label": label + "  (" + content.text(why) + ")", "enabled": false})
	return out + later


## How long: a little while, an hour, or until the next set time.
func length_options() -> Array:
	var g := s()
	var out := [{"id": "30", "label": content.text("pt_len_little")}, {"id": "60", "label": content.text("pt_len_hour")}]
	var m := g.clock.minute
	for stop: Array in [[720, "pt_until_lunch"], [1020, "pt_until_supper"], [1260, "pt_until_evening"]]:
		if int(stop[0]) - m >= 90:
			out.append({"id": "until:%d" % int(stop[0]), "label": content.text(str(stop[1]))})
			break
	return out


func minutes_for(choice: String) -> int:
	if choice.begins_with("until:"):
		return maxi(10, int(choice.substr(6)) - s().clock.minute)
	return int(choice)


# --- passing time -----------------------------------------------------------------------

## Starts an activity for some minutes. False if it can't be done here.
func begin(id: String, minutes: int) -> bool:
	var g := s()
	if not active.is_empty() or not content.has("wellbeing_activities", id) or problem(id) != "":
		return false
	var r := row(id)
	var place := _place_for(r, places_here())
	var vigs: Dictionary = r["vignettes"]
	var vig := str(vigs.get(place, vigs.get("any", "porch")))
	var night := Daylight.is_night(tuning, g.clock.season_name(), g.clock.minute)
	if id == "read" and night and not g.place.in_building() and place != "town":
		vig = "campfire"
	var extra := {}
	# Phase 7c: whose invitation, which friend, the cat's own pictures, the
	# slow morning on the porch.
	if id == "invite":
		var inv := g.people.invite_now()
		extra["invite"] = inv
		vig = str(g.people.invite_kind(TownLedger.invite_kind_of(inv))["vignette"])
		minutes = int(g.people.invite_kind(TownLedger.invite_kind_of(inv))["minutes"])
	elif id == "have_friend_over":
		extra["friend"] = g.people.friend_to_host()
	if g.pet.kind == "cat":
		vig = {"pet_play": "cat_play", "read_stove": "cat_lap", "slow_morning": "slow_morning_cat"}.get(vig, vig)
	if id == "sit_while" and g.wellbeing.is_slow_day() and place in ["porch", "home"]:
		vig = "slow_morning_cat" if g.pet.kind == "cat" else "slow_morning"
	var drift := str(r.get("drift", ""))
	if drift == "":
		drift = str((r.get("drift_by_place", {}) as Dictionary).get(place, "meadow"))
	var touches: Dictionary = r.get("touch", {})
	active = {"id": id, "place": place, "left": maxi(10, minutes), "done": 0, "vignette": "vig_" + vig,
		"touch": str(touches.get(vig, {"cat_lap": "fire", "cat_play": "tail", "slow_morning": "steam", "slow_morning_cat": "steam"}.get(vig, ""))), "drift": drift, "since": 0, "book": book_to_read() if id == "read" else "", "day": g.clock.absolute_day()}
	active.merge(extra)
	_wait = 0.0
	started.emit()
	return true


## 0.10.31 (tracker #140, Art Request 41): a meal or a drink taken in at
## the Percolator, Casa Luna or Moose & Beaver plays as a vignette for as long
## as an hour's shower ("eat_out", minutes from tuning). Which picture: by
## the place, the hour and the weather.
func begin_meal(place: String) -> bool:
	var g := s()
	if not active.is_empty() or not EAT_OUT.has(place):
		return false
	var vig := meal_picture(place)
	var drift := "eat_" + place
	active = {"id": "eat_out", "place": "town", "left": maxi(10, int(w("eat_out_minutes"))), "done": 0, "vignette": "vig_" + vig,
		"touch": str(EAT_TOUCH.get(vig, "steam")), "drift": drift, "since": 0, "book": "", "day": g.clock.absolute_day(), "eatery": place}
	_wait = 0.0
	started.emit()
	return true


const EAT_OUT := ["percolator", "casa_luna", "moose_beaver"]
const EAT_TOUCH := {"eat_percolator_morning": "steam", "eat_percolator_cold": "window_snow", "eat_takeaway_bench": "leaves",
	"eat_casa_luna_lunch": "steam", "eat_casa_luna_supper": "lamp", "eat_mb_lunch": "steam", "mb_booth_night": "window_snow"}


## The picture for a meal taken in here now.
func meal_picture(place: String) -> String:
	var g := s()
	var m := g.clock.minute
	var night := Daylight.is_night(tuning, g.clock.season_name(), m)
	match place:
		"percolator":
			var cold := g.clock.season_name() == "winter" or g.current_weather() in ["rain", "storm", "snow", "blizzard", "sleet"]
			if cold:
				return "eat_percolator_cold"
			# A fine afternoon: out on the bench with it, across from the green.
			if m >= 12 * 60 and not night:
				return "eat_takeaway_bench"
			return "eat_percolator_morning"
		"casa_luna":
			return "eat_casa_luna_lunch" if m < 16 * 60 else "eat_casa_luna_supper"
		"moose_beaver":
			return "mb_booth_night" if night else "eat_mb_lunch"
	return "eat_percolator_morning"


func is_active() -> bool:
	return not active.is_empty()


## Real seconds go by while a pastime is under way: its steps come at the
## pace in tuning (O6b: the pace is here, the vignette only draws it).
func run(delta: float) -> void:
	if active.is_empty():
		return
	_wait += delta
	var per := tuning.num("pastimes.seconds_per_step")
	while _wait >= per and is_active():
		_wait -= per
		var line := tick()
		if line != "":
			drifted.emit(line)


## One step of passing time (ten minutes). Returns a drift line now and
## then, or "". The activity ends itself when its time is up, the day ends
## or the ranger collapses.
func tick() -> String:
	_warned = ""
	var line := _tick()
	return _warned if _warned != "" else line


var _warned: String = ""   # said during the step, and shown over any other line


## A warning given while time passes: it shows on the picture, which covers
## the message plate (Polish Pass).
func warn(line: String) -> void:
	_warned = line


func _tick() -> String:
	if active.is_empty():
		return ""
	var g := s()
	var step := g.clock.step_minutes()
	g.pass_minutes(step)
	active["done"] = int(active["done"]) + step
	active["left"] = int(active["left"]) - step
	active["since"] = int(active["since"]) + step
	var line := ""
	if int(active["since"]) >= int(w("drift_every")):
		active["since"] = 0
		if str(active["id"]) == "sit_while":
			line = g.people.rare_drift(str(active["place"]))
		elif str(active["id"]) == "sit_gate_fire":
			# Gate Campground: the campers' stories, tunes and chat; and
			# (More Food) one evening in four, a plate.
			line = g.food.camper_plate()
			if line == "":
				line = g.gate_camp.fire_line()
		if line == "" and _rng.randf() < w("drift_chance"):
			line = g.wellbeing.pick("drift", str(active["drift"]), {"pet": g.people.pet_name()})
	# Time's up, the day is over, or the ranger collapsed into tomorrow.
	# At the gate's fire, quiet hours end the evening.
	var gate_done: bool = str(active["id"]) == "sit_gate_fire" and g.gate_camp.quiet()
	if int(active["left"]) <= 0 or g.clock.is_day_over() or g.clock.absolute_day() != int(active["day"]) or gate_done:
		end(false)
	return line


func done_now() -> bool:
	return active.is_empty()


## Ends the activity. skip: the rest of its time passes at once. Returns
## the line to say, or "".
func end(skip: bool) -> String:
	if active.is_empty():
		return ""
	var g := s()
	if skip and int(active["left"]) > 0:
		var before := g.clock.absolute_day()
		g.pass_minutes(int(active["left"]))
		if g.clock.absolute_day() == before:
			active["done"] = int(active["done"]) + int(active["left"])
	var a := active
	active = {}
	var line := _credit(a)
	finished.emit(line)
	return line


## What the time spent did: the threads, the hobby, the book's chapters, a
## moment for the journal, and a line now and then.
func _credit(a: Dictionary) -> String:
	var g := s()
	var id := str(a["id"])
	var mins := int(a["done"])
	if mins <= 0:
		return ""
	var r := row(id)
	g.people.on_pastime(id, mins)
	if id == "sit_gate_fire":
		g.wellbeing.on_contact("gate_campers")
	if id == "sit_while" and str(a["place"]) == "water":
		tries["sat_water"] = int(tries.get("sat_water", 0)) + 1
	g.wellbeing.on_pastime(id, mins, bool(r.get("nature", false)) or str(a["place"]) in ["water", "view", "meadow", "outdoors", "camp", "ice", "porch"], bool(r.get("exercise", false)))
	var said: Array[String] = []
	if r.has("hobby"):
		var h := try_hobby(str(r["hobby"]))
		if h != "":
			said.append(h)
	if id == "nap":
		g.needs.add_energy(w("nap_energy") * minf(1.0, mins / 30.0))
	if id == "read" and str(a["book"]) != "":
		var bid := str(a["book"])
		var b := read_chapters(bid, mins / 60.0)
		if b != "":
			said.append(b)
		else:
			said.append(content.text("pt_read_so_far", {"book": str(book_row(bid)["title"]), "where": reading_where(bid)}))
	var cat: String = {"sit_while": str(a["place"]), "swim": "swim", "skate": "skate", "wash": "wash", "stargaze": "stars", "garden_time": "garden", "sit_quietly": str(a["place"])}.get(id, "")
	if cat in JOURNAL_GROUPS["nature"] or cat in JOURNAL_GROUPS["small"]:
		moment(str(cat))
	var pl := g.people.on_activity(id, a)
	if pl != "":
		said.append(pl)
	if said.is_empty() and _rng.randf() < w("after_chance"):
		var l := g.wellbeing.pick("after", id)
		if l != "":
			said.append(l)
	return " ".join(said)


# --- books --------------------------------------------------------------------------------

## How far into a book, in words (no numbers): "just started", "about a
## third of the way", "halfway", "nearly at the end".
func reading_where(id: String) -> String:
	var r := book_row(id)
	var f := float(chapters.get(id, 0.0)) / maxf(1.0, float(r["chapters"]))
	if f <= 0.0:
		return content.text("pt_where_0")
	if f < 0.3:
		return content.text("pt_where_1")
	if f < 0.45:
		return content.text("pt_where_2")
	if f < 0.6:
		return content.text("pt_where_3")
	if f < 0.85:
		return content.text("pt_where_4")
	return content.text("pt_where_5")


## A book's share read, 0 to 1, for the reading screen's bookmark.
func reading_share(id: String) -> float:
	return clampf(float(chapters.get(id, 0.0)) / maxf(1.0, float(book_row(id)["chapters"])), 0.0, 1.0)


func book_row(id: String) -> Dictionary:
	return content.row("ranger_books", id)


func book_of_item(item: String) -> String:
	for r: Dictionary in content.rows("ranger_books"):
		if str(r["item"]) == item:
			return str(r["id"])
	return ""


## Reads on in a book. Returns the line for finishing it, or "".
func read_chapters(id: String, n: float) -> String:
	var g := s()
	var r := book_row(id)
	var total := float(r["chapters"])
	var was := float(chapters.get(id, 0.0))
	var now := minf(total, was + snappedf(n, 0.5))
	chapters[id] = now
	if now < total or finished_books.has(id):
		return ""
	finished_books[id] = g.clock.absolute_day()
	moment("book_done", {"book": str(r["title"])})
	var out: Array[String] = [str(r["reflection"])]
	if r.has("skill"):
		g.skills.add_xp(str(r["skill"]), tuning.integer("pastimes.skill_book_xp"))
		out.append(content.text("pt_book_skill", {"skill": content.text(str(content.row("skills", str(r["skill"]))["name"]))}))
	if r.has("teaches") and g.crafting.learn_recipe(str(r["teaches"])):
		out.append(content.text("book_teaches", {"name": content.text(str(content.row("recipes", str(r["teaches"]))["name"]))}))
	return " ".join(out)


## Lends a book to someone in town. Returns what's said.
func lend(person: String, item: String) -> String:
	var g := s()
	var id := book_of_item(item)
	if id == "" or not g.backpack.remove(item, 1):
		return ""
	var days := tuning.integer("pastimes.lend_days_min") + _rng.randi_range(0, tuning.integer("pastimes.lend_days_extra"))
	lent.append({"person": person, "book": id, "back": g.clock.absolute_day() + days})
	g.wellbeing.on_contact(person)
	moment("lent", {"book": str(book_row(id)["title"]), "friend": g.shops.first_name(person)})
	return content.text("pt_lent", {"name": g.shops.first_name(person), "book": str(book_row(id)["title"])})


func loves(person: String, book: String) -> bool:
	if not content.has("reader_tastes", person):
		return false
	return (content.row("reader_tastes", person)["loves"] as Array).has(str(book_row(book)["genre"]))


## Each morning: lent books come back to the station, with a note.
func morning() -> Array[String]:
	var g := s()
	var out: Array[String] = []
	var keep: Array = []
	for e: Dictionary in lent:
		if int(e["back"]) > g.clock.absolute_day():
			keep.append(e)
			continue
		var person := str(e["person"])
		var loved := loves(person, str(e["book"]))
		(g.structures.chests[Home.STATION] as Inventory).add(str(book_row(str(e["book"]))["item"]), 1)
		verdicts[person] = [str(e["book"]), loved]
		out.append(content.text("pt_book_back", {"name": g.shops.first_name(person), "book": str(book_row(str(e["book"]))["title"])}))
	lent = keep
	_stock_library()
	return out


## Talking to someone: their verdict on a lent book, a taste let slip, or
## the recipe they'd teach. Returns lines to add to what they say.
func on_talk(person: String) -> Array[String]:
	var g := s()
	var out: Array[String] = []
	if not content.has("townsfolk", person):
		return out
	if verdicts.has(person):
		var v: Array = verdicts[person]
		verdicts.erase(person)
		var l := g.wellbeing.pick("book", "loved" if bool(v[1]) else "liked", {"name": g.shops.first_name(person), "book": str(book_row(str(v[0]))["title"])})
		if l != "":
			out.append(l)
	if not tastes_known.has(person) and content.has("reader_tastes", person) and g.town.hearts(person) >= 1 and _rng.randf() < w("taste_chance"):
		tastes_known[person] = true
		var tr := content.row("reader_tastes", person)
		out.append("\"" + str(tr["line"]) + "\"")
		var words: Array[String] = []
		for gnr: String in tr["loves"]:
			words.append(content.text("wb_genre_" + gnr))
		g.park.office.add_note(content.text("pt_taste_note", {"name": g.shops.first_name(person), "kinds": " and ".join(words)}), "heart")
	# One recipe a talk, each at its own hearts (More Food: Wren's baked
	# apples come later than her cinnamon rolls).
	for r: Dictionary in content.rows("recipes"):
		if str(r.get("teacher", "")) != person or str(r["learned"]) != "person" or g.crafting.recipes_known.has(str(r["id"])):
			continue
		if g.town.hearts(person) < int(r.get("hearts", tuning.integer("pastimes.teach_hearts"))):
			continue
		taught[person] = true
		if g.crafting.learn_recipe(str(r["id"])):
			var key := "wb_teach_" + str(r["id"])
			out.append(content.text(key if content.has("text", key) else "wb_teach_" + person))
		break
	return out


## The little free library: a book turns up now and then while visitors
## come; X takes one, leaving a finished book of the ranger's in its place.
func _stock_library() -> void:
	var g := s()
	var wk := g.clock.absolute_day() / 7
	if wk == library_week or _library_boxes().is_empty():
		return
	library_week = wk
	if library_stock.size() >= 3:
		return
	var pool: Array = []
	for r: Dictionary in content.rows("ranger_books"):
		var id := str(r["id"])
		if not library_stock.has(id) and not g.backpack.has(str(r["item"])) and not finished_books.has(id):
			pool.append(id)
	if not pool.is_empty():
		library_stock.append(pool[_rng.randi_range(0, pool.size() - 1)])
		g.park.add_morning_line(g.wellbeing.pick("book", "library_new"))


func _library_boxes() -> Array:
	var out := []
	for t: Vector2i in s().park.things:
		if str(s().park.things[t]["id"]) == "free_library":
			out.append(t)
	return out


func use_library() -> String:
	var g := s()
	var left := ""
	for id: String in finished_books:
		var item := str(book_row(id)["item"])
		if g.backpack.has(item):
			g.backpack.remove(item, 1)
			left = str(book_row(id)["title"])
			break
	if library_stock.is_empty():
		return content.text("pt_library_left", {"book": left}) if left != "" else content.text("pt_library_empty")
	var id: String = library_stock.pop_front()
	g.backpack.add(str(book_row(id)["item"]), 1)
	var took := str(book_row(id)["title"])
	# Phase 7c: the first book from the box has someone's name inside (once).
	var touch := ""
	if not g.people.rare.has("lr_book"):
		g.people.mark_rare("lr_book", g.clock.year)
		touch = " " + g.wellbeing.pick("last_ranger", "book")
	if left != "":
		return content.text("pt_library_swap", {"left": left, "took": took}) + touch
	return content.text("pt_library_took", {"book": took}) + touch


# --- hobbies --------------------------------------------------------------------------------

## A try at a hobby. Returns the journal's line when it's first noticed, or
## a line as it deepens now and then; "" otherwise.
func try_hobby(h: String) -> String:
	var g := s()
	if not content.has("hobbies", h):
		return ""
	tries[h] = int(tries.get(h, 0)) + 1
	practised[h] = g.clock.absolute_day()
	if not hobbies.has(h):
		if int(tries[h]) >= tuning.integer("pastimes.hobby_tries"):
			hobbies[h] = g.clock.absolute_day()
			moment("hobby", {"hobby_person": str(content.row("hobbies", h)["person"])})
			return g.wellbeing.pick("hobby_notice", h)
		return ""
	if int(tries[h]) % tuning.integer("pastimes.hobby_deepen_every") == 0:
		return g.wellbeing.pick("hobby_deepen", h)
	return ""


## Something seen and put in the field guide: a moment for the journal; a
## photo is a try at photography.
func on_seen(id: String, level: String) -> void:
	var g := s()
	var r: Dictionary = g.wildlife.row(id)
	if r.is_empty():
		return
	# A view, or more than one of something, doesn't read as "Saw a ...".
	if str(r["kind"]) != "place" and bool(r.get("journal", true)):
		moment("birds", {"creature": content.text(str(r["name"])).to_lower()})
	if level == "photo":
		var h := try_hobby("photography")
		if h != "":
			g.tell.call_deferred(h)


## Hobbies kept up lately (practised in the last week).
func kept_up() -> int:
	var n := 0
	for h: String in hobbies:
		if s().clock.absolute_day() - int(practised.get(h, -99)) <= 7:
			n += 1
	return n


# --- the evening journal ---------------------------------------------------------------

## A small moment today, for the evening journal.
func moment(cat: String, args: Dictionary = {}) -> void:
	for m: Dictionary in moments:
		if str(m["cat"]) == cat and m["args"] == args:
			return
	moments.append({"cat": cat, "args": args})


## Up to three lines for tonight, from different parts of the day. The same
## while the page is open. No line comes back within a season (#184): a moment
## with nothing new to say gives way to the next, and the page may be shorter.
func evening_lines() -> Array:
	if not _offer.is_empty():
		return _offer
	var g := s()
	for wid: String in g.weather.today.slice(0, g.weather.block_index(g.clock.minute) + 1):
		if wid in ["rain", "storm"]:
			moment("rain")
		elif wid in ["snow", "blizzard"]:
			moment("snow")
	var out: Array = []
	var missed := _missed_meals_line()
	if missed != "":
		out.append(missed)
	for m: Dictionary in _moments_in_order():
		if out.size() >= tuning.integer("pastimes.journal_lines"):
			break
		var l := g.wellbeing.pick("journal", str(m["cat"]), m["args"])
		if l != "":
			out.append(l)
	if out.is_empty():
		out.append(_quiet_line())
	_offer = out
	return out


## Today's moments, best first: one from each part of the day, then the rest.
func _moments_in_order() -> Array:
	var by_group := {}
	for m: Dictionary in moments:
		for grp: String in JOURNAL_GROUPS:
			if (JOURNAL_GROUPS[grp] as Array).has(str(m["cat"])):
				if not by_group.has(grp):
					by_group[grp] = []
				by_group[grp].append(m)
	var out: Array = []
	for grp: String in ["people", "nature", "small", "work"]:
		if by_group.has(grp):
			out.append(by_group[grp].pop_back())
	for grp: String in ["nature", "people", "small", "work"]:
		while by_group.has(grp) and not (by_group[grp] as Array).is_empty():
			out.append(by_group[grp].pop_back())
	return out


## 0.10.6: a day without proper meals is noticed first, gently (A full life;
## the voice guide's "Didn't stop for lunch today").
func _missed_meals_line() -> String:
	var g := s()
	var meals: Dictionary = g.wellbeing.today["meals"]
	if not g.wellbeing.is_full() or meals.size() > 1 or meals.has("lunch"):
		return ""
	return g.wellbeing.pick("journal", "meals_none" if meals.is_empty() else "meals_missed")


## A day with nothing new to say about it: a line about the season, or about
## a quiet day. Never empty (#100): when every one was read lately, the one
## read longest ago comes back.
func _quiet_line() -> String:
	var g := s()
	for slot: String in [g.clock.season_name(), "hard"]:
		var l := g.wellbeing.pick("journal", slot)
		if l != "":
			return l
	return g.wellbeing.pick("journal", "hard", {}, true)


## Writes the chosen lines (one or more); none writes nothing.
func write(lines: Array) -> void:
	var g := s()
	_offer = []
	if lines.is_empty():
		return
	entries.append({"day": g.clock.absolute_day(), "lines": lines.duplicate()})
	written_day = g.clock.absolute_day()
	g.wellbeing.mark_journal_written()


## The evening page is offered: once a day, in the evening.
func journal_due() -> bool:
	var g := s()
	return written_day != g.clock.absolute_day() and g.clock.minute >= tuning.integer("pastimes.journal_from")


## A new day: yesterday's moments are gone.
func new_day() -> void:
	moments = []
	_offer = []


# --- saving -------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"chapters": chapters.duplicate(), "finished": finished_books.duplicate(), "lent": lent.duplicate(true), "verdicts": verdicts.duplicate(true),
		"tastes": tastes_known.keys(), "library": library_stock.duplicate(), "library_week": library_week, "tries": tries.duplicate(),
		"hobbies": hobbies.duplicate(), "practised": practised.duplicate(), "moments": moments.duplicate(true), "entries": entries.duplicate(true),
		"written_day": written_day, "taught": taught.keys(), "intro_told": intro_told, "prefer_book": prefer_book}


func from_dict(d: Dictionary) -> void:
	new_game()
	for k: String in d["chapters"]:
		chapters[k] = float(d["chapters"][k])
	for k: String in d["finished"]:
		finished_books[k] = int(d["finished"][k])
	for e: Dictionary in d["lent"]:
		lent.append({"person": str(e["person"]), "book": str(e["book"]), "back": int(e["back"])})
	for k: String in d["verdicts"]:
		verdicts[k] = [str(d["verdicts"][k][0]), bool(d["verdicts"][k][1])]
	for k: Variant in d["tastes"]:
		tastes_known[str(k)] = true
	for k: Variant in d["library"]:
		library_stock.append(str(k))
	library_week = int(d["library_week"])
	for k: String in d["tries"]:
		tries[k] = int(d["tries"][k])
	for k: String in d["hobbies"]:
		hobbies[k] = int(d["hobbies"][k])
	for k: String in d["practised"]:
		practised[k] = int(d["practised"][k])
	moments = (d["moments"] as Array).duplicate(true)
	intro_told = bool(d["intro_told"])
	prefer_book = str(d["prefer_book"])
	for e: Dictionary in d["entries"]:
		entries.append({"day": int(e["day"]), "lines": (e["lines"] as Array).duplicate()})
	written_day = int(d["written_day"])
	for k: Variant in d["taught"]:
		taught[str(k)] = true


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## The T tip has been shown (tracker #83).
func mark_intro_told() -> void:
	intro_told = true


## The book picked up to read.
func set_prefer_book(id: String) -> void:
	prefer_book = id
