class_name ScreenStack
extends RefCounted
## Which screens are open, and which is on top (O6b, D7). The one owner of
## both, and the one path for keys: a key goes to the top screen, and only
## with nothing open to the world (main.gd). Nothing keeps a list of flags: a
## screen is open while it is visible, and the top one is the one drawn over
## the others.
##
## What a screen may have (all optional):
##   handle(event) -> bool    its own keys; true when it used the key
##   closing_keys() -> Array  the actions that close it, besides Esc and the
##                            key that opened it
##   back()                   what closing by a key does, if not close()
##   menu_page() -> String    which page of the game menu it is now, or ""

var screens: Array[Control] = []
var hold: Callable = Callable()   # -> bool: something plays that keys wait for (a heart event)
var _opened_by: Dictionary = {}   # screen -> the key press that opened it


func add(screen: Control) -> void:
	screens.append(screen)


## The open screens, the lowest first.
func open_screens() -> Array[Control]:
	var out: Array[Control] = []
	for s in screens:
		if s.visible:
			out.append(s)
	out.sort_custom(func(a: Control, b: Control) -> bool: return a.get_index() < b.get_index())
	return out


func top() -> Control:
	var best: Control = null
	for s in screens:
		if s.visible and (best == null or s.get_index() > best.get_index()):
			best = s
	return best


## Whether anything is up that stops play.
func busy() -> bool:
	return top() != null or (hold.is_valid() and bool(hold.call()))


## The page of the game menu on top ("jobs", "map"), or "".
func page() -> String:
	var s := top()
	return str(s.call("menu_page")) if s != null and s.has_method("menu_page") else ""


## Closes every page and list, for another page to open in their place.
func close_pages() -> void:
	for s in open_screens():
		if s.has_method("menu_page") or s is ChoiceScreen:
			s.call("close")


## A key or click while something is open: the top screen's, and nobody
## else's. False only when play is free.
func take(event: InputEvent) -> bool:
	var s := top()
	if s == null:
		return busy()
	if s.has_method("handle") and bool(s.call("handle", event)):
		return true
	if _shuts(s, event):
		if s.has_method("back"):
			s.call("back")
		elif s.has_method("close"):
			s.call("close")
	return true


func _shuts(s: Control, event: InputEvent) -> bool:
	if event is InputEventMouse or not event.is_pressed() or event.is_echo():
		return false
	if event.is_action_pressed("pause"):
		return true
	if s.has_method("closing_keys"):
		for action: String in s.call("closing_keys"):
			if event.is_action_pressed(action):
				return true
	return _opened_by.has(s) and event.is_match(_opened_by[s])


## A key pressed in the world did something: the screen it opened, if any,
## closes by the same key.
func note_opener(event: InputEvent) -> void:
	_opened_by.clear()
	var s := top()
	if s != null and not event is InputEventMouse:
		_opened_by[s] = event
