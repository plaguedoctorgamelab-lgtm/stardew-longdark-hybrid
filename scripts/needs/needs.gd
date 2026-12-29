class_name Needs
extends RefCounted
## Energy and warmth. Changed once per ten-minute step by the conditions the
## ranger is in, and by actions, food, fire and sleep.

signal changed(energy: float, warmth: float)
signal ran_out(which: String)
signal ate
## A bar is running low: 1 the first warning, 2 the last (the Polish Pass).
signal running_low(which: String, level: int)

var tuning: Tuning
var energy: float = 270.0
var warmth: float = 100.0
var fed: bool = false        # a proper meal since waking
var energy_drain_on: bool = true
var warmth_drain_on: bool = true
var cap_mult: float = 1.0    # Phase 7: Body's swing on the energy cap (A full life only)
var _warned: Dictionary = {"energy": 0, "warmth": 0}   # the warning given last, until recovered
var walk_mult: float = 1.0   # Phase 7: well fed after a meal (Just the job only)


func _init(t: Tuning) -> void:
	tuning = t
	energy = max_energy()
	warmth = max_warmth()


func max_energy() -> float:
	return tuning.num("energy.max") * cap_mult


func max_warmth() -> float:
	return tuning.num("warmth.max")


func is_exhausted() -> bool:
	return energy < tuning.num("energy.exhausted_below")


func is_chilled() -> bool:
	return warmth < tuning.num("warmth.chilled_below")


## Warmth change for one step. ctx keys: indoors, stove_lit, weather (row),
## season (name), night (bool), clothing (warmth from what is worn),
## rain_half (the rain shell).
func warmth_delta(ctx: Dictionary) -> float:
	if ctx.get("indoors", false):
		return tuning.num("warmth.indoors_stove") if ctx.get("stove_lit", false) else tuning.num("warmth.indoors")
	var w: Dictionary = ctx["weather"]
	var d := float(w["warmth"])
	# The rain shell: rain and storms take half as much warmth.
	if ctx.get("rain_half", false) and d < 0.0 and str(w.get("id", "")) in ["rain", "storm"]:
		d *= 0.5
	d += tuning.num("warmth.season." + str(ctx["season"]))
	if ctx.get("night", false):
		d += tuning.num("warmth.night")
	# What the ranger wears (the starting clothes give 1).
	d += float(ctx.get("clothing", 1.0))
	if ctx.get("campfire", false):
		d += tuning.num("camp.fire_warmth")
	return d


## Energy spent walking during one step. ctx keys: indoors, walked, rough,
## weather (row).
func walk_cost(ctx: Dictionary) -> float:
	if ctx.get("indoors", false) or not ctx.get("walked", false):
		return 0.0
	var cost := tuning.num("energy.walk_per_step")
	if ctx.get("rough", false):
		cost *= tuning.num("energy.rough_ground_multiplier")
	var w: Dictionary = ctx["weather"]
	if w.get("harsh", false):
		cost *= tuning.num("energy.bad_weather_multiplier")
	if is_chilled():
		cost *= tuning.num("warmth.chilled_energy_multiplier")
	return cost * walk_mult


func step(ctx: Dictionary) -> void:
	if warmth_drain_on or warmth_delta(ctx) > 0.0:
		add_warmth(warmth_delta(ctx))
	if energy_drain_on:
		add_energy(-walk_cost(ctx))


func add_energy(amount: float) -> void:
	if amount < 0.0 and not energy_drain_on:
		return
	var before := energy
	energy = clampf(energy + amount, 0.0, max_energy())
	changed.emit(energy, warmth)
	_warn("energy", energy / max_energy(), amount < 0.0)
	if energy <= 0.0 and before > 0.0:
		ran_out.emit("energy")


func add_warmth(amount: float) -> void:
	if amount < 0.0 and not warmth_drain_on:
		return
	var before := warmth
	warmth = clampf(warmth + amount, 0.0, max_warmth())
	changed.emit(energy, warmth)
	_warn("warmth", warmth / max_warmth(), amount < 0.0)
	if warmth <= 0.0 and before > 0.0:
		ran_out.emit("warmth")


## The warnings before passing out: two for each bar, each given once, and
## again only once the bar has recovered (tuning energy.warn, warmth.warn).
func _warn(which: String, share: float, falling: bool) -> void:
	if share >= tuning.num(which + ".warn.recovered"):
		_warned[which] = 0
	var level := _level(which, share)
	if falling and level > int(_warned[which]):
		_warned[which] = level
		if share > 0.0:
			running_low.emit(which, level)


func _level(which: String, share: float) -> int:
	if share <= tuning.num(which + ".warn.last"):
		return 2
	return 1 if share <= tuning.num(which + ".warn.first") else 0


## The warning a bar is under: 0 none, 1 low, 2 nearly gone.
func warned(which: String) -> int:
	return int(_warned[which])


## The bars were set outright (a night's sleep, a loaded game): a warning for
## how they stand now counts as given.
func _set_warned() -> void:
	_warned = {"energy": _level("energy", energy / max_energy()), "warmth": _level("warmth", warmth / max_warmth())}


func spend(amount: float) -> void:
	add_energy(-amount)


## Food that matters (0.11.93): a proper meal, whoever cooked it. The next
## night's sleep fills the bar.
func fed_well() -> void:
	fed = true


func eat(food: Dictionary) -> void:
	if bool(food.get("meal", false)):
		fed_well()
	add_energy(float(food.get("energy", 0)))
	add_warmth(float(food.get("warmth", 0)))
	ate.emit()


func refill() -> void:
	fed = false
	energy = max_energy()
	warmth = max_warmth()
	_set_warned()
	changed.emit(energy, warmth)


## Waking with these values, had there been a proper meal the day before.
## Without one (and not forgiven, as the first mornings are) there is less
## energy. Returns whether the ranger went to bed unfed.
func wake(e: float, w: float, forgiven: bool) -> bool:
	var unfed := not fed
	fed = false
	set_values(minf(e, max_energy()) * (tuning.num("energy.unfed.share") if unfed and not forgiven else 1.0), w)
	return unfed


func set_values(e: float, w: float) -> void:
	energy = clampf(e, 0.0, max_energy())
	warmth = clampf(w, 0.0, max_warmth())
	_set_warned()
	changed.emit(energy, warmth)


func to_dict() -> Dictionary:
	return {"energy": energy, "warmth": warmth, "fed": fed}


func from_dict(d: Dictionary) -> void:
	energy = float(d["energy"])
	warmth = float(d["warmth"])
	fed = bool(d["fed"])
	_set_warned()


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## Phase 7: Body's swing on the energy cap (A full life only).
func set_cap_mult(m: float) -> void:
	cap_mult = m


## Phase 7: well fed after a meal (Just the job only).
func set_walk_mult(m: float) -> void:
	walk_mult = m
