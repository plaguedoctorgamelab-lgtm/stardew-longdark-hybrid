class_name Inventory
extends RefCounted
## A fixed number of slots holding stacks of items. Like items stack up to
## the item's stack size. Used for the backpack, chests and the shelf.

signal changed

## The belt's pegs are numbered from here, past any slot: item_at(BELT + 3)
## is what hangs on the fourth.
const BELT := 100

var content: ContentDB
var slots: Array = []   # each slot is {} (empty) or {"item": id, "count": n}
## When set, only these items may be put in (the gift shelf). Empty: anything.
var only: Dictionary = {}
## A heavy load (rails, an axle) goes only where this is set: the railcar's bed.
var takes_heavy: bool = false
## The backpack's tool belt (Tools and Keys): one peg for each family of tool
## in belt_order, and what hangs there. A chest has no pegs.
var belt_order: Array = []
var belt: Dictionary = {}   # family -> item
var _set_down := Callable()   # puts a tool down outside this inventory: func(item) -> bool


func _init(c: ContentDB, slot_count: int) -> void:
	content = c
	for i in slot_count:
		slots.append({})


func size() -> int:
	return slots.size()


## Grows (or shrinks) to n slots, keeping every stack in its slot.
func resize(n: int) -> void:
	while slots.size() < n:
		slots.append({})
	while slots.size() > n and (slots[slots.size() - 1] as Dictionary).is_empty():
		slots.pop_back()
	changed.emit()


func wear_belt(order: Array) -> void:
	belt_order = order


func family_of(item_id: String) -> String:
	return str(content.row("items", item_id).get("family", item_id))


## What puts a tool down when the pockets are full: func(item) -> bool.
func set_down_with(how: Callable) -> void:
	_set_down = how


## The peg an item hangs on, or -1 when it's no tool of the belt's.
func peg_of(item_id: String) -> int:
	var i := belt_order.find(family_of(item_id)) if not belt_order.is_empty() and item_id != "" else -1
	return BELT + i if i >= 0 else -1


## Hangs a tool on its peg if the peg is bare, or holds one that isn't as
## good: that one goes in a slot. False when it doesn't go on the belt.
func _hang(item_id: String) -> bool:
	if peg_of(item_id) < 0:
		return false
	var family := family_of(item_id)
	var old := str(belt.get(family, ""))
	if old != "" and _grade(item_id) <= _grade(old):
		return false
	# The old one needs a place first: a pocket, or set down. Without one the
	# better tool stays where it was.
	if old != "" and _add_to_slots(old, 1) > 0 and not (_set_down.is_valid() and bool(_set_down.call(old))):
		return false
	belt[family] = item_id
	return true


## How good a tool is among its family: the plain one is 0.
func _grade(item_id: String) -> int:
	return int(content.row("items", item_id).get("grade", 0))


## The peg or slot holding an item of this family (the item itself, or a
## refitted version of it), the belt first; or -1.
func find_family(family: String) -> int:
	if belt.has(family):
		return BELT + belt_order.find(family)
	for i in slots.size():
		var s: Dictionary = slots[i]
		if not s.is_empty() and family_of(s["item"]) == family:
			return i
	return -1


## Puts another item in slot i in place of what is there (a refit).
func replace_at(i: int, item_id: String) -> void:
	if i >= BELT:
		belt[belt_order[i - BELT]] = item_id
		changed.emit()
		return
	slots[i] = {"item": item_id, "count": 1}
	changed.emit()


func stack_size(item_id: String) -> int:
	return int(content.row("items", item_id).get("stack", 1))


func count(item_id: String) -> int:
	var n := 1 if belt.values().has(item_id) else 0
	for s: Dictionary in slots:
		if s.get("item", "") == item_id:
			n += int(s["count"])
	return n


func has(item_id: String, n: int = 1) -> bool:
	return count(item_id) >= n


func has_all(materials: Dictionary) -> bool:
	for k: String in materials:
		if count(k) < int(materials[k]):
			return false
	return true


## How many of n would fit.
func room_for(item_id: String) -> int:
	if not accepts(item_id):
		return 0
	var cap := stack_size(item_id)
	var room := 1 if peg_of(item_id) >= 0 and item_at(peg_of(item_id)) == "" else 0
	for s: Dictionary in slots:
		if s.is_empty():
			room += cap
		elif s["item"] == item_id:
			room += cap - int(s["count"])
	return room


## Adds up to n items. Returns how many did not fit.
func add(item_id: String, n: int = 1) -> int:
	if not accepts(item_id):
		return n
	var left := n
	if left > 0 and _hang(item_id):
		left -= 1
	left = _add_to_slots(item_id, left)
	changed.emit()
	return left


func _add_to_slots(item_id: String, n: int) -> int:
	var cap := stack_size(item_id)
	var left := n
	for s: Dictionary in slots:
		if left <= 0:
			break
		if not s.is_empty() and s["item"] == item_id and int(s["count"]) < cap:
			var put := mini(left, cap - int(s["count"]))
			s["count"] = int(s["count"]) + put
			left -= put
	for i in slots.size():
		if left <= 0:
			break
		if (slots[i] as Dictionary).is_empty():
			var put := mini(left, cap)
			slots[i] = {"item": item_id, "count": put}
			left -= put
	return left


## Removes n items if there are enough. Returns true on success.
func remove(item_id: String, n: int = 1) -> bool:
	if count(item_id) < n:
		return false
	var left := n
	for i in range(slots.size() - 1, -1, -1):
		var s: Dictionary = slots[i]
		if left <= 0:
			break
		if not s.is_empty() and s["item"] == item_id:
			var take := mini(left, int(s["count"]))
			s["count"] = int(s["count"]) - take
			left -= take
			if int(s["count"]) <= 0:
				slots[i] = {}
	if left > 0:
		belt.erase(family_of(item_id))
	changed.emit()
	return true


## The kits in the backpack that can stand in for loose materials, and how
## many of them would be used to pay for these materials: {item: count}, or
## null when the materials cannot be paid for.
func _kits_needed(materials: Dictionary) -> Variant:
	var short := {}
	for k: String in materials:
		var gap := int(materials[k]) - count(k)
		if gap > 0:
			short[k] = gap
	var use := {}
	if short.is_empty():
		return use
	for r: Dictionary in content.rows("items"):
		if not r.has("covers") or count(r["id"]) == 0:
			continue
		var covers: Dictionary = r["covers"]
		var n := 0
		for k: String in short:
			if covers.has(k):
				n = maxi(n, ceili(float(short[k]) / float(covers[k])))
		n = mini(n, count(r["id"]))
		if n == 0:
			continue
		use[r["id"]] = n
		for k: String in short.keys():
			if covers.has(k):
				short[k] = int(short[k]) - n * int(covers[k])
				if int(short[k]) <= 0:
					short.erase(k)
	if not short.is_empty():
		return null
	return use


## Whether the materials can be paid for, counting repair kits.
func can_pay(materials: Dictionary) -> bool:
	return _kits_needed(materials) != null


## Pays for the materials: loose items first, kits for any shortfall.
func pay(materials: Dictionary) -> bool:
	var kits: Variant = _kits_needed(materials)
	if kits == null:
		return false
	for k: String in materials:
		remove(k, mini(count(k), int(materials[k])))
	for kit: String in kits:
		remove(kit, int(kits[kit]))
	return true


func remove_all(materials: Dictionary) -> bool:
	if not has_all(materials):
		return false
	for k: String in materials:
		remove(k, int(materials[k]))
	return true


func slot(i: int) -> Dictionary:
	if i >= BELT:
		var item := item_at(i)
		return {"item": item, "count": 1} if item != "" else {}
	return slots[i]


func item_at(i: int) -> String:
	if i >= BELT:
		return str(belt.get(belt_order[i - BELT], "")) if i - BELT < belt_order.size() else ""
	if i < 0 or i >= slots.size():
		return ""
	return (slots[i] as Dictionary).get("item", "")


func clear() -> void:
	for i in slots.size():
		slots[i] = {}
	belt.clear()
	changed.emit()


## Moves slot i of this inventory into another, as far as it fits.
func move_slot_to(i: int, other: Inventory) -> void:
	var s: Dictionary = slots[i]
	if s.is_empty():
		return
	var id: String = s["item"]
	var n: int = s["count"]
	var left := other.add(id, n)
	var moved := n - left
	if moved > 0:
		s["count"] = n - moved
		if int(s["count"]) <= 0:
			slots[i] = {}
		changed.emit()


## Whether this inventory may hold the item at all (the gift shelf only
## takes some, and only the railcar's bed takes a heavy load).
func accepts(item_id: String) -> bool:
	if not takes_heavy and bool(content.row("items", item_id).get("heavy", false)):
		return false
	return only.is_empty() or only.has(item_id)


## Drags slot i of this inventory onto slot j of another (or the same): onto
## an empty slot it moves, onto the same item it tops that stack up, onto a
## different item the two swap places. Returns true if anything moved.
func move_to_slot(i: int, other: Inventory, j: int) -> bool:
	if other == self and i == j:
		return false
	var a: Dictionary = slots[i]
	if a.is_empty() or not other.accepts(a["item"]):
		return false
	# A tool dragged into the pack hangs on its peg, if that's bare or holds a
	# lesser one.
	var peg := other.peg_of(a["item"])
	if other != self and peg >= 0 and (other.item_at(peg) == "" or other._grade(a["item"]) > other._grade(other.item_at(peg))):
		move_slot_to(i, other)
		return true
	var b: Dictionary = other.slots[j]
	if b.is_empty():
		other.slots[j] = a
		slots[i] = {}
	elif b["item"] == a["item"]:
		var put := mini(int(a["count"]), stack_size(a["item"]) - int(b["count"]))
		if put <= 0:
			return false
		b["count"] = int(b["count"]) + put
		a["count"] = int(a["count"]) - put
		if int(a["count"]) <= 0:
			slots[i] = {}
	else:
		if not accepts(b["item"]):
			return false
		other.slots[j] = a
		slots[i] = b
	changed.emit()
	if other != self:
		other.mark_changed()
	return true


## A tool in slot i trades places with the one on its peg (or takes a bare
## one): how the ranger picks between two of a kind.
func hang_from_slot(i: int) -> bool:
	var item := item_at(i)
	if i >= BELT or peg_of(item) < 0:
		return false
	var old := str(belt.get(family_of(item), ""))
	belt[family_of(item)] = item
	slots[i] = {"item": old, "count": 1} if old != "" else {}
	changed.emit()
	return true


## Splits the stack in slot i in two: half (rounded down) goes to the first
## empty slot after it, else any empty slot (tracker #58). Returns the slot
## the half went to, or -1 if there was nothing to split or no room.
func split(i: int) -> int:
	if i >= BELT:
		return -1   # one tool to a peg
	var s: Dictionary = slots[i]
	if s.is_empty() or int(s["count"]) < 2:
		return -1
	var to := -1
	for k in range(i + 1, slots.size()):
		if (slots[k] as Dictionary).is_empty():
			to = k
			break
	if to < 0:
		for k in i:
			if (slots[k] as Dictionary).is_empty():
				to = k
				break
	if to < 0:
		return -1
	var half := int(s["count"]) / 2
	s["count"] = int(s["count"]) - half
	slots[to] = {"item": s["item"], "count": half}
	changed.emit()
	return to


## Takes the whole stack out of slot i: {item, count}, or {} if empty.
func take_slot(i: int) -> Dictionary:
	var s: Dictionary = slots[i]
	slots[i] = {}
	if not s.is_empty():
		changed.emit()
	return s


func is_empty() -> bool:
	for s: Dictionary in slots:
		if not s.is_empty():
			return false
	return true


## Tidies the slots from `first` on (the item bar before it is left alone):
## like stacks merged, then tools, food, materials and the rest in order,
## each by name.
func sort_from(first: int) -> void:
	var counts := {}
	var order: Array[String] = []
	for i in range(first, slots.size()):
		var s: Dictionary = slots[i]
		if s.is_empty():
			continue
		var id := str(s["item"])
		if not counts.has(id):
			order.append(id)
		counts[id] = int(counts.get(id, 0)) + int(s["count"])
		slots[i] = {}
	const KINDS := ["tool", "food", "fuel", "material", "kit", "clothing", "placeable", "park_thing", "gift", "favor", "page", "keepsake", "find", "magic"]
	order.sort_custom(func(a: String, b: String) -> bool:
		var ka := KINDS.find(str(content.row("items", a).get("kind", "")))
		var kb := KINDS.find(str(content.row("items", b).get("kind", "")))
		ka = 99 if ka < 0 else ka
		kb = 99 if kb < 0 else kb
		return ka < kb if ka != kb else content.item_name(a) < content.item_name(b))
	var i := first
	for id: String in order:
		var left: int = counts[id]
		while left > 0 and i < slots.size():
			var n := mini(left, stack_size(id))
			slots[i] = {"item": id, "count": n}
			left -= n
			i += 1
	changed.emit()


## These items' slots come first, in this order; the rest keep theirs.
func to_front(ids: Array) -> void:
	var first: Array = []
	var rest: Array = slots
	for id: String in ids:
		var left: Array = []
		for sl: Dictionary in rest:
			if not sl.is_empty() and str(sl["item"]) == id:
				first.append(sl)
			else:
				left.append(sl)
		rest = left
	slots = first + rest
	changed.emit()


func swap(a: int, b: int) -> void:
	var t: Dictionary = slots[a]
	slots[a] = slots[b]
	slots[b] = t
	changed.emit()


## The slots alone, n of them and all empty (a load: nothing is announced).
func empty_to(n: int) -> void:
	slots = []
	belt = {}
	for i in n:
		slots.append({})


func to_dict() -> Dictionary:
	return {"slots": to_array(), "belt": belt.duplicate()}


func from_dict(d: Dictionary) -> void:
	from_array(d["slots"])
	belt = (d["belt"] as Dictionary).duplicate()


## What is on the belt, as another inventory of the same kind has it.
func copy_belt(from: Inventory) -> void:
	belt_order = from.belt_order
	belt = from.belt.duplicate()


func to_array() -> Array:
	var out := []
	for s: Dictionary in slots:
		out.append(s.duplicate())
	return out


## The slots from a save. Nothing is announced: whoever loads it says so.
func from_array(arr: Array) -> void:
	while slots.size() < arr.size():
		slots.append({})
	for i in slots.size():
		slots[i] = (arr[i] as Dictionary).duplicate() if i < arr.size() else {}
		if not (slots[i] as Dictionary).is_empty():
			slots[i]["count"] = int(slots[i]["count"])


## The slots changed from outside (a swap with another inventory).
func mark_changed() -> void:
	changed.emit()
