class_name ChoiceScreen
extends Panel
## A short list to pick from with the mouse: recipes at the workbench, at a
## fire (cooking) or anywhere (personal crafting), a specialty, or the place a
## sign should name. Recipe lists stay open so several things can be made; a
## single choice closes the list.

signal chosen(kind: String, option_id: String)

var session: GameSession
var kind: String = ""
var title_label: Label
var hint_label: Label
var list: VBoxContainer
var _stay_open: bool = false
var scroll: ScrollContainer
var face: TextureRect
var grid: GridContainer
var person: String = ""          # who the choice is about, when it's talk

const BIG := Rect2(60, 20, 360, 230)
const TALK := Rect2(34, 150, 412, 92)


func setup(s: GameSession) -> void:
	session = s
	size = BIG.size
	position = BIG.position
	KitStyle.frame(self)
	title_label = Label.new()
	title_label.position = Vector2(8, 4)
	add_child(title_label)
	hint_label = Label.new()
	hint_label.position = Vector2(8, size.y - 14)
	hint_label.text = s.content.text("ui_close_hint")
	add_child(hint_label)
	# Long lists (crafting with every magic version) scroll.
	scroll = ScrollContainer.new()
	scroll.position = Vector2(8, 18)
	scroll.size = Vector2(size.x - 16, size.y - 36)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	scroll.add_child(list)
	# Talking to someone (tracker #122): a low box along the bottom, their
	# picture on the left and the choices on the right, in two columns.
	face = TextureRect.new()
	face.position = Vector2(6, 6)
	face.size = Vector2(64, 64)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.visible = false
	add_child(face)
	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 2)
	grid.visible = false
	scroll.add_child(grid)
	visible = false


## options: [{"id", "label"}]
func open(choice_kind: String, title: String, options: Array, stay_open: bool = false) -> void:
	kind = choice_kind
	_stay_open = stay_open
	person = person_of(choice_kind)
	_layout(person != "")
	title_label.text = title
	hint_label.text = session.content.text("ui_craft_hint" if stay_open else "ui_close_hint")
	_fill(options)
	visible = true


## The townsperson a choice is about ("talk:gus", "ask:gus", "invday:gus:…"),
## or "".
func person_of(choice_kind: String) -> String:
	var parts := choice_kind.split(":")
	if parts.size() < 2 or not parts[0] in TALK_KINDS:
		return ""
	var p := parts[1]
	return p if session.content.has("townsfolk", p) else ""


const TALK_KINDS := ["talk", "ask", "tell", "gift", "invite", "invday", "reply", "intro_name", "intro_q", "spend"]


func _layout(talk: bool) -> void:
	var r := TALK if talk else BIG
	position = r.position
	size = r.size
	face.visible = talk
	list.visible = not talk
	grid.visible = talk
	if talk:
		face.texture = portrait(person)
		title_label.position = Vector2(76, 3)
		scroll.position = Vector2(76, 15)
		scroll.size = Vector2(size.x - 82, size.y - 19)
		hint_label.visible = false
	else:
		title_label.position = Vector2(8, 4)
		scroll.position = Vector2(8, 18)
		scroll.size = Vector2(size.x - 16, size.y - 36)
		hint_label.position = Vector2(8, size.y - 14)
		hint_label.visible = true
	if scroll.get_child_count() > 0:
		scroll.scroll_vertical = 0


## Someone's picture: their portrait, or a crop of their sprite's head.
func portrait(p: String) -> Texture2D:
	var pic := "portrait_%s_neutral" % p
	if Art.has_picture(pic):
		return Art.texture(pic)
	var sheet := str(session.content.row("townsfolk", p).get("sprite", ""))
	if sheet != "" and Art.has_picture(sheet):
		var head := AtlasTexture.new()
		head.atlas = Art.texture(sheet)
		head.region = Rect2(0, 4, 16, 16)
		return head
	return null


func _fill(options: Array) -> void:
	for box: Container in [list, grid]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	var talk := person != ""
	var col_w := floorf((scroll.size.x - 10.0) / 2.0)
	for o: Dictionary in options:
		var b := Button.new()
		b.text = str(o["label"])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		# Long lines (the staff board) wrap inside the list.
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(col_w if talk else size.x - 28, 0)
		b.disabled = not bool(o.get("enabled", true))
		# A favor's own line stands out (tracker #112).
		if bool(o.get("favor", false)):
			b.add_theme_color_override("font_color", KitStyle.PINE)
		var id: String = o["id"]
		b.pressed.connect(func() -> void: _pick(id))
		(grid if talk else list).add_child(b)


func _pick(option_id: String) -> void:
	# A pick can open the next list in this same screen (passing time: the
	# activity, then how long). Only close if it didn't (tracker #89).
	var was := kind
	var stayed := _stay_open
	chosen.emit(kind, option_id)
	if not stayed and kind == was:
		visible = false


const STATIONS := {"workbench": "ui_workbench", "fire": "ui_cooking", "anywhere": "ui_crafting"}


## Shows the workbench's recipes, greyed when the backpack lacks what they need.
func open_workbench() -> void:
	open_station("workbench")


## Shows a station's recipes: workbench, cook or personal.
func open_station(station: String) -> void:
	open(station, session.content.text(STATIONS[station]), session.recipe_options(station), true)


## Shows a fresh list in place, keeping the screen open (the catalog, the
## staff board).
func reopen(choice_kind: String, title: String, options: Array) -> void:
	open(choice_kind, title, options, true)
	hint_label.text = session.content.text("ui_close_hint")


func is_station() -> bool:
	return STATIONS.has(kind)


func refresh() -> void:
	if visible and is_station():
		_fill(session.recipe_options(kind))


func close() -> void:
	if visible and not _stay_open:
		chosen.emit(kind, "")
	visible = false
