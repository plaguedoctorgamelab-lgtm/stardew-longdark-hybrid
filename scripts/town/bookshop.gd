class_name Bookshop
extends RefCounted
## Hester and Books spec (docs/Hester and Books Spec.md): Quill & Cobweb and
## everything books do in town.
##
## - The shop: eight books on the shelves, changed each Monday ("a
##   delivery"); Hester's Pick behind the counter, chosen to the ranger's
##   taste (the introduction answer, then the genres finished) at 25% more;
##   a Miss Pennywhistle volume each season, held for the ranger the first
##   Monday; finished books bought back at a quarter of their price. No skill
##   books: Hester says who has one to give, and they give it.
## - Who else read it: each book has two or three readers. Finishing a book
##   makes it a topic and a story; Hester's next chat names one reader,
##   asking her names the rest; telling a reader gives 30 friendship once
##   (a two-reply exchange if they hated it or argue); one chat in four ends
##   with them lending a related book; three chats bring the book club nudge.
## - Hester herself: her romance stages (the patter slips), the hints that
##   come true (spoilers: data/content/spoiler_talk.json, kind hester_hint),
##   her story's small errands (the returned book, the book for a friend),
##   and the key to the shop.
## Numbers are in tuning "hester".

const PLACE := "quill_cobweb"
const FLAT := "hester_flat"
const SPOOKY := ["mystery", "ghost_story"]

var _s: WeakRef
var stock: Array = []              # book ids on the shelves this week
var stock_week: int = -1
var pick: String = ""              # Hester's Pick this week, or "" once bought
var pick_line_said: bool = false
var held: String = ""              # a Pennywhistle volume held for the ranger
var penny_seen: Dictionary = {}    # volume book id -> day it arrived
var sold_back: Array = []          # book ids on the shelf by the stairs
var named: Dictionary = {}         # book id -> [people Hester has named as readers]
var gossiped: Dictionary = {}      # book id -> true: Hester's first gossip about it said
var chats: Dictionary = {}         # "book:person" -> day of the book chat
var chat_count: int = 0
var club_nudged: bool = false
var borrowed: Dictionary = {}      # book id -> person who lent it
var pointed: Dictionary = {}       # skill book id -> true: Hester said who has it
var given: Dictionary = {}         # skill book id -> true: its keeper gave it
var romancing: int = 0             # 1 flirting back, -1 friends, 0 neither yet
var hints: Dictionary = {}         # hint id -> {"given": day, "due": day, "done": bool}
var hint_week: int = -1
var first_visit: int = -1          # day the ranger first came in (the candles)
var unread_friend: String = ""     # who the book from the Night of Unread Books is for
var rng := RandomNumberGenerator.new()
var _wait: float = 0.0


func _init(session: GameSession) -> void:
	_s = weakref(session)


func s() -> GameSession:
	return _s.get_ref()


func _t(id: String, args: Dictionary = {}) -> String:
	return s().content.text(id, args)


func _day() -> int:
	return s().clock.absolute_day()


func _week() -> int:
	return _day() / 7


## Who keeps the bookshop: the people table's bookseller (O4c c3).
func keeper() -> String:
	return s().town.who("bookseller")


func tune(k: String) -> Variant:
	return s().tuning.value("hester." + k)


# --- books ------------------------------------------------------------------------------

func row(book: String) -> Dictionary:
	var c := s().content
	return c.row("ranger_books", book) if c.has("ranger_books", book) else {}


func title(book: String) -> String:
	return str(row(book).get("title", book))


func item_of(book: String) -> String:
	return str(row(book).get("item", "book_" + book))


func price(book: String) -> int:
	return int(row(book).get("price", 20))


## Books Hester sells: never a skill book.
func sold_here() -> Array:
	var out := []
	for r: Dictionary in s().content.rows("ranger_books"):
		if bool(r.get("sold_at_hester", false)) and str(r.get("skill", "")) == "":
			out.append(str(r["id"]))
	return out


## Whether the ranger has the book: finished, in the pack or the station
## chest, or borrowed.
func owned(book: String) -> bool:
	var g := s()
	if g.pastimes.finished_books.has(book) or borrowed.has(book):
		return true
	return g.hands.owns_item(item_of(book))


## A Pennywhistle volume is out from its season in the first year on.
func _out_yet(book: String) -> bool:
	var r := row(book)
	if not r.has("volume"):
		return true
	var g := s()
	return g.clock.year > 1 or g.clock.season >= int(r["season"])


# --- the weekly shelves ------------------------------------------------------------------

## Monday's delivery, or the first visit of a week: eight books, about
## three of them mysteries and ghost stories; none the ranger owns unless
## every book of its genre is owned. And the Pick, and a new Pennywhistle.
func restock() -> void:
	var g := s()
	stock_week = _week()
	rng.seed = hash([g.seed_value, "hester_stock", stock_week])
	# The season's Pennywhistle, held for the ranger the day it arrives.
	for r: Dictionary in s().content.rows("ranger_books"):
		var id := str(r["id"])
		if r.has("volume") and int(r["season"]) == g.clock.season and g.clock.year == 1 and not penny_seen.has(id):
			penny_seen[id] = _day()
			if not owned(id):
				held = id
	var pool := sold_here().filter(func(b: String) -> bool: return _out_yet(b) and b != held)
	var by_genre := {}
	for b: String in pool:
		var gn := str(row(b)["genre"])
		if not by_genre.has(gn):
			by_genre[gn] = []
		(by_genre[gn] as Array).append(b)
	var free := []
	for gn: String in by_genre:
		var left: Array = (by_genre[gn] as Array).filter(func(b: String) -> bool: return not owned(b))
		free.append_array(left if not left.is_empty() else by_genre[gn])
	free.sort()
	var spooky := free.filter(func(b: String) -> bool: return SPOOKY.has(str(row(b)["genre"])))
	var rest := free.filter(func(b: String) -> bool: return not SPOOKY.has(str(row(b)["genre"])))
	_shuffle(spooky)
	_shuffle(rest)
	var n := int(tune("shelf_books"))
	var want := mini(int(tune("spooky_per_week")), spooky.size())
	stock = spooky.slice(0, want) + rest.slice(0, n - want)
	if stock.size() < n:
		stock.append_array(spooky.slice(want, want + n - stock.size()))
	# Hester's Pick: one more, behind the counter, to the ranger's taste.
	var left := free.filter(func(b: String) -> bool: return not stock.has(b) and not owned(b) and b != held)
	pick = _choose_pick(left)
	pick_line_said = false


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


## How much the ranger likes each genre: each book finished. (The
## introduction's question that seeded it is retired: O4a a1, T10.)
func taste() -> Dictionary:
	var g := s()
	var w := {}
	for b: String in g.pastimes.finished_books:
		var gn := str(row(b).get("genre", ""))
		if gn != "":
			w[gn] = float(w.get(gn, 0.0)) + float(tune("taste_finished_weight"))
	return w


func _choose_pick(left: Array) -> String:
	if left.is_empty():
		return ""
	var w := taste()
	var total := 0.0
	for b: String in left:
		total += 1.0 + float(w.get(str(row(b)["genre"]), 0.0)) * 3.0
	var roll := rng.randf() * total
	for b: String in left:
		roll -= 1.0 + float(w.get(str(row(b)["genre"]), 0.0)) * 3.0
		if roll <= 0.0:
			return b
	return str(left[-1])


## The chance a genre is the Pick, for tests: its share of the weights.
func pick_share(genre: String, left: Array) -> float:
	var w := taste()
	var total := 0.0
	var mine := 0.0
	for b: String in left:
		var x := 1.0 + float(w.get(str(row(b)["genre"]), 0.0)) * 3.0
		total += x
		if str(row(b)["genre"]) == genre:
			mine += x
	return mine / total if total > 0.0 else 0.0


## The shop's row for the shop sheet: what's for sale now.
func shop_row() -> Dictionary:
	if stock_week != _week():
		restock()
	var sells := []
	if held != "":
		sells.append({"item": item_of(held), "price": price(held), "held": true})
	if pick != "":
		sells.append({"item": item_of(pick), "price": roundi(price(pick) * (1.0 + float(tune("pick_markup")))), "pick": true})
	for b: String in stock:
		sells.append({"item": item_of(b), "price": price(b)})
	return {"sells": sells, "buys": {"books": true}}


## A book was bought: off the shelf, and the Pick's line.
func on_bought(item: String) -> String:
	var g := s()
	var book := g.pastimes.book_of_item(item)
	var line := ""
	if book == pick:
		pick = ""
		line = _t("shop_hester_pick_line", {"line": pick_line(book)})
	if book == held:
		held = ""
	stock.erase(book)
	sold_back.erase(book)
	return line


## Hester's line about a Pick; now and then it's a hint (at most one a week).
func pick_line(book: String) -> String:
	var gn := str(row(book).get("genre", ""))
	var hint := _hint_for_pick(book, gn)
	if hint != "":
		return hint
	return _t("hb_pick_" + gn) if s().content.has("text", "hb_pick_" + gn) else _t("hb_pick_mystery")


## What Hester pays for a finished book: a quarter of its price.
func buy_back_price(item: String) -> int:
	var book := s().pastimes.book_of_item(item)
	if book == "" or not s().pastimes.finished_books.has(book) or borrowed.has(book) or not bool(row(book).get("sold_at_hester", false)):
		return 0
	return maxi(1, roundi(price(book) * float(tune("buy_back_share"))))


func on_sold_back(item: String) -> void:
	var book := s().pastimes.book_of_item(item)
	if book != "" and not sold_back.has(book):
		sold_back.append(book)


# --- who else read it --------------------------------------------------------------------

func readers(book: String) -> Array:
	return s().content.rows("book_readers").filter(func(r: Dictionary) -> bool: return str(r["book"]) == book)


func reader(book: String, person: String) -> Dictionary:
	for r: Dictionary in readers(book):
		if str(r["person"]) == person:
			return r
	return {}


## The book Hester would gossip about now: the newest finished one she
## hasn't talked about.
func _gossip_book() -> String:
	var g := s()
	var best := ""
	var day := -1
	for b: String in g.pastimes.finished_books:
		if gossiped.has(b) or readers(b).is_empty():
			continue
		if int(g.pastimes.finished_books[b]) > day:
			day = int(g.pastimes.finished_books[b])
			best = b
	return best


func _name(book: String, person: String) -> void:
	var n: Array = named.get(book, [])
	if not n.has(person):
		n.append(person)
	named[book] = n


## What Hester adds to a chat: who else read the book just finished (one
## reader), the club nudge, a hint now and then.
func hester_extras() -> Array[String]:
	var out: Array[String] = []
	var b := _gossip_book()
	if b != "":
		gossiped[b] = true
		var rs := readers(b)
		var r: Dictionary = rs[0]
		_name(b, str(r["person"]))
		out.append("\"" + str(r["gossip"]) + "\"")
	if chat_count >= int(tune("chats_before_club")) and not club_nudged:
		club_nudged = true
		out.append(_t("hb_club_nudge"))
	var h := _hint_for_gossip()
	if h != "":
		out.append("\"" + h + "\"")
	return out


## Asking someone about a book: Hester names every reader; a reader says
## how they felt; anyone else hasn't read it.
func ask_book(person: String, book: String) -> String:
	if s().town.marked(person, "bookseller"):
		var parts := PackedStringArray([_t("hb_hester_names_rest", {"book": title(book)})])
		for r: Dictionary in readers(book):
			_name(book, str(r["person"]))
			parts.append("\"" + str(r["gossip"]) + "\"")
		gossiped[book] = true
		return "\n\n".join(parts)
	var r := reader(book, person)
	if r.is_empty():
		return _t("hb_no_reader", {"book": title(book)})
	return "\"" + str(r["reply"]) + "\""


## Telling someone about a finished book. A reader: their reply for that
## book and feeling, and 30 friendship once; an exchange if they hated it or
## argue; sometimes a loan. Hester: delighted gossip about the chats.
## Returns {"text", "replies"}.
func tell_book(person: String, book: String) -> Dictionary:
	var g := s()
	if g.town.marked(person, "bookseller"):
		var last := {}
		for r: Dictionary in readers(book):
			if chats.has(book + ":" + str(r["person"])):
				last = r
		if last.is_empty():
			return {"text": ask_book(person, book)}
		return {"text": _t("hb_after_" + str(last["feeling"]), {"name": g.shops.first_name(str(last["person"]))})}
	var r := reader(book, person)
	if r.is_empty():
		return {"text": g.content.text("tell_react_" + person, {"story": title(book).to_lower()}) if g.content.has("text", "tell_react_" + person) else _t("hb_no_reader", {"book": title(book)})}
	var key := book + ":" + person
	var out := {"text": "\"" + str(r["reply"]) + "\""}
	if not chats.has(key):
		chats[key] = _day()
		chat_count += 1
		# Town Talk Spec: Hester's book talk is her chat; the chat's 20 is
		# the friendship, so the book chat adds none.
		_name(book, person)
		g.wellbeing.on_contact(person)
		# It spreads, as news does (Bev gets the ending wrong).
		g.talking.on_event("book_chat:" + person, {"book": title(book)})
		var lent := _maybe_lend(person, book)
		if lent != "":
			out["text"] = str(out["text"]) + "\n\n" + lent
	if r.has("exchange"):
		out["replies"] = r["exchange"]
	return out


## One chat in four: they lend a related book the ranger hasn't got.
func _maybe_lend(person: String, book: String) -> String:
	var g := s()
	rng.seed = hash([g.seed_value, "lend", book, person])
	if rng.randf() >= float(tune("loan_chance")):
		return ""
	var gn := str(row(book)["genre"])
	var pool := []
	for r: Dictionary in g.content.rows("ranger_books"):
		var id := str(r["id"])
		if id == book or str(r["genre"]) != gn or owned(id) or str(r.get("skill", "")) != "":
			continue
		if bool(r.get("for_children", false)) != g.town.marked(person, "child"):
			continue
		pool.append(id)
	if pool.is_empty():
		return ""
	pool.sort()
	var lend: String = pool[rng.randi_range(0, pool.size() - 1)]
	var item := item_of(lend)
	if g.backpack.add(item, 1) <= 0:
		(g.structures.chests[Home.STATION] as Inventory).add(item, 1)
	borrowed[lend] = person
	return _t("hb_lent_you", {"name": g.shops.first_name(person), "book": title(lend)})


## A borrowed book, finished: it goes back the next time the ranger talks
## to whoever lent it. Returns the line, or "".
func return_borrowed(person: String) -> String:
	var g := s()
	for b: String in borrowed.keys():
		if str(borrowed[b]) != person or not g.pastimes.finished_books.has(b):
			continue
		var item := item_of(b)
		if not g.backpack.remove(item, 1):
			if not (g.structures.chests[Home.STATION] as Inventory).remove(item, 1):
				continue
		borrowed.erase(b)
		return _t("msg_borrowed_back", {"book": title(b), "name": g.shops.first_name(person), "line": _t("hb_borrow_back_line")})
	return ""


## Who Hester has named as readers of a book, for the Topics page.
func readers_line(book: String) -> String:
	var g := s()
	var names := PackedStringArray()
	for p: String in named.get(book, []):
		var r := reader(book, p)
		var nm := g.shops.first_name(p)
		if chats.has(book + ":" + p):
			nm += " ✓"
		names.append(nm)
	if names.is_empty():
		return ""
	return _t("hb_readers_note", {"names": ", ".join(names)})


# --- skill books: found and given ---------------------------------------------------------

## Whether Hester has a skill book to point to.
func skill_pointer_ready() -> bool:
	for r: Dictionary in s().content.rows("ranger_books"):
		var id := str(r["id"])
		if str(r.get("keeper", "")) != "" and not owned(id) and not given.has(id) and not pointed.has(id):
			return true
	return false


## Hester's pointer to whoever has a skill book to give: the first skill
## book not yet had, on the shop's book list.
func skill_pointer() -> String:
	var g := s()
	for r: Dictionary in g.content.rows("ranger_books"):
		var id := str(r["id"])
		if str(r.get("keeper", "")) == "" or owned(id) or given.has(id) or pointed.has(id):
			continue
		pointed[id] = true
		return _t("shop_no_skill", {"pointer": _t("hb_pointer_" + id)})
	return ""


## The talk menu's line to ask for a skill book Hester pointed to.
func skill_menu_lines(person: String) -> Array:
	var out := []
	for id: String in pointed:
		if given.has(id) or str(row(id).get("keeper", "")) != person:
			continue
		out.append({"id": "skillbook:" + id, "label": _t("hb_ask_skill", {"book": title(id)})})
	return out


func give_skill_book(person: String, book: String) -> String:
	var g := s()
	if given.has(book) or str(row(book).get("keeper", "")) != person:
		return ""
	given[book] = true
	var item := item_of(book)
	if g.backpack.add(item, 1) <= 0:
		(g.structures.chests[Home.STATION] as Inventory).add(item, 1)
	return _t("hb_skill_given", {"name": g.shops.first_name(person), "book": title(book), "line": _t("hb_give_" + book)})


# --- romance -------------------------------------------------------------------------------

## A chat reply that says which way it's going.
func on_reply_set(person: String, what: String) -> void:
	if not s().town.marked(person, "bookseller"):
		return
	romancing = 1 if what == "romancing" else -1


func is_romancing() -> bool:
	return romancing > 0 or s().life.dating.has(keeper())


## Once the patter has slipped (romancing at six hearts, or dating), her
## "darling" lines are set aside with the ranger, only.
func patter_off() -> bool:
	var g := s()
	return g.life.dating.has(keeper()) or (romancing > 0 and g.town.hearts(keeper()) >= 6)


# --- hints that come true (spoilers) --------------------------------------------------------

func _hint_rows() -> Array:
	return s().content.rows("spoiler_talk").filter(func(r: Dictionary) -> bool: return str(r["kind"]) == "hester_hint")


## Whether a hint could come true here and now (otherwise it isn't given).
func _possible(effect: String) -> bool:
	var g := s()
	match effect:
		"fog":
			return true
		"rosa_favor":
			var who := g.town.who("hint_favor")
			return g.town.met.has(who) and g.favors.ask_offer(who) != ""
		"teo_sings":
			return g.town.met.has(g.town.who("hint_sings"))
		"still_lake":
			return g.map.is_landmark_mapped("skull_lake")
		"letter", "speech", "found_near_water":
			return true
		"visitor":
			return true
	return false


func _hint_ok_now() -> bool:
	# Not before she knows the ranger a little.
	if hint_week == _week() or s().town.hearts(keeper()) < 2:
		return false
	for id: String in hints:
		if not bool(hints[id].get("done", false)):
			return false
	return true


func _give_hint(r: Dictionary) -> String:
	var g := s()
	var id := str(r["id"])
	rng.seed = hash([g.seed_value, id, _day()])
	var span: Array = tune("hint_days")
	var due := _day() + rng.randi_range(int(span[0]), int(span[1]))
	if str(r["effect"]) == "still_lake":
		# Thursday, at least two days off.
		due = _day() + 2
		while posmod(due, 7) != 3:
			due += 1
	hints[id] = {"given": _day(), "due": due, "done": false}
	hint_week = _week()
	return str(r["line"])


func _hint_for_pick(book: String, genre: String) -> String:
	if not _hint_ok_now():
		return ""
	for r: Dictionary in _hint_rows():
		var how := str(r["how"])
		if hints.has(str(r["id"])) or not how.begins_with("pick:") or not _possible(str(r["effect"])):
			continue
		var want := how.substr(5)
		if want == genre or (want == "lighthouse" and title(book).to_lower().contains("lighthouse")):
			return _give_hint(r)
	return ""


func _hint_for_gossip() -> String:
	if not _hint_ok_now():
		return ""
	var g := s()
	rng.seed = hash([g.seed_value, "gossip_hint", _day()])
	if rng.randf() > 0.5:
		return ""
	for r: Dictionary in _hint_rows():
		if hints.has(str(r["id"])) or str(r["how"]) != "gossip" or not _possible(str(r["effect"])):
			continue
		return _give_hint(r)
	return ""


func _due(effect: String) -> String:
	for r: Dictionary in _hint_rows():
		var id := str(r["id"])
		if str(r["effect"]) == effect and hints.has(id) and not bool(hints[id]["done"]) and int(hints[id]["due"]) <= _day():
			return id
	return ""


func _done(id: String) -> void:
	if hints.has(id):
		hints[id]["done"] = true


## Each morning: a fog day, a letter, a still lake, a Monday delivery.
func morning() -> Array[String]:
	var g := s()
	var out: Array[String] = []
	if g.town.weekday() == str(tune("stock_day")) or stock_week != _week():
		restock()
	var h := _due("fog")
	if h != "":
		g.weather.set_block(0, "fog")
		g.weather.set_block(1, "fog")
		_done(h)
	h = _due("letter")
	if h != "":
		g.park.add_letter(_t("hq_hint_h6_letter"), false)
		g.park.add_morning_line(_t("msg_letter"))
		_done(h)
	h = _due("still_lake")
	if h != "" and posmod(_day(), 7) == 3:
		g.weather.set_today(["clear", "clear", "clear"] as Array[String])
	# The Night of Unread Books: a paper crow brings the invitation.
	if g.clock.season_name() == "autumn" and g.town.hearts(keeper()) >= 6 and g.life.seen.has("he_hester_4") and not g.life.has_flag("hester_invited"):
		g.life.set_flag("hester_invited")
		g.park.add_morning_line(_t("hq_beat3_invite"))
	return out


## As the ranger moves: hints that happen where the ranger is.
func update(delta: float) -> void:
	var g := s()
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 1.0
	if g.talking != null and g.talking.ui_busy:
		return
	if g.place.in_town() and not g.place.in_town_room():
		var h := _due("teo_sings")
		var singer := g.town.who("hint_sings")
		if h != "" and g.town.people.has(singer) and g.town.shown(singer):
			var tp: Vector2 = g.town.people[singer]["pos"]
			if g.place.street_pos().distance_to(tp) <= 6.0:
				g.tell(_t("hq_hint_h4_sings"))
				_done(h)
		h = _due("found_near_water")
		if h != "" and g.town.places.has("creek_path") and g.place.street_pos().distance_to(Vector2(g.town.places["creek_path"])) <= 4.0:
			g.tell(_t("hq_hint_h3_found"))
			if g.backpack.add("painted_stone", 1) <= 0:
				(g.structures.chests[Home.STATION] as Inventory).add("painted_stone", 1)
			_done(h)
		h = _due("speech")
		if h != "" and g.clock.minute >= 660 and g.clock.minute < 900 and g.town.places.has("bandstand_front"):
			var d := g.place.street_pos().distance_to(Vector2(g.town.places["bandstand_front"]))
			if d <= 12.0:
				g.tell(_t("hq_hint_h7_speech"))
				if d >= 5.0:
					g.tell(_t("hq_hint_h7_back"))
				_done(h)
	elif not g.place.in_town() and g.place.building() == "":
		var h := _due("still_lake")
		if h != "" and (g.world.meta.get("landmarks", {}) as Dictionary).has("skull_lake") and g.place.park_pos().distance_to(g.world.landmark_pos("skull_lake")) <= 14.0:
			g.tell(_t("hq_hint_h5_still"))
			_done(h)
		h = _due("visitor")
		if h != "" and g.clock.minute >= 1080 and g.place.park_pos().distance_to(g.door_front("ranger_station")) <= 4.0:
			g.tell(_t("hq_hint_h8_visitor"))
			_done(h)


## Rosa's favor comes true by itself: when she asks, the hint is done.
func on_favor_offered(person: String) -> void:
	if s().town.marked(person, "hint_favor"):
		var h := _due("rosa_favor")
		if h == "":
			for r: Dictionary in _hint_rows():
				if str(r["effect"]) == "rosa_favor" and hints.has(str(r["id"])):
					h = str(r["id"])
		_done(h)


# --- the story's errands --------------------------------------------------------------------

## Whether one of Hester's errands can be handed to this person now (the
## favor step in their row).
func errand_due(person: String) -> bool:
	var g := s()
	return (g.town.marked(person, "archivist") and g.backpack.count("returned_book") > 0) or (g.backpack.count("unread_book") > 0 and person == best_friend())


## Talking to someone with one of Hester's errands in the pack: the returned
## book for Agnes, the book for a friend. Returns the line, or "".
## The talk row's Hester choices (O4b b3): a story errand's line, a skill
## book handed over; each says its line.
func register_actions(a: Actions) -> void:
	a.register("talk_errand", "quill", [], func(_r: Dictionary, ctx: Dictionary) -> String: return errand_line(str(ctx["person"])))
	a.register("talk_skillbook", "quill", ["book"], func(r: Dictionary, ctx: Dictionary) -> String: return give_skill_book(str(ctx["person"]), str(r["book"])))


func errand_line(person: String) -> String:
	var g := s()
	if g.town.marked(person, "archivist") and g.backpack.count("returned_book") > 0:
		g.backpack.remove("returned_book", 1)
		g.actions.do({"kind": "friendship", "person": keeper(), "n": int(tune("returned_points"))}, {})
		g.life.set_flag("hester_returned")
		return _t("hq_returned_agnes")
	if g.backpack.count("unread_book") > 0 and person == best_friend():
		g.backpack.remove("unread_book", 1)
		g.actions.do({"kind": "friendship", "person": person, "n": int(tune("unread_points"))}, {})
		return _t("hq_unread_given", {"name": g.shops.first_name(person)})
	return ""


## The townsperson the ranger is closest to, not Hester; ties go to the one
## talked to most recently.
func best_friend() -> String:
	var g := s()
	if unread_friend != "" and s().backpack.count("unread_book") > 0:
		return unread_friend
	var best := ""
	var hi := -1
	var last := -1
	for r: Dictionary in g.content.rows("townsfolk"):
		var p := str(r["id"])
		if p == keeper() or not g.town.met.has(p):
			continue
		var h := g.town.points(p)
		var t := int(g.town.talked_day.get(p, -1))
		if h > hi or (h == hi and t > last):
			hi = h
			last = t
			best = p
	return best


## A story beat finished: who the book from the Night of Unread Books is for.
func on_beat(id: String) -> void:
	if id.begins_with("he_hester_6"):
		unread_friend = best_friend()


## Whether the shop may be walked into after hours: Hester's key, or one of
## her evenings due.
func after_hours_ok() -> bool:
	var g := s()
	if g.life.has_flag("hester_key"):
		return true
	for r: Dictionary in g.content.rows("spoiler_heart_events"):
		if str(r["person"]) == keeper() and bool(r.get("after_hours", false)) and g.life.ready(str(r["id"])) and g.life.time_ok(r, g.clock.minute):
			return true
	return false


# --- conditions used elsewhere --------------------------------------------------------------

## The weird's "hester:" needs (spoilers): a Pick waiting, a book sold
## back, weeks of visits, a book being read.
func needs(n: String) -> bool:
	var g := s()
	match n:
		"pick":
			return pick != "" or held != ""
		"buyback":
			return not sold_back.is_empty()
		"reading":
			return g.pastimes.book_to_read() != "" and not g.pastimes.chapters.is_empty()
		"visited":
			return first_visit >= 0 and first_visit < _day()
	if n.begins_with("weeks:"):
		return first_visit >= 0 and _day() - first_visit >= 7 * int(n.substr(6))
	return false


func on_enter_shop() -> void:
	if first_visit < 0:
		first_visit = _day()


# --- saving ---------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"stock": stock.duplicate(), "stock_week": stock_week, "pick": pick, "held": held, "penny_seen": penny_seen.duplicate(),
		"sold_back": sold_back.duplicate(), "named": named.duplicate(true), "gossiped": gossiped.keys(), "chats": chats.duplicate(),
		"chat_count": chat_count, "club_nudged": club_nudged, "borrowed": borrowed.duplicate(), "pointed": pointed.keys(), "given": given.keys(),
		"romancing": romancing, "hints": hints.duplicate(true), "hint_week": hint_week, "first_visit": first_visit, "unread_friend": unread_friend}


func from_dict(d: Dictionary) -> void:
	new_game()
	for b: Variant in d.get("stock", []):
		stock.append(str(b))
	stock_week = int(d.get("stock_week", -1))
	pick = str(d.get("pick", ""))
	held = str(d.get("held", ""))
	penny_seen = _ints(d.get("penny_seen", {}))
	for b: Variant in d.get("sold_back", []):
		sold_back.append(str(b))
	named = (d.get("named", {}) as Dictionary).duplicate(true)
	for b: Variant in d.get("gossiped", []):
		gossiped[str(b)] = true
	chats = _ints(d.get("chats", {}))
	chat_count = int(d.get("chat_count", 0))
	club_nudged = bool(d.get("club_nudged", false))
	borrowed = (d.get("borrowed", {}) as Dictionary).duplicate()
	for b: Variant in d.get("pointed", []):
		pointed[str(b)] = true
	for b: Variant in d.get("given", []):
		given[str(b)] = true
	romancing = int(d.get("romancing", 0))
	hints = {}
	for k: Variant in (d.get("hints", {}) as Dictionary):
		var h: Dictionary = d["hints"][k]
		hints[str(k)] = {"given": int(h.get("given", 0)), "due": int(h.get("due", 0)), "done": bool(h.get("done", false))}
	hint_week = int(d.get("hint_week", -1))
	first_visit = int(d.get("first_visit", -1))
	unread_friend = str(d.get("unread_friend", ""))


## A saved {id: day} with its days as whole numbers again (JSON reads floats).
static func _ints(d: Variant) -> Dictionary:
	var out := {}
	for k: Variant in (d as Dictionary):
		out[str(k)] = int(d[k])
	return out


func new_game() -> void:
	stock = []
	stock_week = -1
	pick = ""
	pick_line_said = false
	held = ""
	penny_seen = {}
	sold_back = []
	named = {}
	gossiped = {}
	chats = {}
	chat_count = 0
	club_nudged = false
	borrowed = {}
	pointed = {}
	given = {}
	romancing = 0
	hints = {}
	hint_week = -1
	first_visit = -1
	unread_friend = ""
