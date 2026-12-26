extends RefCounted
## Nothing sent to the ranger is lost for want of room (M3 piece 1). The test
## player finished the Star Tarn with a full pack and a full station chest:
## the lamp glass it gives was gone, and with it the railcar.


func _fill(inv: Inventory) -> void:
	for i in inv.size():
		inv.slots[i] = {"item": "sticks", "count": inv.stack_size("sticks")}


func _full() -> GameSession:
	var s := TestCase.new_session()
	_fill(s.backpack)
	_fill(s.structures.chests["ranger_station"])
	return s


func test_a_reward_waits_in_a_full_chest(t: TestCase) -> void:
	var s := _full()
	s.jobs.add("open_star_tarn", "given")
	s.jobs.debug_finish("open_star_tarn")
	var chest: Inventory = s.structures.chests["ranger_station"]
	t.equal(chest.count("lamp_glass"), 1, "the lamp glass is in the station chest")
	t.equal(chest.count("sticks"), 12 * chest.stack_size("sticks"), "and nothing was put out for it")
	var s2 := TestCase.new_session()
	s2.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.equal((s2.structures.chests["ranger_station"] as Inventory).count("lamp_glass"), 1, "still there after a load")


## With room in the pack a book lent or given comes once, not again in the
## chest; with none, it waits in the chest.
func test_a_book_comes_once(t: TestCase) -> void:
	for full: bool in [false, true]:
		var s := _full() if full else TestCase.new_session()
		var book := ""
		for r: Dictionary in s.content.rows("ranger_books"):
			if book == "" and str(r.get("keeper", "")) != "":
				book = str(r["id"])
		s.quill.give_skill_book(str(s.quill.row(book)["keeper"]), book)
		t.equal(s.sites.owned_anywhere(s.quill.item_of(book)), 1, "one copy, pack %s" % ["full" if full else "empty"])


## A game that already lost one gets it back when it's opened, once.
func test_an_older_game_gets_its_lost_part_back(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.jobs.add("open_star_tarn", "given")
	s.jobs.debug_finish("open_star_tarn")
	s.backpack.remove("lamp_glass", 1)
	var d: Variant = JSON.parse_string(JSON.stringify(s.to_dict()))
	for n in 2:
		var s2 := TestCase.new_session()
		s2.from_dict(d)
		t.equal(s2.sites.owned_anywhere("lamp_glass"), 1, "load %d: one lamp glass" % (n + 1))
		d = JSON.parse_string(JSON.stringify(s2.to_dict()))
	# Used on the railcar, it isn't lost.
	var s3 := TestCase.new_session()
	s3.from_dict(d)
	(s3.structures.chests["ranger_station"] as Inventory).remove("lamp_glass", 1)
	s3.jobs.spots_done["halt_railcar"] = true
	var s4 := TestCase.new_session()
	s4.from_dict(JSON.parse_string(JSON.stringify(s3.to_dict())))
	t.equal(s4.sites.owned_anywhere("lamp_glass"), 0, "one already used isn't given again")


## Whoever sends a thing to a chest asks the chests' owner to keep it, which
## makes room: adding straight in loses what doesn't fit.
func test_no_one_adds_to_a_chest_past_its_owner(t: TestCase) -> void:
	var found := PackedStringArray()
	for dir: String in ["buildings", "core", "game", "items", "living", "needs", "park", "save", "town", "ui", "world"]:
		var path := "res://scripts/" + dir
		if not DirAccess.dir_exists_absolute(path):
			continue
		for f in DirAccess.get_files_at(path):
			if not f.ends_with(".gd") or f == "structures.gd":
				continue
			for line in FileAccess.get_file_as_string(path + "/" + f).split("\n"):
				var code := line.strip_edges()
				if code.begins_with("(") and code.contains("structures.chests[") and code.contains("as Inventory).add("):
					found.append(f + ": " + code)
	t.equal(found.size(), 0, "\n".join(found))
