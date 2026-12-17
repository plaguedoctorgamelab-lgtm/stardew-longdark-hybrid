class_name SignInSheet
extends Control
## After New Game: the park's sign-in sheet on its clipboard (Improvements
## Spec, section 1; Mark's Art Request 30 picture), then (Phase 7) how to
## play, in plain steps:
## 1. the name, up to 16 letters, on the sheet's line; Enter goes on;
## 2. the way to play: two big cards, A full life or Just the job, each
##    saying what it means (0.10.6: in 0.10.0 this was a small line on the
##    sheet that was easy to miss);
## 3. for A full life only: the usual day off and a favourite season.
## Arrow keys move, Enter chooses, Escape goes back a step (from the name,
## back to the title).

signal signed(ranger_name: String)
signal cancelled

const W := 480.0
const H := 270.0
const INK := Color8(40, 44, 60)
const GREEN := Color8(40, 97, 67)
const MAX_LETTERS := 16

var content: ContentDB
var line: LineEdit
var hint: Label
var _sheet: TextureRect
var step: String = "name"        # "name", "mode" or "life"
var ranger_name: String = ""
var mode: String = "full"
var day_off: int = 6
var season: int = 0
var _panel: Panel
var _box: Control


func setup(c: ContentDB) -> void:
	content = c
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.1, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_sheet = TextureRect.new()
	var tex: Texture2D = Art.texture("ui_sign_in_sheet")
	_sheet.texture = tex
	_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sz := Vector2(tex.get_width(), tex.get_height()) if tex != null else Vector2(200, 140)
	_sheet.size = sz
	_sheet.position = (Vector2(W, H) - sz) / 2.0 - Vector2(0, 8)
	add_child(_sheet)
	line = LineEdit.new()
	line.max_length = MAX_LETTERS
	line.placeholder_text = content.text("sign_in_placeholder")
	line.flat = true
	line.caret_blink = true
	line.add_theme_color_override("font_color", INK)
	line.add_theme_color_override("caret_color", INK)
	line.add_theme_color_override("font_placeholder_color", Color(INK, 0.4))
	line.add_theme_font_size_override("font_size", 12)
	# The name sits on the sheet's ruled line.
	line.position = _sheet.position + Vector2(26, sz.y * 0.555 - 16)
	line.size = Vector2(sz.x - 52, 16)
	for st: String in ["normal", "focus", "read_only"]:
		line.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	line.text_submitted.connect(_on_submit)
	add_child(line)
	# Steps two and three: a framed card over the sheet.
	_panel = Panel.new()
	_panel.size = Vector2(340, 200)
	_panel.position = ((Vector2(W, H) - _panel.size) / 2.0 - Vector2(0, 6)).round()
	KitStyle.frame(_panel)
	_panel.visible = false
	add_child(_panel)
	_box = Control.new()
	_box.size = _panel.size
	_panel.add_child(_box)
	hint = Label.new()
	hint.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	hint.add_theme_color_override("font_outline_color", Color8(26, 22, 32))
	hint.add_theme_constant_override("outline_size", 3)
	hint.add_theme_font_size_override("font_size", 8)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(0, 233)
	hint.size = Vector2(W, 12)
	add_child(hint)
	visible = false


func open() -> void:
	line.text = ""
	ranger_name = ""
	mode = "full"
	day_off = 6
	season = 0
	visible = true
	_go("name")


## The name as signed: trimmed, the first letter a capital.
static func tidy(s: String) -> String:
	var t := s.strip_edges().left(MAX_LETTERS)
	if t == "":
		return ""
	return t.left(1).to_upper() + t.substr(1)


func _on_submit(text: String) -> void:
	var n := tidy(text)
	if n == "":
		hint.text = content.text("sign_in_needs_name")
		return
	ranger_name = n
	_go("mode")


func _go(s: String) -> void:
	step = s
	var naming := s == "name"
	_sheet.visible = naming
	line.visible = naming
	line.editable = naming
	_panel.visible = not naming
	hint.text = content.text("sign_in_hint" if naming else "sign_in_hint_choose")
	if naming:
		line.grab_focus.call_deferred()
	else:
		# M0 fix 2: only a field that has focus gives it up (no engine error).
		# The cards are drawn either way (0.11.8: in 0.11.6 they were drawn
		# only while the name line still had focus, and Return takes it away).
		if line.has_focus():
			line.release_focus()
		_build()


func choose_mode(m: String) -> void:
	mode = m
	if m == "job":
		_finish()
	else:
		_go("life")


func _finish() -> void:
	visible = false
	signed.emit(ranger_name)


# --- the cards ----------------------------------------------------------------------------

func _build() -> void:
	for c: Node in _box.get_children():
		c.queue_free()
	if step == "mode":
		_title(content.text("sign_in_how", {"name": ranger_name}))
		_card(Vector2(14, 34), "full")
		_card(Vector2(174, 34), "job")
	else:
		_title(content.text("sign_in_life_title"))
		_label(content.text("sign_in_day_off_q"), Vector2(16, 36), 8, INK)
		for d in 7:
			var dd := d
			_pick(content.text("day_" + Town.DAYS[d]), Vector2(16 + d * 44, 50), 40, d == day_off, func() -> void:
				day_off = dd
				_build())
		_label(content.text("sign_in_season_q"), Vector2(16, 82), 8, INK)
		for k in 4:
			var kk := k
			_pick(content.text("season_" + GameClock.SEASONS[k]), Vector2(16 + k * 77, 96), 72, k == season, func() -> void:
				season = kk
				_build())
		_label(content.text("sign_in_life_note"), Vector2(16, 126), 7, Color(INK, 0.7), 308)
		var b := _pick(content.text("sign_in_begin"), Vector2(_panel.size.x - 96, _panel.size.y - 30), 80, true, _finish)
		b.add_theme_font_size_override("font_size", 10)


func _title(t: String) -> void:
	var l := _label(t, Vector2(0, 10), 11, INK, _panel.size.x)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _label(t: String, at: Vector2, sz: int, col: Color, w: float = 0.0) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if w > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(l)
	l.position = at
	if w > 0.0:
		l.custom_minimum_size = Vector2(w, 0)
		l.size = Vector2(w, 0)
	return l


## A big card for a way to play: its name and what it means. The chosen one
## (A full life to start with) has a green edge; Enter takes it.
func _card(at: Vector2, m: String) -> void:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.position = at
	b.size = Vector2(152, 126)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color8(252, 246, 230)
	sb.border_color = GREEN if m == mode else Color8(190, 170, 140)
	sb.set_border_width_all(3 if m == mode else 1)
	sb.set_corner_radius_all(4)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.border_color = GREEN
	for st: String in ["normal", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.pressed.connect(func() -> void: choose_mode(m))
	_box.add_child(b)
	var t := Label.new()
	t.text = content.text("wb_mode_" + m)
	t.add_theme_font_size_override("font_size", 11)
	t.add_theme_color_override("font_color", GREEN)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(t)
	t.position = Vector2(0, 8)
	t.size = Vector2(152, 14)
	var d := Label.new()
	d.text = content.text("sign_in_desc_" + m)
	d.add_theme_font_size_override("font_size", 7)
	d.add_theme_color_override("font_color", INK)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(d)
	d.position = Vector2(10, 28)
	d.custom_minimum_size = Vector2(132, 0)
	d.size = Vector2(132, 0)


func _pick(t: String, at: Vector2, w: float, on: bool, action: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 8)
	var sb := StyleBoxFlat.new()
	sb.bg_color = GREEN if on else Color8(252, 246, 230)
	sb.border_color = GREEN if on else Color8(190, 170, 140)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.border_color = GREEN
	for st: String in ["normal", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	for st: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(st, Color8(252, 246, 230) if on else INK)
	b.pressed.connect(action)
	_box.add_child(b)
	b.position = at
	b.custom_minimum_size = Vector2(w, 18)
	b.size = Vector2(w, 18)
	return b


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		match step:
			"name":
				visible = false
				cancelled.emit()
			"mode":
				_go("name")
			"life":
				_go("mode")
		return
	if step == "mode":
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
			mode = "job" if mode == "full" else "full"
			_build()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			choose_mode(mode)
	elif step == "life" and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_finish()
