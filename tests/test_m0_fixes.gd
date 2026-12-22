extends RefCounted
## M0 fixes during the freeze (docs/M0 Stabilize and Map.md, step 4). Each
## test was written to fail before its fix.


func _town() -> GameSession:
	var s := TestCase.new_session()
	s.town_open = true
	s.weather.today.assign(["clear", "clear", "clear"])
	s.visit.enter_town()
	return s


## Fix 4 (P1): an item dropped in town never lands at the park gate. The
## street and the town's rooms have nowhere to put it down, so it stays in
## the backpack.
func test_town_drop_stays_out_of_the_park(t: TestCase) -> void:
	var s := _town()
	s.backpack.add("firewood", 3)
	var i := -1
	for k in s.backpack.size():
		if s.backpack.item_at(k) == "firewood":
			i = k
	var gate := s.place.park_tile()
	var piles_before := s.ground.piles.size()
	t.check(not s.ground.drop_slot(s.backpack, i), "on the street: not dropped")
	t.equal(s.backpack.count("firewood"), 3, "on the street: still in the backpack")
	t.equal(s.ground.piles.size(), piles_before, "on the street: no new pile anywhere")
	t.check(not s.ground.piles.has(gate), "nothing at the park gate's tile")
	var room := ""
	for r: Dictionary in s.content.rows("town_places"):
		if s.shops.has_room(str(r["id"])):
			room = str(r["id"])
			break
	if t.check(room != "", "a town room to test in"):
		s.visit.enter_town_room(room)
		t.check(not s.ground.drop_slot(s.backpack, i), "in a town room: not dropped")
		t.equal(s.backpack.count("firewood"), 3, "in a town room: still in the backpack")
		t.check(not s.ground.piles.has(gate), "still nothing at the park gate's tile")


## Fix 5 (T13): working out someone's talk list doesn't use up "my note came
## down". The list is worked out more than once per talk, so the line must
## stay until it has really been told, and then go.
func test_note_came_down_waits_until_told(t: TestCase) -> void:
	var s := _town()
	s.town.met["bev"] = true
	s.favors.taken_down["bev"] = {"key": "", "day": s.clock.absolute_day(), "season": ""}
	var want := s.content.text("fv_down_bev")
	var first := s.ledger.talk_list("bev")
	var second := s.ledger.talk_list("bev")
	var item := {}
	for it: Dictionary in second:
		if str(it.get("kind", "")) == "reminder" and str(it.get("text", "")) == want:
			item = it
	t.check(first.any(func(it: Dictionary) -> bool: return str(it.get("text", "")) == want), "the first list has the line")
	t.check(not item.is_empty(), "a second look at the list still has it")
	if not item.is_empty():
		s.ledger.mark_told("bev", item)
	var third := s.ledger.talk_list("bev")
	t.check(not third.any(func(it: Dictionary) -> bool: return str(it.get("text", "")) == want), "once told, it's gone")
	t.check(not s.favors.taken_down.has("bev"), "the favor note is cleared once told")


## Fix 2 (P7): an error the old runner excused by name was in the game: a
## plain chat at a shop counter stopped half way (a typed-list mistake).
## The talk must open and count for the day.
func test_a_plain_chat_at_the_counter_opens(t: TestCase) -> void:
	var s := _town()
	for r: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(r["id"])] = true
	while s.clock.weekday() != 1:
		s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.clock.minute = 660
	s.town.place_everyone()
	var spoke := []
	s.townsperson_spoke.connect(func(talk: Dictionary) -> void: spoke.append(talk))
	t.equal(s.shops.keeper("gifts"), "bev", "Bev keeps the gift shop")
	s.answer_list("shop:gifts", "talk")
	t.equal(spoke.size(), 1, "Bev's talk opens")
	t.check(s.talking.talked_today("bev"), "and counts as today's chat")


## The save swap (step 5 blocker, Mark's answer 2 of 17 Dec): the new save is
## written beside the old one and swapped in so that a whole save is always on
## disk. A save cut off part way through the swap is still found and loaded.
const SWAP_DIR := "user://test_saves_m0/"


func _swap_dir() -> String:
	DirAccess.make_dir_recursive_absolute(SWAP_DIR)
	for f in DirAccess.get_files_at(SWAP_DIR):
		DirAccess.remove_absolute(SWAP_DIR + f)
	return SWAP_DIR


func _save_data(day: int) -> Dictionary:
	var d := {"version": SaveSystem.VERSION, "day": day}
	for k in SaveSystem.REQUIRED_KEYS:
		d[k] = {}
	return d


func _put(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_a_save_cut_off_mid_swap_is_still_found(t: TestCase) -> void:
	var dir := _swap_dir()
	var path := SaveSystem.slot_path(1, dir)
	# The new save is whole beside the old one, and the old one has gone.
	_put(path + ".tmp", JSON.stringify(_save_data(5)))
	_put(path + ".bak", JSON.stringify(_save_data(4)))
	t.equal(SaveSystem.latest(dir), path, "the title still finds the park's save")
	var res := SaveSystem.read(path)
	t.check(res["ok"], "it loads")
	if res["ok"]:
		t.equal(int(res["data"]["day"]), 5, "the newer whole save wins")
	# Cut off while the new save was still being written: the old one is used.
	_swap_dir()
	_put(path + ".tmp", "{\"version\": 2, \"day\": ")
	_put(path + ".bak", JSON.stringify(_save_data(4)))
	res = SaveSystem.read(path)
	t.check(res["ok"], "a half-written new save falls back to the old one")
	if res["ok"]:
		t.equal(int(res["data"]["day"]), 4, "the old whole save is loaded")


func test_saving_again_leaves_one_whole_save(t: TestCase) -> void:
	var dir := _swap_dir()
	var path := SaveSystem.slot_path(1, dir)
	t.check(SaveSystem.write(path, _save_data(1)), "first save written")
	t.check(SaveSystem.write(path, _save_data(2)), "second save written over it")
	var res := SaveSystem.read(path)
	t.check(res["ok"], "it loads")
	if res["ok"]:
		t.equal(int(res["data"]["day"]), 2, "the newer save is the one on disk")
	t.equal(Array(DirAccess.get_files_at(dir)), ["slot_1.json"], "nothing left over beside it")
	_swap_dir()
