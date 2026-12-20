class_name Choices
extends RefCounted
## Answers to what the game asks, sent straight to their owner (O3b piece b2).
##
## A question the game puts to the player (a choice, a stay-open list, a
## yes/no) carries a kind, "verb" or "verb:arg" ("gift:rosa", "favask:gus:
## cedar", "fest:wish"). The kind is the request's written form, so the
## screens and signals are as they were. Here it is read as a request
## {"kind", "verb", "arg"}: the verb is looked up exactly (never by a
## prefix), and the answer goes to the one handler its owner registered.
## A handler gets the request and the answer (an option id, or true/false)
## and returns what the screen needs next (a list's next kind, or nothing).
##
## The session has three: `choices`, `lists` and `confirms`. A list's
## handler also gives what the list shows (`options`) and its title.

const SEP := ":"

var strict := true   # an unknown verb is an error (false: it is ignored, as a stray yes/no is)
var _released := false   # the game is finished with (clear): nothing is answered, quietly
var _verbs: Dictionary = {}   # verb -> {"owner", "answer": Callable(req, option) -> Variant, "options", "title"}


func _init(is_strict: bool = true) -> void:
	strict = is_strict


## The request a kind stands for.
static func request(kind: String) -> Dictionary:
	var i := kind.find(SEP)
	var verb := kind if i < 0 else kind.substr(0, i)
	return {"kind": kind, "verb": verb, "arg": "" if i < 0 else kind.substr(i + 1)}


## A system registers a verb it owns: the answer, and for a list what it
## shows (`options(req) -> Array`) and its title (`title(req) -> String`).
func add(verb: String, owner: String, answer: Callable, options: Callable = Callable(), title: Callable = Callable()) -> void:
	if _verbs.has(verb):
		push_error("Choices: %s registered twice (%s, %s)" % [verb, _verbs[verb]["owner"], owner])
		return
	_verbs[verb] = {"owner": owner, "answer": answer, "options": options, "title": title}


func verbs() -> Array:
	return _verbs.keys()


func owner_of(verb: String) -> String:
	return str(_verbs[verb]["owner"]) if _verbs.has(verb) else ""


func handles(kind: String) -> bool:
	return _verbs.has(request(kind)["verb"])


## Sends an answer to its owner; returns what the handler returned (null
## for an unknown verb).
func answer(kind: String, option: Variant) -> Variant:
	var req := request(kind)
	if _released or kind == "":
		return null
	if not _verbs.has(req["verb"]):
		if strict:
			push_error("Choices: nothing answers %s" % kind)
		return null
	return (_verbs[req["verb"]]["answer"] as Callable).call(req, option)


## What a stay-open list shows now ([] if its verb gives nothing).
func options(kind: String) -> Array:
	var req := request(kind)
	if _released or not _verbs.has(req["verb"]) or not (_verbs[req["verb"]]["options"] as Callable).is_valid():
		return []
	return (_verbs[req["verb"]]["options"] as Callable).call(req)


func title(kind: String) -> String:
	var req := request(kind)
	if _released or not _verbs.has(req["verb"]) or not (_verbs[req["verb"]]["title"] as Callable).is_valid():
		return ""
	return str((_verbs[req["verb"]]["title"] as Callable).call(req))


## Lets go of every handler (and so of the systems they reach), so a
## finished game can be freed (GameSession.release).
func clear() -> void:
	_verbs.clear()
	_released = true
