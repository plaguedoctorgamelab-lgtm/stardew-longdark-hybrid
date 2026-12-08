class_name SocialScreen
extends Sheet
## The Town sheet (the cozy UI plan, 0.7.17), on O: the People page and the
## calendar on the ranger's clipboard, at its size like every page. Two
## picture tabs turn between them (Q and E too).
##
## People: a card for everyone met, with their face and ten small hearts.
## The chosen one in full on the right: their portrait, their hearts (a
## sweetheart's heart when dating), chips for their birthday, whether
## they've been talked to today, the week's gifts and where they are now,
## then tiles for the gifts they love and like that the ranger has learned
## by giving them, with a "?" for each still to find. A sweetheart's sheet
## has a "Just friends" stamp.
## Calendar: the season's four weeks on the paper, with today, every
## birthday (a face and a cake) and the festival.

signal friends_asked(person: String)
signal topic_picked(person: String, topic: String)   # Dialog Rework: asking from the Topics page

var asking: String = ""   # who the ranger is asking ("Something else…"), or ""

const PER_PAGE := 6   # kept for older callers
const CAL_COLS := 7

var page: String = "people"
var people_page: int = 0
var selected: String = ""
var _rows: Array = []
var _cal: Control
var _cal_hover: int = -1   # the day under the mouse, or -1


func setup(s: GameSession) -> void:
	setup_sheet(s)
	set_clip(["clip_town"])
	_cal = Control.new()
	_cal.position = PAPER.position + Vector2(2, 16)
	_cal.size = Vector2(PAPER.size.x - 4, PAPER.size.y - 20)
	# The mouse over a day says what's on (tracker #72).
	_cal.mouse_filter = Control.MOUSE_FILTER_PASS
	_cal.gui_input.connect(_on_cal_input)
	_cal.mouse_exited.connect(func() -> void:
		_cal_hover = -1
		_cal.queue_redraw())
	_cal.draw.connect(_draw_calendar)
	add_child(_cal)


func open(pg: String = "people") -> void:
	page = pg
	people_page = 0
	_rows = session.town.social_rows()
	if selected == "" or not _rows.any(func(r: Dictionary) -> bool: return str(r["id"]) == selected):
		selected = str(_rows[0]["id"]) if not _rows.is_empty() else ""
	visible = true
	refresh()


## Dialog Rework: "Something else…" opens the Topics page to ask from. Each
## topic is a line to press; closing goes back to the row.
func open_asking(person: String) -> void:
	asking = person
	open("topics")


func close() -> void:
	var p := asking
	asking = ""
	super.close()
	if p != "":
		topic_picked.emit(p, "")


func turn() -> void:
	page = "calendar" if page == "people" else "people"
	refresh()


func pages() -> int:
	return 1


func refresh() -> void:
	if not visible:
		return
	var c := session.content
	set_index_tabs([
		{"id": "people", "label": c.text("town_tab_people"), "icon": pick(["ui_heart_full"])},
		{"id": "calendar", "label": c.text("town_tab_calendar"), "icon": pick(["icon_cake", "ui_cal_birthday"])},
		{"id": "whos_who", "label": c.text("town_tab_whos_who"), "icon": pick(["map_town_icon", "icon_where", "icon_marks_map"])},
		{"id": "topics", "label": c.text("town_tab_topics"), "icon": pick(["log_note_yellow", "verb_talk"])},
		{"id": "gazette", "label": c.text("town_tab_gazette"), "icon": pick(["log_envelope", "log_card"])},
		{"id": "howto", "label": c.text("town_tab_howto"), "icon": pick([TownView.sign_picture("need"), "sign_news"])},
	], page, func(t: String) -> void:
		page = t
		refresh())
	var people := page == "people"
	var pages := page in ["whos_who", "topics", "gazette", "howto"]
	list_scroll.visible = people
	detail_scroll.visible = people or pages
	stamps.visible = people
	_cal.visible = page == "calendar"
	empty_label.visible = people and _rows.is_empty()
	empty_label.text = c.text("social_none")
	clear(list)
	clear(detail)
	clear(stamps)
	if people:
		_fill_list()
		_fill_detail()
	elif page == "whos_who":
		_fill_whos_who()
	elif page == "topics":
		_fill_topics()
	elif page == "gazette":
		_fill_gazette()
	elif page == "howto":
		_fill_howto()
	else:
		_cal.queue_redraw()
	set_keys([[["Tab"], c.text("key_sheets")], [["Q", "E"], c.text("town_key_turn")], [["W", "S"], c.text("key_list")], [["O", "Esc"], c.text("key_close")]])


## The Who's Who: a frame for each resident, filled in as they're met,
## with where they usually are at this hour.
func _fill_whos_who() -> void:
	var c := session.content
	if not session.meet.whos_who:
		detail.add_child(text(c.text("meet_whos_who_none"), 7, KitStyle.TEXT_DARK, DETAIL_W - 10))
		return
	detail.add_child(text(c.text("meet_whos_who_title"), 9, KitStyle.TEXT_DARK, DETAIL_W - 10))
	# Hester and Books: Mark's map of Humdrum, with Quill & Cobweb on it.
	var page := "page_town_map" if Art.has_picture("page_town_map") else "page_whos_who"
	if Art.has_picture(page):
		var map := TextureRect.new()
		map.texture = Art.texture(page)
		map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		map.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		map.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		map.custom_minimum_size = Vector2(DETAIL_W - 10, (DETAIL_W - 10) * 155.0 / 240.0)
		detail.add_child(map)
	for r: Dictionary in session.meet.whos_who_rows():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var f := TextureRect.new()
		f.custom_minimum_size = Vector2(16, 16)
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.texture = face(str(r["sprite"])) if bool(r["met"]) else null
		row.add_child(f)
		var line := str(r["where"]) if bool(r["met"]) else c.text("meet_whos_who_blank")
		if str(r["token"]) != "":
			line += "\n" + c.text("meet_token", {"token": r["token"]})
		row.add_child(text(line, 6, KitStyle.TEXT_DARK, DETAIL_W - 50))
		var ic := str(r.get("token_icon", ""))
		if ic != "" and Art.has_picture(ic):
			var t := TextureRect.new()
			t.texture = Art.texture(ic)
			t.custom_minimum_size = Vector2(16, 16)
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			row.add_child(t)
		detail.add_child(row)


## Townsfolk Talk Spec (0.10.36): how talking works, with the two signs
## drawn, for looking up later.
func _fill_howto() -> void:
	var c := session.content
	detail.add_child(text(c.text("ts_howto_title"), 9, KitStyle.TEXT_DARK, DETAIL_W - 10))
	# Simple Talk (0.10.38): one sign, four rules.
	var simple := session.simple_talk()
	var signs: Array = [[TownView.sign_picture("need"), "sts_howto_need" if simple else "ts_howto_need"]]
	if not simple:
		signs.append(["sign_news", "ts_howto_news"])
	for e: Array in signs:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var t := TextureRect.new()
		t.custom_minimum_size = Vector2(16, 16)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.texture = Art.texture(str(e[0])) if Art.has_picture(str(e[0])) else null
		row.add_child(t)
		row.add_child(text(c.text(str(e[1])), 7, KitStyle.TEXT_DARK, DETAIL_W - 30))
		detail.add_child(row)
	var rules: Array = ["sts_howto_1", "sts_howto_2", "sts_howto_3", "sts_howto_4"] if simple else ["ts_howto_1", "ts_howto_2", "ts_howto_3", "ts_howto_4", "ts_howto_5"]
	for k: String in rules:
		detail.add_child(text(c.text(k), 7, KitStyle.TEXT_DARK, DETAIL_W - 10))


## Topics: what the ranger has heard of, by kind, with what's been said.
func _fill_topics() -> void:
	var c := session.content
	var tk: Talking = session.talking
	tk.update_topics()
	if asking != "":
		detail.add_child(text(c.text("dr_ask_which", {"name": session.shops.first_name(asking)}), 8, KitStyle.TEXT_DARK, DETAIL_W - 10))
	if tk.topics.is_empty() and tk.stories.is_empty():
		detail.add_child(text(c.text("topics_none"), 7, KitStyle.TEXT_DARK, DETAIL_W - 10))
	for kind: String in ["place", "person", "mentioned", "odd", "book"]:
		var ids := tk.known_topics(kind)
		if ids.is_empty():
			continue
		detail.add_child(text(c.text("topic_kind_" + kind), 8, KitStyle.TEXT_DARK, DETAIL_W - 10))
		for id: String in ids:
			var r := c.row("topics", id)
			var note := c.text(str(r["note"])) if r.has("note") else ""
			# Hester and Books: who's read it, as far as Hester has said.
			if r.has("book"):
				note = session.quill.readers_line(str(r["book"]))
			if asking != "":
				var b := Button.new()
				b.text = tk.topic_name(id)
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.add_theme_font_size_override("font_size", 7)
				b.focus_mode = Control.FOCUS_NONE
				b.custom_minimum_size = Vector2(DETAIL_W - 14, 0)
				var who := asking
				b.pressed.connect(func() -> void:
					asking = ""
					topic_picked.emit(who, id))
				detail.add_child(b)
				continue
			detail.add_child(text("· " + tk.topic_name(id) + ("  " + note if note != "" else ""), 6, KitStyle.TEXT_DARK, DETAIL_W - 10))
			if r.has("mystery"):
				for line: String in session.weird.notes_for(str(r["mystery"])):
					detail.add_child(text("    – " + line, 6, KitStyle.TEXT_DARK, DETAIL_W - 20))
	var st := []
	for r: Dictionary in c.rows("stories"):
		if tk.stories.has(str(r["id"])):
			st.append(c.text(str(r["name"])))
	if not st.is_empty():
		detail.add_child(text(c.text("stories_title"), 8, KitStyle.TEXT_DARK, DETAIL_W - 10))
		for n: String in st:
			detail.add_child(text("· " + n, 6, KitStyle.TEXT_DARK, DETAIL_W - 10))


## The Humdrum Gazette: this week's, then the older issues.
func _fill_gazette() -> void:
	var c := session.content
	var tk: Talking = session.talking
	if Art.has_picture("page_gazette"):
		var gp := TextureRect.new()
		gp.texture = Art.texture("page_gazette")
		gp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		gp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		gp.custom_minimum_size = Vector2(DETAIL_W - 10, 60)
		detail.add_child(gp)
	if tk.gazettes.is_empty():
		detail.add_child(text(c.text("gz_none"), 7, KitStyle.TEXT_DARK, DETAIL_W - 10))
		return
	for i in range(tk.gazettes.size() - 1, -1, -1):
		detail.add_child(text(tk.gazette_text(i), 6, KitStyle.TEXT_DARK, DETAIL_W - 10))


## A face: the top of the person's standing frame.
static func face(sheet: String) -> Texture2D:
	if sheet == "" or not Art.has_picture(sheet):
		return null
	var a := AtlasTexture.new()
	a.atlas = Art.texture(sheet)
	a.region = Rect2(0, 4, 16, 16)
	return a


func _choose(id: String) -> void:
	if id == selected:
		return
	selected = id
	refresh()


func _hearts(n: int, cap: int, px: float) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 1)
	for i in 10:
		var r := TextureRect.new()
		var pic := "ui_heart_full" if i < n else ("ui_heart_locked" if i >= cap else "ui_heart_empty")
		r.texture = Art.texture(pic) if Art.has_picture(pic) else null
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.custom_minimum_size = Vector2(px, px)
		h.add_child(r)
	return h


func _fill_list() -> void:
	for r: Dictionary in _rows:
		var id := str(r["id"])
		var foot := Hearts.row(session, id, 5)
		var cd := card("", str(r["name"]).get_slice(" ", 0), foot, id == selected, func() -> void: _choose(id))
		var f := TextureRect.new()
		f.texture = face(str(r["sprite"]))
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.position = Vector2(3, 3)
		f.size = Vector2(19, 19)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cd.add_child(f)
		if session.life.dating.has(id) and Art.has_picture("ui_heart_sweet"):
			var sw := Sheet._pic("ui_heart_sweet", Vector2(LIST_W - 22, 2), Vector2(8, 8))
			cd.add_child(sw)
		list.add_child(cd)


func _row(id: String) -> Dictionary:
	for r: Dictionary in _rows:
		if str(r["id"]) == id:
			return r
	return {}


func _fill_detail() -> void:
	var r := _row(selected)
	if r.is_empty():
		return
	var c := session.content
	var id := selected
	var t := session.town
	# The portrait in its mount, the name, the hearts.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var portrait := pick(["portrait_%s_neutral" % id])
	var m := mount(portrait)
	if portrait == "":
		var f := TextureRect.new()
		f.texture = face(str(r["sprite"]))
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.position = Vector2(4, 4)
		f.size = Vector2(32, 32)
		m.add_child(f)
	head.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.add_child(text(str(r["name"]), 10, KitStyle.TEXT_DARK, DETAIL_W - 60))
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 3)
	hr.add_child(Hearts.row(session, id, 8))
	if session.life.dating.has(id):
		hr.add_child(chip(pick(["ui_heart_sweet"]), c.text("social_dating"), "good"))
	v.add_child(hr)
	head.add_child(v)
	detail.add_child(head)
	# Chips: birthday, talked today, the week's gifts, where now.
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 3)
	chips.add_theme_constant_override("v_separation", 2)
	chips.custom_minimum_size = Vector2(DETAIL_W - 10, 0)
	var b: Dictionary = r["birthday"]
	chips.add_child(chip(pick(["icon_cake", "ui_cal_birthday"]), c.text("town_birthday", {"season": c.text("season_" + GameClock.SEASONS[int(b["season"])]), "day": int(b["day"])})))
	chips.add_child(chip(pick(["verb_talk", "ui_talk_tick"]), c.text("town_talked" if bool(r["talked"]) else "town_not_talked"), "good" if bool(r["talked"]) else ""))
	var per := session.tuning.integer("friendship.gifts_per_week")
	chips.add_child(chip(pick(["verb_give", "ui_gift_tick"]), c.text("town_gifts", {"n": int(r["gifts"]), "of": per})))
	chips.add_child(chip(pick(["icon_where", "icon_marks_map"]), t.where_now(id)))
	# How far to the next heart shows in the row itself, a quarter at a time
	# (Talking and Favors spec: hearts drawn the same everywhere, no numbers).
	detail.add_child(chips)
	# Loves and likes: what giving has taught the ranger, "?" for the rest.
	var known: Dictionary = t.gifts_known.get(id, {})
	for level in ["love", "like"]:
		var all := t.taste_list(id, level)
		if all.is_empty():
			continue
		detail.add_child(heading(c.text("town_" + level + "s")))
		var row := tile_row()
		for it in all:
			if known.get(it, "") == level:
				var ic := str(c.row("items", it).get("icon", ""))
				row.add_child(tile(ic, "", "gold", c.item_name(it)))
			else:
				row.add_child(tile(pick(["icon_unknown"]), "", "grey"))
		detail.add_child(row)
	if session.life.dating.has(id):
		add_stamp(pick(["ui_heart_sweet", "ui_heart_full"]), c.text("town_just_friends"), "", true, func() -> void: friends_asked.emit(id))


# --- the calendar ---------------------------------------------------------------------

## The day under a point on the calendar, or -1.
func _cal_day_at(p: Vector2) -> int:
	var days := session.town.calendar(session.clock.season).size()
	var rows := ceili(float(days) / CAL_COLS)
	var cw := _cal.size.x / CAL_COLS
	var ch := (_cal.size.y - 26) / rows
	if p.y < 12 or p.x < 0 or p.x >= _cal.size.x:
		return -1
	var i := int(p.x / cw) + int((p.y - 12) / ch) * CAL_COLS
	return i + 1 if i >= 0 and i < days and int((p.y - 12) / ch) < rows else -1


func _on_cal_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var d := _cal_day_at((event as InputEventMouseMotion).position)
		if d != _cal_hover:
			_cal_hover = d
			_cal.queue_redraw()


## What's on a day of the calendar, as short notes.
func cal_notes(d: Dictionary) -> PackedStringArray:
	var c := session.content
	var notes := PackedStringArray()
	for id: String in d.get("birthdays", []):
		notes.append(c.text("cal_birthday", {"name": str(c.row("townsfolk", id)["name"]).get_slice(" ", 0)}))
	if str(d.get("festival", "")) != "":
		var f := c.row("festivals", str(d["festival"]))
		notes.append(c.text("cal_festival_when", {"name": c.text(str(f["name"])), "from": GameClock.time_of(int(f["start"])), "to": GameClock.time_of(int(f["end"]))}))
	if bool(d.get("moon", false)):
		notes.append(c.text("cal_full_moon"))
	for ev: String in d.get("events", []):
		notes.append(c.text(str(c.row("calendar_events", ev)["name"])))
	return notes


func _draw_calendar() -> void:
	var on := _cal
	var c := session.clock
	var f := ThemeDB.fallback_font
	var season_name := session.content.text("season_" + c.season_name())
	on.draw_string(f, Vector2(0, 8), session.content.text("ui_calendar_title", {"season": season_name, "year": c.year}), HORIZONTAL_ALIGNMENT_CENTER, on.size.x, 8, KitStyle.TEXT_DARK)
	var days := session.town.calendar(c.season)
	var rows := ceili(float(days.size()) / CAL_COLS)
	var cw := on.size.x / CAL_COLS
	var ch := (on.size.y - 26) / rows
	for d: Dictionary in days:
		var i := int(d["day"]) - 1
		var cell := Rect2(Vector2((i % CAL_COLS) * cw, 12 + (i / CAL_COLS) * ch), Vector2(cw, ch)).grow(-1)
		on.draw_rect(cell, Color8(251, 243, 223))
		on.draw_rect(cell, Color(KitStyle.WOOD, 0.5), false, 1.0)
		if int(d["day"]) == c.day:
			on.draw_rect(cell.grow(-1), Color(0.95, 0.75, 0.3, 0.45))
		if int(d["day"]) == _cal_hover:
			on.draw_rect(cell.grow(-1), Color(KitStyle.WOOD, 0.9), false, 1.0)
		on.draw_string(f, cell.position + Vector2(3, 8), str(d["day"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, KitStyle.TEXT_DARK)
		var bx := cell.end.x - 2
		for id: String in d["birthdays"]:
			var row := session.content.row("townsfolk", id)
			var fc := face(str(row.get("sprite", "")))
			if fc != null:
				on.draw_texture_rect(fc, Rect2(Vector2(bx - 14, cell.end.y - 15), Vector2(14, 14)), false)
			bx -= 15
			var cake := pick(["icon_cake", "ui_cal_birthday"])
			if cake != "":
				on.draw_texture_rect(Art.texture(cake), Rect2(cell.position + Vector2(2, cell.size.y - 12), Vector2(10, 10)), false)
		if str(d["festival"]) != "" and Art.has_picture("ui_cal_festival"):
			on.draw_texture_rect(Art.texture("ui_cal_festival"), Rect2(cell.position + Vector2(2, cell.size.y - 12), Vector2(10, 10)), false)
		# Phase 5b: the full moon, and events heard of.
		if bool(d.get("moon", false)) and Art.has_picture("ui_cal_moon"):
			on.draw_texture_rect(Art.texture("ui_cal_moon"), Rect2(Vector2(cell.end.x - 11, cell.position.y + 1), Vector2(10, 10)), false)
		if not (d.get("events", []) as Array).is_empty() and Art.has_picture("ui_cal_event"):
			on.draw_texture_rect(Art.texture("ui_cal_event"), Rect2(Vector2(cell.end.x - 11, cell.end.y - 11), Vector2(10, 10)), false)
	# Under the grid: the day under the mouse, or today (tracker #72).
	var shown := _cal_hover if _cal_hover > 0 and _cal_hover <= days.size() else c.day
	var day: Dictionary = days[shown - 1] if shown - 1 < days.size() else {}
	var notes := cal_notes(day)
	var head := session.content.text("cal_today") if shown == c.day else session.content.text("cal_day", {"season": season_name, "day": shown})
	if notes.is_empty() and shown != c.day:
		notes.append(session.content.text("cal_nothing"))
	if not notes.is_empty():
		on.draw_string(f, Vector2(0, on.size.y - 3), head + ": " + ", ".join(notes), HORIZONTAL_ALIGNMENT_CENTER, on.size.x, 7, KitStyle.TEXT_DARK)


## Keys while the sheet is open. True when the key was used.
func handle(event: InputEvent) -> bool:
	if event.is_action_pressed("move_up") or event.is_action_pressed("move_down"):
		if page != "people" or _rows.is_empty():
			return true
		var ids := _rows.map(func(r: Dictionary) -> String: return str(r["id"]))
		var i := ids.find(selected)
		i = clampi(i + (1 if event.is_action_pressed("move_down") else -1), 0, ids.size() - 1)
		selected = str(ids[i])
		refresh()
		return true
	return false
