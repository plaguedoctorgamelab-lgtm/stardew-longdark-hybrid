class_name Pet
extends RefCounted
## Phase 5a (Phase 5 Spec, A pet): the dog or the cat.
##
## The Chief's letter offers both; the ranger picks one (a game saved before
## Phase 5 gets the same letter). The pet lives at the station: its water
## bowl stands by the door, to be filled each day, and X on the pet pets it
## (once a day, for friendship), then tells it to come along. A pet along
## walks a little behind the ranger and waits outside doors, in the park and
## in town (One Game Spec, g4), day after day, until X at its own bed sends it
## home (Mark, 29 Dec: it kept staying behind by itself).
##
## How each helps, in Phase 5a:
##   dog: stops and barks once near a find not yet found; with a lost party
##        in the park, says which way to look.
##   cat: shy animals let you come twice as close; after dark the lantern's
##        light reaches a little further; it stares at a strange cousin near
##        by.
## The first time it helps in each way a line says so; after that a mark shows
## over it. From five hearts it brings something now and then, and at ten
## there is a picture (Mark, 29 Dec).

var _s: WeakRef
var tuning: Tuning
var kind: String = ""           # "", "dog" or "cat"
var name: String = ""
var points: int = 0
var petted_day: int = -1
var bowl_day: int = -1           # the day the bowl was last filled
var along: bool = false
var offered: bool = false        # the letter has been offered this game
var pos: Vector2 = Vector2.INF   # on the park's map, or the street's while in_town()
var _street: bool = false        # out on the town's street with the ranger
var facing: int = 0
var moving: bool = false
var _sniffed: Dictionary = {}    # find tile key -> day
var _stared: Dictionary = {}     # cousin seed -> true
var _hint_wait: float = 0.0
var told: Array = []             # the kinds of help a line has been said for
var gift_day: int = -1          # the day a pet last brought something
var pictured: Array = []         # the kinds whose full-hearts picture has been shown
var mark: String = ""            # the kind of help the mark over it is for
var _mark_left: float = 0.0
## Phase 5b: the second pet, at home while the first is the one about.
## {kind, name, points, petted, bowl}; X at it swaps the two.
var spare: Dictionary = {}


func _init(session: GameSession) -> void:
	_s = weakref(session)
	tuning = session.tuning


func s() -> GameSession:
	return _s.get_ref()


func has_pet() -> bool:
	return kind != ""


## The Chief's letter comes from summer of the first year (0.8.2: not on
## the first morning, when there's enough to learn already).
func offer_due() -> bool:
	var c := s().clock
	return c.year > 1 or c.season >= tuning.integer("pet.offer_from_season")


## Play is free (main.gd): the Chief's letter comes, once, out in the park,
## to a ranger with no pet yet (O6b: the rule is here, not on a screen).
func offer_if_due() -> void:
	var g := s()
	if offered or has_pet() or not offer_due() or g.pending_confirm != "" or g.place.in_building():
		return
	mark_offered()
	g.ask_choice("pet", g.content.text("pet_offer_title"), offer_options())


## The options for the Chief's letter.
func offer_options() -> Array:
	var c := s().content
	return [{"id": "dog", "label": c.text("pet_pick_dog", {"name": default_name("dog")})}, {"id": "cat", "label": c.text("pet_pick_cat", {"name": default_name("cat")})}]


func default_name(k: String) -> String:
	return str((tuning.value("pet.names") as Dictionary).get(k, k.capitalize()))


func choose(k: String) -> void:
	if k not in ["dog", "cat"]:
		return
	kind = k
	name = default_name(k)
	offered = true
	pos = home_spot()
	s().tell(s().content.text("pet_chosen_" + k, {"name": name}))


## Where the pet waits at home: beside the station door.
## Its bed: round the east side of the station, past the mailbox, well
## clear of the door (0.8.2: by the door, X kept patting it instead of
## going in).
func home_spot() -> Vector2:
	return s().visit.mailbox_pos() + tuning_vec("pet.home_from_mailbox")


## The water bowl, beside its bed.
func bowl_spot() -> Vector2:
	return s().visit.mailbox_pos() + tuning_vec("pet.bowl_from_mailbox")


func tuning_vec(key: String) -> Vector2:
	var a: Array = tuning.value(key)
	return Vector2(float(a[0]), float(a[1]))


func hearts() -> int:
	return mini(tuning.integer("pet.full_hearts"), points / tuning.integer("pet.hearts_points"))


func morning() -> void:
	var g := s()
	if not has_pet():
		# Not chosen yet: the letter comes again.
		offered = false
		return
	# Rain fills the bowl as well as the ranger does.
	if bowl_day == g.clock.absolute_day() - 1 or g.forage.wet_days.has(g.clock.absolute_day() - 1):
		points += tuning.integer("pet.bowl_points")
	_street = false
	pos = home_spot()
	if kind == "cat" and gift_due():
		_cat_gift()


# --- in the world ------------------------------------------------------------------------

func update(dt: float) -> void:
	var g := s()
	if not has_pet():
		return
	if pos == Vector2.INF:
		pos = home_spot()
	_mark_left -= dt
	if _mark_left <= 0.0:
		mark = ""
	if g.current_weather() in ["rain", "storm"]:
		bowl_day = g.clock.absolute_day()
	moving = false
	if not along:
		_street = false
		pos = home_spot()
		return
	var keep := tuning.num("pet.follow_tiles")
	if _street != g.place.in_town():
		# Through the gate with the ranger, either way: a step behind them.
		_street = g.place.in_town()
		pos = _lead() + (Vector2.RIGHT if _street else Vector2.LEFT) * keep
	# While the ranger is indoors it comes up to the door and waits there.
	var to := _lead() - pos
	if to.length() > tuning.num("pet.lost_tiles"):
		pos = _lead() - to.normalized() * keep
	elif to.length() > keep:
		# It keeps up with a ranger who walks faster than it does.
		var step := minf(to.length() - keep, maxf(tuning.num("pet.speed"), g.speed_tiles_per_second()) * dt)
		pos += to.normalized() * step
		moving = step > 0.001
		facing = Wildlife._facing_of(to)
	_hint_wait -= dt
	if _hint_wait <= 0.0 and g.place.map_id() == Place.PARK:
		_hint_wait = 1.0
		_help()
		if kind == "dog" and moving and gift_due() and randf() < tuning.num("pet.gift_chance"):
			_dog_gift()


## Whether the pet is out in town, so `pos` is a spot on the street.
func in_town() -> bool:
	return _street


## Who it walks behind: the ranger, on the street or in the park.
func _lead() -> Vector2:
	var g := s()
	return g.place.street_pos() if _street else g.place.park_pos()


## It has just helped: a line the first time in each way, then only its mark.
func _helped(how: String, line: String = "", with: Dictionary = {}) -> void:
	mark = how
	_mark_left = tuning.num("pet.mark_seconds")
	if told.has(how) and line == "":
		return
	if not told.has(how):
		told.append(how)
	with["name"] = name
	s().tell(s().content.text("pet_" + how if line == "" else line, with))


## Whether the pet along is fond enough, and it's been long enough, to bring something.
func gift_due() -> bool:
	return hearts() >= tuning.integer("pet.gift_hearts") and s().clock.absolute_day() - gift_day >= tuning.integer("pet.gift_days")


func _dog_gift() -> void:
	var g := s()
	var pool: Array = tuning.value("pet.dog_gifts")
	var item := str(pool.pick_random())
	if g.backpack.add(item, 1) > 0:
		g.ground.to_ground(item, 1)
	gift_day = g.clock.absolute_day()
	g.took_up()
	_helped("dog_gift", "pet_dog_gift", {"item": g.content.item_name(item).to_lower()})


func _cat_gift() -> void:
	var g := s()
	var n: Array = tuning.value("pet.cat_gift_money")
	var money := randi_range(int(n[0]), int(n[1]))
	gift_day = g.clock.absolute_day()
	g.park.money.earn(g.park.today(), "tips", money)
	g.tell(g.content.text("pet_cat_gift", {"name": name, "thing": g.content.text(str((tuning.value("pet.cat_gifts") as Array).pick_random())), "money": g.content.coins(money)}))


## At ten hearts, once for each animal: its picture.
func _full_hearts() -> void:
	if hearts() < tuning.integer("pet.full_hearts") or pictured.has(kind):
		return
	pictured.append(kind)
	var g := s()
	g.regions.set_scene_pic("vig_pet_hearts" if kind == "dog" else "vig_cat_hearts")
	g.show_note(g.content.text("pet_hearts_" + kind, {"name": name}))


func _help() -> void:
	var g := s()
	if kind == "dog":
		var r := tuning.num("pet.dog_sniff_tiles")
		var finds: Dictionary = g.world.meta.get("finds", {})
		for fid: String in finds:
			var t := Vector2i(int(finds[fid][0]), int(finds[fid][1]))
			if g.finds.finds_found.has(fid):
				continue
			var key := fid
			if g.place.park_pos().distance_to(Vector2(t)) <= r and int(_sniffed.get(key, -1)) != g.clock.absolute_day():
				_sniffed[key] = g.clock.absolute_day()
				_helped("dog_sniff")
				return
		var lp: Dictionary = g.park.visitors.lost_party()
		if not lp.is_empty() and int(_sniffed.get("lost", -1)) != g.clock.absolute_day():
			_sniffed["lost"] = g.clock.absolute_day()
			var v: Vector2 = (g.park.visitors.lost["center"] as Vector2) - g.place.park_pos()
			var dir: String = ["dir_e", "dir_se", "dir_s", "dir_sw", "dir_w", "dir_nw", "dir_n", "dir_ne"][posmod(int(round(v.angle() / (PI / 4.0))), 8)]
			_helped("dog_lost", "pet_dog_lost", {"dir": g.content.text(dir)})   # said every time: the way matters
	else:
		var r := tuning.num("pet.cat_stare_tiles")
		for a: Dictionary in g.wildlife.visible_animals():
			if str(a["id"]) == str(a["kind"]):
				continue
			if Vector2(a["pos"]).distance_to(g.place.park_pos()) <= r and not _stared.has(int(a["seed"])):
				_stared[int(a["seed"])] = true
				_helped("cat_stare")
				return
		var today := g.clock.absolute_day()
		if int(_sniffed.get("shy", -1)) != today:
			for a: Dictionary in g.wildlife.visible_animals():
				var near := g.wildlife.shy_distance(str(a["id"]))
				# Nearer than it would let the ranger come alone.
				if near > 0.0 and Vector2(a["pos"]).distance_to(g.place.park_pos()) < near / tuning.num("pet.cat_shy_mult"):
					_sniffed["shy"] = today
					_helped("cat_shy")
					return
		if g.wildlife.is_night() and int(_sniffed.get("night", -1)) != today:
			_sniffed["night"] = today
			_helped("cat_night")


func in_reach(p: Vector2, reach: float) -> bool:
	return has_pet() and not _street and pos != Vector2.INF and p.distance_to(pos) <= reach + 0.6


func bowl_in_reach(p: Vector2, reach: float) -> bool:
	return has_pet() and p.distance_to(bowl_spot()) <= reach + 0.6


## Whether X tells it to stay home: only beside its bed, so a stray press out
## in the park never sends it off.
func at_bed() -> bool:
	return s().place.park_pos().distance_to(home_spot()) <= tuning.num("pet.stay_tiles")


## X on the pet: a pat first each day, then come along, or stay at its bed.
## "" when there was nothing to do.
func touch() -> String:
	var g := s()
	if _pat():
		return "petted"
	if along and not at_bed():
		return ""
	along = not along
	g.tell(g.content.text("pet_along" if along else "pet_stay", {"name": name}))
	return "along" if along else "stay"


## The day's pat, for friendship. False once it has had it.
func _pat() -> bool:
	var g := s()
	if petted_day == g.clock.absolute_day():
		return false
	petted_day = g.clock.absolute_day()
	points += tuning.integer("pet.pet_points")
	g.skills.act("pet")
	g.tell(g.content.text("pet_petted_" + kind, {"name": name}))
	_full_hearts()
	return true


## X on the street with nothing else in reach: the day's pat only. It is a
## long way home, so it isn't sent there from town.
func pat_in_town() -> bool:
	if not _street or pos.distance_to(_lead()) > tuning.num("world.interact_reach_tiles") + 0.6:
		return false
	return _pat()


func fill_bowl() -> bool:
	var g := s()
	if bowl_day == g.clock.absolute_day():
		g.tell(g.content.text("pet_bowl_full", {"name": name}))
		return false
	bowl_day = g.clock.absolute_day()
	g.tell(g.content.text("pet_bowl_filled", {"name": name}))
	return true


func give_treat() -> bool:
	var g := s()
	if not g.backpack.remove("pet_treat", 1):
		return false
	points += tuning.integer("pet.treat_points")
	g.tell(g.content.text("pet_treat", {"name": name}))
	return true


## The cat's night eyes: the lantern reaches a little further.
func lantern_add() -> float:
	var g := s()
	if kind == "cat" and along and g.wildlife.is_night():
		return tuning.num("pet.cat_night_lantern_add")
	return 0.0


# --- the second pet (Phase 5b) ------------------------------------------------------------

func other_kind() -> String:
	return "cat" if kind == "dog" else "dog"


## The second pet's bed, beside the first.
func spare_spot() -> Vector2:
	return s().visit.mailbox_pos() + tuning_vec("pet.spare_home_from_mailbox")


func spare_bowl_spot() -> Vector2:
	return s().visit.mailbox_pos() + tuning_vec("pet.spare_bowl_from_mailbox")


func spare_in_reach(p: Vector2, reach: float) -> bool:
	return not spare.is_empty() and p.distance_to(spare_spot()) <= reach + 0.6


## The other animal, waiting on the cabin step, comes home.
func adopt_spare() -> void:
	var k := other_kind()
	spare = {"kind": k, "name": default_name(k), "points": 0, "petted": -1, "bowl": -1}
	s().tell(s().content.text("pet_spare_adopted", {"name": spare["name"]}))


## X at the pet at home: that one comes along, the other stays.
func swap() -> void:
	var g := s()
	var was := {"kind": kind, "name": name, "points": points, "petted": petted_day, "bowl": bowl_day}
	kind = str(spare["kind"])
	name = str(spare["name"])
	points = int(spare["points"])
	petted_day = int(spare["petted"])
	bowl_day = int(spare["bowl"])
	spare = was
	along = true
	pos = spare_spot()
	g.tell(g.content.text("pet_swap", {"name": name, "other": spare["name"]}))


func to_dict() -> Dictionary:
	return {"kind": kind, "name": name, "points": points, "petted": petted_day, "bowl": bowl_day, "offered": offered, "spare": spare, "along": along,
		"told": told, "gift_day": gift_day, "pictured": pictured}


## No pet yet.
func new_game() -> void:
	kind = ""
	name = ""
	points = 0
	petted_day = -1
	bowl_day = -1
	offered = false
	spare = {}
	along = false
	told = []
	gift_day = -1
	pictured = []
	mark = ""
	_street = false
	pos = Vector2.INF


func from_dict(d: Dictionary) -> void:
	kind = str(d["kind"])
	name = str(d["name"])
	points = int(d["points"])
	petted_day = int(d["petted"])
	bowl_day = int(d["bowl"])
	offered = bool(d["offered"])
	spare = d["spare"]
	along = bool(d["along"])
	told = (d["told"] as Array).duplicate()
	gift_day = int(d["gift_day"])
	pictured = (d["pictured"] as Array).duplicate()
	mark = ""
	_street = false
	pos = Vector2.INF


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## The letter has been offered this game.
func mark_offered() -> void:
	offered = true
