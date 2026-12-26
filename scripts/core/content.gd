class_name ContentDB
extends RefCounted
## The content database. One JSON table per kind of thing in data/content/,
## loaded into memory. The rest of the game reaches content only through
## these lookup functions, so storage can change without touching callers.

const CONTENT_DIR := "res://data/content/"

var tables: Dictionary = {}   # table name -> Array of row dictionaries
var index: Dictionary = {}    # table name -> {id: row}
var errors: Array[String] = []


func _init(dir: String = CONTENT_DIR) -> void:
	for table in table_names(dir):
		_load_table(dir, table)
	# The hidden things' text is kept apart, but read like any other text.
	for id: String in index.get("spoiler_text", {}):
		if (index["text"] as Dictionary).has(id):
			errors.append(ContentDB.lab("lab_text_in_both") % id)
		index["text"][id] = index["spoiler_text"][id]
	var titled := _raw_text("ui_ranger_title")
	globals = {"ranger": titled, "ranger_title": titled, "park": _raw_text("ui_park_default")}


## The lab's own words (lab_text: debug replies, reports, content errors), as
## raw % formats. Static, so any script can reach them; always the game's own
## table, even when a test loads a scratch content folder. O1, D6.
static var _lab: Dictionary = {}


static func lab(id: String) -> String:
	if _lab.is_empty():
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(CONTENT_DIR + "lab_text.json")) == OK:
			for r: Dictionary in json.data["rows"]:
				_lab[str(r["id"])] = str(r["text"])
	return str(_lab.get(id, id))


## A text row's words as they stand, or "" (a scratch folder may not have it).
func _raw_text(id: String) -> String:
	return str((index.get("text", {}) as Dictionary).get(id, {}).get("text", ""))


## The tables are the .json files in the content folder, sorted (O1, D8): a new
## table is a new file, with no list to keep.
static func table_names(dir: String = CONTENT_DIR) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			out.append(f.get_basename())
	out.sort()
	return out


func _load_table(dir: String, table: String) -> void:
	var file_path := dir + table + ".json"
	var text := FileAccess.get_file_as_string(file_path)
	var json := JSON.new()
	var parsed: Variant = json.data if json.parse(text) == OK else null
	# A file that doesn't parse, or a table with no rows, loaded nothing (O1).
	if typeof(parsed) != TYPE_DICTIONARY or not (parsed as Dictionary).has("rows") or ((parsed as Dictionary)["rows"] as Array).is_empty():
		errors.append(ContentDB.lab("lab_table_not_loaded") % table)
		tables[table] = []
		index[table] = {}
		return
	var rows: Array = parsed["rows"]
	tables[table] = rows
	var by_id := {}
	for n in rows.size():
		var row: Dictionary = rows[n]
		var id := str(row.get("id", ""))
		if id.is_empty():
			errors.append(ContentDB.lab("lab_row_no_id") % [table, n + 1])
		elif by_id.has(id):
			errors.append(ContentDB.lab("lab_row_duplicate_id") % [table, n + 1, id])
		by_id[id] = row
	index[table] = by_id


## O1 (acceptance 5): a content mistake stops a debug boot at once. The lab's
## message, one mistake a line, naming each table and row; empty when the
## content is sound. main.gd shows it and quits.
static func boot_stop_message(c: ContentDB) -> String:
	if c.errors.is_empty():
		return ""
	return "\n".join(PackedStringArray([c.CONTENT_DIR] + c.errors))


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
## Their first words come from the text table (O1, D6), set when content loads.
var globals: Dictionary = {}


const THE := "name_own_the"   # the text row with the article a name may bring


func text(id: String, args: Dictionary = {}) -> String:
	var d: Dictionary = index.get("text", {})
	if not d.has(id):
		push_error("Content: no text '%s'" % id)
		return id
	var s: String = _with_coins(str(d[id]["text"]), args)
	if s.contains("{ranger") or s.contains("{park"):
		return _one_the(s.format(globals.merged(args)))
	return _one_the(s.format(args)) if not args.is_empty() else s


## Money in words, the one way it is written (D13, O6a): "1 coin", "4,750 coins".
func coins(n: int) -> String:
	return text("coins_one" if absi(n) == 1 else "coins_many", {"n": thousands(n)})


const GROUP := 3   # digits between commas


## A number as money shows it: 4750 is "4,750".
static func thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > GROUP:
		out = "," + s.substr(s.length() - GROUP) + out
		s = s.substr(0, s.length() - GROUP)
	return ("-" if n < 0 else "") + s + out


## A row asks for money by its number's name and "_coins": "{price_coins}"
## is the price in words.
func _with_coins(s: String, args: Dictionary) -> String:
	if s.contains("_coins}"):
		for k: Variant in args:
			var field := "{%s_coins}" % k
			if s.contains(field):
				s = s.replace(field, coins(int(args[k])))
	return s


## "the {name}" with a name that brings its own "The" (The Hum Stones) says
## it once: "You map the Hum Stones." (Mark, 20 Dec, O4a). The word is the
## text row name_own_the.
func _one_the(s: String) -> String:
	var d: Dictionary = index.get("text", {})
	if not d.has(THE):
		return s
	var the: String = d[THE]["text"]
	var both := the + " " + the + " "
	var low := the.to_lower() + " " + the + " "
	if not s.contains(low) and not s.contains(both):
		return s
	return s.replace(low, the.to_lower() + " ").replace(both, the + " ")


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
