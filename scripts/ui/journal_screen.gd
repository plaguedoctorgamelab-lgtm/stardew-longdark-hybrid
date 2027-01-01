class_name JournalScreen
extends Control
## Phase 7, A full life: the ranger's journal, open on Mark's notebook
## spread (Art Request 33, K1). Two pages it shows:
## - "How I'm doing", the check-in page (H, the face by the clock, or the
##   menu's Journal patch): a little sky for each of Body, Mind and Heart
##   with a line or two in the ranger's own words, which way things are
##   heading, a gentle look ahead when something is slipping, the week's day
##   off, and the way to play.
## - The weekly page, on waking on a week's first morning: a picture and a
##   quote, the week just gone in a line or two, the day off to choose, and
##   something to carry this week. Enter or the stamp closes it in one go.
## No numbers anywhere: the page reads like a journal, never a dashboard.

signal closed
signal skills_wanted

const PAGE_AT := Vector2(80, 44)
const INK := Color8(58, 44, 40)
const SOFT := Color8(110, 92, 80)
# Inside the pages' red rules (#262: words over a rule were hard to read).
const LEFT := Rect2(116, 56, 114, 150)    # the left page's writing space
const RIGHT := Rect2(250, 56, 118, 150)
const SKY_X := 104.0    # the skies are pictures: they may lie over the rule

var session: GameSession
var kind: String = "checkin"   # "checkin", "weekly", "evening", "entries", "handbook", "season" or "year"
var _chosen: Array = []        # the evening page's lines picked
var _hb_page: String = "welcome"
const HANDBOOK_PAGES: Array[String] = ["welcome", "body", "mind", "heart", "low_day", "day_off"]
var _box: Control              # everything written on the pages, rebuilt each time
var _intent: LineEdit
var _quote_id: String = ""


func setup(s: GameSession) -> void:
	session = s
	size = Vector2(480, 270)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.size = size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var page := TextureRect.new()
	page.position = PAGE_AT
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Art.has_picture("journal_page"):
		page.texture = Art.texture("journal_page")
	else:
		var p := Panel.new()
		p.position = PAGE_AT
		p.size = Vector2(320, 173)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(p)
	add_child(page)
	_box = Control.new()
	_box.size = size
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)


func open_checkin() -> void:
	kind = "checkin"
	visible = true
	_build()


func open_weekly() -> void:
	kind = "weekly"
	visible = true
	_build()


## Phase 7b: the evening page, before bed. Writing (or not) goes on to sleep.
func open_evening() -> void:
	kind = "evening"
	_chosen = []
	visible = true
	_build()


func open_page(k: String) -> void:
	kind = k
	visible = true
	_build()


func close() -> void:
	if not visible:
		return
	visible = false
	session.people.page_closed(kind, {"intent": _intent.text if _intent != null else "", "quote": _quote_id, "lines": _chosen.duplicate()})
	closed.emit()


func _build() -> void:
	for c: Node in _box.get_children():
		c.queue_free()
	_intent = null
	if kind == "weekly":
		_weekly()
	elif kind == "evening":
		_evening()
	elif kind == "entries":
		_entries()
	elif kind == "handbook":
		_handbook()
	elif kind == "season":
		_season()
	elif kind == "year":
		_year()
	elif session.wellbeing.is_full():
		_checkin()
	else:
		_job_page()


# --- pieces ---------------------------------------------------------------------------------

func _label(t: String, at: Vector2, w: float, sz: int = 8, col: Color = INK, centre: bool = false) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("line_spacing", -1)
	if centre:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(l)
	# Wrapping needs the width set once the label is in place.
	l.custom_minimum_size = Vector2(w, 0)
	l.position = at
	l.size = Vector2(w, 0)
	return l


func _pic(name: String, at: Vector2, sz: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.position = at
	r.size = sz
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Art.has_picture(name):
		r.texture = Art.texture(name)
	_box.add_child(r)
	return r


func _button(t: String, at: Vector2, w: float, on: bool, action: Callable, enabled: bool = true) -> Button:
	var b := Button.new()
	b.text = ("[" + t + "]") if on else t
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.disabled = not enabled
	b.clip_text = true
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.add_theme_font_size_override("font_size", 7)
	b.add_theme_color_override("font_color", Color8(40, 97, 67) if on else INK)
	b.add_theme_color_override("font_hover_color", Color8(40, 97, 67))
	b.add_theme_color_override("font_pressed_color", Color8(40, 97, 67))
	b.add_theme_color_override("font_disabled_color", Color(INK, 0.35))
	b.pressed.connect(action)
	_box.add_child(b)
	b.custom_minimum_size = Vector2(w, 11)
	b.position = at
	b.size = Vector2(w, 11)
	return b


## How tall a label will be once wrapped, so the next can go under it.
func _h(l: Label) -> float:
	var f := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	if f == null:
		return 10.0
	return maxf(8.0, f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x, fs).y - 1.0)


func _day_name(weekday: int) -> String:
	return session.content.text("day_" + Town.DAYS[posmod(weekday, 7)])


# --- the check-in page ----------------------------------------------------------------------

func _checkin() -> void:
	var wb := session.wellbeing
	var c := session.content
	var data := wb.checkin()
	_label(c.text("wb_checkin_title"), LEFT.position + Vector2(0, -2), LEFT.size.x, 10, INK, true)
	var y := LEFT.position.y + 14
	for th: String in Wellbeing.THREADS:
		var row: Dictionary = data[th]
		_pic("sky_thread_" + str(row["sky"]), Vector2(SKY_X, y), Vector2(40, 20))
		_pic("thread_" + th, Vector2(SKY_X + 30, y + 12), Vector2(12, 12))
		_label(c.text("wb_thread_" + th), Vector2(SKY_X, y + 22), 40, 7, SOFT, true)
		var lines: Array = row["lines"]
		if not lines.is_empty():
			_label(str(lines[0]), Vector2(SKY_X + 45, y - 1), LEFT.end.x - SKY_X - 45, 7)
		y += 46
	# The right page: which way things are heading, a look ahead, the week.
	var r := RIGHT.position
	_label(c.text("wb_lately"), r + Vector2(0, -2), RIGHT.size.x, 10, INK, true)
	var ry := r.y + 14
	# A second line for one thread, when there is one, then the trend.
	var more: Array = []
	for th: String in Wellbeing.THREADS:
		var lines: Array = data[th]["lines"]
		if lines.size() > 1 and more.is_empty():
			more.append(str(lines[1]))
	for t: String in more + [str(data["trend"]), str(data["ahead"]), str(data.get("memory", ""))]:
		if t == "":
			continue
		var l := _label(t, Vector2(r.x, ry), RIGHT.size.x, 7)
		ry += _h(l) + 4
	ry = maxf(ry + 4, r.y + 68)
	var off_line := c.text("wb_today_off") if wb.is_day_off() else c.text("wb_week_off", {"day": _day_name(wb.off_day - wb.week_start)})
	if wb.off_day < session.clock.absolute_day():
		off_line = c.text("wb_week_off_had")
	var l2 := _label(off_line, Vector2(r.x, ry), RIGHT.size.x, 7)
	ry += _h(l2) + 3
	if wb.intention != "":
		var l3 := _label(c.text("wb_carrying", {"text": wb.intention}), Vector2(r.x, ry), RIGHT.size.x, 7, SOFT)
		ry += _h(l3) + 3
	_comforts(Vector2(r.x, RIGHT.end.y - 60))
	_mode_line(Vector2(r.x, RIGHT.end.y - 36))


## The way to play, and the switch (it takes effect next week).
func _mode_line(at: Vector2) -> void:
	var wb := session.wellbeing
	var c := session.content
	var now := c.text("wb_mode_" + wb.mode)
	var t := c.text("wb_mode_is", {"mode": now})
	if wb.pending_mode != "":
		t = c.text("wb_mode_next", {"mode": now, "next": c.text("wb_mode_" + wb.pending_mode)})
	_label(t, at, RIGHT.size.x, 7, SOFT)
	var other := "job" if wb.mode_shown() == "full" else "full"
	_button(c.text("wb_switch_to", {"mode": c.text("wb_mode_" + other)}), at + Vector2(0, 14), RIGHT.size.x, false, func() -> void:
		wb.choose_mode(other)
		_build())


## Just the job: no check-in, only the way to play and its switch.
func _job_page() -> void:
	var c := session.content
	_label(c.text("wb_journal_title"), LEFT.position + Vector2(0, -2), LEFT.size.x, 10, INK, true)
	_label(c.text("wb_job_page"), LEFT.position + Vector2(0, 16), LEFT.size.x, 8)
	_comforts(RIGHT.position + Vector2(0, 10))
	_mode_line(RIGHT.position + Vector2(0, 40))


## Phase 7b: what's being read, the hobbies, and the way to earlier pages
## and the handbook.
func _comforts(at: Vector2) -> void:
	var c := session.content
	var pt := session.pastimes
	var y := at.y
	var b := pt.book_to_read()
	if b != "":
		_label(c.text("wb_reading_now", {"book": c.row("ranger_books", b)["title"]}), Vector2(at.x, y), RIGHT.size.x, 7, SOFT)
		y += 10
	_button(c.text("wb_btn_entries"), Vector2(at.x, y), 45, false, func() -> void: open_page("entries"))
	_button(c.text("wb_btn_handbook"), Vector2(at.x + 46, y), 50, false, func() -> void: open_page("handbook"))
	_button(c.text("ui_skills_title"), Vector2(at.x + 97, y), 22, false, func() -> void:
		close()
		skills_wanted.emit())


# --- the evening page (7b) ------------------------------------------------------------------

func _evening() -> void:
	var c := session.content
	_label(c.text("wb_evening_title"), LEFT.position + Vector2(0, -2), LEFT.size.x, 10, INK, true)
	var prompt := _label(c.text("wb_evening_prompt"), LEFT.position + Vector2(0, 14), LEFT.size.x, 7, SOFT)
	var y := LEFT.position.y + 14 + _h(prompt) + 4.0
	for line: Variant in session.pastimes.evening_lines():
		var l := str(line)
		var on := _chosen.has(l)
		var b := _button(("x  " if on else "o  ") + l, Vector2(LEFT.position.x, y), LEFT.size.x, on, func() -> void:
			if _chosen.has(l):
				_chosen.erase(l)
			else:
				_chosen.append(l)
			_build())
		b.clip_text = false
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		# As tall as its words wrap to, so the next starts clear of them.
		var tall := maxf(12.0, b.get_theme_font("font").get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, LEFT.size.x, b.get_theme_font_size("font_size")).y)
		b.custom_minimum_size = Vector2(LEFT.size.x, tall)
		b.size = Vector2(LEFT.size.x, tall)
		y += tall + 4.0
	var r := RIGHT.position
	# The last pages, newest at the foot, as many whole ones as the page has
	# room for above its buttons (tracker #235: they ran over them).
	var most := RIGHT.size.y - 22.0
	var texts: Array[String] = []
	for k in range(session.pastimes.entries.size() - 1, maxi(-1, session.pastimes.entries.size() - 3), -1):
		var e: Dictionary = session.pastimes.entries[k]
		var probe := _label(_day_label(int(e["day"])) + "\n" + "\n".join(e["lines"]), r, RIGHT.size.x, 7, SOFT)
		var tall := _h(probe) + 6.0
		var lines: Array = (e["lines"] as Array).duplicate()
		while tall > most and texts.is_empty() and lines.size() > 1:
			lines.pop_back()
			probe.text = _day_label(int(e["day"])) + "\n" + "\n".join(lines)
			tall = _h(probe) + 6.0
		if tall <= most:
			texts.push_front(probe.text)
			most -= tall
		_box.remove_child(probe)
		probe.free()
	var shown := 0.0
	for text: String in texts:
		shown += _h(_label(text, Vector2(r.x, r.y + shown), RIGHT.size.x, 7, SOFT)) + 6.0
	_button(c.text("wb_evening_skip"), Vector2(r.x, RIGHT.end.y - 16), 60, false, func() -> void:
		_chosen = []
		close())
	_button(c.text("wb_evening_write"), Vector2(r.x + RIGHT.size.x - 60, RIGHT.end.y - 16), 60, true, close)


func _day_label(d: int) -> String:
	var c := session.content
	var dps := session.clock.days_per_season()
	return "%s %d" % [c.text("season_" + GameClock.SEASONS[(d / dps) % 4]), d % dps + 1]


# --- earlier pages (7b) ---------------------------------------------------------------------

func _entries() -> void:
	var c := session.content
	_label(c.text("wb_entries_title"), LEFT.position + Vector2(0, -2), LEFT.size.x, 10, INK, true)
	var es: Array = session.pastimes.entries
	if es.is_empty():
		_label(c.text("wb_entries_none"), LEFT.position + Vector2(0, 16), LEFT.size.x, 7, SOFT)
	var pages := [[LEFT.position + Vector2(0, 14), LEFT.size.x, LEFT.end.y], [RIGHT.position, RIGHT.size.x, RIGHT.end.y - 16]]
	var pi := 0
	var y: float = (pages[0][0] as Vector2).y
	for i in range(es.size() - 1, -1, -1):
		var e: Dictionary = es[i]
		var t := _day_label(int(e["day"])) + "\n" + "\n".join(e["lines"])
		var at: Vector2 = pages[pi][0]
		var l := _label(t, Vector2(at.x, y), float(pages[pi][1]), 7)
		if y + _h(l) > float(pages[pi][2]):
			l.queue_free()
			pi += 1
			if pi >= pages.size():
				break
			y = (pages[pi][0] as Vector2).y
			l = _label(t, Vector2((pages[pi][0] as Vector2).x, y), float(pages[pi][1]), 7)
		y += _h(l) + 6
	_button(c.text("wb_btn_back"), Vector2(RIGHT.position.x + RIGHT.size.x - 40, RIGHT.end.y - 12), 40, false, func() -> void: open_page("checkin"))


# --- the season page (7c) -----------------------------------------------------------------

func _season() -> void:
	var c := session.content
	var pp := session.people
	_pic("week_%s_1" % session.clock.season_name(), Vector2(LEFT.position.x + (LEFT.size.x - 96) / 2.0, LEFT.position.y), Vector2(96, 64))
	_label(c.text("wb_season_last"), Vector2(LEFT.position.x, LEFT.position.y + 70), LEFT.size.x, 9, INK, true)
	var y := LEFT.position.y + 84
	for l: String in pp.season_lines():
		var lb := _label(l, Vector2(LEFT.position.x, y), LEFT.size.x, 7)
		y += _h(lb) + 3
	var r := RIGHT.position
	_label(c.text("wb_season_title"), r + Vector2(0, -2), RIGHT.size.x, 10, INK, true)
	_label(c.text("wb_season_aim"), Vector2(r.x, r.y + 14), RIGHT.size.x, 7, SOFT)
	var ry := r.y + 34
	for id: String in pp.aim_options():
		var aid := id
		var b := _button(c.text("pt_aim_" + id).left(1).to_upper() + c.text("pt_aim_" + id).substr(1), Vector2(r.x, ry), RIGHT.size.x, false, func() -> void:
			pp.choose_aim(aid)
			close())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		ry += 12
	_button(c.text("wb_season_none"), Vector2(r.x, RIGHT.end.y - 16), RIGHT.size.x, false, func() -> void:
		pp.choose_aim("")
		close())


# --- the ranger's year (7c) ------------------------------------------------------------------

func _year() -> void:
	var c := session.content
	_pic("review_ranger_year", Vector2(LEFT.position.x + (LEFT.size.x - 96) / 2.0, LEFT.position.y + 4), Vector2(96, 64))
	_label(c.text("wb_year_title"), Vector2(LEFT.position.x, LEFT.position.y + 74), LEFT.size.x, 10, INK, true)
	var lines: Array = []
	for e: Dictionary in session.pastimes.entries.slice(maxi(0, session.pastimes.entries.size() - 3)):
		lines.append_array(e["lines"])
	var y := LEFT.position.y + 92
	for l: Variant in lines.slice(0, 4):
		var lb := _label(str(l), Vector2(LEFT.position.x, y), LEFT.size.x, 7, SOFT)
		y += _h(lb) + 2
	var text := session.people.year_section()
	var parts := text.split("\n\n")
	var body := "\n\n".join(Array(parts).slice(1, parts.size()).filter(func(p: String) -> bool: return not p.begins_with("\"")))
	_label(body, RIGHT.position, RIGHT.size.x, 7)


# --- the handbook (7b) ----------------------------------------------------------------------

func _handbook() -> void:
	var c := session.content
	_pic("handbook_cover", LEFT.position, Vector2(28, 35))
	_label(c.text("wb_handbook_title"), LEFT.position + Vector2(32, 0), LEFT.size.x - 32, 8, INK)
	_label(c.text("wb_handbook_sub"), LEFT.position + Vector2(32, 22), LEFT.size.x - 32, 7, SOFT)
	var y := LEFT.position.y + 40
	for pg: String in HANDBOOK_PAGES:
		var pp := pg
		var b := _button(c.text("wb_hb_%s_title" % pg), Vector2(LEFT.position.x, y), LEFT.size.x, pg == _hb_page, func() -> void:
			_hb_page = pp
			_build())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		y += 12
	_pic("handbook_" + _hb_page, Vector2(LEFT.end.x - 34, LEFT.end.y - 34), Vector2(32, 32))
	var r := RIGHT.position
	_label(c.text("wb_hb_%s_title" % _hb_page), r + Vector2(0, -2), RIGHT.size.x, 9, INK, true)
	_label(c.text("wb_hb_%s_text" % _hb_page), r + Vector2(0, 14), RIGHT.size.x, 7)
	_button(c.text("wb_btn_back"), Vector2(r.x + RIGHT.size.x - 40, RIGHT.end.y - 12), 40, false, func() -> void: open_page("checkin"))


# --- the weekly page ----------------------------------------------------------------------

func _weekly() -> void:
	var wb := session.wellbeing
	var c := session.content
	var q := wb.weekly_quote()
	_quote_id = str(q.get("id", ""))
	_pic(wb.weekly_picture(), Vector2(LEFT.position.x + (LEFT.size.x - 96) / 2.0, LEFT.position.y), Vector2(96, 64))
	if not q.is_empty():
		var l := _label(str(q["text"]).replace(" / ", "\n"), Vector2(LEFT.position.x, LEFT.position.y + 70), LEFT.size.x, 7, INK, true)
		_label(c.text("wb_quote_by", {"by": str(q["by"])}), Vector2(LEFT.position.x, LEFT.position.y + 72 + _h(l)), LEFT.size.x, 7, SOFT, true)
	var r := RIGHT.position
	_label(c.text("wb_week_title"), r + Vector2(0, -2), RIGHT.size.x, 10, INK, true)
	var y := r.y + 13
	if wb.switched_on:
		var ls := _label(c.text("wb_starting_full"), Vector2(r.x, y), RIGHT.size.x, 7)
		y += _h(ls) + 2
	for line: String in wb.look_back():
		var l := _label(line, Vector2(r.x, y), RIGHT.size.x, 7)
		y += _h(l) + 2
	y = maxf(y + 2, r.y + 52)
	var fest := wb.festival_this_week()
	_label(c.text("wb_choose_off_fest", {"festival": session.festivals.name_of(str(fest["id"]))}) if not fest.is_empty() else c.text("wb_choose_off"), Vector2(r.x, y), RIGHT.size.x, 7, SOFT)
	y += 11
	var chosen := wb.off_day - wb.week_start
	if fest.is_empty():
		for d in 7:
			var dd := d
			_button(_day_name(d).left(2), Vector2(r.x + d * RIGHT.size.x / 7.0, y), 16, d == chosen, func() -> void:
				wb.choose_day_off(dd)
				_build(), wb.week_start + d >= session.clock.absolute_day())
		y += 15
	else:
		for o: Array in wb.week_options():
			var dd := int(o[0])
			_button(c.text(str(o[1]), {"day": _day_name(dd)}), Vector2(r.x, y), RIGHT.size.x, dd == chosen, func() -> void:
				wb.choose_day_off(dd)
				_build(), wb.week_start + dd >= session.clock.absolute_day())
			y += 13
		y += 2
	_label(c.text("wb_carry_prompt"), Vector2(r.x, y), RIGHT.size.x, 7, SOFT)
	y += 10
	_intent = LineEdit.new()
	_intent.position = Vector2(r.x, y)
	_intent.size = Vector2(RIGHT.size.x, 12)
	_intent.max_length = 60
	_intent.placeholder_text = c.text("wb_carry_placeholder")
	_intent.flat = true
	_intent.text = wb.intention
	_intent.add_theme_font_size_override("font_size", 7)
	_intent.add_theme_color_override("font_color", INK)
	_intent.add_theme_color_override("font_placeholder_color", Color(INK, 0.4))
	for st: String in ["normal", "focus", "read_only"]:
		_intent.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_intent.text_submitted.connect(func(_t: String) -> void: close())
	_box.add_child(_intent)
	_button(c.text("wb_week_done"), Vector2(r.x + RIGHT.size.x - 50, RIGHT.end.y - 16), 50, true, close)


## Keys while open: Enter or Escape closes (the weekly page in one tap);
## H closes the check-in page.
func handle(event: InputEvent) -> bool:
	if _intent != null and _intent.has_focus():
		return false   # writing: only Esc closes
	if kind == "season" and event.is_action_pressed("cancel"):
		session.people.choose_aim("")
		close()
		return true
	if kind in ["entries", "handbook"] and event.is_action_pressed("cancel"):
		open_page("checkin")
		return true
	if kind == "evening" and event.is_action_pressed("cancel"):
		_chosen = []
	if event.is_action_pressed("cancel") or event.is_action_pressed("confirm") or event.is_action_pressed("journal") or event.is_action_pressed("ui_accept"):
		close()
		return true
	return false


## Which page of the game menu it is (ScreenStack).
func menu_page() -> String:
	return "journal" if kind == "checkin" else ""
