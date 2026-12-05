class_name Archive
extends RefCounted
## Hester and Books spec, The Humdrum Historical Society: research with
## Agnes, the folders, the old maps and the reading room.
##
## - Research: Agnes's talk menu has Research…, listing what the ranger
##   could ask about (research_topics: what unlocks each). One request at a
##   time; the folder is ready the next morning, collected by talking to
##   her, and kept in the Log's Research page. A folder tells history, adds
##   a piece to one of the town's mysteries, or points toward a park site in
##   words only (never a map marker).
## - Old maps: at the map drawers, each map is studied once; its old names
##   go on the ranger's map only where the map is already revealed.
## - The reading room: reading archive papers rests a little.
## - Nothing leaves the building.
## Numbers are in tuning "hester".

const PLACE := "library"

var _s: WeakRef
var request: Dictionary = {}       # {"topic", "day"}: the one waiting, or {}
var folders: Dictionary = {}       # folder id -> day collected
var asked: Dictionary = {}         # topic -> true: asked about (silent ones too)
var studied: Dictionary = {}       # map id -> day studied


func _init(session: GameSession) -> void:
	_s = weakref(session)


func s() -> GameSession:
	return _s.get_ref()


func _t(id: String, args: Dictionary = {}) -> String:
	return s().content.text(id, args)


func _day() -> int:
	return s().clock.absolute_day()


func topic_name(topic: String) -> String:
	var c := s().content
	return s().talking.topic_name(topic) if c.has("topics", topic) else topic


func _unlocked(u: String) -> bool:
	var g := s()
	if u == "always":
		return true
	if u.begins_with("topic:"):
		return g.talking.topics.has(u.substr(6))
	if u.begins_with("site:"):
		return g.sites_open.has(u.substr(5))
	if u.begins_with("mapped:"):
		return g.map.is_landmark_mapped(u.substr(7))
	return false


## What the ranger could ask Agnes to research now: [{id, label}].
func options() -> Array:
	var g := s()
	var out := []
	for r: Dictionary in g.content.rows("research_topics"):
		var id := str(r["id"])
		if asked.has(id) or not _unlocked(str(r["unlock"])):
			continue
		out.append({"id": id, "label": topic_name(id)})
	return out


## Asks Agnes to look into something. Returns her answer.
func ask(topic: String) -> String:
	var g := s()
	if not request.is_empty():
		return _t("hs_research_busy", {"topic": topic_name(str(request["topic"]))})
	if not g.content.has("research_topics", topic):
		return _t("hs_research_silent")
	asked[topic] = true
	var f := str(g.content.row("research_topics", topic)["folder"])
	if f == "" or folders.has(f):
		return _t("hs_research_silent")
	request = {"topic": topic, "day": _day()}
	return _t("hs_research_take", {"topic": topic_name(topic)})


## Whether the waiting folder is ready: from the morning after.
func ready() -> bool:
	if request.is_empty():
		return false
	var g := s()
	return _day() > int(request["day"]) and (g.clock.minute >= int(g.tuning.value("hester.research_ready_minute")) or _day() > int(request["day"]) + 1)


## Talking to Agnes with a folder ready: she hands it over. Returns the
## line, or "".
func collect() -> String:
	var g := s()
	if not ready():
		return ""
	var f := str(g.content.row("research_topics", str(request["topic"]))["folder"])
	request = {}
	folders[f] = _day()
	var r := g.content.row("research_folders", f)
	var line := _t("hs_research_ready", {"title": str(r["title"])})
	var adds := str(r.get("adds", "history"))
	if adds.begins_with("piece:"):
		g.weird._piece_from("research", {"folder": f})
	elif adds.begins_with("pointer:"):
		var text: PackedStringArray = r["text"]
		g.park.add_note(_t("hs_pointer_note", {"title": str(r["title"]), "line": str(text[text.size() - 1])}), "story")
	return line


## The morning a folder is ready: said on waking.
func morning() -> Array[String]:
	var out: Array[String] = []
	if not request.is_empty() and _day() == int(request["day"]) + 1:
		out.append(_t("hs_folder_morning", {"topic": topic_name(str(request["topic"]))}))
	return out


## The folders collected, oldest first, for the Log.
func folder_list() -> Array:
	var ids := folders.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return int(folders[a]) < int(folders[b]) if int(folders[a]) != int(folders[b]) else a < b)
	return ids


# --- old maps ---------------------------------------------------------------------------

## The maps at the drawers, to study: [{id, label}].
func map_options() -> Array:
	var out := []
	for r: Dictionary in s().content.rows("old_maps"):
		var id := str(r["id"])
		out.append({"id": "oldmap:" + id, "label": _t("hs_map_study", {"title": str(r["title"])}), })
	return out


## Studies a map once: its old names go on the ranger's map where it's
## already been walked or mapped.
func study(map_id: String) -> String:
	var g := s()
	if not g.content.has("old_maps", map_id):
		return ""
	var r := g.content.row("old_maps", map_id)
	if studied.has(map_id):
		return _t("hs_map_again", {"title": str(r["title"])})
	studied[map_id] = _day()
	var shown := 0
	for l: Dictionary in r["labels"]:
		if label_shown(l):
			shown += 1
	if shown == 0:
		return _t("hs_map_none_yet", {"title": str(r["title"])})
	return _t("hs_map_studied", {"title": str(r["title"]), "desc": str(r["desc"])})


func label_pos(l: Dictionary) -> Vector2:
	var g := s()
	var lms: Dictionary = g.world.meta.get("landmarks", {})
	if not lms.has(str(l["at"])):
		return Vector2(-1, -1)
	var off: Array = l.get("offset", [0, 0])
	return g.world.landmark_pos(str(l["at"])) + Vector2(float(off[0]), float(off[1]))


## Whether an old name's spot is on revealed ground.
func label_shown(l: Dictionary) -> bool:
	var p := label_pos(l)
	return p.x >= 0.0 and s().map.is_revealed(Vector2i(p))


## The old names on the map now: [{text, pos}].
func map_labels() -> Array:
	var out := []
	for r: Dictionary in s().content.rows("old_maps"):
		if not studied.has(str(r["id"])):
			continue
		for l: Dictionary in r["labels"]:
			if label_shown(l):
				out.append({"text": str(l["text"]), "pos": label_pos(l)})
	return out


# --- the reading room --------------------------------------------------------------------

## Reading archive papers in the reading room rests a little.
func on_read() -> void:
	var g := s()
	g.pass_minutes(int(g.tuning.value("hester.reading_room_minutes")))
	g.needs.add_energy(float(g.tuning.value("hester.reading_room_energy")))


# --- saving -------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"request": request.duplicate(), "folders": folders.duplicate(), "asked": asked.keys(), "studied": studied.duplicate()}


func from_dict(d: Dictionary) -> void:
	new_game()
	var rq: Dictionary = d.get("request", {})
	if not rq.is_empty():
		request = {"topic": str(rq["topic"]), "day": int(rq["day"])}
	folders = Bookshop._ints(d.get("folders", {}))
	for t: Variant in d.get("asked", []):
		asked[str(t)] = true
	studied = Bookshop._ints(d.get("studied", {}))


func new_game() -> void:
	request = {}
	folders = {}
	asked = {}
	studied = {}
