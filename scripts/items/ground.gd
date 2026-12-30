class_name Ground
extends RefCounted
## Things on the ground (O3c piece c1, from GameSession): dropping, throwing
## away, and the piles the ranger can pick up again.

## Things dropped on the ground came or went.
signal piles_changed

var _s: WeakRef
## The game, held weakly as Park and Vehicles hold it, so it can be freed.
var g: GameSession:
	get:
		return null if _s == null else _s.get_ref()
var content: ContentDB
var tuning: Tuning
var world: WorldData
var piles: Dictionary = {}           # tile -> Inventory: things the ranger dropped on the ground


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	world = session.world


## What won't fit in the backpack lands on the ground where the ranger
## stands, as a pile to pick up later (tracker #74). Returns what didn't fit
## even there.
func to_ground(item: String, n: int) -> int:
	if n <= 0 or g.place.in_building():
		return n
	var t := g.place.park_tile()
	if not piles.has(t):
		piles[t] = Inventory.new(content, tuning.integer("storage.pile_slots"))
	var left := (piles[t] as Inventory).add(item, n)
	if left < n:
		g.tell(content.text("msg_full_to_ground", {"n": n - left, "item": content.item_name(item).to_lower()}))
		piles_changed.emit()
	else:
		g.tell(content.text("msg_backpack_full"))
	tidy_piles()
	return left


## Sets one thing down beside the ranger: on the ground, or indoors in the
## building's chest. False if there's nowhere to put it.
func set_down(item: String) -> bool:
	if g.place.in_town():
		return false
	if g.place.in_building():
		var chest: Inventory = g.structures.chests.get(g.place.building(), null)
		return chest != null and chest.add(item, 1) == 0
	return to_ground(item, 1) == 0


## Drops the stack in slot i of an inventory: on the ground where the ranger
## stands, or, indoors, into the building's chest. Returns true if it went.
func drop_slot(inv: Inventory, i: int) -> bool:
	var s := inv.slot(i)
	if s.is_empty():
		return false
	# M0 fix 4 (P1): the town has nowhere to put things down. Its street and
	# rooms aren't "indoors", and the park position is the gate, so a drop
	# here used to make a pile at the park gate.
	if g.place.in_town():
		g.tell(content.text("msg_drop_full"))
		return false
	# A favor thing is never dropped by accident outdoors.
	if not g.place.in_building() and str(content.row("items", str(s["item"])).get("kind", "")) == "favor":
		g.tell(content.text("msg_favor_no_drop"))
		return false
	# A job's own thing (the good board) stays with the ranger.
	if str(content.row("items", str(s["item"])).get("kind", "")) == "job":
		g.tell(content.text("fd_job_item_keep"))
		return false
	var into: Inventory = null
	if g.place.in_building():
		into = g.structures.chests.get(g.place.building(), null)
		if into == null or into == inv:
			g.tell(content.text("msg_drop_indoors"))
			return false
	else:
		var t := g.place.park_tile()
		if not piles.has(t):
			piles[t] = Inventory.new(content, tuning.integer("storage.pile_slots"))
		into = piles[t]
		if into == inv:
			return false
	var item: String = s["item"]
	var n := int(s["count"])
	inv.take_slot(i)
	var left := into.add(item, n)
	if left > 0:
		inv.add(item, left)
	if left >= n:
		g.tell(content.text("msg_drop_full"))
		tidy_piles()
		return false
	g.tell(content.text("msg_dropped_chest" if g.place.in_building() else "msg_dropped", {"n": n - left, "item": content.item_name(item).to_lower()}))
	piles_changed.emit()
	return true


## Throws away the stack in slot i for good. Tools are kept: they can be
## dropped instead.
func trash_slot(inv: Inventory, i: int) -> bool:
	var s := inv.slot(i)
	if s.is_empty():
		return false
	if str(content.row("items", s["item"]).get("kind", "")) in ["tool", "page"]:
		g.tell(content.text("msg_trash_tool"))
		return false
	if str(content.row("items", s["item"]).get("kind", "")) == "job":
		g.tell(content.text("fd_job_item_keep"))
		return false
	inv.take_slot(i)
	g.tell(content.text("msg_trashed", {"n": int(s["count"]), "item": content.item_name(s["item"]).to_lower()}))
	return true


## A pile of dropped things in reach, or (-1, -1).
func pile_in_reach() -> Vector2i:
	if g.place.in_building():
		return Vector2i(-1, -1)
	var best := Vector2i(-1, -1)
	var best_d := tuning.num("world.interact_reach_tiles") + 0.5
	for t: Vector2i in piles:
		var d := g.place.park_pos().distance_to(Vector2(t) + Vector2(0.5, 0.5))
		if d <= best_d and not (piles[t] as Inventory).is_empty():
			best_d = d
			best = t
	return best


## Forgets piles that are empty now, and has the rest drawn afresh.
func tidy_piles() -> void:
	_drop_empty()
	piles_changed.emit()


func _drop_empty() -> void:
	for t: Vector2i in piles.keys():
		if (piles[t] as Inventory).is_empty():
			piles.erase(t)


## Nothing lies on the ground.
func new_game() -> void:
	piles = {}


## The piles from a save.
func from_dict(d: Dictionary) -> void:
	piles = {}
	for e: Array in d["piles"]:
		var inv := Inventory.new(content, tuning.integer("storage.pile_slots"))
		inv.from_array(e[2])
		piles[Vector2i(int(e[0]), int(e[1]))] = inv
	_drop_empty()


## Adds to the pile on tile t, starting one if there is none.
func add_to_pile(t: Vector2i, item: String, n: int) -> void:
	if not piles.has(t):
		piles[t] = Inventory.new(content, tuning.integer("storage.pile_slots"))
	piles[t].add(item, n)
	piles_changed.emit()


## The piles, for a save: [x, y, items].
func to_dict() -> Dictionary:
	return {"piles": piles.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y, (piles[t] as Inventory).to_array()])}


## The piles changed (things put on them from elsewhere): the view redraws.
func mark_changed() -> void:
	piles_changed.emit()
