extends RefCounted
## O4b piece b2 (O4 One Conversation Pipeline Spec): what can be offered.
## Each person's list is built once per talk, from data, by the ledger; one
## line picker with one "don't repeat" rule; one memory of what was said;
## one invitation system (friends' invitations and townsfolk plans, both
## plans in the ledger).


func _session() -> GameSession:
	var s := TestCase.new_session()
	s.new_game()
	s.visit.enter_town()
	return s


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


## The acceptance line: a talk builds the list once, whatever asks for its
## top on the way (the shut-counter check, the day's one thing, the row).
func test_list_built_once_per_talk(t: TestCase) -> void:
	var s := _session()
	for p: String in ["marge", "bev", "gus"]:
		s.town.met[p] = true
		s.town.talked_day.erase(p)
		var before := s.ledger.lists_built
		s.talking._talk_to(p)
		s.talking.show_row()
		t.equal(s.ledger.lists_built - before, 1, "%s: one talk, one list" % p)
		s.talking.cancel_talk()
		var after := s.ledger.lists_built
		s.talking._talk_to(p)
		t.equal(s.ledger.lists_built - after, 1, "%s: the next talk builds a fresh one" % p)
		s.talking.cancel_talk()


## The list's order is data (tuning talk.list_order), chat always last.
func test_list_order_is_data(t: TestCase) -> void:
	var s := _session()
	var order: Array = s.tuning.value("talk.list_order")
	t.equal(order, ["favor_ask", "piece", "thanks", "reminder", "news", "chat"], "the Town Talk order")
	s.town.met["bev"] = true
	s.ledger.owe_thanks("bev")
	var kinds := s.ledger.talk_list("bev").map(func(i: Dictionary) -> String: return str(i["kind"]))
	t.check(kinds.find("thanks") < kinds.find("chat") and kinds[-1] == "chat", "thanks before chat, chat last: %s" % [kinds])


## One picker: Town's day line, the fallback lines, "again" lines and
## balloons all pick through the ledger, with no picking of their own.
func test_one_picker(t: TestCase) -> void:
	t.check(_src("res://scripts/town/ledger.gd").contains("func pick_line("), "the ledger has the one picker")
	var town := _src("res://scripts/town/town.gd")
	t.check(town.contains("ledger.pick_line(") and not town.contains("fresh := fit.filter"), "Town's day line uses it")
	var convo := _src("res://scripts/town/convo.gd")
	t.check(convo.contains("ledger.pick_line(") and not convo.contains("% fit.size()"), "again lines and balloons use it")


## The one "don't repeat" rule: a line said is the last picked again until
## every other fitting line has been said.
func test_again_does_not_repeat(t: TestCase) -> void:
	var s := _session()
	var tried := 0
	for p: String in ["bev", "gus", "marge", "wren"]:
		var fit := 0
		for r: Dictionary in s.content.rows("again_lines"):
			if str(r["person"]) == p and s.convo._fits(r):
				fit += 1
		if fit < 2:
			continue
		var seen := {}
		for i in fit:
			seen[s.convo.again_line(p)] = true
		t.equal(seen.size(), fit, "%s: %d again lines in a row, none repeated" % [p, fit])
		tried += 1
	t.check(tried > 0, "someone had two again lines to try")


## The day's line said is in the one memory, by its id.
func test_one_memory_store(t: TestCase) -> void:
	t.check(not _src("res://scripts/town/town.gd").contains("var heard"), "Town keeps no memory of lines")
	var talking := _src("res://scripts/town/talking.gd")
	for v: String in ["var heard", "var told", "var asked"]:
		t.check(not talking.contains(v), "Talking has no " + v)
	var ledger := _src("res://scripts/town/ledger.gd")
	t.check(not ledger.contains("var told_items") and not ledger.contains("var knowledge"), "the ledger keeps one store")
	var s := _session()
	s.town.met["bev"] = true
	s.town.talked_day.erase("bev")
	s.talking._talk_to("bev")
	s.talking.cancel_talk()
	var line := s.town.line_row("bev")
	t.check(not line.is_empty() and s.ledger.was_said("line:" + str(line["id"])), "Bev's line is remembered: %s" % line.get("id", ""))


## Who knows what is the same memory: told, and kept to themselves.
func test_knowing_is_in_the_store(t: TestCase) -> void:
	var s := _session()
	s.ledger.learn("pip", "told:secret")
	t.check(s.ledger.was_said("know:pip:told:secret"), "Pip's knowing is a key in the one store")
	t.check(s.ledger.knows("pip", "told:secret") and not s.ledger.knows("wren", "told:secret"), "Pip knows, Wren doesn't")


## The acceptance line: one invitation system. A friend's invitation is a
## plan in the ledger; it holds nobody in town; taken up, it is gone; missed,
## it's mentioned kindly the next morning.
func test_one_invitation_system(t: TestCase) -> void:
	t.check(not _src("res://scripts/needs/people.gd").contains("var invites"), "People keeps no invitations of its own")
	var s := _session()
	s.town.met["wren"] = true
	var day := s.clock.absolute_day()
	s.people._add_invite("wren", "walk", day)
	var inv := s.ledger.invites()
	t.equal(inv.size(), 1, "booked in the ledger")
	t.equal(TownLedger.invite_kind_of(inv[0]), "walk", "a walk")
	var k := s.people.invite_kind("walk")
	s.debug.set_time(int(k["from"]))
	t.check(s.ledger.plan_at(s.clock.minute, "wren").is_empty(), "it holds Wren nowhere in town")
	t.check(not s.people.invite_now().is_empty(), "it can be taken up at its time, in town")
	s.people.on_activity("invite", {"done": int(k["minutes"]), "invite": s.people.invite_now()})
	t.check(s.ledger.invites().is_empty(), "taken up, it's gone")
	s.people._add_invite("wren", "walk", day)
	s.debug.skip_day()
	t.check(s.ledger.invites().is_empty(), "missed, it's let go")
	t.equal(str(s.people.missed.get("wren", "")), "walk", "and Wren mentions it kindly")
