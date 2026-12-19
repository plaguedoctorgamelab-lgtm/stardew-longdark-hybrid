class_name Facts
extends RefCounted
## D3's world memory (O3a piece a2): the small facts the game remembers, in
## one store saved in its own block ("facts"). A fact is a name and a value:
## true for "it happened", a day, or a count. Each fact still has one owner
## (D1): the system that writes it. This store only keeps them.
##
## It replaced three private stores: jobs.flags, year.flags and
## creatures.facts (the town's stores join in O4). An older save's stores
## are moved in by SaveSystem's upgrade step, keys unchanged.

var _facts: Dictionary = {}   # name -> value


func has(name: String) -> bool:
	return _facts.has(name)


## A fact's value, or `fallback` when it isn't known.
func value(name: String, fallback: Variant = null) -> Variant:
	return _facts.get(name, fallback)


func put(name: String, v: Variant) -> void:
	_facts[name] = v


func erase(name: String) -> void:
	_facts.erase(name)


## A counted fact (0 when never counted).
func count(name: String) -> int:
	return int(_facts.get(name, 0))


## Counts a fact up by n; returns the new count.
func add(name: String, n: int = 1) -> int:
	_facts[name] = count(name) + n
	return int(_facts[name])


func names() -> Array:
	return _facts.keys()


func clear() -> void:
	_facts.clear()


func to_dict() -> Dictionary:
	return _facts.duplicate(true)


## Saved numbers come back as floats: whole ones are kept whole.
func from_dict(d: Dictionary) -> void:
	_facts = d.duplicate(true)
	for k: Variant in _facts.keys():
		var v: Variant = _facts[k]
		if v is float and is_equal_approx(v, roundf(v)):
			_facts[k] = int(v)
