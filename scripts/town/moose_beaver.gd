class_name MooseBeaver
extends RefCounted
## Phase 7d: Moose & Beaver (docs/Moose & Beaver Spec.md), the friendly
## roadside restaurant at the east end of Humdrum's main road. Open every
## hour of every day. It's a shop like the others (its menu is the "shops"
## row, its room a "town_interiors" row); this keeps what only it has:
## - the two counter people, Lorraine by day and Desmond by night (not
##   townsfolk: no hearts, gifts or birthdays), and who is on now;
## - the night cook learning the ranger's usual after a few late visits;
## - the seasonal promotion's gifts, one with a proper meal at most once a
##   day, never one already had, none once a season's set is complete (a
##   missed one comes back the same season next year), shown on a shelf at
##   the station;
## - the tip jar, and the storm-night line.
## Numbers are in tuning "moose_beaver"; words in the text table (mb_*).

const PLACE := "moose_beaver"
const DAY := "mb_day"
const NIGHT := "mb_night"
const SEASONS := ["spring", "summer", "autumn", "winter"]

var _s: WeakRef
var content: ContentDB
var tuning: Tuning
var late_orders: Dictionary = {}   # dish -> times ordered on a late visit
var late_nights: Dictionary = {}   # absolute day -> true: a late visit that night
var gifts: Dictionary = {}         # gift id -> absolute day it was given
var gift_day: int = -1             # the last day a gift came
var sets_said: Dictionary = {}     # season -> true: the whole set was cheered
var shelf_given: bool = false
var tips: int = 0
var talks: int = 0                 # for taking turns through the lines
var rng := RandomNumberGenerator.new()


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning


func s() -> GameSession:
	return _s.get_ref()


func t(key: String) -> Variant:
	return tuning.value("moose_beaver." + key)


# --- who is at the counter ------------------------------------------------------------------

## The counter person on now: Lorraine by day, Desmond by night.
func on_duty(minute: int = -1) -> String:
	if minute < 0:
		minute = s().clock.minute
	var m := posmod(minute, 1440)
	return DAY if m >= int(t("day_from")) and m < int(t("night_from")) else NIGHT


static func is_staff(person: String) -> bool:
	return person == DAY or person == NIGHT


func staff_name(person: String) -> String:
	return content.text(person + "_name")


## Whether now counts as a late visit (the night cook's hours, after supper).
func is_late(minute: int = -1) -> bool:
	if minute < 0:
		minute = s().clock.minute
	var m := posmod(minute, 1440)
	return m >= int(t("late_from")) or m < int(t("late_to"))


func is_stormy() -> bool:
	return s().current_weather() in (t("storm_weathers") as Array)


# --- talking --------------------------------------------------------------------------------

## A word with whoever is at the counter. Desmond asks "The usual?" once
## he knows it, on a late visit.
func talk(person: String) -> void:
	var g := s()
	if person == NIGHT and is_late() and knows_usual():
		var dish := usual()
		var price := price_of(dish)
		g.choice_requested.emit("mb_usual", content.text("mb_usual_ask", {"name": staff_name(NIGHT), "dish": content.item_name(dish)}),
			[{"id": "yes", "label": content.text("mb_usual_yes", {"price": price}), "enabled": g.park.money.can_afford(price)},
			{"id": "no", "label": content.text("mb_usual_no")}])
		return
	var text := line(person)
	g.townsperson_spoke.emit({"person": person, "name": staff_name(person), "text": text, "mood": "happy" if talks % 3 == 0 else "neutral",
		"hearts": 0, "no_hearts": true})


## What the counter person says: the storm line on a stormy night, a word
## about the season's set, else their own lines in turn.
func line(person: String) -> String:
	talks += 1
	if is_stormy():
		return content.text("mb_storm")
	var season := s().clock.season_name()
	if set_complete(season):
		return content.text("mb_set_done_again")
	var ids: Array = []
	for k in 20:
		if content.has("text", "%s_line_%d" % [person, k]):
			ids.append("%s_line_%d" % [person, k])
	var day := s().clock.absolute_day()
	return content.text(ids[posmod(day + talks, ids.size())])


# --- the usual ------------------------------------------------------------------------------

func knows_usual() -> bool:
	return late_nights.size() >= int(t("usual_visits")) and usual() != ""


## The dish most often ordered on late visits.
func usual() -> String:
	var best := ""
	var n := 0
	for d: String in late_orders:
		if int(late_orders[d]) > n:
			n = int(late_orders[d])
			best = d
	return best


func price_of(dish: String) -> int:
	for it: Dictionary in s().shops.shop(PLACE).get("sells", []):
		if str(it["item"]) == dish:
			return int(it["price"])
	return 0


## The answer to "The usual?": yes buys it to eat here.
func answer_usual(option_id: String) -> void:
	var g := s()
	if option_id == "yes":
		var why := g.shops.buy(PLACE, "here", usual())
		if why == "":
			g.message.emit(content.text("mb_usual_served", {"name": staff_name(NIGHT)}))
	elif option_id == "no":
		g.message.emit(content.text("mb_usual_other", {"name": staff_name(NIGHT)}))


# --- after a meal ---------------------------------------------------------------------------

## Called by Shops after a dish is bought here (kind "here" or "away").
## Returns lines to say after the meal's own.
func on_meal(item: String, kind: String) -> Array:
	var g := s()
	var out: Array = []
	var food := content.row("foods", item) if content.has("foods", item) else {}
	var meal := bool(food.get("meal", false))
	if kind == "here" and is_late():
		late_nights[g.clock.absolute_day()] = true
		late_orders[item] = int(late_orders.get(item, 0)) + 1
		g.pastimes.moment("mb_late", {"meal": content.item_name(item).to_lower()})
	elif kind == "here" and meal:
		g.pastimes.moment("mb_meal", {"meal": content.item_name(item).to_lower()})
	if meal:
		var gift := give_gift()
		if gift != "":
			out.append(content.text("mb_gift", {"name": staff_name(on_duty()), "gift": content.text("mb_" + gift), "promo": promo_name(g.clock.season_name())}))
			if not shelf_given:
				shelf_given = true
				# Into the backpack, or the station's chest if it's full.
				if g.backpack.room_for("gift_shelf") > 0:
					g.backpack.add("gift_shelf", 1)
					out.append(content.text("mb_shelf_given", {"name": staff_name(on_duty())}))
				else:
					(g.structures.chests[Home.STATION] as Inventory).add("gift_shelf", 1)
					out.append(content.text("mb_shelf_sent", {"name": staff_name(on_duty())}))
			var season := g.clock.season_name()
			if set_complete(season) and not sets_said.has(season):
				sets_said[season] = true
				out.append(content.text("mb_set_done", {"name": staff_name(on_duty())}))
	return out


# --- the seasonal gifts ---------------------------------------------------------------------

func season_set(season: String) -> Array[String]:
	var out: Array[String] = []
	for k in 4:
		out.append("gift_%s_%d" % [season, k + 1])
	return out


func promo_name(season: String) -> String:
	return content.text("mb_promo_" + season)


func set_complete(season: String) -> bool:
	for id in season_set(season):
		if not gifts.has(id):
			return false
	return true


## A gift from this season's set, if one is due: at most one a day, never
## one already had (from any year), none once the set is complete. Returns
## its id, or "".
func give_gift() -> String:
	var g := s()
	var day := g.clock.absolute_day()
	if gift_day == day:
		return ""
	var left: Array[String] = []
	for id in season_set(g.clock.season_name()):
		if not gifts.has(id):
			left.append(id)
	if left.is_empty():
		return ""
	var id := left[rng.randi_range(0, left.size() - 1)]
	gifts[id] = day
	gift_day = day
	return id


## The gifts had, by season, for the shelf: [[id, ...] x 4].
func shelf_rows() -> Array:
	var out := []
	for season: String in SEASONS:
		var row: Array[String] = []
		for id in season_set(season):
			if gifts.has(id):
				row.append(id)
		out.append(row)
	return out


# --- the tip jar ----------------------------------------------------------------------------

func tip() -> void:
	var g := s()
	var n := int(t("tip"))
	if not g.park.money.can_afford(n):
		g.message.emit(content.text("shop_cant_afford"))
		return
	g.park.money.spend(g.clock.absolute_day(), "shops", n)
	tips += 1
	g.message.emit(content.text("mb_tipped", {"name": staff_name(on_duty()), "price": n}))


## Walking in: on a stormy night, a word that the whole town is here.
func on_enter() -> void:
	if is_stormy():
		s().message.emit(content.text("mb_storm_enter"))


# --- saving ---------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"late_orders": late_orders.duplicate(), "late_nights": late_nights.keys(), "gifts": gifts.duplicate(), "gift_day": gift_day,
		"sets_said": sets_said.keys(), "shelf_given": shelf_given, "tips": tips, "talks": talks}


func from_dict(d: Dictionary) -> void:
	new_game()
	for k: String in d.get("late_orders", {}):
		late_orders[k] = int(d["late_orders"][k])
	for k: Variant in d.get("late_nights", []):
		late_nights[int(k)] = true
	for k: String in d.get("gifts", {}):
		gifts[k] = int(d["gifts"][k])
	gift_day = int(d.get("gift_day", -1))
	for k: Variant in d.get("sets_said", []):
		sets_said[str(k)] = true
	shelf_given = bool(d.get("shelf_given", false))
	tips = int(d.get("tips", 0))
	talks = int(d.get("talks", 0))


func new_game() -> void:
	late_orders = {}
	late_nights = {}
	gifts = {}
	gift_day = -1
	sets_said = {}
	shelf_given = false
	tips = 0
	talks = 0
	rng.randomize()
