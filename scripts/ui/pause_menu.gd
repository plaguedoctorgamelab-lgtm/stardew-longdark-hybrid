class_name PauseMenu
extends Control
## Esc with nothing open: play on, Options, or leave (split from main.gd in
## O6b). Options are the player's own settings, kept for every game
## (Settings), and Esc there goes back a step.

signal left(quit_game: bool)
signal sound_changed

## The keys a new ranger learns (Tools and Keys), then the rest, which all
## still work: [the caps, what they do].
const KEYS := [[["W", "A", "S", "D"], "keys_walk"], [["X"], "keys_do"], [["C"], "keys_use"], [["Q"], "keys_turn"],
	[["Tab"], "keys_menu"], [["T"], "keys_time"], [["F"], "keys_wave"], [["Esc"], "keys_back"]]
const OLD_KEYS := [[["1", "0"], "keys_hold"], [["Shift"], "keys_slow"], [["E"], "keys_pack"], [["J"], "keys_jobs"], [["M"], "keys_map"],
	[["O"], "keys_town"], [["K"], "keys_make"], [["B"], "keys_book"], [["G"], "keys_guide"], [["H"], "keys_journal"],
	[["L"], "keys_skills"], [["F9"], "keys_report"], [["F11"], "keys_screen"], [["F12"], "keys_picture"]]

var session: GameSession
var menu: Panel
var options: Panel
var keys: Panel
var version: String = ""
var tips_button: Button
var fullscreen_button: Button


func setup(s: GameSession, version_line: String = "") -> void:
	session = s
	version = version_line
	size = Vector2(480, 270)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_menu()
	_build_options()
	_build_keys()


func open() -> void:
	menu.visible = true
	options.visible = false
	keys.visible = false
	visible = true


func close() -> void:
	visible = false


func open_options() -> void:
	menu.visible = false
	options.visible = true


func open_keys() -> void:
	menu.visible = false
	keys.visible = true


func close_options() -> void:
	options.visible = false
	keys.visible = false
	menu.visible = true


func back() -> void:
	if options.visible or keys.visible:
		close_options()
	else:
		close()


## Full screen was switched by its key: the button says so.
func show_fullscreen() -> void:
	fullscreen_button.text = _on_off(Settings.flag("fullscreen"))


func _on_off(on: bool) -> String:
	return session.content.text("ui_on" if on else "ui_off")


func _panel(gap: int) -> VBoxContainer:
	var p := Panel.new()
	add_child(p)
	var box := VBoxContainer.new()
	box.position = Vector2(8, 6)
	box.add_theme_constant_override("separation", gap)
	p.add_child(box)
	return box


## The panel sized to what is in it, in the middle of the screen.
func _fit(box: VBoxContainer) -> Panel:
	var p := box.get_parent() as Panel
	box.reset_size()
	p.size = box.get_combined_minimum_size() + Vector2(16, 12)
	p.position = ((size - p.size) / 2.0).round()
	KitStyle.frame(p)
	return p


func _note(box: BoxContainer, text: String, wide: float) -> void:
	var note := Label.new()
	note.text = text
	note.custom_minimum_size = Vector2(wide, 0)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD
	note.modulate = Color(1, 1, 1, 0.8)
	box.add_child(note)


func _build_menu() -> void:
	var box := _panel(4)
	var t := Label.new()
	t.text = session.content.text("ui_paused")
	box.add_child(t)
	box.add_child(_button_column([["ui_resume", close], ["ui_options", open_options], ["ui_keys", open_keys], ["ui_quit_title", func() -> void: left.emit(false)],
		["ui_quit_game", func() -> void: left.emit(true)]]))
	_note(box, session.content.text("ui_pause_note") + ("\n" + version if version != "" else ""), 144)
	menu = _fit(box)


## The keys on one card: the few to learn, then the old ones, smaller.
func _build_keys() -> void:
	var box := _panel(3)
	var t := Label.new()
	t.text = session.content.text("ui_keys")
	box.add_child(t)
	_key_rows(box, KEYS, 2, false)
	_note(box, session.content.text("ui_keys_old"), 300)
	_key_rows(box, OLD_KEYS, 4, true)
	box.add_child(_button_column([["ui_back", close_options]]))
	keys = _fit(box)
	keys.visible = false


func _key_rows(box: VBoxContainer, rows: Array, across: int, small: bool) -> void:
	var grid := GridContainer.new()
	grid.columns = across
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 2)
	box.add_child(grid)
	for r: Array in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 1)
		for k: String in r[0]:
			row.add_child(Sheet.key_cap(k))
		var l := Label.new()
		l.text = " " + session.content.text(r[1])
		if small:
			l.add_theme_font_size_override("font_size", 6)
		row.add_child(l)
		grid.add_child(row)


func _build_options() -> void:
	var box := _panel(5)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 4)
	box.add_child(trow)
	var gear := KitStyle.tab_icon("options")
	if gear != null:
		gear.custom_minimum_size = Vector2(12, 12)
		trow.add_child(gear)
	var t := Label.new()
	t.text = session.content.text("ui_options_title")
	trow.add_child(t)
	tips_button = _options_row(box, "ui_options_hover_tips", "", "tips")
	tips_button.pressed.connect(func() -> void:
		Settings.next_hover_tips()
		_show_tips_choice())
	_note(box, session.content.text("ui_options_hover_note", {"n": session.tuning.integer("ui.hover_tip_days")}), 220)
	_toggle_row(box, "ui_options_pinned", "show_pinned_job")
	_toggle_row(box, "ui_options_unlock_map", "show_unlocks_on_map")
	_toggle_row(box, "ui_options_motion", "motion")
	_toggle_row(box, "ui_options_weather_effects", "weather_effects")
	fullscreen_button = _toggle_row(box, "ui_options_fullscreen", "fullscreen", Settings.apply_window)
	var loud := HBoxContainer.new()
	loud.add_theme_constant_override("separation", 6)
	box.add_child(loud)
	_loudness_row(loud, "ui_options_music", "music")
	_loudness_row(loud, "ui_options_sound", "sound")
	box.add_child(_button_column([["ui_back", close_options]]))
	_show_tips_choice()
	options = _fit(box)
	options.visible = false


## A loudness: "music" or "sound", a slider from off to loud. The music
## follows the slider; a sound plays as it is let go.
func _loudness_row(box: BoxContainer, label_id: String, key: String) -> void:
	var wide: Array = session.tuning.value("ui.options_row_px.loudness")   # the label, the slider
	var row := _labelled_row(box, label_id, wide[0])
	var bar := HSlider.new()
	bar.max_value = 1.0
	bar.step = session.tuning.num("audio.slider_step")
	bar.focus_mode = Control.FOCUS_NONE
	bar.custom_minimum_size = Vector2(wide[1], 0)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.value = Settings.loudness(key)
	bar.value_changed.connect(func(share: float) -> void: Settings.set_loudness(key, share))
	if key == "sound":
		bar.drag_ended.connect(func(_moved: bool) -> void: sound_changed.emit())
	row.add_child(bar)


## An on/off setting.
func _toggle_row(box: VBoxContainer, label_id: String, key: String, then: Callable = Callable()) -> Button:
	var b := _options_row(box, label_id, _on_off(Settings.flag(key)))
	b.pressed.connect(func() -> void:
		b.text = _on_off(Settings.toggle(key))
		if then.is_valid():
			then.call())
	return b


## A label and its button.
func _options_row(box: BoxContainer, label_id: String, text: String, wide_key: String = "flag") -> Button:
	var wide: Array = session.tuning.value("ui.options_row_px." + wide_key)   # the label, the button
	var row := _labelled_row(box, label_id, wide[0])
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(wide[1], 0)
	b.text = text
	row.add_child(b)
	return b


func _labelled_row(box: BoxContainer, label_id: String, label_wide: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var l := Label.new()
	l.text = session.content.text(label_id)
	l.custom_minimum_size = Vector2(label_wide, 0)
	row.add_child(l)
	return row


func _show_tips_choice() -> void:
	tips_button.text = session.content.text("ui_hover_tips_" + Settings.hover_tips())


## A column of buttons, one per [text id, action], stacked so they never overlap.
func _button_column(pairs: Array) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	for pair: Array in pairs:
		var b := Button.new()
		b.text = session.content.text(pair[0])
		b.custom_minimum_size = Vector2(80, 0)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(pair[1])
		col.add_child(b)
	return col
