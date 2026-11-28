class_name SignInSheet
extends Control
## After New Game: the park's sign-in sheet on its clipboard (Improvements
## Spec, section 1; Mark's Art Request 30 picture). One line for the
## ranger's name, up to 16 letters. Enter goes on once there is a name;
## Escape goes back to the title.

signal signed(ranger_name: String)
signal cancelled

const W := 480.0
const H := 270.0
const INK := Color8(40, 44, 60)
const MAX_LETTERS := 16

var content: ContentDB
var line: LineEdit
var hint: Label
var _sheet: TextureRect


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
	hint = Label.new()
	hint.text = content.text("sign_in_hint")
	hint.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	hint.add_theme_color_override("font_outline_color", Color8(26, 22, 32))
	hint.add_theme_constant_override("outline_size", 3)
	hint.add_theme_font_size_override("font_size", 8)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(0, _sheet.position.y + sz.y + 6)
	hint.size = Vector2(W, 12)
	add_child(hint)
	visible = false


func open() -> void:
	line.text = ""
	visible = true
	line.grab_focus.call_deferred()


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
	visible = false
	signed.emit(n)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		visible = false
		get_viewport().set_input_as_handled()
		cancelled.emit()
