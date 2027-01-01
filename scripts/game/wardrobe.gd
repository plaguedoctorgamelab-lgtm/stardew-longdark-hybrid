class_name Wardrobe
extends RefCounted
## What the ranger wears (Phase 4, 4a step 6): a hat, a coat and boots. Each
## piece is a row of the `clothing` table: its slot, the warmth it adds every
## ten minutes outdoors, an effect if it has one, and the overlay drawn over
## the ranger. The starting three add up to the old single clothing value,
## so nothing changes until new clothes are bought.

const SLOTS: Array[String] = ["hat", "coat", "boots"]
const LOOK_KINDS: Array[String] = ["body", "skin", "hair", "color", "hat"]

var content: ContentDB
var tuning: Tuning   # where a look's pictures go together
var worn: Dictionary = {}   # slot -> clothing id
## How the ranger looks (Strange addition): a row of `ranger_looks` for each
## of LOOK_KINDS, or {} for the ranger as first drawn. It changes nothing else.
var look: Dictionary = {}
var spare: Array[String] = []   # clothes owned but not worn: kept at the station, not in the backpack


func _init(c: ContentDB, t: Tuning) -> void:
	content = c
	tuning = t
	new_game()


func new_game() -> void:
	worn = {}
	spare = []
	look = {}
	coat_before = ""
	for r: Dictionary in content.rows("clothing"):
		if bool(r.get("start", false)):
			worn[str(r["slot"])] = str(r["id"])


func is_clothing(item: String) -> bool:
	return content.has("clothing", item)


func row(id: String) -> Dictionary:
	return content.row("clothing", id)


## Warmth every ten minutes outdoors from everything worn.
func warmth() -> float:
	var w := 0.0
	for slot: String in worn:
		w += float(row(worn[slot]).get("warmth", 0))
	return w


## True when something worn has this effect: "rain_half" (rain and storms
## take half as much warmth), "slow" (walk a little slower), "wade" (no
## slowdown in shallows and bog).
func has_effect(effect: String) -> bool:
	for slot: String in worn:
		if str(row(worn[slot]).get("effect", "")) == effect:
			return true
	return false


## How much walking speed is kept: the down parka's 5% slower.
func speed_factor() -> float:
	var f := 1.0
	for slot: String in worn:
		f *= float(row(worn[slot]).get("speed", 1.0))
	return f


## Puts a piece on. Returns the piece taken off ("" if none).
func put_on(id: String) -> String:
	var slot := str(row(id)["slot"])
	var off := str(worn.get(slot, ""))
	worn[slot] = id
	spare.erase(id)
	if off != "":
		spare.append(off)
	return off


## Keeps a piece with the spare clothes (bought, or taken off).
func keep(id: String) -> void:
	if is_clothing(id):
		spare.append(id)


## Spare clothes in a steady order: by slot, then name.
func spares_by_slot() -> Array[String]:
	var out: Array[String] = spare.duplicate()
	out.sort_custom(func(a: String, b: String) -> bool:
		var sa := SLOTS.find(str(row(a)["slot"]))
		var sb := SLOTS.find(str(row(b)["slot"]))
		return sa < sb if sa != sb else a < b)
	return out


## The ranger's picture: without the hat when another hat is worn, and an
## overlay for every piece that isn't the starting one, hat last.
func base_sheet() -> String:
	if not look.is_empty():
		return RangerSprite.look_sheet(self, "walk")
	var hat := str(worn.get("hat", ""))
	return "ranger_nohat" if hat != "" and not bool(row(hat).get("start", false)) else "ranger"


func overlays(festival: String = "") -> Array[String]:
	var out: Array[String] = _look_overlays(festival) if not look.is_empty() else _drawn_overlays()
	if festival != "" and look.is_empty():
		out.append(festival)
	return out


## Over a chosen look: boots, coat, hair, hat, and the festival's own last.
func _look_overlays(festival: String) -> Array[String]:
	var out: Array[String] = []
	for slot: String in ["boots", "coat"]:
		var over := str(row(str(worn.get(slot, ""))).get("overlay", "")) if worn.has(slot) else ""
		if over != "":
			out.append(over)
	out.append(RangerSprite.look_sheet(self, "hair"))
	var hat := hat_sheet()
	if hat != "":
		out.append(hat)
	if festival != "":
		# A crown sits on the head, or on the hat if there is one.
		out.append(_fitted(festival) if hat == "" else festival)
	return out


## The hat a chosen look has on: the one worn, or the ranger hat if it's wanted, or "".
func hat_sheet() -> String:
	var r := row(str(worn["hat"])) if worn.has("hat") else {}
	if str(r.get("overlay", "")) != "":
		return _fitted(str(r["overlay"]))
	return look_part("hat") if bool(r.get("start", false)) else ""


## The picture of a hat or crown that fits the new heads, if it has one.
func _fitted(sheet: String) -> String:
	return sheet + "_fit" if Art.has_picture(sheet + "_fit") else sheet


## The ranger waving, in the canoe or in the cart: {} for today's pictures.
func pose_sheets() -> Dictionary:
	var out := {}
	if not look.is_empty():
		for kind: String in ["wave", "canoe", "cart"]:
			out[kind] = RangerSprite.look_sheet(self, kind)
	return out


## The small mood face.
func face_sheet(mood: String) -> String:
	return "face_ranger_" + mood if look.is_empty() else RangerSprite.look_sheet(self, "face_" + mood)


## Every row of a kind of choice, in order.
func look_choices(kind: String) -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in content.rows("ranger_looks"):
		if str(r["kind"]) == kind:
			out.append(str(r["id"]))
	return out


func look_row(kind: String) -> Dictionary:
	return content.row("ranger_looks", str(look[kind]))


func look_part(kind: String) -> String:
	return str(look_row(kind)["part"])


## Puts a whole look on ({} for the ranger as first drawn). A kind left out,
## or one the game no longer has, is the first of its kind.
func wear_look(l: Dictionary) -> void:
	look = {}
	for kind: String in LOOK_KINDS if not l.is_empty() else []:
		var all := look_choices(kind)
		look[kind] = str(l[kind]) if all.has(str(l.get(kind, ""))) else all[0]


## The next or last choice of a kind. The first change of all starts from the
## first of every kind, so nothing else has to be chosen.
func change_look(kind: String, by: int) -> void:
	if look.is_empty():
		wear_look({kind: look_choices(kind)[0]})
	var all := look_choices(kind)
	look[kind] = all[posmod(all.find(str(look[kind])) + by, all.size())]


func _drawn_overlays() -> Array[String]:
	var out: Array[String] = []
	for slot: String in ["boots", "coat", "hat"]:
		var id := str(worn.get(slot, ""))
		if id != "" and str(row(id).get("overlay", "")) != "":
			out.append(str(row(id)["overlay"]))
	return out


## 0.10.7 (tracker #87): the rain shell goes on by itself when it rains and
## comes off when it stops, back to the coat that was on before. Returns
## "on", "off" or "". A warmer coat than the shell (the parka) stays on.
var coat_before: String = ""


func rain_shell_step(raining: bool) -> String:
	var owns := spare.has("rain_shell") or str(worn.get("coat", "")) == "rain_shell"
	if not owns:
		return ""
	var coat := str(worn.get("coat", ""))
	if raining and coat != "rain_shell":
		if coat != "" and float(row(coat).get("warmth", 0)) > float(row("rain_shell").get("warmth", 0)) + 1.0:
			return ""
		coat_before = coat
		put_on("rain_shell")
		return "on"
	if not raining and coat == "rain_shell" and coat_before != "" and spare.has(coat_before):
		put_on(coat_before)
		coat_before = ""
		return "off"
	return ""


func to_dict() -> Dictionary:
	return {"worn": worn.duplicate(), "spare": spare.duplicate(), "coat_before": coat_before, "look": look.duplicate()}


func from_dict(d: Dictionary) -> void:
	new_game()
	for slot: String in (d["worn"] as Dictionary):
		var id := str(d["worn"][slot])
		if is_clothing(id) and str(row(id)["slot"]) == slot:
			worn[slot] = id
	for id: Variant in (d["spare"] as Array):
		if is_clothing(str(id)):
			spare.append(str(id))
	coat_before = str(d["coat_before"])
	wear_look(d["look"])
