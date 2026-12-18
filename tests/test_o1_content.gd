extends RefCounted
## O1, One Content Pipeline (docs/O1 One Content Pipeline Spec.md): content
## lives in its tables, found from the folder, and a content mistake is loud.

const SCRATCH := "user://test_o1_content/"


func _scratch(tables: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	for f in DirAccess.get_files_at(SCRATCH):
		DirAccess.remove_absolute(SCRATCH + f)
	for name: String in tables:
		var fa := FileAccess.open(SCRATCH + name + ".json", FileAccess.WRITE)
		fa.store_string(JSON.stringify({"rows": tables[name]}))
		fa.close()
	return SCRATCH


## Acceptance 3: a new table file is loaded with no list to edit.
func test_a_new_table_is_found_from_the_folder(t: TestCase) -> void:
	var dir := _scratch({"text": [{"id": "hello", "text": "Hello"}], "o1_new_table": [{"id": "only_row"}]})
	var c := ContentDB.new(dir)
	t.check(c.errors.is_empty(), "a scratch folder loads cleanly: %s" % [c.errors])
	t.check(c.has("o1_new_table", "only_row"), "a table nobody listed is loaded")
	t.equal(ContentDB.table_names(dir), ["o1_new_table", "text"] as Array[String], "the table list is the folder's .json files, sorted")


## The real folder: every table on disk is loaded, and nothing else.
func test_the_game_loads_every_table_on_disk(t: TestCase) -> void:
	var on_disk: Array[String] = []
	for f in DirAccess.get_files_at(ContentDB.CONTENT_DIR):
		if f.ends_with(".json"):
			on_disk.append(f.get_basename())
	on_disk.sort()
	var c := ContentDB.new()
	var loaded: Array = c.tables.keys()
	loaded.sort()
	t.equal(loaded, on_disk, "the game loads exactly the tables in data/content/")
	t.check(on_disk.size() >= 111, "all %d tables found" % on_disk.size())


## Acceptance 5: a content mistake is named by table and row, and stops a debug boot.
func test_content_mistakes_are_named_by_table_and_row(t: TestCase) -> void:
	var dir := _scratch({"text": [{"id": "hello", "text": "Hello"}],
		"o1_dupes": [{"id": "a"}, {"id": "b"}, {"id": "a"}],
		"o1_no_id": [{"id": "a"}, {"name": "nameless"}],
		"o1_empty": []})
	var fa := FileAccess.open(dir + "o1_broken.json", FileAccess.WRITE)
	fa.store_string("{\"rows\": [ {\"id\": \"a\"}, ")
	fa.close()
	var c := ContentDB.new(dir)
	var all := "\n".join(c.errors)
	t.check(all.contains("o1_dupes") and all.contains("duplicate id a") and all.contains("row 3"), "a duplicate id names its table and row: %s" % all)
	t.check(all.contains("o1_no_id") and all.contains("row 2"), "a row with no id names its table and row")
	t.check(all.contains("table o1_empty did not load"), "an empty table is an error")
	t.check(all.contains("o1_broken"), "a file that does not parse names its table")
	var msg := ContentDB.boot_stop_message(c)
	t.check(msg.contains("o1_dupes") and msg.contains("o1_broken"), "the boot message lists every mistake")
	t.equal(ContentDB.boot_stop_message(ContentDB.new()), "", "the real content gives no boot message")


## The game's boot uses it: main.gd stops a debug build on a content mistake.
func test_the_debug_boot_checks_content(t: TestCase) -> void:
	var src := FileAccess.get_file_as_string("res://scripts/game/main.gd")
	t.check(src.contains("ContentDB.boot_stop_message(session.content)") and src.contains("OS.is_debug_build()"), "main.gd checks content at boot in a debug build")
