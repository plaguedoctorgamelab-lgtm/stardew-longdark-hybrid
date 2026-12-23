extends RefCounted
## O3b piece b2 (docs/O3 Split GameSession Spec.md): choices become typed
## requests. A kind ("verb:arg") is read as {kind, verb, arg}; its answer
## goes to the handler its owner registered, looked up by the verb exactly.
## answer_choice, answer_list and answer_confirm route on no prefix.

const SESSION := "res://scripts/game/game_session.gd"
const ROUTERS: Array[String] = [
	"func answer_choice(", "func answer_list(", "func answer_confirm(", "func list_options(", "func list_title(",
]


static func _body(path: String, header: String) -> String:
	var lines := FileAccess.get_file_as_string(path).split("\n")
	var out := PackedStringArray()
	var on := false
	for l: String in lines:
		if not on:
			on = l.begins_with(header)
			if on:
				out.append(l)
			continue
		if l.strip_edges() != "" and not (l.begins_with("\t") or l.begins_with(" ")):
			break
		out.append(l)
	return "\n".join(out)


## Every script under scripts/, as text.
static func _scripts() -> Dictionary:
	var out := {}
	var dirs := ["res://scripts"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			dirs.append(d + "/" + sub)
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				out[d + "/" + f] = FileAccess.get_file_as_string(d + "/" + f)
	return out


static func _found(text: String, pattern: String) -> Array[String]:
	var re := RegEx.new()
	re.compile(pattern)
	var out: Array[String] = []
	for m in re.search_all(text):
		out.append(m.get_string(1))
	return out


func test_the_routers_route_on_no_prefix(t: TestCase) -> void:
	for h: String in ROUTERS:
		var b := _body(SESSION, h)
		t.check(b != "", "%s is found" % h)
		t.check(not b.contains("begins_with("), "%s routes on no prefix" % h)
		t.check(not b.contains("kind =="), "%s compares no kind" % h)
		t.check(b.split("\n").size() < 12, "%s is a few lines" % h)


func test_a_kind_is_read_as_a_request(t: TestCase) -> void:
	t.equal(Choices.request("gift:rosa"), {"kind": "gift:rosa", "verb": "gift", "arg": "rosa"}, "verb and arg")
	t.equal(Choices.request("favask:gus:cedar")["arg"], "gus:cedar", "the arg keeps its own colons")
	t.equal(Choices.request("pantry"), {"kind": "pantry", "verb": "pantry", "arg": ""}, "a bare verb")
	t.equal(Choices.request("creature_change")["verb"], "creature_change", "a verb is matched whole, never by a prefix")


func test_every_verb_names_its_owner(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n := 0
	for reg: Choices in [s.choices, s.lists, s.confirms]:
		for v: String in reg.verbs():
			n += 1
			t.check(reg.owner_of(v) != "", "%s names its owner" % v)
	t.equal(n, 57, "31 choices, 11 lists and 15 yes/no questions (O4c c1: the two postcard choices parked)")


## Every kind the game asks, anywhere in the scripts, has an owner to answer it.
func test_every_kind_asked_is_answered(t: TestCase) -> void:
	var s := TestCase.new_session()
	var asked := 0
	var missing: Array[String] = []
	for path: String in _scripts():
		var text: String = _scripts()[path]
		for k in _found(text, "(?:choice_requested\\.emit|ask_choice)\\(\"([a-z_]+)"):
			asked += 1
			if not s.choices.handles(k):
				missing.append("choice %s (%s)" % [k, path])
		for k in _found(text, "\"kind\": \"(fest|intro_name)[:\"]"):
			asked += 1
			if not s.choices.handles(k):
				missing.append("choice %s (%s)" % [k, path])
		for k in _found(text, "(?:list_requested\\.emit|ask_list)\\(\"([a-z_]+)"):
			asked += 1
			if not s.lists.handles(k):
				missing.append("list %s (%s)" % [k, path])
		for k in _found(text, "pending_confirm = \"([a-z_]+)"):
			asked += 1
			if not (s.confirms.handles(k) or s.choices.handles(k)):
				missing.append("question %s (%s)" % [k, path])
	t.check(asked > 50, "the kinds asked are found (%d)" % asked)
	t.equal(missing, [], "every kind asked is answered by an owner")
	for k: String in ["buy:x", "sell:x", "home", "catalog_dest", "assign:x", "shop:x"]:
		t.check(s.lists.handles(k), "the list %s, reached from another list, is answered" % k)


func test_choices_reach_their_owners(t: TestCase) -> void:
	var s := TestCase.new_session()
	# The pastime and its length: two choices, one after the other.
	var asked: Array[String] = []
	s.choice_requested.connect(func(kind: String, _title: String, _o: Array) -> void: asked.append(kind))
	s.answer_choice("pastime", "read")
	t.equal(asked, ["pastime_len"], "a pastime asks how long")
	s.answer_choice("pastime_len", "")
	t.equal(s.home_life._pastime_pick, "", "a cancelled length forgets the pastime")
	# A sign's place, cancelled: nothing is put up and nothing is waiting.
	s.signs._pending_place = Vector2i(3, 3)
	s.signs._pending_item = "trail_sign"
	s.answer_choice("sign_place", "")
	t.equal(s.signs._pending_place, Vector2i(-1, -1), "the sign's place is forgotten")
	t.check(not s.signs.placed.has(Vector2i(3, 3)), "no sign went up")


func test_lists_reach_their_owners(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.answer_list("catalog", "dest"), "catalog_dest", "the catalog's Send to opens its list")
	t.equal(s.answer_list("catalog_dest", "station"), "catalog", "a destination goes back to the catalog")
	t.equal(s.park.deliver_to, "", "the station is the default")
	t.equal(s.answer_list("buy:grocery", "back"), "shop:grocery", "Back from buying is the shop's menu")
	t.equal(s.answer_list("home", "back"), "shop:carpentry", "Back from the home menu is the carpenter's")
	t.equal(s.answer_list("catalog", ""), "", "no pick, nothing")
	t.check(s.list_title("shop:grocery").contains(s.content.coins(s.park.money.wallet)), "a shop's title shows the wallet")
	t.check(not s.list_options("shop:grocery").is_empty(), "a shop's menu has options")
	t.check(s.list_title("staff") != "", "the staff board has a title")


func test_yes_and_no_reach_their_owners(t: TestCase) -> void:
	var s := TestCase.new_session()
	var mode := s.park.rent_mode
	s.pending_confirm = "rent_sign"
	s.answer_confirm(false)
	t.equal(s.park.rent_mode, mode, "no keeps the sign")
	s.pending_confirm = "rent_sign"
	s.answer_confirm(true)
	t.check(s.park.rent_mode != mode, "yes turns it")
	t.equal(s.pending_confirm, "", "the question is answered")
	s.answer_confirm(true)
	t.check(s.park.rent_mode != mode, "a stray yes with nothing asked does nothing")
