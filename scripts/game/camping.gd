class_name Camping
extends RefCounted
## Camp (O3c piece c1, from GameSession): making and packing up camp, the
## camp fire, and sleeping at camp.

signal camp_changed

var _s: WeakRef
## The game, held weakly as Park and Vehicles hold it, so it can be freed.
var g: GameSession:
	get:
		return null if _s == null else _s.get_ref()
var content: ContentDB
var tuning: Tuning
var world: WorldData
var camp: Dictionary = {}


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	world = session.world


func _camp_spot_ok(t: Vector2i) -> bool:
	if not world.in_bounds(t) or world.is_solid(t):
		return false
	var gnd := world.ground_at(t)
	return gnd != "shallows" and gnd != "deep_water" and gnd != "rock"


## Lays out the bedroll where the ranger stands and lights a small fire in
## front, using one firewood. One camp at a time: making a new one moves it.
func make_camp() -> bool:
	if g.place.in_building():
		g.tell(content.text("msg_camp_bad_spot"))
		return false
	var bed := g.place.park_tile()
	var fire := bed + g.facing_vector()
	if not _camp_spot_ok(bed) or not _camp_spot_ok(fire):
		g.tell(content.text("msg_camp_bad_spot"))
		return false
	# The ember bedroll needs no firewood: it keeps the camp warm by itself.
	var ember := g.refit_of(g.tool_in_pack("bedroll")) == "ember_moss"
	if not ember and not g.backpack.remove("firewood", 1):
		g.tell(content.text("msg_camp_need_wood"))
		return false
	camp = {"bed": bed, "fire": fire, "fire_minutes": 0 if ember else fire_minutes_per_firewood(), "ember": ember, "bedroll": g.tool_in_pack("bedroll")}
	g.skills.act("make_camp")
	camp_changed.emit()
	g.tell(content.text("msg_camp_warm_bedroll" if ember else "msg_camp_made"))
	return true


## Whether the pack holds what a fire needs, out in the park.
func could_light_fire() -> bool:
	if g.place.in_building() or g.place.in_town():
		return false
	var roll := g.tool_in_pack("bedroll")
	return roll != "" and (g.backpack.has("firewood") or g.refit_of(roll) == "ember_moss")


## Whether the camp's bedroll or fire is within reach.
func camp_in_reach() -> bool:
	if camp.is_empty() or g.place.in_building():
		return false
	var reach := tuning.num("world.interact_reach_tiles")
	return g.place.park_pos().distance_to(Vector2(camp["bed"]) + Vector2(0.5, 0.5)) <= reach or g.place.park_pos().distance_to(Vector2(camp["fire"]) + Vector2(0.5, 0.5)) <= reach


## Packs up the camp: the bedroll is kept, the fire put out, the spot left
## clear (tracker #20: a camp made by mistake stayed until slept in).
func pack_up_camp() -> bool:
	if camp.is_empty():
		return false
	camp = {}
	camp_changed.emit()
	g.tell(content.text("msg_camp_packed"))
	return true


## Minutes one firewood burns, in a camp fire or a stove, after skills.
func fire_minutes_per_firewood() -> int:
	return roundi(g.skills.value("fire_minutes_per_firewood", tuning.num("camp.fire_minutes_per_firewood")))


## How much longer than tuned a fire burns, after skills.
func fire_burn_mult() -> float:
	return float(fire_minutes_per_firewood()) / tuning.num("camp.fire_minutes_per_firewood")


## Beside a camp made with the ember bedroll, which stays warm with no fire.
func near_warm_camp() -> bool:
	if g.place.in_building() or camp.is_empty() or not bool(camp.get("ember", false)):
		return false
	var r := tuning.num("camp.fire_radius_tiles")
	return g.place.park_pos().distance_to(Vector2(camp["bed"]) + Vector2(0.5, 0.5)) <= r or g.place.park_pos().distance_to(Vector2(camp["fire"]) + Vector2(0.5, 0.5)) <= r


func campfire_lit() -> bool:
	return not camp.is_empty() and int(camp["fire_minutes"]) > 0


func near_lit_fire() -> bool:
	if g.place.in_building():
		return false
	if g.park.fire_ring_lit_near(g.place.park_pos(), tuning.num("camp.fire_radius_tiles")):
		return true
	if g.far.camp_fire_near(g.place.park_pos(), tuning.num("camp.fire_radius_tiles")) != "":
		return true
	if g.gate_camp.near_lit_fire(g.place.park_pos(), tuning.num("camp.fire_radius_tiles")):
		return true
	if not campfire_lit():
		return false
	return g.place.park_pos().distance_to(Vector2(camp["fire"]) + Vector2(0.5, 0.5)) <= tuning.num("camp.fire_radius_tiles")


## Feeds the camp fire with one firewood.
func feed_campfire() -> bool:
	if camp.is_empty() or not g.backpack.remove("firewood", 1):
		g.tell(content.text("msg_camp_need_wood"))
		return false
	camp["fire_minutes"] = int(camp["fire_minutes"]) + fire_minutes_per_firewood()
	camp_changed.emit()
	g.tell(content.text("msg_camp_fire_fed"))
	return true


## Sleeping at camp: the next morning at 6:00, partly rested (more with the
## ember bedroll or the Camp hand specialty). The ranger packs up the bedroll
## and puts out the fire, and the game saves.
func camp_sleep() -> void:
	g.wellbeing.on_sleep(g.wellbeing.bedroll_place())
	var slept := camp   # the new day packs it up
	g.clock.start_next_day(tuning.integer("time.day_start_minute"))
	var ember := bool(slept.get("ember", false))
	var ef := tuning.num("refits.ember_bedroll_restore") if ember else tuning.num("camp.wake_energy_fraction")
	var wf := tuning.num("refits.ember_bedroll_restore") if ember else tuning.num("camp.wake_warmth_fraction")
	var extra := g.skills.value("camp_restore", 0.0)
	var bonus := float(content.row("items", str(slept.get("bedroll", "bedroll"))).get("rest_bonus", 0.0))
	ef += bonus
	wf += bonus
	g.rest.wake_with(
		maxf(g.needs.energy, minf(g.needs.max_energy(), g.needs.max_energy() * ef + extra)),
		maxf(g.needs.warmth, minf(g.needs.max_warmth(), g.needs.max_warmth() * wf + extra)))
	g.place.travel({"map": Place.PARK, "pos": Vector2(slept["bed"]) + Vector2(0.5, 0.5), "facing": GameSession.FACING_DOWN}, "camp")
	camp = {}
	camp_changed.emit()
	var woke := g.rest.wake_lines()
	g.save_game()
	g.tell(content.text("msg_camp_woke"))
	if not g.first.on_sleep(woke):
		g.rest._tell_morning(woke)


## No camp.
func new_game() -> void:
	camp = {}


## The camp from a save ({} for none).
func from_dict(d: Dictionary) -> void:
	var c: Dictionary = d["camp"]
	camp = {} if c.is_empty() else {
		"bed": Vector2i(int(c["bed"][0]), int(c["bed"][1])),
		"fire": Vector2i(int(c["fire"][0]), int(c["fire"][1])),
		"fire_minutes": int(c["fire_minutes"]),
		"ember": bool(c["ember"]),
	}


## The camp was loaded or begun again: the view redraws.
func mark_changed() -> void:
	camp_changed.emit()


## The camp fire burns down by the minutes passed.
func burn(minutes: int) -> void:
	if not camp.is_empty() and int(camp["fire_minutes"]) > 0:
		camp["fire_minutes"] = maxi(0, int(camp["fire_minutes"]) - minutes)
		if int(camp["fire_minutes"]) == 0:
			camp_changed.emit()


## A new day: a camp nobody slept in is packed up too, the bedroll already on
## the ranger's belt (#275: one stood by the outlook for days).
func put_out() -> void:
	if not camp.is_empty():
		camp = {}
		camp_changed.emit()


## The camp for a save ({} for none).
func to_dict() -> Dictionary:
	return {"camp": {} if camp.is_empty() else {
		"bed": [camp["bed"].x, camp["bed"].y],
		"fire": [camp["fire"].x, camp["fire"].y],
		"fire_minutes": camp["fire_minutes"],
		"ember": bool(camp.get("ember", false)),
	}}
