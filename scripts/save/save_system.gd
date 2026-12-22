class_name SaveSystem
extends RefCounted
## Save files. Each slot is one JSON file in the player's data folder with a
## version number. Version 3 (O5) is the one fresh start (D5): a save from
## before it is refused in plain words. Anything that cannot be read fails
## with a clear message and is never overwritten.

const VERSION := 3
const DEFAULT_DIR := "user://saves/"
## A block whose keys are its own content, not fixed ones.
const OPEN_BLOCKS: Array[String] = ["facts"]
## Parts inside a block that have fixed keys of their own.
const FIXED_PARTS: Array[String] = ["park.money", "park.week", "talking.meet", "talking.slow", "talking.visitors_week", "wellbeing.today", "wellbeing.values"]


static func slot_path(slot: int, dir: String = DEFAULT_DIR) -> String:
	return dir + "slot_%d.json" % slot


## The save written most recently in the folder (one file per park), or "" if there are none.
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
	if v < VERSION:
		return {"ok": false, "data": {}, "error": "msg_save_old", "missing": ""}
	var part := missing_part(data, like)
	if part != "":
		return {"ok": false, "data": {}, "error": "msg_save_missing", "missing": part}
	return {"ok": true, "data": data, "error": "", "missing": ""}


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
