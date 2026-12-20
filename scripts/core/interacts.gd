class_name Interacts
extends RefCounted
## What X does outdoors, as a registry (O3b piece b1).
##
## Each thing X can reach is a handler, registered with a name and the
## system that owns it. A handler gets the press ({"pos", "reach",
## "at_door"}) and returns true when it took it. The handlers are asked in
## the order they were registered, and the first that takes the press wins,
## so the order is the rule of what comes first (a porch gift before the
## canoe, a door before the pet, a landmark still to map before forage).
## GameSession registers them in that order in one list
## (`_register_interacts`), so the order is read in one place.

var _released := false   # the game is finished with (clear): nothing is asked, quietly
var _list: Array[Dictionary] = []   # {"name", "owner", "take": Callable(press) -> bool}


## A handler for something X can reach. `take(press)` returns true when it
## took the press.
func add(name: String, owner: String, take: Callable) -> void:
	for h: Dictionary in _list:
		if h["name"] == name:
			push_error("Interacts: %s registered twice (%s, %s)" % [name, h["owner"], owner])
			return
	_list.append({"name": name, "owner": owner, "take": take})


## A handler from a system's own `interact(pos, reach) -> bool`. With
## `not_at_door`, a door in reach comes first and it is skipped.
func add_at(name: String, owner: String, interact: Callable, not_at_door: bool) -> void:
	add(name, owner, func(press: Dictionary) -> bool:
		if not_at_door and bool(press["at_door"]):
			return false
		return bool(interact.call(press["pos"], press["reach"])))


## The handlers' names, in the order they are asked.
func names() -> Array[String]:
	var out: Array[String] = []
	for h: Dictionary in _list:
		out.append(str(h["name"]))
	return out


## The system that owns a handler ("" if there is none by that name).
func owner_of(name: String) -> String:
	for h: Dictionary in _list:
		if h["name"] == name:
			return str(h["owner"])
	return ""


## Asks each handler in turn; returns the name of the one that took the
## press ("" if none did).
func run(press: Dictionary) -> String:
	if _released:
		return ""
	for h: Dictionary in _list:
		if bool((h["take"] as Callable).call(press)):
			return str(h["name"])
	return ""


## Lets go of every handler (and so of the systems they reach), so a
## finished game can be freed (GameSession.release).
func clear() -> void:
	_list.clear()
	_released = true
