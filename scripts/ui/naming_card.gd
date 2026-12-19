class_name NamingCard
extends Control
## First Days (0.10.25): carving the park's name. Mark's board on the
## workbench (ui_carve_board, shown twice the size) with the name being
## typed across its middle in dark, carved letters, and little curls of wood
## (fx_wood_curls) flicking up as each letter goes in. It starts with "Dusk
## River" (AR40 question 1). Enter carves it, Esc puts it off.

signal finished(carved: bool)

const W := 480.0
const H := 270.0
const INK := Color8(60, 36, 24)
const CREAM := Color8(252, 240, 214)

var session: GameSession
var _edit: LineEdit
var _why: Label
var _board: TextureRect
var _curls: Array = []   # [sprite, age]


func setup(s: GameSession) -> void:
	session = s
	size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	var c := s.content
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.05, 0.7)
	dim.size = size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var title := _label(c.text("fd_card_title"), 16, CREAM, 3)
	title.position = Vector2(0, 30)
	title.size = Vector2(W, 20)
	_board = TextureRect.new()
	_board.texture = Art.texture("ui_carve_board") if Art.has_picture("ui_carve_board") else null
	_board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_board.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_board.size = Vector2(320, 96)
	_board.position = Vector2((W - 320) / 2.0, 62)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_board)
	_edit = LineEdit.new()
	_edit.max_length = s.tuning.integer("first_days.name_max")
	_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_edit.position = Vector2((W - 220) / 2.0, 96)
	_edit.size = Vector2(220, 26)
	_edit.add_theme_font_size_override("font_size", 16)
	_edit.add_theme_color_override("font_color", Color8(84, 46, 22))
	_edit.add_theme_color_override("caret_color", Color8(84, 46, 22))
	_edit.add_theme_color_override("font_outline_color", Color8(214, 168, 112))
	_edit.add_theme_constant_override("outline_size", 1)
	var clear := StyleBoxEmpty.new()
	_edit.add_theme_stylebox_override("normal", clear)
	_edit.add_theme_stylebox_override("focus", clear)
	_edit.text_changed.connect(_on_typed)
	_edit.text_submitted.connect(func(_t: String) -> void: _carve())
	add_child(_edit)
	var note := _label(c.text("fd_card_note"), 8, CREAM, 2)
	note.position = Vector2(60, 166)
	note.size = Vector2(W - 120, 24)
	_why = _label("", 9, Color8(255, 214, 160), 2)
	_why.position = Vector2(40, 190)
	_why.size = Vector2(W - 80, 14)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.position = Vector2(0, 214)
	row.size = Vector2(W, 22)
	add_child(row)
	for pair: Array in [["fd_card_carve", _carve], ["fd_card_cancel", _cancel]]:
		var b := Button.new()
		b.text = c.text(pair[0])
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(pair[1])
		row.add_child(b)


func _label(t: String, sz: int, col: Color, outline: int) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func open() -> void:
	_edit.text = session.content.text("ui_park_default_short")
	_edit.caret_column = _edit.text.length()
	_why.text = ""
	visible = true
	_edit.grab_focus()


func _on_typed(_t: String) -> void:
	_why.text = ""
	if not Art.has_picture("fx_wood_curls"):
		return
	var spr := Sprite2D.new()
	spr.texture = Art.texture("fx_wood_curls")
	spr.hframes = 3
	var font := _edit.get_theme_font("font")
	var wtext := font.get_string_size(_edit.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x if font != null else 0.0
	spr.position = _edit.position + Vector2(_edit.size.x / 2.0 + wtext / 2.0, 4)
	add_child(spr)
	var tw := create_tween()
	for k in 3:
		tw.tween_callback(func() -> void: spr.frame = k)
		tw.tween_interval(0.1)
	tw.tween_callback(spr.queue_free)


func _carve() -> void:
	var why := session.first.carve(_edit.text)
	if why != "":
		_why.text = session.content.text(why)
		return
	visible = false
	finished.emit(true)


func _cancel() -> void:
	visible = false
	finished.emit(false)


func handle(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or (event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE):
		_cancel()
		get_viewport().set_input_as_handled()
