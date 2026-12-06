class_name QuietCard
extends Control
## First Days (0.10.25): a small wooden card in the middle of the screen,
## over a dimmed game, closed by any key or click. The resume card (the
## park's name, the day and time, the pinned job) and the close-up of a
## thing (a picture with a line under it) both use it. The game waits while
## it's up.

signal closed

const W := 480.0
const H := 270.0
const WOOD_DARK := Color8(92, 58, 34)
const WOOD_MID := Color8(150, 100, 58)
const CREAM := Color8(252, 240, 214)
const INK := Color8(60, 36, 24)

var _panel: PanelContainer
var _box: VBoxContainer
var _opened_at: int = 0


func setup() -> void:
	size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.05, 0.6)
	dim.size = size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = WOOD_MID
	sb.border_color = WOOD_DARK
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 4)
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_child(_box)


## Opens with a title, lines under it, a picture (or "") and the foot line.
func open(title: String, lines: PackedStringArray, picture: String, foot: String) -> void:
	for c in _box.get_children():
		c.queue_free()
	if picture != "" and Art.has_picture(picture):
		var tr := TextureRect.new()
		tr.texture = Art.texture(picture)
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var t := tr.texture
		var k := 2.0 if t.get_height() * 2 <= 170 else 1.0
		tr.custom_minimum_size = Vector2(t.get_width(), t.get_height()) * k
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.add_child(tr)
	if title != "":
		_box.add_child(_label(title, 16, CREAM, 3))
	for l in lines:
		_box.add_child(_label(l, 9, CREAM, 2))
	if foot != "":
		var f := _label(foot, 7, Color8(236, 214, 170), 2)
		f.modulate.a = 0.85
		_box.add_child(f)
	_panel.reset_size()
	await get_tree().process_frame
	_panel.reset_size()
	_panel.position = ((Vector2(W, H) - _panel.size) / 2.0).floor()
	_opened_at = Time.get_ticks_msec()
	visible = true


func _label(t: String, sz: int, col: Color, outline: int) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(260, 0)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Any key or click carries on (after a breath, so a held key doesn't skip it).
func handle(event: InputEvent) -> void:
	if Time.get_ticks_msec() - _opened_at < 250:
		return
	var key := event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo
	var click := event is InputEventMouseButton and (event as InputEventMouseButton).pressed
	if key or click:
		visible = false
		get_viewport().set_input_as_handled()
		closed.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		handle(event)
