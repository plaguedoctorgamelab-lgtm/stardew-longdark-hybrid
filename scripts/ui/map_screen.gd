class_name MapScreen
extends Panel
## The folded map (docs/Folded Map Spec.md): a paper map lying on a wooden
## tabletop, with one dark band for the park's name and the region's stage.
## The mouse wheel turns between three views and the walking keys move the
## paper. This is the screen only: the land and trails are MapPaper's, the
## places, names, hat and flag MapMarks's, and the plan of Humdrum MapTown's.

const VIEWS: Array[String] = ["whole", "region", "close"]
const HOME_VIEW := 1                      # it opens on the ranger's region
const BAND := Rect2(4, 29, 472, 14)
const PAPER_AT := Vector2(4, 43)
const PAPER_SIZE := Vector2(472, 225)
const BAND_COLOR := Color8(34, 32, 30)
const CARD := Color8(250, 243, 222)       # the travel card's and the legend's paper
const TABLE := Color8(128, 104, 92)        # the plank art, darkened to a tabletop
const PAN_SPEED := 190.0                  # how far the paper moves in a second
const LEGEND := Vector2(124, 104)
const TIME_COLOR := Color8(122, 78, 52)

var session: GameSession
var clip: Control                    # the park's map: its paper and all that's on it
var paper: MapPaper
var marks: MapMarks
var over: Node2D                     # what the jobs' big moments draw on
var title: Label
var stage: Label
var foot: Label                      # a line at the map's foot
var travel_card: Panel
var travel_box: VBoxContainer
var legend_tab: Button
var legend: Control
var town_sheet: Control              # the map of Humdrum, shown in town instead (tracker #41)
var town_plan: MapTown
var zoom_index := HOME_VIEW
var center := Vector2.INF            # the spot of the park in the middle of the paper
var _flourish: Array = []            # changes to draw in: [{kind, pos|landmark|place}]
var _flourish_age := 0.0
var _hover_label: Label              # the job or place under the mouse
var _keys: HBoxContainer             # X, in town: there are two maps


func setup(s: GameSession) -> void:
	session = s
	size = Vector2(480, 270)
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_build_table()
	clip = Control.new()
	clip.position = PAPER_AT
	clip.size = PAPER_SIZE
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clip)
	paper = MapPaper.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(paper)
	paper.setup(s, PAPER_SIZE)
	marks = MapMarks.new()
	paper.add_child(marks)
	marks.setup(s, paper)
	over = Node2D.new()
	over.draw.connect(_draw_over)
	clip.add_child(over)
	_build_corners()
	_build_town()
	visible = false


## The wooden tabletop, and the dark band with the map's name and the stage.
func _build_table() -> void:
	var table := TextureRect.new()
	table.texture = Art.texture("town_boards")
	table.stretch_mode = TextureRect.STRETCH_TILE
	table.size = size
	table.modulate = TABLE
	table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(table)
	var band := Control.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.draw.connect(func() -> void:
		band.draw_rect(Rect2(BAND.position + Vector2(2, 2), Vector2(BAND.size.x, BAND.size.y + PAPER_SIZE.y)), Color(0, 0, 0, 0.35))
		band.draw_rect(BAND, BAND_COLOR))
	add_child(band)
	title = _label(self, Rect2(BAND.position + Vector2(7, 0), Vector2(230, BAND.size.y)), 9, KitStyle.CREAM)
	stage = _label(self, Rect2(BAND.position + Vector2(BAND.size.x - 237, 0), Vector2(230, BAND.size.y)), 7, KitStyle.CREAM)
	stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## What lies over the paper: compass, travel card, legend, the foot's line.
func _build_corners() -> void:
	var compass := Sheet._pic("map_compass", Vector2(PAPER_SIZE.x - 22, 6), Vector2(16, 16))
	# A patch of bare paper under it, so it reads over the color too.
	var bare := Panel.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(MapPaper.PAPER, 0.85)
	box.set_corner_radius_all(11)
	bare.add_theme_stylebox_override("panel", box)
	bare.position = compass.position - Vector2(3, 3)
	bare.size = Vector2(22, 22)
	bare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(bare)
	clip.add_child(compass)
	travel_card = Panel.new()
	travel_card.add_theme_stylebox_override("panel", _card())
	clip.add_child(travel_card)
	travel_box = VBoxContainer.new()
	travel_box.position = Vector2(6, 3)
	travel_box.add_theme_constant_override("separation", 0)
	travel_card.add_child(travel_box)
	legend = Control.new()
	legend.size = LEGEND
	legend.position = PAPER_SIZE - LEGEND - Vector2(6, 21)
	legend.visible = false
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	legend.draw.connect(_draw_legend)
	clip.add_child(legend)
	legend_tab = Button.new()
	legend_tab.text = session.content.text("map_legend")
	legend_tab.focus_mode = Control.FOCUS_NONE
	legend_tab.add_theme_font_size_override("font_size", 7)
	for st: String in ["normal", "hover", "pressed"]:
		legend_tab.add_theme_stylebox_override(st, _card(st == "hover"))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		legend_tab.add_theme_color_override(c, MapMarks.TEXT)
	# It stays as it was left until the game is quit.
	legend_tab.pressed.connect(func() -> void: legend.visible = not legend.visible)
	clip.add_child(legend_tab)
	legend_tab.size = Vector2(42, 12)
	legend_tab.position = PAPER_SIZE - legend_tab.size - Vector2(6, 6)
	foot = _label(clip, Rect2(60, PAPER_SIZE.y - 18, PAPER_SIZE.x - 120, 14), 8, MapMarks.RED)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_color_override("font_outline_color", MapPaper.PAPER)
	foot.add_theme_constant_override("outline_size", 4)
	_hover_label = Label.new()
	_hover_label.add_theme_font_size_override("font_size", 7)
	_hover_label.add_theme_stylebox_override("normal", KitStyle.tag())
	_hover_label.visible = false
	_hover_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(_hover_label)


func _build_town() -> void:
	town_sheet = paper.blank_sheet()
	town_sheet.position = PAPER_AT
	town_sheet.visible = false
	add_child(town_sheet)
	town_plan = MapTown.new()
	town_plan.setup(session)
	town_plan.position = ((PAPER_SIZE - MapTown.TOWN_VIEW) / 2.0).round()
	town_sheet.add_child(town_plan)
	_keys = HBoxContainer.new()
	_keys.position = Vector2(BAND.get_center().x - 50, BAND.position.y + 1)
	_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_keys)
	Sheet.fill_keys(_keys, [[["X"], session.content.text("key_town_map")]])
	Sheet._ignore_mouse(_keys)


func _label(on: Control, box: Rect2, px: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = box.position
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(l)
	l.size = box.size
	# Its line is taller than the box: the words still sit in the middle.
	l.position.y += (box.size.y - l.size.y) / 2.0 if box.size.y > 0.0 else 0.0
	return l


func _card(lit: bool = false) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color.WHITE if lit else CARD
	b.border_color = MapPaper.INK
	b.set_border_width_all(1)
	b.shadow_color = Color(MapPaper.INK, 0.3)
	b.shadow_offset = Vector2(1, 1)
	b.shadow_size = 1
	return b


## Does ahead, while a game is loading, all that the map would otherwise do
## when it first opens, so it opens at once (Folded Map Spec, line 1).
func get_ready() -> void:
	center = Vector2.INF      # not where another game left it
	paper.patch_trails()
	paper.refresh()
	for v: String in ["whole", "close", "region"]:
		paper.show_view(v)
		marks.place()
	session.travel.get_ready()


## The trail travel card: the places the ranger can walk to in one go, and
## how long each takes. Click one to walk there. There's no card when there's
## nowhere to walk to.
func _fill_travel(page: int = 0) -> void:
	for c in travel_box.get_children():
		travel_box.remove_child(c)
		c.queue_free()
	var pages := session.travel.in_pages(session.travel.travel_options())
	var opts: Array = pages[page]
	travel_card.visible = not opts.is_empty()
	if opts.is_empty():
		return
	var f := ThemeDB.fallback_font
	var wide := 84.0
	for o: Dictionary in opts:
		wide = maxf(wide, f.get_string_size(session.travel.travel_name(o["id"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 48.0)
	_label(travel_box, Rect2(), 8, MapMarks.TEXT).text = session.content.text("ui_travel_title")
	for o: Dictionary in opts:
		var id: String = o["id"]
		var m := int(o["minutes"])
		var b := _row(session.travel.travel_name(id), session.content.text("ui_hours_minutes", {"h": m / 60, "m": m % 60}), wide)
		b.set_meta("place", id)
		b.pressed.connect(func() -> void:
			close()
			session.travel.travel_to(id))
		travel_box.add_child(b)
	# The rest are one click away, and back again.
	if pages.size() > 1:
		var next := (page + 1) % pages.size()
		var left := 0
		for i in range(page + 1, pages.size()):
			left += (pages[i] as Array).size()
		var turn := _row(session.content.text("ui_travel_near") if next == 0 else session.content.text("ui_travel_more", {"n": left}), "", wide)
		turn.set_meta("place", "")
		turn.pressed.connect(func() -> void:
			_fill_travel(next)
			_put_card())
		travel_box.add_child(turn)
	travel_card.size = travel_box.get_combined_minimum_size() + Vector2(12, 7)


## Puts the travel card in the corner where it covers the least.
func _put_card() -> void:
	if not travel_card.visible:
		return
	var s := travel_card.size
	var best := INF
	for at: Vector2 in [Vector2(6, 6), Vector2(6, PAPER_SIZE.y - s.y - 6), Vector2(PAPER_SIZE.x - s.x - 6, 26), Vector2(PAPER_SIZE.x - s.x - 6, PAPER_SIZE.y - s.y - 24)]:
		var n := marks.covered_by(Rect2(at - marks.position, s))
		if n < best:
			best = n
			travel_card.position = at


func _row(words: String, time: String, wide: float) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(wide, 11)
	for st: String in ["normal", "hover", "pressed", "focus"]:
		var box: StyleBox = StyleBoxEmpty.new()
		if st == "hover":
			box = StyleBoxFlat.new()
			(box as StyleBoxFlat).bg_color = Color(MapPaper.TRAIL, 0.2)
		b.add_theme_stylebox_override(st, box)
	_label(b, Rect2(1, 0, wide - 2, 11), 7, MapMarks.TEXT if time != "" else TIME_COLOR).text = words
	var t := _label(b, Rect2(1, 0, wide - 2, 11), 7, TIME_COLOR)
	t.text = time
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return b


## Hints for landmarks not yet mapped: {center, radius, text}.
static func hints(s: GameSession) -> Array:
	var out := []
	for r: Dictionary in s.content.rows("landmarks"):
		if not r.has("hint") or s.map.is_landmark_mapped(r["id"]):
			continue
		if not s.surveys.hint_known(r["id"]) or s.map.sighted.has(r["id"]):
			continue
		var hint: Dictionary = r["hint"]
		var off := Vector2(float(hint["offset"][0]), float(hint["offset"][1]))
		out.append({"id": str(r["id"]), "center": s.world.landmark_pos(r["id"]) + off, "radius": float(hint["radius"]), "text": s.content.text(hint["text"])})
	# Talking and Favors: what people told the ranger about places.
	if s.talking != null:
		out.append_array(s.talking.town_news.map_circles())
	# A lost party: a rough circle around where they were last seen.
	var lost := s.park_work.lost_hint()
	if not lost.is_empty():
		out.append(lost)
	var hikers := s.far.lost_hint()
	if not hikers.is_empty():
		out.append(hikers)
	return out


## The regions the map names, borders and draws: the opened ones, in order.
static func opened(s: GameSession) -> Array[String]:
	return s.regions.region_ids().filter(s.regions.is_open)


## Opens the map on the region the ranger is in, or on a spot; in town its
## plan, unless the park's was asked for.
func open(park: bool = false, at: Vector2 = Vector2.INF) -> void:
	var town := session.place.in_town() and not park
	town_sheet.visible = town
	clip.visible = not town
	stage.visible = not town
	_keys.visible = session.place.in_town()
	visible = true
	if town:
		title.text = session.content.text("map_town_title")
		town_plan.queue_redraw()
		return
	title.text = session.first.shown_name()
	paper.refresh()
	_flourish = []
	zoom_index = HOME_VIEW
	if at != Vector2.INF:
		center = at
	elif session.marker_visible() or session.place.in_town() or center == Vector2.INF:
		center = paper.region_middle(session.regions.region_at(_ranger_pos()))
	foot.text = "" if session.marker_visible() or session.place.in_town() else session.content.text("map_lost")
	_fill_travel()
	_layout()


## Opens the map centred on a point (a job's next step), with a ring
## pulsing round it and the step named at the foot (tracker #22).
func open_at(p: Vector2, text: String = "") -> void:
	open_flourish([{"kind": "reveal", "pos": p}], text)


## The jobs' big moment: the map opens on what changed, with a ring drawn
## round each, and a line at the foot says what happened.
func open_flourish(changes: Array, text: String) -> void:
	var pts: Array = changes.map(_change_pos).filter(func(p: Vector2) -> bool: return p != Vector2.INF)
	var at := Vector2.INF
	if not pts.is_empty():
		at = pts.reduce(func(sum: Vector2, p: Vector2) -> Vector2: return sum + p, Vector2.ZERO) / pts.size()
	open(true, at)
	_flourish = changes
	_flourish_age = 0.0
	foot.text = text


func _change_pos(ch: Dictionary) -> Vector2:
	match str(ch["kind"]):
		"rumor":
			for h: Dictionary in hints(session):
				if str(h.get("id", "")) == str(ch["landmark"]):
					return h["center"]
			return Vector2.INF
		"sight":
			return session.world.landmark_pos(str(ch["landmark"]))
		"reveal":
			return ch["pos"]
		"travel":
			var places := session.travel.travel_places()
			return places.get(str(ch["place"]), Vector2.INF)
	return Vector2.INF


func _ranger_pos() -> Vector2:
	if session.place.in_town():
		return session.visit.gate_front()
	return marks.ranger_pos()


## Puts the view asked for on the paper, with `center` in its middle as near
## as the land's edges allow.
func _layout() -> void:
	paper.show_view(VIEWS[zoom_index])
	marks.place()
	_move()
	_put_card()


func _move() -> void:
	var all := Vector2(MapPaper.picture_size(paper.bounds.size, paper.scale_dots))
	var room := PAPER_SIZE / MapPaper.DOT
	var whole := VIEWS[zoom_index] == "whole"
	if not whole:
		center = center.clamp(Vector2(paper.bounds.position), Vector2(paper.bounds.end))
	paper.scroll(Vector2((all.x - room.x) / 2.0, all.y - room.y - 8.0) if whole else paper.dot_of(center) - room / 2.0)
	marks.scroll()
	over.position = marks.position
	over.queue_redraw()
	stage.text = _stage_text()


## "Lantern Meadows: sketched", for the region in the middle of the paper.
func _stage_text() -> String:
	if VIEWS[zoom_index] == "whole":
		return session.content.text("map_whole")
	var id := session.regions.region_at(center)
	var how := session.regions.stage(id)
	if how == "closed":
		return session.content.text("map_stage_closed")
	return session.content.text("map_region_stage", {"region": session.region_banner.name_of(id), "stage": session.content.text("map_stage_" + how)})


## The rings round what changed, and what the lab's keys show.
func _draw_over() -> void:
	var t := clampf(_flourish_age / 1.2, 0.0, 1.0)
	for ch: Dictionary in _flourish:
		var p := _change_pos(ch)
		if p != Vector2.INF:
			over.draw_arc(paper.dot_of(p) * MapPaper.DOT, 11.0 + 4.0 * sin(_flourish_age * 5.0), 0.0, TAU * t, 32, MapMarks.RED, 1.5)
	if session.debug_show_visitors:
		for party: Dictionary in session.park.visitors.parties:
			over.draw_rect(Rect2(paper.dot_of(party["pos"]) * MapPaper.DOT - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.9, 0.2, 0.6))
		for bd: Dictionary in session.park.badgers:
			over.draw_rect(Rect2(paper.dot_of(Vector2(bd["tile"])) * MapPaper.DOT - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.2, 0.2, 0.2))


## What the map's marks mean, drawn as the map draws them.
func _draw_legend() -> void:
	legend.draw_style_box(_card(), Rect2(Vector2.ZERO, LEGEND))
	var f := ThemeDB.fallback_font
	var rows := ["pencil", "color", "dig", "flag", "told", "seen", "you"]
	for i in rows.size():
		var at := Vector2(14, 10 + i * 12)
		match rows[i]:
			"pencil":
				for k in 4:
					legend.draw_line(at + Vector2(-9 + k * 5, 0), at + Vector2(-6 + k * 5, 0), MapPaper.PENCIL, 0.75)
			"color":
				legend.draw_line(at - Vector2(9, 0), at + Vector2(9, 0), MapPaper.TRAIL, 1.0)
			"dig":
				MapMarks.draw_gap(legend, at - Vector2(8, -1), at + Vector2(8, 1))
			"flag":
				MapMarks.draw_flag(legend, at + Vector2(-2, 5))
			"told":
				MapMarks.draw_circle_by_hand(legend, at, 4.5)
			"seen":
				MapMarks.draw_cross(legend, at)
			"you":
				MapMarks.draw_hat(legend, at)
		legend.draw_string(f, at + Vector2(14, 2.5), session.content.text("map_legend_" + rows[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, MapMarks.TEXT)
	legend.draw_line(Vector2(6, LEGEND.y - 16), Vector2(LEGEND.x - 6, LEGEND.y - 16), Color(MapPaper.INK, 0.25), 0.5)
	legend.draw_string(f, Vector2(6, LEGEND.y - 6), session.content.text("map_legend_keys"), HORIZONTAL_ALIGNMENT_LEFT, -1, 6, TIME_COLOR)


func pan(dir: Vector2, delta: float) -> void:
	if dir == Vector2.ZERO or VIEWS[zoom_index] == "whole":
		return
	center += dir * PAN_SPEED / MapPaper.DOT * delta / paper.scale_dots
	_move()


## The mouse wheel: closer or further.
func change_zoom(step: int) -> void:
	var to := clampi(zoom_index + step, 0, VIEWS.size() - 1)
	if to != zoom_index:
		zoom_index = to
		_layout()


func close() -> void:
	visible = false


## X in town turns to the other map.
func handle(event: InputEvent) -> bool:
	if not event.is_action_pressed("interact") or not session.place.in_town():
		return false
	switch_maps()
	return true


## X in town: from Humdrum's plan to the park's map, and back.
func switch_maps() -> void:
	if session.place.in_town():
		open(town_sheet.visible)


func _process(delta: float) -> void:
	if not visible:
		paper.patch_trails(1)
		return
	if town_sheet.visible:
		return
	pan(Input.get_vector("move_left", "move_right", "move_up", "move_down"), delta)
	if not _flourish.is_empty():
		_flourish_age += delta
		over.queue_redraw()
	_hover()


## Hovering a job's flag or dot shows its name and next step; a place, its name.
func _hover() -> void:
	var mp := clip.get_local_mouse_position()
	var best := {}
	var best_d := 7.0
	for m: Dictionary in marks.jobs + marks.named:
		var d := ((m["at"] as Vector2) * MapPaper.DOT + marks.position).distance_to(mp)
		if d < best_d:
			best_d = d
			best = m
	_hover_label.visible = not best.is_empty()
	if _hover_label.visible:
		_hover_label.text = str(best["name"]) + ("\n" + str(best["step"]) if best.has("step") else "")
		_hover_label.reset_size()
		_hover_label.position = (mp + Vector2(6, -_hover_label.size.y - 2)).clamp(Vector2.ZERO, PAPER_SIZE - _hover_label.size)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not BAND.merge(Rect2(PAPER_AT, PAPER_SIZE)).has_point(mb.position):
			close()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			switch_maps()   # the X of the mouse
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and clip.visible:
			change_zoom(1)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and clip.visible:
			change_zoom(-1)


## The actions that close it, besides Esc and the key that opened it (ScreenStack).
func closing_keys() -> Array:
	return ["open_map", "backpack", "cancel"]


## Which page of the game menu it is (ScreenStack).
func menu_page() -> String:
	return "map"
