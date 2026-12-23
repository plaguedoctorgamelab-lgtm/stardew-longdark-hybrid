extends RefCounted
## O4b piece b3 (O4 One Conversation Pipeline Spec): what is shown and what
## it changes. Talk runs through about three files: the Talk owner
## (talking.gd, with meeting people and slow time folded in), the Ledger (who
## and when) and Convo (what is shown). Each choice in the row is an action
## its owner carries out; the gift flow is written once, through Give….


const TALK_FILES := ["res://scripts/town/talking.gd", "res://scripts/town/ledger.gd", "res://scripts/town/convo.gd"]
## The Talk owner's parts, reached only through it (M2 four townsfolk, t4).
const TALK_PARTS := ["res://scripts/town/town_news.gd", "res://scripts/town/visitor_talk.gd",
	"res://scripts/town/welcome.gd", "res://scripts/town/humdrum_hour.gd"]
## The talk's own functions: whoever declares one runs talk. (Names shared
## with other things are left out: a sprite's wave, a table's row, Hester's
## Pick line, the Moose & Beaver staff's own gift, out of O4's scope.)
const TALK_FUNCS := ["_talk_to", "_talk_today", "_chat", "show_row", "answer_row", "answer_talk", "cancel_talk", "after_talk",
	"wave_and_show", "sign_of", "start_intro", "intro_line", "talk_list", "top_item", "favor_action", "do_of",
	"again_line", "balloon_line", "gift_options", "spend_options", "call_in", "news_line", "plans_morning"]


func _session() -> GameSession:
	var s := TestCase.new_session()
	s.new_game()
	s.visit.enter_town()
	return s


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _scripts(dir: String, out: Array[String]) -> Array[String]:
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		_scripts(dir.path_join(d), out)
	return out


## The acceptance line: talk runs through about three files. Meeting people
## and slow time are folded into the Talk owner; no other script declares
## one of the talk's own functions.
func test_talk_runs_through_three_files(t: TestCase) -> void:
	t.check(not FileAccess.file_exists("res://scripts/town/meeting.gd"), "meeting.gd is folded in")
	t.check(not FileAccess.file_exists("res://scripts/town/slow_time.gd"), "slow_time.gd is folded in")
	var where := {}
	for path: String in _scripts("res://scripts", []):
		var src := _src(path)
		for f: String in TALK_FUNCS:
			if src.contains("\nfunc %s(" % f) or src.contains("\nstatic func %s(" % f):
				where[path] = true
	var files := where.keys()
	files.sort()
	var others := files.filter(func(p: String) -> bool: return not TALK_FILES.has(p) and not TALK_PARTS.has(p))
	t.equal(others, [], "only the three talk files and the Talk owner's parts declare talk: %s" % [files])
	for path: String in _scripts("res://scripts", []):
		if path != TALK_FILES[0]:
			for c: String in ["TownNews.new(", "VisitorTalk.new(", "Welcome.new(", "HumdrumHour.new("]:
				t.check(not _src(path).contains(c), "%s makes no part of the talk" % path)


## Every choice the row shows says what it does, as a well-formed action
## with a registered verb.
func test_every_row_choice_is_an_action(t: TestCase) -> void:
	var s := _session()
	var verbs := s.actions.verbs()
	var seen := 0
	for r: Dictionary in s.content.rows("townsfolk"):
		var p := str(r["id"])
		s.town.met[p] = true
		s.convo.begin(p)
		for c: Dictionary in s.convo.row(p):
			var acts: Array = c.get("do", [])
			t.check(acts.size() == 1, "%s's %s has its action" % [p, c["id"]])
			for a: Dictionary in acts:
				t.equal(s.actions.problems(a), [], "%s's %s: %s parses" % [p, c["id"], a])
				t.check(verbs.has(str(a.get("kind", ""))), "%s's verb is registered" % a.get("kind", ""))
			seen += 1
		s.convo.end()
	t.check(seen > 0, "rows were read")


## Each id the row can show has an action; one place turns it into one.
func test_each_choice_id_has_an_action(t: TestCase) -> void:
	var s := _session()
	for id: String in ["bye", "shop", "give", "give:keys", "claim:keys", "meet:f", "fask:weather", "skillbook:b", "research", "reading", "errand", "report"]:
		var a := s.convo.do_of(id)
		t.check(not a.is_empty() and s.actions.problems(a).is_empty(), "%s does %s" % [id, a])


## A row choice is carried out through the actions: Bye ends the talk, and
## Give… asks what to give, with Never mind first.
func test_row_choices_are_carried_out(t: TestCase) -> void:
	var s := _session()
	s.town.met["bev"] = true
	s.backpack.add("apple", 1)
	s.talking._talk_to("bev")
	s.talking.show_row()
	var got := [{}]
	s.choice_requested.connect(func(kind: String, title: String, opts: Array) -> void: got[0] = {"kind": kind, "opts": opts})
	t.check(not s.convo.shown_choice("give").is_empty(), "Bev's row has Give… (an apple in the pack)")
	s.talking.answer_row("bev", "give")
	t.equal(str(got[0].get("kind", "")), "gift:bev", "Give… asks what to give")
	t.equal(str((got[0].get("opts", [{}]) as Array)[0].get("id", "x")), "", "Never mind first")
	s.talking.answer_row("bev", "bye")
	t.check(not s.convo.active(), "Bye ends the talk")


## The gift flow is written once: one call gives a gift, through Give…, and
## no person is named in it.
func test_one_gift_flow(t: TestCase) -> void:
	var calls := 0
	for path: String in _scripts("res://scripts", []):
		calls += _src(path).count("town.give(")
	t.equal(calls, 1, "one place gives a gift")
	var talk := _src(TALK_FILES[0])
	t.check(not talk.contains("_gift_said") and not talk.contains("_gift_in_box"), "the second gift path is gone")
	var at := talk.find("\nfunc give_gift(")
	var body := talk.substr(at, talk.find("\nfunc ", at + 1) - at)
	t.check(not body.contains("\"lyle\"") and not body.contains("Pruitt"), "no mayor in the gift flow")
	for path: String in _scripts("res://scripts", []):
		t.check(not _src(path).contains("Pruitt\""), "%s names no mayor" % path)


## The ranger's name is swapped for "Ranger" in one place.
func test_one_name_swap(t: TestCase) -> void:
	var n := 0
	for path: String in _scripts("res://scripts", []):
		n += _src(path).count("globals[\"ranger\"] = \"Ranger\"")
	t.equal(n, 1, "one swap")


## Meeting people and slow time are saved in the Talk owner's own block
## (O5: version 2 kept them apart), and come back into it.
func test_its_parts_are_saved_with_it(t: TestCase) -> void:
	var s := _session()
	s.talking.welcome.welcomed = true
	s.talking.welcome.tokens["bev"] = true
	s.talking.spent["rosa"] = 3
	s.talking.cards_sent = 2
	var d := s.to_dict()
	t.check(not d.has("meet") and not d.has("slow") and (d["talking"] as Dictionary).has("meet"), "saved in the talk's block")
	var s2 := TestCase.new_session()
	s2.from_dict(d)
	t.check(s2.talking.welcome.welcomed and s2.talking.welcome.tokens.has("bev"), "meeting people came in")
	t.equal(int(s2.talking.spent.get("rosa", -1)), 3, "slow time came in")
	t.equal(s2.talking.cards_sent, 2, "postcards too")
