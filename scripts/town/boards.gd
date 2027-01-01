class_name Boards
extends RefCounted
## The boards and the post office (O3c piece c1, from GameSession): the town
## and station boards, letters, parcels and the lost-party notes.

signal notes_up(notes: Array)   # what the note board has: [{"head", "text"}]

var _s: WeakRef
## The game, held weakly as Park and Vehicles hold it, so it can be freed.
var g: GameSession:
	get:
		return null if _s == null else _s.get_ref()
var content: ContentDB
var tuning: Tuning
var world: WorldData


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	world = session.world


## The town board: its notes, read one at a time.
func open_town_board() -> void:
	g.weird.on_board()
	if g.favors.auto_take:
		g.show_note(content.text("fv_board_title") + "\n\n" + g.favors.read_board())
		return
	var opts := g.favors.board_options()
	if not g.talking.town_news.gazettes.is_empty():
		opts.insert(opts.size() - 1, {"id": "gazette", "label": content.text("gz_board_line")})
	if opts.size() <= 1:
		g.show_note(content.text("fv_board_title") + "\n\n" + content.text("fv_board_empty"))
		return
	g.ask_choice("town_board", content.text("fv_board_title"), opts)


## Whether the search for the lost party is on the clipboard.
func _searching_lost() -> bool:
	for k: String in g.jobs.order:
		if g.jobs.is_active(k) and str(g.jobs.known[k]["id"]) == "find_lost":
			return true
	return false


## The lost party, offered: Take it or Leave it.
func offer_lost_party(before: String) -> void:
	var lp := g.park.visitors.lost_party()
	if lp.is_empty():
		return
	var t := content.text("jt_lost_offer", {"party": g.park.visitors.party_name(lp), "place": g.park.visitors.lost_place_name()}) + "\n\n" + content.text("fv_take_or_leave")
	g.pending_confirm = "lost_radio"
	g.ask_confirm(g.pending_confirm, (before + "\n\n" if before != "" else "") + t)


## A note on the station board, read close: Take it or Leave it.
func read_job_offer(i: int) -> void:
	g.pending_confirm = "joboffer:%d" % i
	g.ask_confirm(g.pending_confirm, g.jobs.offer_text(i))


## One note, read close: Take it or Leave it.
func read_town_note(i: int) -> void:
	if i < 0 or i >= g.favors.board.size():
		return
	g.pending_confirm = "fvnote:%d" % i
	g.ask_confirm(g.pending_confirm, g.favors.note_text(g.favors.board[i]))


## The mailbox's next favor letter: Take it or Leave it.
func offer_letter() -> void:
	var id := g.favors.next_letter()
	if id == "":
		return
	g.pending_confirm = "fvletter:" + id
	g.ask_confirm(g.pending_confirm, content.text("fv_mailbox") + "\n\n" + g.favors.letter_text(id))


## Parcels waiting at the post office for the ranger now.
func parcels_waiting() -> Array[String]:
	return g.jobs.pages.collect_here(GameSession.POST_OFFICE)


## Picks up the next waiting parcel: from Dot's shelf, or the cubby outside
## hours. A full pack says so and the parcel waits.
func collect_parcel(cubby: bool) -> bool:
	var waiting := g.jobs.pages.collect_waiting(GameSession.POST_OFFICE)
	if waiting.is_empty():
		return false
	if cubby and not g.favors.cubby_key:
		g.tell(content.text("po_cubby_locked"))
		return false
	var item := str(waiting[0]["item"])
	if g.backpack.add(item, 1) > 0:
		g.tell(content.text("msg_no_room"))
		return false
	g.jobs.event("collect", {"place": GameSession.POST_OFFICE, "key": str(waiting[0]["key"])})
	g.pickup_shown(item, 1)
	g.tell(content.text("po_from_cubby" if cubby else "po_from_shelf"))
	return true


## Dot's cubby key, given at the first meeting.
func _cubby_key_from(person: String) -> String:
	if not g.town.marked(person, "postmaster") or g.favors.cubby_key:
		return ""
	g.favors.give_cubby_key()
	return content.text("po_cubby_key")


## Why someone won't take a favor thing that isn't for them.
func _not_for_you(person: String, item: String) -> String:
	var o := g.favors.owner_of(item)
	var whose := str(o.get("person", ""))
	if whose != "" and whose != person:
		return content.text("fv_not_mine", {"name": g.shops.first_name(person), "owner": g.shops.first_name(whose)})
	if whose == person:
		return content.text("fv_not_yet", {"name": g.shops.first_name(person)})
	return content.text("fv_not_mine_someone", {"name": g.shops.first_name(person)})




## Reads the note board where the ranger stands: the station's jobs, and any
## notes from the last ranger pinned up here. A note can add rumors: rough
## circles on the map around places not yet found.
func read_note_board() -> String:
	var here := g.place.building() if g.place.in_building() else "ranger_station"
	var notes: Array = []
	var heard := false
	for n: Dictionary in content.rows("notes"):
		if n["at"] != here or not g.structures.is_open(n["needs_open"]):
			continue
		notes.append(_note("ranger", content.text(n["text"])))
		if not g.notes_read.has(n["id"]):
			g.notes_read[n["id"]] = true
			for lm: String in n["rumors"]:
				if not g.rumors.has(lm):
					g.rumors[lm] = true
					heard = true
	if here == "ranger_station":
		for line: String in g.creatures.board_lines():
			notes.append(_note("park", line))
		for l: Dictionary in g.park.office.unread_letters():
			notes.append(_note(g.park.office.letter_from(l), g.park.office.open_letter(l)))
		if g.park.visitors.cabin_booked():
			notes.append(_note("booked", content.text("msg_cabin_booked", {"party": g.park.visitors.booked_by})))
		var lp := g.park.visitors.lost_party()
		if not lp.is_empty():
			notes.append(_note("lost", content.text("msg_lost_board", {"party": g.park.visitors.party_name(lp), "place": g.park.visitors.lost_place_name()})))
	if notes.is_empty():
		notes.append(_note("board", content.text("msg_note_board_empty")))
	var text := "\n\n".join(notes.map(func(n: Dictionary) -> String: return str(n["text"])))
	notes_up.emit(notes)
	# Talking and Favors spec: the Chief's jobs pinned here, Take it or Leave it.
	# Region Development Spec: every shelter's board has the station's notes too.
	if (here == "ranger_station" or here in Year.SHELTERS) and (not g.jobs.offers.is_empty() or g.jobs.lost_offer >= 0):
		g.ask_choice("station_board", content.text("jt_station_board"), g.jobs.offer_options())
		return text
	# Settled creatures: what visitors hear can change, a step a season.
	if here == "ranger_station" and not g.creatures.change_options().is_empty():
		var opts := g.creatures.change_options()
		opts.append({"id": "", "label": content.text("ui_leave_it")})
		g.ask_choice("creature_change", content.text("cr_change_title"), opts)
	if heard:
		g.tell(content.text("msg_rumor_added"))
	return text


## One note on the board, under a heading of its own (#280).
func _note(kind: String, text: String) -> Dictionary:
	var head := content.text("nb_head_" + kind)
	return {"head": head, "text": text.trim_prefix(head).strip_edges()}   # a letter that begins with the same words


# --- answers to what the game asks (O3c piece c2, from GameSession) --------



func _cf_letter(q: Dictionary, yes: bool) -> void:
	g._say_if(g.favors.answer_letter(q["arg"], yes))
	# The next letter, if there is one.
	if g.favors.next_letter() != "":
		g.boards.offer_letter()


func _ch_town_board(_q: Dictionary, o: String) -> void:
	if o == "gazette":
		g.show_note(g.talking.town_news.gazette_text())
	elif o != "":
		g.boards.read_town_note(int(o))


func _ch_station_board(_q: Dictionary, o: String) -> void:
	if o == "lost":
		g.boards.offer_lost_party("")
	elif o != "":
		g.boards.read_job_offer(int(o))


func _ch_pin_card(_q: Dictionary, o: String) -> void:
	if o == "":
		return
	g.park.office.pin_card(int(o))
	g.tell(content.text("msg_box_pinned"))


## The answers this owner gives to what the game asks (O3c piece c2: each
## owner registers its own; GameSession only asks each to).
func register_answers() -> void:
	var cf := g.confirms
	var c := g.choices
	cf.add("favor", "favors", func(q: Dictionary, yes: bool) -> void: g.tell(g.favors.answer(q["arg"], yes)))
	cf.add("fvnote", "favors", func(q: Dictionary, yes: bool) -> void: g._say_if(g.favors.take_note(int(q["arg"])) if yes else g.favors.leave_note(int(q["arg"]))))
	cf.add("fvletter", "favors", _cf_letter)
	cf.add("joboffer", "jobs", func(q: Dictionary, yes: bool) -> void: g._say_if(g.jobs.answer_offer(int(q["arg"]), yes)))
	cf.add("lost_radio", "jobs", func(_q: Dictionary, yes: bool) -> void: g.tell(g.jobs.answer_lost_offer(yes)))
	c.add("town_board", "talking", _ch_town_board)
	c.add("station_board", "jobs", _ch_station_board)
	c.add("pin_card", "park", _ch_pin_card)
