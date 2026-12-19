class_name Actions
extends RefCounted
## D3's action language, done in one place (O3a piece a3).
##
## What a row causes is a list of actions, each {"kind": verb, ...fields}:
## a job's or favor's rewards, what a job sets going when it appears
## (on_add), a hidden extra's effects. Each system registers the verbs it
## owns, with the fields each needs, so this reader knows no game rules of
## its own. A verb's doer gets the action and a context ({"job": key,
## "card": the reward card}, or {"text": ...}) and returns the line to show
## ("" for none). The verbs are listed in tools/action_verbs.json for the
## data check; a test holds the list and the code to each other.

const KIND := "kind"

var _released := false   # the game is finished with (clear): nothing is done, quietly
var _verbs: Dictionary = {}   # verb -> {"do": Callable(a, ctx) -> String, "needs": Array, "owner": String}


## A system registers a verb it owns, and the fields an action of it needs.
func register(verb: String, owner: String, needs: Array, do: Callable) -> void:
	if _verbs.has(verb):
		push_error("Actions: %s registered twice (%s, %s)" % [verb, _verbs[verb]["owner"], owner])
		return
	_verbs[verb] = {"do": do, "needs": needs, "owner": owner}


func verbs() -> Array:
	return _verbs.keys()


## The fields an action of this verb needs.
func needs(verb: String) -> Array:
	return (_verbs[verb]["needs"] as Array).duplicate() if _verbs.has(verb) else []


## Lets go of every verb (and so of the systems they act on), so a finished
## game can be freed (GameSession.release).
func clear() -> void:
	_verbs.clear()
	_released = true


## Does one action; returns the line it says ("" for none).
func do(a: Dictionary, ctx: Dictionary) -> String:
	var verb := str(a.get(KIND, ""))
	if not _verbs.has(verb):
		if not _released:
			push_error("Actions: unknown verb %s" % verb)
		return ""
	return str((_verbs[verb]["do"] as Callable).call(a, ctx))


## Does a list of actions; returns the lines they said, in order.
func do_all(list: Array, ctx: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for a: Variant in list:
		var line := do(a, ctx) if a is Dictionary else ""
		if line != "":
			out.append(line)
	return out


## What is wrong with an action, one line a problem: no kind, an unknown
## verb, a field it needs missing. Nothing is done.
func problems(a: Dictionary) -> Array:
	if not a.has(KIND):
		return [ContentDB.lab("lab_act_no_kind") % JSON.stringify(a)]
	var verb := str(a[KIND])
	if not _verbs.has(verb):
		return [ContentDB.lab("lab_act_unknown_verb") % verb]
	var out := []
	for f: String in _verbs[verb]["needs"]:
		if not a.has(f):
			out.append(ContentDB.lab("lab_act_missing_field") % [verb, f])
	return out
