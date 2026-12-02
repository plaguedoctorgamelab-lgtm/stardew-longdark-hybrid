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


func setup(s: GameSession) -> void:
	session = s
	size = Vector2(360, 230)
	position = (Vector2(480, 270) - size) / 2.0
	KitStyle.frame(self)
	title_label = Label.new()
	title_label.position = Vector2(8, 4)
	add_child(title_label)
	hint_label = Label.new()
	hint_label.position = Vector2(8, size.y - 14)
	hint_label.text = s.content.text("ui_close_hint")
	add_child(hint_label)
	# Long lists (crafting with every magic version) scroll.
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(8, 18)
	scroll.size = Vector2(size.x - 16, size.y - 36)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	scroll.add_child(list)
	visible = false


## options: [{"id", "label"}]
func open(choice_kind: String, title: String, options: Array, stay_open: bool = false) -> void:
	kind = choice_kind
	_stay_open = stay_open
	title_label.text = title
	hint_label.text = session.content.text("ui_craft_hint" if stay_open else "ui_close_hint")
	_fill(options)
	visible = true


func _fill(options: Array) -> void:
	for c in list.get_children():
		c.queue_free()
	for o: Dictionary in options:
		var b := Button.new()
		b.text = str(o["label"])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		# Long lines (the staff board) wrap inside the list.
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(size.x - 28, 0)
		b.disabled = not bool(o.get("enabled", true))
		var id: String = o["id"]
		b.pressed.connect(func() -> void: _pick(id))
		list.add_child(b)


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
