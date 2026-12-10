class_name ContentDB
extends RefCounted
## The content database. One JSON table per kind of thing in data/content/,
## loaded into memory. The rest of the game reaches content only through
## these lookup functions, so storage can change without touching callers.

const CONTENT_DIR := "res://data/content/"
const TABLES: Array[String] = ["items", "foods", "weather_types", "weather_odds", "structures", "landmarks", "jobs", "obstacles", "recipes", "sites", "notes", "text", "spoiler_finds", "spoiler_text", "art_variety", "forage", "skills", "specialties", "magic_variants", "ideas", "spoiler_magic", "facilities", "placeables", "catalog", "income_sources", "visitor_types", "staff_roles", "staff_people", "badger_mischief", "suggestion_cards", "chief_letters", "pads", "spoiler_pads", "spoiler_cards", "job_types", "givers", "job_steps", "rewards", "job_templates", "job_spots", "spoiler_jobs", "spoiler_job_spots", "noticeables", "spoiler_more", "music", "townsfolk", "town_places", "routines", "gift_tastes", "dialogue", "spoiler_dialogue", "shops", "town_interiors", "books", "clothing", "festivals", "town_favors", "spoiler_heart_events", "fortune", "furniture", "crops", "home_upgrades", "animals", "night_finds", "creatures", "spoiler_creatures", "creature_jobs", "calendar_events", "oddballs", "far_sites", "spoiler_year", "wellbeing_lines", "weekly_quotes", "wellbeing_activities", "ranger_books", "hobbies", "reader_tastes", "people_kindness", "ranger_letters", "introductions", "weather_moods", "talk_people", "topics", "topic_answers", "stories", "grapevine", "ranger_memory", "gazette", "visitor_questions", "spend_time", "invitations", "humdrum_hour", "spoiler_talk", "town_details", "book_readers", "hester_stock_rules", "research_topics", "research_folders", "old_maps", "campfire_lines", "places", "facts", "fallback_lines", "path_network", "row_choices", "again_lines", "balloon_lines", "overheard_chatter", "invite_first", "region_sites", "park_areas"]

var tables: Dictionary = {}   # table name -> Array of row dictionaries
var index: Dictionary = {}    # table name -> {id: row}
var errors: Array[String] = []


func _init(dir: String = CONTENT_DIR) -> void:
	for table in TABLES:
		_load_table(dir, table)
	# The hidden things' text is kept apart, but read like any other text.
	for id: String in index.get("spoiler_text", {}):
		if (index["text"] as Dictionary).has(id):
			errors.append("text %s is in both text tables" % id)
		index["text"][id] = index["spoiler_text"][id]


func _load_table(dir: String, table: String) -> void:
	var file_path := dir + table + ".json"
	var text := FileAccess.get_file_as_string(file_path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY or not (parsed as Dictionary).has("rows"):
		errors.append("table %s did not load" % table)
		tables[table] = []
		index[table] = {}
		return
	var rows: Array = parsed["rows"]
	tables[table] = rows
	var by_id := {}
	for row: Dictionary in rows:
		var id := str(row.get("id", ""))
		if id.is_empty():
			errors.append("table %s has a row with no id" % table)
		elif by_id.has(id):
			errors.append("table %s has duplicate id %s" % [table, id])
		by_id[id] = row
	index[table] = by_id


func rows(table: String) -> Array:
	return tables.get(table, [])


func has(table: String, id: String) -> bool:
	return (index.get(table, {}) as Dictionary).has(id)


func row(table: String, id: String) -> Dictionary:
	var d: Dictionary = index.get(table, {})
	if not d.has(id):
		push_error("Content: no row '%s' in table '%s'" % [id, table])
		return {}
	return d[id]


func ids(table: String) -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in rows(table):
		out.append(str(r["id"]))
	return out


## Player-facing text, with {name} fields filled from args.
## Words any text can use, set by the game (0.9.4): {ranger}, the ranger's
## name ("Ranger" before one is signed), and {ranger_title}, "Ranger" and the
## name ("Ranger Robin"). First Days (0.10.25): {park}, the park's name as
## carved on its sign ("Dusk River Park" until then).
var globals: Dictionary = {"ranger": "Ranger", "ranger_title": "Ranger", "park": "Dusk River Park"}


func text(id: String, args: Dictionary = {}) -> String:
	var d: Dictionary = index.get("text", {})
	if not d.has(id):
		push_error("Content: no text '%s'" % id)
		return id
	var s: String = d[id]["text"]
	if s.contains("{ranger") or s.contains("{park"):
		return s.format(globals.merged(args))
	return s.format(args)


## Raw words from a table (a townsperson's line) with the game's names put in.
func fill(s: String) -> String:
	return s.format(globals) if s.contains("{ranger") or s.contains("{park") else s


func item_name(item_id: String) -> String:
	return text(row("items", item_id).get("name", item_id))


## An item's name inside a sentence: lower case, but a book keeps its title's
## capitals (0.10.29: "Bought miss pennywhistle...").
func item_word(item_id: String) -> String:
	var n := item_name(item_id)
	return n if str(row("items", item_id).get("kind", "")) == "book" else n.to_lower()
