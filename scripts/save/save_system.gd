class_name SaveSystem
extends RefCounted
## Save files. Each slot is one JSON file in the player's data folder with a
## version number. Older versions are upgraded step by step; anything that
## cannot be read fails with a clear message and is never overwritten.

const VERSION := 2
const DEFAULT_DIR := "user://saves/"
const REQUIRED_KEYS: Array[String] = ["clock", "weather", "ranger", "needs", "backpack", "structures", "map", "seed"]


static func slot_path(slot: int, dir: String = DEFAULT_DIR) -> String:
	return dir + "slot_%d.json" % slot


## The save written most recently in the folder (one file per park since
## First Days, and an older slot_1), or "" if there are none.
static func latest(dir: String = DEFAULT_DIR) -> String:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".json.bak") or f.ends_with(".json.tmp"):
			_recover(dir + f.get_basename())
	var best := ""
	var best_t := -1
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".json"):
			continue
		var t := FileAccess.get_modified_time(dir + f)
		if t > best_t:
			best_t = t
			best = dir + f
	return best


## A save's park name, without loading it (the title sign).
static func peek_park(path: String, fallback: String) -> String:
	var parsed: Variant = _parse(path)
	if typeof(parsed) != TYPE_DICTIONARY:
		return fallback
	var n := str(((parsed as Dictionary).get("first_days", {}) as Dictionary).get("park_name", ""))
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


## Returns {"ok": bool, "data": Dictionary, "error": text id}.
## `world` tells the upgrade steps about the current world: its size and
## where ring one sits in it ({"size": Vector2i, "ring_one_offset": Vector2i}).
static func read(path: String, world: Dictionary = {}) -> Dictionary:
	_recover(path)
	if not FileAccess.file_exists(path):
		return {"ok": false, "data": {}, "error": "msg_save_broken"}
	var parsed: Variant = _parse(path)
	if typeof(parsed) != TYPE_DICTIONARY or not (parsed as Dictionary).has("version"):
		return {"ok": false, "data": {}, "error": "msg_save_broken"}
	var data: Dictionary = parsed
	var v := int(data["version"])
	if v > VERSION:
		return {"ok": false, "data": {}, "error": "msg_save_too_new"}
	data = migrate(data, world)
	for key in REQUIRED_KEYS:
		if not data.has(key):
			return {"ok": false, "data": {}, "error": "msg_save_broken"}
	return {"ok": true, "data": data, "error": ""}


## A file's JSON, or null when it doesn't parse. Quietly: a broken save is
## told to the player with msg_save_broken, not as an engine error (M0 step 5).
static func _parse(path: String) -> Variant:
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	return j.data


## Upgrades an older save one version at a time; each version adds one step.
static func migrate(data: Dictionary, world: Dictionary = {}) -> Dictionary:
	var v := int(data["version"])
	while v < VERSION:
		if v == 1:
			data = _v1_to_v2(data, world)
		v += 1
	data["version"] = VERSION
	_stores_to_facts(data)
	return data


## O3a a2 (D3, inside version 2): the three private flag stores of a save
## from before 0.11.24 (jobs2.flags, year.flags, creatures.facts) move into
## the one "facts" block, keys unchanged. Version 3 (O5) folds it in.
static func _stores_to_facts(data: Dictionary) -> void:
	if data.has("facts"):
		return
	var out := {}
	for pair: Array in [["jobs2", "flags"], ["year", "flags"], ["creatures", "facts"]]:
		var block: Variant = data.get(pair[0], null)
		if not block is Dictionary or not (block as Dictionary).has(pair[1]):
			continue
		var store: Dictionary = (block as Dictionary)[pair[1]]
		for k: Variant in store:
			if out.has(k):
				push_error("SaveSystem: fact %s was in two stores; %s.%s kept" % [k, pair[0], pair[1]])
			out[k] = store[k]
		(block as Dictionary).erase(pair[1])
	data["facts"] = out


## Version 2: the world grew from the phase one test area to the whole
## forest region, with the test area (ring one) placed inside it. Every saved
## position moves by ring one's offset, and the map sheet is placed into the
## larger sheet. Changes to the land gain their own record.
static func _v1_to_v2(data: Dictionary, world: Dictionary) -> Dictionary:
	var off: Vector2i = world.get("ring_one_offset", Vector2i.ZERO)
	var size: Vector2i = world.get("size", Vector2i.ZERO)
	if data.has("ranger"):
		var r: Dictionary = data["ranger"]
		r["outdoor_pos"] = [float(r["outdoor_pos"][0]) + off.x, float(r["outdoor_pos"][1]) + off.y]
	var c: Dictionary = data.get("camp", {})
	if not c.is_empty():
		c["bed"] = [int(c["bed"][0]) + off.x, int(c["bed"][1]) + off.y]
		c["fire"] = [int(c["fire"][0]) + off.x, int(c["fire"][1]) + off.y]
	var moved := []
	for e: Array in data.get("chopped", []):
		moved.append([int(e[0]) + off.x, int(e[1]) + off.y, int(e[2])])
	data["chopped"] = moved
	if data.has("map") and size != Vector2i.ZERO:
		var m: Dictionary = data["map"]
		var ow := int(m["width"])
		var oh := int(m["height"])
		if ow != size.x or oh != size.y:
			for key in ["revealed", "traced", "pending"]:
				m[key] = MapState.embed(m[key], ow, oh, size.x, size.y, off)
			m["width"] = size.x
			m["height"] = size.y
	if not data.has("land"):
		data["land"] = {}
	return data
