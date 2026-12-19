class_name Conditions
extends RefCounted
## D3's condition language, read in one place (O3a piece a1).
##
## A condition is atoms joined by " and " and " or " ("and" binds tighter).
## An atom is "head" or "head:arg"; "not:" in front turns it round. An empty
## condition holds. Each system registers the heads it owns (its own facts),
## so this reader knows no game rules of its own. The heads are listed in
## tools/condition_heads.json for the data check; a test holds the list and
## the code to each other.

const NOT := "not:"

var _released := false   # the game is finished with (clear): nothing holds, quietly
var _heads: Dictionary = {}   # head -> {"test": Callable(arg: String) -> bool, "owner": String}


## A system registers a head it owns. `test` takes the arg ("" for a bare head).
func register(head: String, owner: String, test: Callable) -> void:
	if _heads.has(head):
		push_error("Conditions: %s registered twice (%s, %s)" % [head, _heads[head]["owner"], owner])
		return
	_heads[head] = {"test": test, "owner": owner}


## Lets go of every head (and so of the systems they read), so a finished
## game can be freed (GameSession.release).
func clear() -> void:
	_heads.clear()
	_released = true


## Every registered head.
func heads() -> Array:
	return _heads.keys()


## Whether a condition holds now.
func test(text: String) -> bool:
	if text.strip_edges() == "":
		return true
	for part in text.split(" or "):
		var all := true
		for atom in part.split(" and "):
			if not _atom(atom.strip_edges()):
				all = false
				break
		if all:
			return true
	return false


## What is wrong with a condition, one line a problem: unknown heads and
## empty atoms. Nothing is tested, so it can be run on any row at any time.
func problems(text: String) -> Array:
	var out := []
	if text.strip_edges() == "":
		return out
	for part in text.split(" or "):
		for atom in part.split(" and "):
			var a := atom.strip_edges()
			while a.begins_with(NOT):
				a = a.trim_prefix(NOT)
			if a == "":
				out.append(ContentDB.lab("lab_cond_empty_atom") % text)
				continue
			var head := _head(a)
			if not _heads.has(head):
				out.append(ContentDB.lab("lab_cond_unknown_head") % [head, text])
	return out


func _head(a: String) -> String:
	var i := a.find(":")
	return a if i < 0 else a.substr(0, i)


func _atom(a: String) -> bool:
	if a.begins_with(NOT):
		return not _atom(a.trim_prefix(NOT))
	var head := _head(a)
	if not _heads.has(head):
		if not _released:
			push_error("Conditions: unknown head %s" % a)
		return false
	var arg := "" if head.length() == a.length() else a.substr(head.length() + 1)
	return bool((_heads[head]["test"] as Callable).call(arg))
