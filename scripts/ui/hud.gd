class_name Hud
extends CanvasLayer
## The plain on-screen display: date, time, weather symbol, energy and warmth
## bars, the item bar along the bottom, a line for messages and the survey
## progress.

const SLOT := 18

var moon_icon: TextureRect
var face: TextureButton          # Phase 7: the ranger's face beside the clock (A full life)
signal face_clicked
var session: GameSession
var root: Control
var date_label: Label
var time_label: Label
var weather_icon: TextureRect
var energy_bar: ProgressBar
var warmth_bar: ProgressBar
var status_label: Label
var message_label: Label
var survey_bar: ProgressBar
var slot_panels: Array[Panel] = []
var slot_icons: Array[TextureRect] = []
var slot_counts: Array[Label] = []
var slot_keys: Array[Label] = []
var debug_label: Label
var money_label: Label
var tip: Panel                  # the hover hint, beside the mouse
var tip_label: Label
## Where words start on a paper tag (past its string hole) and the room left
## for its pointed end.
const TAG_LEFT := 8.0
const TAG_RIGHT := 5.0

var world_hint: String = ""     # what X does at the thing under the mouse (set by main)
## The name over the thing the ranger faces and can use (set by main): a
## stove, a chest, a person in town. look_at is its top middle on screen.
var look_text: String = ""
var look_at: Vector2 = Vector2.ZERO
var look_tag: Panel             # kept for older callers: never shown (0.7.19)
var look_label: Label
## The action chip (the cozy UI plan, 0.7.19): one fixed plate just above
## the item bar, in place of the tags that floated over the world. It says
## what X does at what the ranger faces, what's under the pointer, or what
## the item-bar slot under the pointer is.
var action_chip: PanelContainer
var _chip_key: Control
var _chip_label: Label
## New ideas: Mark's toast card slides in at the top right, one at a time.
var toast: Panel
var _toast_pic: TextureRect
var _toast_title: Label
var _toast_name: Label
var _toasts: Array = []          # [picture, name] waiting
var _toast_time: float = 0.0
const SURVEY_BAR := Vector2(80, 6)
const CHIP_Y := 224.0
const TOAST_SECONDS := 4.0
const MSG_WIDTH := 300.0         # messages wrap at this width
const TOAST := Vector2(124, 46)
const MSG_BOTTOM := 248.0        # just above the item bar
var _bar_hover: int = -1        # the item-bar slot under the mouse, or -1
var _message_time: float = 0.0


var _places: Array = []            # the places the bar shows: slots, or the belt's pegs
var _turn: Control              # beside it: Q, and what the other side holds


## The item bar: the first backpack slots (tuned, 10), or the belt's tools
## (Tools and Keys), one row, each marked with the number key that holds it.
func rebuild_slots() -> void:
	_places = session.hands.bar()
	_bar_hover = -1
	if _turn != null:
		_turn.queue_free()
	_turn = _turn_mark()
	for n: Node in slot_panels + slot_icons + slot_counts + slot_keys:
		n.queue_free()
	slot_panels.clear()
	slot_icons.clear()
	slot_counts.clear()
	slot_keys.clear()
	var n := _places.size()
	var reach := session.hands.bar_reach().size()
	var x0 := (480 - SLOT * n) / 2.0
	_turn.position = Vector2(x0 - _turn.size.x - 2, 252)
	for i in n:
		var at: int = _places[i]
		var p := Panel.new()
		p.position = Vector2(x0 + i * SLOT, 250)
		p.size = Vector2(SLOT, SLOT)
		# Hover a slot to see what C does with it here; click to hold it.
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.mouse_entered.connect(func() -> void: _bar_hover = at)
		p.mouse_exited.connect(func() -> void:
			if _bar_hover == at:
				_bar_hover = -1)
		p.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				session.hands.hold_at(at))
		p.add_theme_stylebox_override("panel", KitStyle.peg(false))
		root.add_child(p)
		var icon := TextureRect.new()
		icon.position = p.position + Vector2(1, 1)
		_fit_icon(icon)
		root.add_child(icon)
		var cnt := _label(p.position + Vector2(9, 7))
		KitStyle.over_world(cnt)
		cnt.add_theme_constant_override("outline_size", 2)
		var key := _label(p.position + Vector2(1, -2))
		key.text = str((i + 1) % 10) if i < reach else ""
		key.add_theme_font_size_override("font_size", 6)
		KitStyle.over_world(key)
		key.add_theme_constant_override("outline_size", 2)
		slot_panels.append(p)
		slot_icons.append(icon)
		slot_counts.append(cnt)
		slot_keys.append(key)


## The other side's picture with its key, just left of the bar.
func _turn_mark() -> Control:
	var row := Control.new()
	row.size = Vector2(26, 14)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			session.hands.turn_bar())
	root.add_child(row)
	row.add_child(Sheet.key_cap("Q"))
	var other := Sheet._pic("item_backpack" if session.hands.tools_up() else "item_hammer", Vector2(13, 1), Vector2(12, 12))
	other.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(other)
	return row


func setup(s: GameSession, theme: Theme) -> void:
	session = s
	layer = 5
	root = Control.new()
	root.theme = theme
	root.size = Vector2(480, 270)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# The clock hangs on a small routed-wood sign; the wallet is a patch.
	var box := Panel.new()
	# Mark's sign hangs on short chains along its top: the words sit below them.
	var art_sign := Art.has_picture("ui_clock_sign")
	box.position = Vector2(398, 0 if art_sign else 2)
	box.size = Vector2(80, 42 if art_sign else 34)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", KitStyle.wood_sign())
	root.add_child(box)
	var top := 9.0 if art_sign else 3.0
	date_label = _label(Vector2(403, top))
	time_label = _label(Vector2(403, top + 10))
	status_label = _label(Vector2(403, top + 20))
	for l: Label in [date_label, time_label, status_label]:
		l.add_theme_color_override("font_color", KitStyle.CREAM)
	var mbox := Panel.new()
	mbox.position = Vector2(398, 43 if art_sign else 37)
	mbox.size = Vector2(80, 12)
	mbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mbox.add_theme_stylebox_override("panel", KitStyle.patch())
	root.add_child(mbox)
	# The wallet, a coin and the number (O6a).
	if Art.has_picture("icon_coin"):
		root.add_child(Sheet._pic("icon_coin", Vector2(403, 44 if art_sign else 38), Vector2(10, 10)))
	money_label = _label(Vector2(416, 42 if art_sign else 37))
	money_label.add_theme_color_override("font_color", KitStyle.GOLD)
	moon_icon = TextureRect.new()
	moon_icon.position = Vector2(445, 20 if art_sign else 16)
	moon_icon.size = Vector2(12, 12)
	moon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(moon_icon)
	weather_icon = TextureRect.new()
	weather_icon.position = Vector2(458, 19 if art_sign else 15)
	_fit_icon(weather_icon)
	root.add_child(weather_icon)
	# Phase 7: the face, left of the clock's sign. A click opens the journal.
	face = TextureButton.new()
	# 0.10.17 (tracker #120): half as big again, so the mood reads.
	face.position = Vector2(348, 2)
	face.size = Vector2(48, 48)
	face.ignore_texture_size = true
	face.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.focus_mode = Control.FOCUS_NONE
	face.tooltip_text = s.content.text("wb_face_tip")
	face.pressed.connect(func() -> void: face_clicked.emit())
	face.visible = false
	root.add_child(face)

	energy_bar = _bar(Vector2(462, 196), Color(0.95, 0.8, 0.2))
	warmth_bar = _bar(Vector2(448, 196), Color(0.95, 0.4, 0.25))
	var el := _label(Vector2(461, 258))
	el.text = "E"
	var wl := _label(Vector2(447, 258))
	wl.text = "W"
	KitStyle.over_world(el)
	KitStyle.over_world(wl)

	rebuild_slots()

	# 0.10.7 (tracker #92): messages sit on a small wooden plate, stay up
	# longer for longer lines, and wait their turn instead of replacing
	# each other.
	# 0.10.17 (tracker #115, #121, #124): on cream paper with dark words,
	# wrapped onto more lines rather than spilling past the plate, and up
	# long enough to read.
	_msg_plate = Panel.new()
	_msg_plate.add_theme_stylebox_override("panel", KitStyle.paper())
	_msg_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_msg_plate.visible = false
	root.add_child(_msg_plate)
	message_label = _label(Vector2(0, 236))
	message_label.size = Vector2(MSG_WIDTH, 10)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.add_theme_color_override("font_color", KitStyle.TEXT_DARK)
	# The hover hint: what X does at the thing under the mouse, or what C does
	# with the item-bar slot under it.
	tip = Panel.new()
	tip.add_theme_stylebox_override("panel", KitStyle.tag())
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip.visible = false
	root.add_child(tip)
	tip_label = Label.new()
	# Clear of the tag's string hole on its left (tracker #39: the hole and
	# string crossed out the first letter).
	tip_label.position = Vector2(TAG_LEFT, 0)
	tip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_label.add_theme_color_override("font_color", KitStyle.TEXT_DARK)
	tip.add_child(tip_label)
	tip.visible = false
	look_tag = Panel.new()
	look_tag.add_theme_stylebox_override("panel", KitStyle.tag())
	look_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	look_tag.visible = false
	root.add_child(look_tag)
	_build_chip()
	_build_toast()
	look_label = Label.new()
	look_label.position = Vector2(TAG_LEFT, 0)
	look_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	look_label.add_theme_color_override("font_color", KitStyle.TEXT_DARK)
	look_tag.add_child(look_label)
	survey_bar = _bar(Vector2(200, 226), Color8(250, 204, 72))   # gold: green could not be seen on grass (#289)
	survey_bar.fill_mode = ProgressBar.FILL_BEGIN_TO_END
	survey_bar.max_value = 1.0
	# A bar is at least as tall as its words would be, even with none.
	survey_bar.add_theme_font_size_override("font_size", 1)
	survey_bar.size = SURVEY_BAR
	survey_bar.visible = false
	debug_label = _label(Vector2(2, 2))
	KitStyle.over_world(debug_label)
	debug_label.visible = false

	feed.name = "msg"
	feed.min_seconds = session.tuning.num("messages.min_seconds")
	feed.most_shown = session.tuning.integer("messages.most_shown")
	feed.most_waiting = session.tuning.integer("messages.most_waiting")
	feed.read_seconds = 1.0
	feed.stale_minutes = session.tuning.integer("messages.stale_minutes")
	feed.history = session.message_log
	session.message.connect(show_message)
	session.surveys.survey_changed.connect(func(active: bool, progress: float) -> void:
		survey_bar.visible = active
		survey_bar.value = progress)


func _build_chip() -> void:
	action_chip = PanelContainer.new()
	action_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Art.has_picture("ui_chip"):
		var b := StyleBoxTexture.new()
		b.texture = Art.texture("ui_chip")
		b.set_texture_margin_all(5)
		b.content_margin_left = 9
		b.content_margin_right = 14   # clear of the leaf drawn at its end
		b.content_margin_top = 2
		b.content_margin_bottom = 2
		action_chip.add_theme_stylebox_override("panel", b)
	else:
		action_chip.add_theme_stylebox_override("panel", KitStyle._box(Color8(246, 232, 200), KitStyle.WOOD_DARK, 1, 3, 3))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chip_key = Sheet.key_cap("X")
	h.add_child(_chip_key)
	_chip_label = Label.new()
	_chip_label.add_theme_font_size_override("font_size", 7)
	_chip_label.add_theme_color_override("font_color", KitStyle.TEXT_DARK)
	_chip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_chip_label)
	action_chip.add_child(h)
	action_chip.visible = false
	root.add_child(action_chip)


func _build_toast() -> void:
	toast = Panel.new()
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.size = TOAST
	toast.position = Vector2(480 - 128, 60)
	if Art.has_picture("ui_toast_idea"):
		var b := StyleBoxTexture.new()
		b.texture = Art.texture("ui_toast_idea")
		b.region_rect = Rect2(24, 0, 49, 28)   # the drawn paper, without the clear sides
		b.texture_margin_left = 13   # its lamp
		b.texture_margin_top = 10
		b.texture_margin_right = 9
		b.texture_margin_bottom = 7
		toast.add_theme_stylebox_override("panel", b)
	else:
		toast.add_theme_stylebox_override("panel", KitStyle._box(Color8(255, 250, 240), KitStyle.WOOD, 1, 3))
	# Plain paper over the lines drawn in the middle, which would stretch.
	var plain := ColorRect.new()
	plain.color = Color8(255, 250, 240)
	plain.position = Vector2(4, 9)
	plain.size = TOAST - Vector2(11, 14)
	plain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_child(plain)
	_toast_pic = TextureRect.new()
	_toast_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_toast_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_toast_pic.position = Vector2(8, 15)
	_toast_pic.size = Vector2(16, 16)
	_toast_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_child(_toast_pic)
	_toast_title = Label.new()
	_toast_title.position = Vector2(30, 9)
	_toast_title.add_theme_font_size_override("font_size", 6)
	_toast_title.add_theme_color_override("font_color", Color8(180, 60, 40))
	_toast_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_child(_toast_title)
	_toast_name = Label.new()
	_toast_name.position = Vector2(30, 17)
	_toast_name.size = Vector2(TOAST.x - 38, 22)
	_toast_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # a long name takes two lines (#278)
	_toast_name.max_lines_visible = 2
	_toast_name.add_theme_constant_override("line_spacing", 0)
	_toast_name.add_theme_font_size_override("font_size", 8)
	_toast_name.add_theme_color_override("font_color", KitStyle.TEXT_DARK)
	_toast_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_child(_toast_name)
	toast.visible = false
	root.add_child(toast)


## Queues a toast card: a picture and a name ("Lantern refit").
func show_toast(picture: String, name: String) -> void:
	_toasts.append([picture, name])


func _update_toast(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
		# Slides in from the right edge, then fades.
		var t := TOAST_SECONDS - _toast_time
		toast.position.x = 480 - 128 + maxf(0.0, 1.0 - t * 4.0) * 130.0
		toast.modulate.a = clampf(_toast_time / 0.5, 0.0, 1.0)
		return
	toast.visible = false
	if _toasts.is_empty():
		return
	var next: Array = _toasts.pop_front()
	_toast_pic.texture = Art.texture(str(next[0])) if Art.has_picture(str(next[0])) else null
	_toast_title.text = session.content.text("toast_new_idea")
	_toast_name.text = str(next[1])
	_toast_time = TOAST_SECONDS
	toast.visible = true


func _label(pos: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	return l


func _bar(pos: Vector2, color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.position = pos
	b.size = Vector2(10, 60)
	b.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP
	b.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	b.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.08, 0.08, 0.85)
	bg.border_color = Color(0.3, 0.2, 0.15)
	bg.set_border_width_all(1)
	b.add_theme_stylebox_override("background", bg)
	root.add_child(b)
	return b


var _msg_plate: Panel
## 0.10.28 (tracker #138, #142): lines come through one feed: in order, up
## to three at once on the plate, prompt, held while a talk is up, and let
## go rather than shown late somewhere else.
var feed := MessageFeed.new()
var talk_up := false            # a talk or its reply row is up (main sets it)


func show_message(text: String) -> void:
	if text.is_empty() or session == null:
		return
	feed.history = session.message_log
	feed.push(text, session.message_place(), session.message_minute(), _msg_length(text))
	_update_messages(0.0)


func _msg_length(text: String) -> float:
	return clampf(4.0 + text.length() / 10.0, 5.0, 14.0)


func _update_messages(delta: float) -> void:
	if feed.update(delta, talk_up, session.message_place(), session.message_minute()):
		var lines: PackedStringArray = []
		for e: Dictionary in feed.shown:
			lines.append(str(e["text"]))
		if lines.is_empty():
			_msg_plate.visible = false
			message_label.text = ""
		else:
			_put_message("\n".join(lines))
	var most := 0.0
	for e: Dictionary in feed.shown:
		most = maxf(most, float(e["left"]))
	_message_time = most
	# Under a talk the plate steps aside; its lines wait for the talk to end.
	var up := not feed.shown.is_empty() and not talk_up
	_msg_plate.visible = up
	message_label.visible = up
	var a := clampf(most, 0.0, 1.0)
	message_label.modulate.a = a
	_msg_plate.modulate.a = a


func _put_message(text: String) -> void:
	message_label.text = text
	var f := message_label.get_theme_font("font")
	var fs := message_label.get_theme_font_size("font_size")
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if f != null else 200.0
	w = minf(ceilf(w) + 6.0, MSG_WIDTH)
	# The plate is as tall as the lines the label really wraps into, not a
	# guess from the font (tracker #129: a last word could spill below it).
	message_label.size = Vector2(w, 0)
	var lh := f.get_height(fs) + message_label.get_theme_constant("line_spacing") if f != null else 10.0
	var lines := maxi(1, message_label.get_line_count())
	var h := ceilf(maxf(lh * lines, message_label.get_minimum_size().y))
	message_label.size = Vector2(w, h)
	message_label.position = Vector2(roundf((480.0 - w) / 2.0), MSG_BOTTOM - 4.0 - h)
	_msg_plate.size = Vector2(w + 14.0, h + 8.0)
	_msg_plate.position = message_label.position - Vector2(7, 4)
	_msg_plate.visible = true


func _process(delta: float) -> void:
	if session == null:
		return
	if survey_bar.visible:
		survey_bar.value = session.surveys.progress()
	var c := session.clock
	date_label.text = session.content.text("hud_date", {"weekday": session.content.text("day_" + c.weekday_key()), "season": session.content.text("season_" + c.season_name()).substr(0, 3), "day": c.day, "year": c.year})
	time_label.text = c.time_text()
	face.visible = session.wellbeing.is_full()
	if face.visible:
		var pic := session.wardrobe.face_sheet(session.wellbeing.face)
		if Art.has_picture(pic):
			face.texture_normal = Art.texture(pic)
	money_label.text = ContentDB.thousands(session.park.money.wallet)
	weather_icon.texture = Art.texture(session.weather_icon())
	# Phase 5b: the moon's phase beside the clock at night.
	var night := Daylight.is_night(session.tuning, c.season_name(), c.minute)
	moon_icon.visible = night and Art.has_picture("hud_moon") and not session.place.in_building()
	if moon_icon.visible:
		var at := AtlasTexture.new()
		at.atlas = Art.texture("hud_moon")
		at.region = Rect2(session.creatures.moon_phase() * 12, 0, 12, 12)
		moon_icon.texture = at
	energy_bar.max_value = session.needs.max_energy()
	energy_bar.value = session.needs.energy
	warmth_bar.max_value = session.needs.max_warmth()
	warmth_bar.value = session.needs.warmth
	_flash(energy_bar, "energy")
	_flash(warmth_bar, "warmth")
	var st: PackedStringArray = []
	if session.needs.is_exhausted():
		st.append(session.content.text("hud_exhausted"))
	if session.needs.is_chilled():
		st.append(session.content.text("hud_chilled"))
	status_label.text = " ".join(st)
	var tremble := session.forage.compass_trembling()
	if session.hands.tools_up() != (int(_places[0]) >= Inventory.BELT):
		rebuild_slots()
	for i in slot_icons.size():
		var s := session.backpack.slot(_places[i])
		slot_icons[i].position = slot_panels[i].position + Vector2(1, 1)
		if s.is_empty():
			slot_icons[i].texture = null
			slot_counts[i].text = ""
		else:
			slot_icons[i].texture = Art.texture(session.content.row("items", s["item"])["icon"])
			slot_counts[i].text = str(s["count"]) if int(s["count"]) > 1 else ""
			# The compass needle trembles near something buried.
			if tremble and session.family_of(s["item"]) == "compass":
				slot_icons[i].position += Vector2(randi_range(-1, 1), 0)
		var held: bool = _places[i] == session.selected_slot
		if slot_panels[i].get_meta("held", false) != held:
			slot_panels[i].set_meta("held", held)
			slot_panels[i].add_theme_stylebox_override("panel", KitStyle.peg(held))
	_update_tip()
	_update_toast(delta)
	_update_messages(delta)
	debug_label.visible = session.debug_overlay
	if session.debug_overlay:
		var t := session.place.park_tile()
		var ch := session.world.chunk_of(t)
		debug_label.text = "tile %d,%d  chunk %d,%d  %s  %s  fps %d" % [t.x, t.y, ch.x, ch.y, session.ground_here(), session.current_weather(), Engine.get_frames_per_second()]


## The action chip: the item-bar slot under the pointer first, then what
## the ranger faces, then what X does at the thing under the pointer.
## Hidden when there is nothing to say. Nothing floats over the world.
func _update_tip() -> void:
	tip.visible = false
	look_tag.visible = false
	var text := ""
	var key := ""
	if _bar_hover >= 0:
		var item := session.backpack.item_at(_bar_hover)
		if item != "":
			text = session.content.item_name(item)
			var h := session.guide.use_hint(item)
			if h != "":
				text += "  ·  " + h
	elif look_text != "":
		key = "X"
		text = look_text
	elif Settings.tips_showing(session.clock.absolute_day(), session.tuning.integer("ui.hover_tip_days")):
		text = world_hint
		if text.length() > 3 and text[1] == ":" and text[0] in ["X", "C", "E"]:
			key = text[0]
			text = text.substr(2).strip_edges()
		elif text != "":
			key = "X"   # a job's verb on its own ("Pick it up")
	action_chip.visible = text != ""
	if not action_chip.visible:
		_lift_survey_bar(_msg_plate.position.y if _msg_plate.visible else CHIP_Y)
		return
	_chip_key.visible = key != ""
	if key != "":
		(_chip_key as Label).text = key
	_chip_label.text = text.replace("\n", "  ·  ")
	action_chip.reset_size()
	# Above the message when one is up, so neither covers the other.
	var y := CHIP_Y
	if _msg_plate.visible:
		y = minf(CHIP_Y, _msg_plate.position.y - action_chip.size.y - 1.0)
	action_chip.position = Vector2(round((480.0 - action_chip.size.x) / 2.0), y)
	_lift_survey_bar(y)


## The survey's bar sits just above whatever else is up (#268).
func _lift_survey_bar(top: float) -> void:
	survey_bar.size = SURVEY_BAR
	survey_bar.position.y = top - survey_bar.size.y - 3.0


## Icons are drawn at 32 x 32 and shown in a 16-unit slot; the screen is
## scaled up, so all their detail still shows.
static func _fit_icon(r: TextureRect) -> void:
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size = Vector2(16, 16)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE


## A bar nearly gone flashes (the last warning before passing out); with
## motion off it is only brighter.
func _flash(bar: ProgressBar, which: String) -> void:
	var c := Color.WHITE
	if session.needs.warned(which) == 2:
		var on := not Settings.flag("motion") or fmod(Time.get_ticks_msec() / 1000.0, session.tuning.num("ui.bar_flash_seconds")) < session.tuning.num("ui.bar_flash_seconds") / 2.0
		c = Color(2.0, 2.0, 2.0) if on else Color(0.6, 0.6, 0.6)
	bar.modulate = c
