class_name SaveSystem
extends RefCounted
## Save files. Each slot is one JSON file in the player's data folder with a
## version number. Version 3 (O5) is the one fresh start (D5): a save from
## before it is refused in plain words. Anything that cannot be read fails
## with a clear message and is never overwritten.

const VERSION := 15
const V10_REACH := 12     # how far, in tiles, the step to version 10 looks for clear ground
const HALF := 0.5
const FIRST_VERSION := 3   # the fresh start: every save from here on opens
const DEFAULT_DIR := "user://saves/"
## A block whose keys are its own content, not fixed ones.
const OPEN_BLOCKS: Array[String] = ["facts"]
## Parts inside a block that have fixed keys of their own.
const FIXED_PARTS: Array[String] = ["park.money", "park.week", "talking.meet", "talking.slow", "talking.visitors_week", "wellbeing.today", "wellbeing.values", "home_life.shelters"]
## What an id in a save may be, and the content tables that hold it.
const ID_KINDS: Dictionary = {
	"item": ["items"],
	"clothing": ["clothing"],
	"look": ["ranger_looks"],
	"collected": ["collections"],
	"furniture": ["furniture"],
	"recipe": ["recipes"],
	"idea": ["ideas"],
	"crop": ["crops"],
	"book": ["ranger_books"],
	"skill": ["skills"],
	"specialty": ["specialties"],
	"job": ["jobs", "spoiler_jobs", "town_favors", "creature_jobs", "job_templates"],
	"structure": ["structures"],
	"person": ["townsfolk", "creatures", "staff_people", "visitor_types", "routines"],
	"staff": ["staff_people"],
	"role": ["staff_roles"],
	"visitor": ["visitor_types"],
	"oddball": ["oddballs"],
	"forage": ["forage"],
	"site": ["sites", "region_sites", "far_sites", "landmarks", "structures"],
	"pad": ["pads", "spoiler_pads"],
	"catalog": ["catalog", "items"],
}
## Known ids that are in no table: places by the park, and the cabin guests'
## home among the campers' pads.
const NO_TABLE: Dictionary = {"site": ["gate", "bridge", "forest_edge"], "pad": ["cabin"]}
## Where a save holds ids: [kind, the thing that goes when its id is gone,
## where the id is on it]. In a path * is each one of a list or dictionary; a
## path ending in a name is one field, emptied instead. The id is the thing
## itself (""), its key ("key"), or a field of it ("item", "blanks.person",
## "0"; "key_of" is a field that is called key). A new list of ids in a save gets its line here (O5 s4).
const ID_PLACES: Array[Array] = [
	["item", "backpack.slots.*", "item"],
	["item", "backpack.belt.*", ""],
	["item", "structures.chests.*.*", "item"],
	["item", "structures.shelves.*.*", "item"],
	["item", "home.pantry.*", "item"],
	["item", "home_life.shelters.*.pantry.*", "item"],
	["item", "home.trunks.*.*", "item"],
	["item", "home_life.shelters.*.trunks.*.*", "item"],
	["item", "home.wall", ""],
	["item", "home.floor", ""],
	["item", "park.crates.*.*", "item"],
	["item", "park.gift_shelf.*", "item"],
	["item", "park.shelf_waiting.*", "0"],
	["item", "park.things.*", "id"],
	["item", "regions.cart.*", "item"],
	["item", "regions.canoe.*", "item"],
	["item", "regions.railcar.*", "item"],
	["item", "crafting.boxes.*.1.*", "item"],
	["item", "ground.piles.*.2.*", "item"],
	["item", "signs.placed.*", "2"],
	["item", "food.deliveries.*", "0"],
	["item", "food.bought.*", "key"],
	["item", "people.porch.*", "item"],
	["item", "people.left.*", ""],
	["item", "life.mail.*", "1"],
	["item", "favors.lost.*", "item"],
	["item", "town.gifts_known.*.*", "key"],
	["item", "moose_beaver.late_orders.*", "key"],
	["item", "jobs.jobs.*", "blanks.item"],
	["item", "jobs.offers.*", "blanks.item"],
	["item", "favors.board.*", "blanks.item"],
	["catalog", "park.orders.*", "cat"],
	["clothing", "wardrobe.worn.*", ""],
	["clothing", "wardrobe.spare.*", ""],
	["look", "wardrobe.look.*", ""],
	["collected", "wildlife.found.*", "key"],
	["collected", "wildlife.tries.*", "key"],
	["furniture", "home.placed.*", "item"],
	["furniture", "home_life.shelters.*.placed.*", "item"],
	["recipe", "crafting.recipes.*", ""],
	["idea", "crafting.ideas.*", ""],
	["crop", "garden.tiles.*", "2"],
	["book", "pastimes.chapters.*", "key"],
	["book", "pastimes.finished.*", "key"],
	["book", "pastimes.lent.*", "book"],
	["book", "quill.stock.*", ""],
	["book", "quill.sold_back.*", ""],
	["book", "quill.pick", ""],
	["book", "quill.held", ""],
	["skill", "skills.xp.*", "key"],
	["skill", "skills.chosen.*", "key"],
	["specialty", "skills.chosen.*", ""],
	["skill", "skills.offered.*", ""],
	["job", "jobs.jobs.*", "id"],
	["job", "jobs.offers.*", "id"],
	["job", "jobs.offers.*", "tpl"],
	["job", "jobs.pinned", ""],
	["job", "jobs.working", ""],
	["job", "favors.board.*", "id"],
	["job", "favors.board.*", "tpl"],
	["job", "favors.declined.*", "key"],
	["job", "favors.mailbox.*", ""],
	["job", "favors.mailed.*", ""],
	["job", "favors.lost.*", "key"],
	["job", "favors.taken_down.*", "key_of"],
	["job", "favors.down_day.*", "key"],
	["job", "ledger.plans.*", "favor"],
	["structure", "structures.progress.*", "key"],
	["structure", "structures.chests.*", "key"],
	["structure", "structures.shelves.*", "key"],
	["structure", "structures.stoves.*", "key"],
	["structure", "home_life.shelters.*", "key"],
	["structure", "crafting.boxes.*", "0"],
	["structure", "jobs.jobs.*", "blanks.structure"],
	["structure", "jobs.offers.*", "blanks.structure"],
	["person", "town.friendship.*", "key"],
	["person", "town.met.*", ""],
	["person", "town.talked_day.*", "key"],
	["person", "town.introduced.*", "key"],
	["person", "town.gifts_week.*", "key"],
	["person", "town.birthday_gift_year.*", "key"],
	["person", "town.gifts_known.*", "key"],
	["person", "town.today_line.*", "key"],
	["person", "jobs.jobs.*", "blanks.person"],
	["person", "jobs.offers.*", "blanks.person"],
	["person", "favors.board.*", "blanks.person"],
	["person", "favors.taken_down.*", "key"],
	["person", "ledger.plans.*", "person"],
	["person", "ledger.thanks_due.*", ""],
	["person", "life.dating.*", ""],
	["person", "life.mail.*", "0"],
	["person", "people.porch.*", "person"],
	["person", "people.left.*", "key"],
	["person", "people.missed.*", "key"],
	["person", "pastimes.lent.*", "person"],
	["person", "pastimes.tastes.*", ""],
	["person", "talking.meet.call_name.*", "key"],
	["person", "talking.meet.tokens.*", ""],
	["person", "talking.slow.spent.*", "key"],
	["person", "talking.slow.trip", "person"],
	["person", "talking.circles.*.*", "who"],
	["site", "sites.found.*", ""],
	["site", "sites.open.*", ""],
	["site", "travel.visits.*", "key"],
	["site", "map.landmarks.*", ""],
	["site", "map.sighted.*", ""],
	["site", "session.rumors.*", ""],
	["site", "jobs.jobs.*", "blanks.site_id"],
	["site", "jobs.offers.*", "blanks.site_id"],
	["site", "signs.placed.*", "3"],
	["site", "ledger.plans.*", "site"],
	["site", "park.badgers.*", "place"],
	["site", "park.mess_nights.*", "key"],
	["site", "park.parties.*", "dest"],
	["site", "park.lost", "place"],
	["site", "far.lost", "place"],
	["staff", "park.staff.*", "person"],
	["role", "park.staff.*", "role"],
	["staff", "park.board.*", ""],
	["visitor", "park.parties.*", "kind"],
	["visitor", "park.schedule.*", "kind"],
	["visitor", "park.carry.*", "kind"],
	["oddball", "park.parties.*", "oddball"],
	["oddball", "park.oddballs_seen.*", "key"],
	["forage", "forage.objects.*", "2"],
	["pad", "park.parties.*", "home"],
	["pad", "park.schedule.*", "home"],
	["pad", "park.carry.*", "home"],
	["pad", "park.pads.*", "key"],
	["pad", "park.orders.*", "pad"],
	["pad", "park.offered.*", ""],
]


static func slot_path(slot: int, dir: String = DEFAULT_DIR) -> String:
	return dir + "slot_%d.json" % slot


## The save files in the folder (one per park), the last played first.
static func _newest_first(dir: String) -> Array[String]:
	if not DirAccess.dir_exists_absolute(dir):
		return []   # nothing saved on this computer yet
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".json.bak") or f.ends_with(".json.tmp"):
			_recover(dir + f.get_basename())
	var out: Array[String] = []
	var when := {}
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			out.append(dir + f)
			when[dir + f] = FileAccess.get_modified_time(dir + f)
	out.sort_custom(func(a: String, b: String) -> bool: return when[a] > when[b] or (when[a] == when[b] and a < b))
	return out


## The save written most recently in the folder, or "" if there are none.
static func latest(dir: String = DEFAULT_DIR) -> String:
	var all := _newest_first(dir)
	return "" if all.is_empty() else all[0]


## Every park in the folder, the last played first: {path, name, clock}.
## `name` is "" for one not named yet, `clock` {} for a file that can't be read.
static func parks(dir: String = DEFAULT_DIR) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for path in _newest_first(dir):
		var parsed: Variant = whole(_parse(path))
		var clock: Variant = parsed.get("clock") if parsed is Dictionary else null
		out.append({"path": path, "name": peek_park(path, "", parsed), "clock": clock if clock is Dictionary else {}})
	return out


## A save's park name, without loading it (the title sign).
static func peek_park(path: String, fallback: String, parsed: Variant = null) -> String:
	if parsed == null:
		parsed = _parse(path)
	if typeof(parsed) != TYPE_DICTIONARY:
		return fallback
	var first: Variant = (parsed as Dictionary).get("first_days")
	var n := str((first as Dictionary).get("park_name", "")) if first is Dictionary else ""
	return n if n != "" else fallback


static func exists(path: String) -> bool:
	_recover(path)
	return FileAccess.file_exists(path)


## Writes the save beside the old one, then swaps it in, so a whole save is
## always on disk: first the new save as .tmp, then the old one aside as .bak,
## then the new one into place, then the old one away. A save cut off part way
## through is put back together by _recover the next time it is looked for.
static func write(path: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	data["version"] = VERSION
	var tmp := path + ".tmp"
	var bak := path + ".bak"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, " "))
	f.close()
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
		if DirAccess.rename_absolute(path, bak) != OK:
			return false
	if DirAccess.rename_absolute(tmp, path) != OK:
		DirAccess.rename_absolute(bak, path)
		return false
	if FileAccess.file_exists(bak):
		DirAccess.remove_absolute(bak)
	return true


## A save cut off part way through write(): when the save itself is missing,
## the whole new one (.tmp) is put in its place, or else the old one (.bak).
static func _recover(path: String) -> void:
	if FileAccess.file_exists(path):
		return
	for side in [path + ".tmp", path + ".bak"]:
		if FileAccess.file_exists(side) and _whole(side):
			DirAccess.rename_absolute(side, path)
			return


## True if the file reads as a save (a dictionary with a version). A
## half-written file is expected here, so it is parsed without an error line.
static func _whole(path: String) -> bool:
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK:
		return false
	return typeof(j.data) == TYPE_DICTIONARY and (j.data as Dictionary).has("version")


## Returns {"ok": bool, "data": Dictionary, "error": text id, "missing": the
## part it lacks}. `like` is what a save holds now (GameSession.to_dict):
## each of its blocks and their keys must be in the file, since loading reads
## them plainly.
static func read(path: String, like: Dictionary = {}) -> Dictionary:
	_recover(path)
	if not FileAccess.file_exists(path):
		return {"ok": false, "data": {}, "error": "msg_save_broken", "missing": ""}
	var parsed: Variant = _parse(path)
	if typeof(parsed) != TYPE_DICTIONARY or not (parsed as Dictionary).has("version"):
		return {"ok": false, "data": {}, "error": "msg_save_broken", "missing": ""}
	var data: Dictionary = parsed
	var v := int(data["version"])
	if v > VERSION:
		return {"ok": false, "data": {}, "error": "msg_save_too_new", "missing": ""}
	if v < FIRST_VERSION:
		return {"ok": false, "data": {}, "error": "msg_save_old", "missing": ""}
	# A damaged older save is told apart before its steps read from it.
	for needed: String in STEP_PARTS if v < VERSION else []:
		if typeof(data.get(needed)) != TYPE_DICTIONARY:
			return {"ok": false, "data": {}, "error": "msg_save_missing", "missing": needed}
	if not upgrade(data):
		return {"ok": false, "data": {}, "error": "msg_save_broken", "missing": ""}
	var part := missing_part(data, like)
	if part != "":
		return {"ok": false, "data": {}, "error": "msg_save_missing", "missing": part}
	return {"ok": true, "data": data, "error": "", "missing": ""}


## The parts the upgrade steps read.
const STEP_PARTS: Array[String] = ["session", "map", "jobs", "regions", "pet", "far", "facts", "sites", "travel", "talking", "archive", "wildlife", "year", "signs", "ground", "place", "forage", "home", "home_life", "backpack", "first_days", "wardrobe"]


## The upgrade steps (D5): the version a save is at -> what makes it the
## next one, changing the save's dictionary in place. To change what a save
## holds: raise VERSION, add its step here, keep the sample save
## (tests/fixtures/saves/v7.json) and add one for the new version. Steps never
## change once a build with them has gone out, and never use the game's
## classes: they must do the same in ten versions' time.
static func steps() -> Dictionary:
	var in_order: Array[Callable] = [_v3_to_v4, _v4_to_v5, _v5_to_v6, _v6_to_v7, _v7_to_v8, _v8_to_v9, _v9_to_v10, _v10_to_v11, _v11_to_v12, _v12_to_v13, _v13_to_v14, _v14_to_v15]
	var out := {}
	for i in in_order.size():
		out[FIRST_VERSION + i] = in_order[i]
	return out


## Version 4 (23 Dec 2026, Park in Spring Spec): a park region is opened by the
## player. The regions a game already has open are worked out from its gates
## and its bridge; the map also keeps the places seen from a lookout. A site
## opened before has shown the ranger what it shows now.
static func _v3_to_v4(d: Dictionary) -> void:
	d["region_banner"] = d["areas"]
	d.erase("areas")
	var spots: Array = d["jobs"]["spots"]
	var done := {}
	for j: Dictionary in d["jobs"]["jobs"]:
		if bool(j["finished"]):
			done[str(j["key"])] = true
	var r: Dictionary = d["regions"]
	var was: Dictionary = r["reached"]
	r.erase("reached")
	var opened := {"lantern_meadows": 0}
	if was.has("hollowpine_woods") or spots.has("fire_road_gate") or done.has("rg_fire_road"):
		opened["hollowpine_woods"] = was.get("hollowpine_woods", 0)
	if was.has("northern_line") or spots.has("rail_gate"):
		opened["northern_line"] = was.get("northern_line", 0)
	var rumors: Array = d["session"]["rumors"]
	if done.has("mend_bridge") or spots.has("bridge_mend"):
		opened["skull_lake_north"] = 0
	elif opened.has("northern_line") and not rumors.has("dusk_river_landing"):
		rumors.append("dusk_river_landing")
	r["opened"] = opened
	var sighted: Array = []
	for row: Array in [["open_pond", "bird_blind"], ["open_bird_blind", "static_tower"], ["open_trout_pool", "hum_stones"], ["open_picnic_terraces", "fire_road_gate"]]:
		if done.has(row[0]) and not rumors.has(row[1]):
			rumors.append(row[1])
	for row: Array in [["open_outlook", ["trout_pool", "picnic_terraces"]], ["open_tower", ["logging_camp", "broken_bridge"]]]:
		if done.has(row[0]):
			sighted.append_array(row[1])
	d["map"]["sighted"] = sighted


## Version 5 (26 Dec 2026, M3 piece 1): Hollowpine's sites lead to each other.
## A game already in the woods has been shown what its road and its opened
## sites show now. Nothing it found, opened or began is touched.
static func _v4_to_v5(d: Dictionary) -> void:
	var rumors: Array = d["session"]["rumors"]
	var sighted: Array = d["map"]["sighted"]
	var mapped: Array = d["map"]["landmarks"]
	var done := {}
	if (d["regions"]["opened"] as Dictionary).has("hollowpine_woods"):
		done["hollowpine_woods"] = true
	for j: Dictionary in d["jobs"]["jobs"]:
		if bool(j["finished"]):
			done[str(j["key"])] = true
	for row: Array in [["hollowpine_woods", "charcoal_kiln", false], ["open_charcoal_kiln", "cedar_knob", false], ["open_cedar_knob", "sap_camp", true],
			["open_cedar_knob", "star_tarn", true], ["open_sap_camp", "hollowpine_halt", false], ["open_star_tarn", "hollowpine_halt", false]]:
		if not done.has(row[0]):
			continue
		if not rumors.has(row[1]):
			rumors.append(row[1])
		if row[2] and not sighted.has(row[1]) and not mapped.has(row[1]):
			sighted.append(row[1])


## Version 6 (26 Dec 2026, M3 piece 2): the Northern Line has places. Every
## game gets its lookout, a shelter with nothing in it yet; one already in the
## region is shown its first place, and one hint in each region beyond.
static func _v5_to_v6(d: Dictionary) -> void:
	d["home_life"]["shelters"]["fire_watch"] = {"level": 0, "building": "", "done_day": -1, "placed": [], "moved": {}, "wall": "", "floor": "", "pantry": [], "next_id": 1}
	if not (d["regions"]["opened"] as Dictionary).has("northern_line"):
		return
	var rumors: Array = d["session"]["rumors"]
	for id: String in ["quarry_pool", "patrol_hut", "moose_lick"]:
		if not rumors.has(id):
			rumors.append(id)


## Version 7 (27 Dec 2026, M3 piece 3): Skull Lake North's places lead to each
## other. Every game gets its second home, with nothing in it yet; one already
## in the region is shown what the places it has opened show now. Jobs on its
## clipboard stay. (The parts the ferry takes that it had already earned are
## put back on loading, as any lost job part is.)
static func _v6_to_v7(d: Dictionary) -> void:
	d["home_life"]["shelters"]["hemlock_siding"] = {"level": 0, "building": "", "done_day": -1, "placed": [], "moved": {}, "wall": "", "floor": "", "pantry": [], "next_id": 1}
	if not (d["regions"]["opened"] as Dictionary).has("skull_lake_north"):
		return
	var rumors: Array = d["session"]["rumors"]
	var sighted: Array = d["map"]["sighted"]
	var mapped: Array = d["map"]["landmarks"]
	var done := {"": true}
	for j: Dictionary in d["jobs"]["jobs"]:
		if bool(j["finished"]):
			done[str(j["key"])] = true
	for row: Array in [["", "dusk_river_landing", false], ["open_landing", "beaver_ponds", false], ["open_beaver_ponds", "hollow_giant", false],
			["open_beaver_ponds", "wisp_fen", false], ["open_hollow_giant", "hemlock_siding", false], ["open_hollow_giant", "elf_post", false],
			["open_hemlock_tower", "handcar_shed", true], ["open_hemlock_tower", "left_eye_island", true], ["open_hemlock_tower", "right_eye_island", true],
			["open_hemlock_tower", "nose_island", true], ["open_ring_of_nine", "upfalls", false], ["open_ring_of_nine", "sprite_market", false],
			["open_jawbone_campground", "teeth", false]]:
		if not done.has(row[0]):
			continue
		if not rumors.has(row[1]):
			rumors.append(row[1])
		if row[2] and not sighted.has(row[1]) and not mapped.has(row[1]):
			sighted.append(row[1])


## Version 8 (27 Dec 2026, Mark's site rebalance): four of Skull Lake North's
## places now stand in the two regions still to open. One a game has opened
## stays open. One it only found or heard of is to be found again, over there:
## its marks and its unfinished jobs go, and what was done there still counts
## when its job comes back. The teeth are now shown by Birch Point.
static func _v7_to_v8(d: Dictionary) -> void:
	var open: Array = d["sites"]["open"]
	var gone: Array = []
	for row: Array in [["jawbone_campground", ""], ["raccoon_camp", "cj_raccoons"], ["wisp_fen", "cj_wisps"], ["sprite_market", "cj_sprites"]]:
		if open.has(row[0]):
			continue
		for list: Array in [d["sites"]["found"], d["session"]["rumors"], d["map"]["sighted"], d["map"]["landmarks"]]:
			list.erase(row[0])
		gone.append_array(["open_" + str(row[0]), row[1]])
	var jobs: Array = d["jobs"]["jobs"]
	var rumors: Array = d["session"]["rumors"]
	for j: Dictionary in jobs.duplicate():
		if not bool(j["finished"]) and gone.has(str(j["key"])):
			jobs.erase(j)   # loading lets go of a pin on a job that isn't there
		elif bool(j["finished"]) and str(j["key"]) == "open_birch_point" and not rumors.has("teeth"):
			rumors.append("teeth")


## Version 9 (27 Dec 2026, M3 piece 4): every game gets the Patrol Hut
## and the South Ridge tower, two shelters with nothing in them yet. (The hooked pole, for a game that has done
## the Northern Line's heavy work, is put back on loading, as any job part is.)
static func _v8_to_v9(d: Dictionary) -> void:
	for id: String in ["patrol_hut", "south_ridge_tower"]:
		d["home_life"]["shelters"][id] = {"level": 0, "building": "", "done_day": -1, "placed": [], "moved": {}, "wall": "", "floor": "", "pantry": [], "next_id": 1}


## Version 15 (1 Jan 2027, the Strange addition): how the ranger looks, and the
## rocks found. A game from before keeps the ranger it has, and has none.
static func _v14_to_v15(d: Dictionary) -> void:
	d["wardrobe"]["look"] = {}
	d["wildlife"]["found"] = {}
	d["wildlife"]["tries"] = {}


## The belt version 14 brought, peg by peg, each kind of tool's best first.
const V14_PEGS := 100   # the first peg's number
const V14_BELT := [["axe", ["axe"]], ["saw", ["saw"]], ["shovel", ["shovel"]], ["hammer", ["hammer"]], ["map", ["map"]],
	["bedroll", ["ember_bedroll", "bedroll_big", "bedroll"]], ["watering_can", ["watering_can"]], ["binoculars", ["binoculars"]],
	["camera", ["camera"]], ["camp_radio", ["camp_radio"]], ["lantern", ["glowcap_lantern", "lantern"]], ["compass", ["true_compass", "compass"]]]


## Version 14 (30 Dec 2026, Tools and Keys): the tools in the pack hang on a
## belt of their own, and what was in hand stays in hand.
static func _v13_to_v14(d: Dictionary) -> void:
	var slots: Array = d["backpack"]["slots"]
	var belt := {}
	var held := int(d["session"]["selected_slot"])
	for p in V14_BELT.size():
		for item: String in V14_BELT[p][1]:
			var at := -1
			for i in slots.size():
				if at < 0 and str((slots[i] as Dictionary).get("item", "")) == item:
					at = i
			if at < 0:
				continue
			belt[V14_BELT[p][0]] = item
			if at == held:
				d["session"]["selected_slot"] = V14_PEGS + p
			slots[at]["count"] = int(slots[at]["count"]) - 1
			if int(slots[at]["count"]) <= 0:
				slots[at] = {}
			break
	d["backpack"]["belt"] = belt
	d["first_days"]["hints"].append("belt_due")


## Version 13 (29 Dec 2026, Mark's yes to the play notes): what the pet has
## been told of and brought, mushrooms left in a patch, and trunks that hold
## things.
static func _v12_to_v13(d: Dictionary) -> void:
	d["pet"]["told"] = []
	d["pet"]["gift_day"] = -1
	d["pet"]["pictured"] = []
	d["forage"]["left"] = []
	d["forage"]["rain"] = []
	# Two jobs have a new second step (clear the pitches): what is kept by a
	# step's number moves up one, and a job that's done has it done.
	for j: Dictionary in d["jobs"]["jobs"]:
		if not str(j["key"]) in ["open_nose_island", "open_birch_point"]:
			continue
		for part: String in ["steps_done", "broken", "counts", "q", "base", "live"]:
			var moved := {}
			for key: String in j.get(part, {}):
				var n := key.get_slice(":", 0)
				moved[str(int(n) + 1) + key.substr(n.length()) if n.is_valid_int() and int(n) > 0 else key] = j[part][key]
			j[part] = moved
		if bool(j["finished"]):
			j["steps_done"]["1"] = true
	d["home"]["trunks"] = {}
	for id: String in d["home_life"]["shelters"]:
		d["home_life"]["shelters"][id]["trunks"] = {}


## Where the elves' doors stand by the Hollow Giant since version 12.
const V12_DOORS := Rect2i(1010, 680, 3, 1)


## Version 12 (29 Dec 2026, Mark's directions). The pet along is kept, not sent
## home by every load. And two places are cut, Upfalls and the Elf Post Office:
## what a game knew of them goes, a sign that named one lies on the ground where
## it stood, and talk of the falls is talk of the ring of stones.
static func _v11_to_v12(d: Dictionary) -> void:
	d["pet"]["along"] = false
	(d["far"] as Dictionary).erase("ledge")
	(d["facts"] as Dictionary).erase("upfalls_ledge")
	var cut := ["upfalls", "elf_post"]
	for id: String in cut:
		for list: Array in [d["sites"]["found"], d["sites"]["open"], d["session"]["rumors"], d["map"]["sighted"], d["map"]["landmarks"], d["jobs"]["seen"]]:
			list.erase(id)
		(d["regions"]["reported"] as Array).erase("open_" + id)
		(d["travel"]["visits"] as Dictionary).erase(id)
	var jobs: Array = d["jobs"]["jobs"]
	for j: Dictionary in jobs.duplicate():
		if str(j["key"]) in ["open_upfalls", "open_elf_post"]:
			jobs.erase(j)
	var news: Array = d["talking"]["news"]
	for n: Dictionary in news.duplicate():
		if cut.has(str((n["args"] as Dictionary).get("site", ""))):
			news.erase(n)
	var deeds: Array = d["talking"]["week_deeds"]
	for n: Dictionary in deeds.duplicate():
		if cut.has(str((n["args"] as Dictionary).get("site", ""))):
			deeds.erase(n)
	var topics: Dictionary = d["talking"]["topics"]
	if topics.has("upfalls"):
		topics["ring_of_nine"] = topics["upfalls"]
		topics.erase("upfalls")
	(d["talking"]["circles"] as Dictionary).erase("upfalls")
	(d["talking"]["narrowed"] as Dictionary).erase("upfalls")
	var asked: Array = d["archive"]["asked"]
	if asked.has("upfalls"):
		asked.erase("upfalls")
		if not asked.has("ring_of_nine"):
			asked.append("ring_of_nine")
	if str((d["archive"]["request"] as Dictionary).get("topic", "")) == "upfalls":
		d["archive"]["request"]["topic"] = "ring_of_nine"
	for animal: String in d["wildlife"]["guide"]:
		var where: Dictionary = (d["wildlife"]["guide"][animal] as Dictionary).get("where", {})
		where.erase("upfalls")
		if where.erase("elf_post"):
			where["hollow_giant"] = true
	var wandered: Dictionary = d["year"]["wandered"]
	for e: Array in (d["signs"]["placed"] as Array).duplicate():
		var spot := "%d,%d" % [int(e[0]), int(e[1])]
		if not cut.has(str(wandered.get(spot, e[3]))):
			continue
		d["signs"]["placed"].erase(e)
		wandered.erase(spot)
		var lying := {"count": 1, "item": str(e[2])}
		var there: Array = (d["ground"]["piles"] as Array).filter(func(p: Array) -> bool: return int(p[0]) == int(e[0]) and int(p[1]) == int(e[1]))
		if there.is_empty():
			d["ground"]["piles"].append([e[0], e[1], [lying]])
		else:
			(there[0][2] as Array).append(lying)
	# The elves' doors stand by the Hollow Giant now: whoever was there steps
	# down a tile, and so does what lay there.
	var at: Array = d["place"]["pos"]
	if str(d["place"]["map"]) == "park" and V12_DOORS.has_point(Vector2i(floori(float(at[0])), floori(float(at[1])))):
		at[1] = float(at[1]) + 1.0
	for lot: Array in [d["ground"]["piles"], d["signs"]["placed"]]:
		for e: Array in lot:
			if V12_DOORS.has_point(Vector2i(int(e[0]), int(e[1]))):
				e[1] = int(e[1]) + 1


## Version 11 (29 Dec 2026): River and Swamp's one bed, its shelter empty. (The
## wheel its water gate wants comes back by return_lost, like any lost part.)
static func _v10_to_v11(d: Dictionary) -> void:
	d["home_life"]["shelters"]["trapper_shack"] = {"level": 0, "building": "", "done_day": -1, "placed": [], "moved": {}, "wall": "", "floor": "", "pantry": [], "next_id": 1}


## Version 10 (28 Dec 2026). Food that matters: the next morning is a full one,
## whatever was eaten. And the railway rework: the track is two tiles tall and
## lies elsewhere. Its bed is kept clear: trail dug or widened there goes, and
## what stood there, or where rock is now, is moved to the nearest clear
## ground beside it, each to a tile of its own. A trail dug as far as the old
## bed is carried on to the new one, and the railcar, with the ranger if
## they're on it, is set on the track.
static func _v9_to_v10(d: Dictionary) -> void:
	d["needs"]["fed"] = true
	var rail := {"meta": _parse("res://data/world/world.json"), "chunks": {}, "full": {}}
	_v10_trails(d, rail)
	_v10_things(d, rail)
	_v10_vehicles(d, rail)


## The rows of the railway's bed at a column, its gravel with it ([first,
## last], or [] with no railway there): as it is now, or as it `was`.
static func _v10_bed(rail: Dictionary, x: int, was: bool = false) -> Array:
	var from: Dictionary = rail["meta"]["rail_was" if was else "rail_rows"]
	var i := x - int(from["from"])
	if i < 0 or i >= (from["rows"] as Array).size() or (from["rows"][i] as Array).is_empty():
		return []
	var rows: Array = from["rows"][i]
	return [int(rows[0]), int(rows[1])] if was else [int(rows[0]) - 1, int(rows[1]) + 1]


static func _v10_on_bed(rail: Dictionary, t: Vector2i, was: bool = false) -> bool:
	var rows := _v10_bed(rail, t.x, was)
	return not rows.is_empty() and t.y >= int(rows[0]) and t.y <= int(rows[1])


## Whether the world has something solid at a tile, before anything a game did.
static func _v10_solid(rail: Dictionary, t: Vector2i) -> bool:
	var n := int(rail["meta"]["chunk_size"])
	var c := Vector2i(floori(float(t.x) / n), floori(float(t.y) / n))
	var chunks: Dictionary = rail["chunks"]
	if not chunks.has(c):
		var path := "res://data/world/chunks/c_%d_%d.json" % [c.x, c.y]
		chunks[c] = _parse(path) if FileAccess.file_exists(path) else {}
	if (chunks[c] as Dictionary).is_empty():
		return true
	return str(chunks[c]["solid"][t.y - c.y * n])[t.x - c.x * n] == "1"


## Whether what stands at t can stay: off the new bed, and not where rock
## closed over the old one.
static func _v10_stays(rail: Dictionary, t: Vector2i) -> bool:
	return not _v10_on_bed(rail, t) and not (_v10_on_bed(rail, t, true) and _v10_solid(rail, t))


## Where something that stood at t stands now: there, if the railway left it
## be, or on the nearest clear tile off the bed that nothing else has.
static func _v10_place(rail: Dictionary, t: Vector2i) -> Vector2i:
	var full: Dictionary = rail["full"]
	if _v10_stays(rail, t):
		full[t] = true
		return t
	var best := t
	var nearest := INF
	for dy in range(-V10_REACH, V10_REACH + 1):
		for dx in range(-V10_REACH, V10_REACH + 1):
			var u := t + Vector2i(dx, dy)
			var far := Vector2(dx, dy).length()
			if far < nearest and not full.has(u) and not _v10_on_bed(rail, u) and not _v10_solid(rail, u):
				best = u
				nearest = far
	full[best] = true
	return best


static func _v10_trails(d: Dictionary, rail: Dictionary) -> void:
	var off := func(t: Array) -> bool: return not _v10_on_bed(rail, Vector2i(int(t[0]), int(t[1])))
	var dug: Array = (d["land"]["dug"] as Array).filter(off)
	d["vehicles"]["widened"] = (d["vehicles"]["widened"] as Array).filter(off)
	var has := {}
	for t: Array in dug:
		has[Vector2i(int(t[0]), int(t[1]))] = true
	for t: Vector2i in has.keys():
		var old := _v10_bed(rail, t.x, true)
		var now := _v10_bed(rail, t.x)
		if old.is_empty() or now.is_empty():
			continue
		var way := 0
		if t.y == int(old[0]) - 1:
			way = 1
		elif t.y == int(old[1]) + 1:
			way = -1
		var y := t.y + way
		while way != 0 and (y < int(now[0]) if way > 0 else y > int(now[1])):
			var u := Vector2i(t.x, y)
			if not has.has(u):
				has[u] = true
				dug.append([u.x, u.y])
			y += way
	d["land"]["dug"] = dug


static func _v10_things(d: Dictionary, rail: Dictionary) -> void:
	var signs: Array = d["signs"]["placed"]
	var things: Dictionary = d["park"]["things"]
	var piles: Array = d["ground"]["piles"]
	# What stays where it is keeps its tile, before anything is moved.
	var stay: Array = signs + piles
	for key: String in things:
		var at := key.split_floats(",")
		stay.append([at[0], at[1]])
	for e: Array in stay:
		var t := Vector2i(int(e[0]), int(e[1]))
		if _v10_stays(rail, t):
			rail["full"][t] = true
	var wandered: Dictionary = d["year"]["wandered"]
	for sign: Array in signs:
		var t := Vector2i(int(sign[0]), int(sign[1]))
		var to := _v10_place(rail, t)
		var key := "%d,%d" % [t.x, t.y]
		if to == t:
			continue
		if wandered.has(key):
			wandered["%d,%d" % [to.x, to.y]] = wandered[key]
			wandered.erase(key)
		sign[0] = to.x
		sign[1] = to.y
	for e: Array in piles:
		var t := Vector2i(int(e[0]), int(e[1]))
		var to := _v10_place(rail, t)
		if to != t:
			e[0] = to.x
			e[1] = to.y
	var moved := {}
	for key: String in things:
		var at := key.split_floats(",")
		var to := _v10_place(rail, Vector2i(int(at[0]), int(at[1])))
		moved["%d,%d" % [to.x, to.y]] = things[key]
	d["park"]["things"] = moved
	var camp: Dictionary = d["camping"]["camp"]
	for part: String in ["bed", "fire"]:
		if camp.has(part):
			var to := _v10_place(rail, Vector2i(int(camp[part][0]), int(camp[part][1])))
			camp[part] = [to.x, to.y]


## The railcar on its track; a cart left on the new bed back where carts
## start; and a ranger on the car, or beside the bed if it is rock there now.
static func _v10_vehicles(d: Dictionary, rail: Dictionary) -> void:
	var line: Array = rail["meta"]["rail_line"]
	var car: Array = d["vehicles"]["railcar"]
	if not car.is_empty():
		var x := clampf(float(car[0]), float(line[0][0]) + 2.0, float(line[-1][1]) - 2.0)
		var y := float(line[0][2])
		for p: Array in line:
			if x >= float(p[0]):
				y = lerpf(float(p[2]), float(p[3]), smoothstep(float(p[0]), float(p[1]), x))
		d["vehicles"]["railcar"] = [x, y]
	var place: Dictionary = d["place"]
	var cart: Array = d["vehicles"]["cart"]
	if not cart.is_empty() and str(place["riding"]) != "cart" and _v10_on_bed(rail, Vector2i(Vector2(cart[0], cart[1]).floor())):
		d["vehicles"]["cart"] = []
	if str(place["riding"]) == "railcar" and not car.is_empty():
		place["pos"] = (d["vehicles"]["railcar"] as Array).duplicate()
	elif str(place["map"]) == "park":
		var at := Vector2i(Vector2(place["pos"][0], place["pos"][1]).floor())
		if _v10_on_bed(rail, at, true) and _v10_solid(rail, at):
			var to := _v10_place(rail, at)
			place["pos"] = [to.x + HALF, to.y + HALF]


## Takes a save up to version `to`, one step at a time. False if a step is
## missing (a test keeps that from happening).
static func upgrade(data: Dictionary, to: int = VERSION, by: Dictionary = steps()) -> bool:
	var v := int(data["version"])
	while v < to:
		if not by.has(v):
			return false
		(by[v] as Callable).call(data)
		v += 1
		data["version"] = v
	return true


## Takes out of a save (in place) every id the content no longer has, with
## what it was on. Returns a line for each, for the events log: the kind, the
## id and where it was.
static func drop_unknown(data: Dictionary, content: ContentDB) -> Array[String]:
	var out: Array[String] = []
	var known := {}
	for kind: String in ID_KINDS:
		known[kind] = {}
		for table: String in ID_KINDS[kind]:
			known[kind].merge(content.index[table])
	for kind: String in NO_TABLE:
		for id: String in NO_TABLE[kind]:
			known[kind][id] = true
	# A building's second chest is kept under a name of its own.
	for r: Dictionary in content.rows("structures"):
		for f: Dictionary in (r.get("interior", {}) as Dictionary).get("furniture", []):
			if f.has("store"):
				known["structure"][str(f["store"])] = true
	for place: Array in ID_PLACES:
		_drop_at(data, str(place[1]).split("."), 0, str(place[2]), known[place[0]],
			func(id: String) -> void: out.append("%s %s (%s)" % [place[0], id, place[1]]))
	return out


static func _drop_at(at: Variant, path: PackedStringArray, i: int, field: String, known: Dictionary, drop: Callable) -> void:
	var last := i == path.size() - 1
	var keys: Array = [path[i]]
	if path[i] == "*":
		keys = (at as Dictionary).keys() if at is Dictionary else range((at as Array).size())
		keys.reverse()   # a list is shortened from its end
	for key: Variant in keys:
		if at is Array:
			key = int(key)
		if not last:
			_drop_at(at[key], path, i + 1, field, known, drop)
			continue
		var id := _id_on(at[key], key, field)
		if id == "" or known.has(id):
			continue
		drop.call(id)
		if path[i] != "*":
			at[key] = {} if at[key] is Dictionary else ""
		elif at is Dictionary:
			(at as Dictionary).erase(key)
		elif at[key] is Dictionary and (at[key] as Dictionary).keys() in [["item", "count"], ["count", "item"]]:
			at[key] = {}   # a slot: what is beside it stays where it was
		else:
			(at as Array).remove_at(key)


## The id on a thing in a save, or "" if it has none there. A job made from a
## template is named "tpl:<template>:<who or where>".
static func _id_on(thing: Variant, key: Variant, field: String) -> String:
	var v: Variant = key if field == "key" else thing
	if field not in ["", "key"]:
		for f in field.trim_suffix("_of").split("."):
			if v is Array:
				v = v[int(f)]
			elif v is Dictionary and (v as Dictionary).has(f):
				v = v[f]
			else:
				return ""
	var id := str(v)
	return id.get_slice(":", 1) if id.begins_with("tpl:") else id


## The first part of `like` that a save lacks ("clock", "clock.day",
## "park.money.wallet"), or "".
static func missing_part(data: Dictionary, like: Dictionary, at: String = "") -> String:
	for key: String in like:
		var name := key if at == "" else at + "." + key
		if not data.has(key):
			return name
		if (at == "" and key not in OPEN_BLOCKS) or name in FIXED_PARTS:
			var inside := missing_part(data[key], like[key], name) if data[key] is Dictionary else name
			if inside != "":
				return inside
	return ""


## A save file stores every number the same way, so 3 comes back as 3.0. This
## copy has whole numbers whole again, all through: the one place it is done
## (O5 s3). An owner that needs a decimal says float().
static func whole(v: Variant) -> Variant:
	if v is float:
		return int(v) if v == floorf(v) and absf(v) < 1e15 else v
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = whole(v[k])
		return out
	if v is Array:
		return (v as Array).map(whole)
	return v


## A file's JSON, or null when it doesn't parse. Quietly: a broken save is
## told to the player with msg_save_broken, not as an engine error (M0 step 5).
static func _parse(path: String) -> Variant:
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	return j.data
