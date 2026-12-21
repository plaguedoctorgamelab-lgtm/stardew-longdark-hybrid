extends RefCounted
## M0 fix 6: every mystery piece can be reached in play under today's talk
## rules (Town Talk). One test per piece, each driving the path a player
## takes: a favor taken, a favor's talk step in the row, an odd thing seen,
## the Gazette, a lost thing found, Agnes's research, the Hour on the radio,
## Esme's reading, or someone's "!" opening line. Spoiler rows: test names
## carry piece ids only, never what a piece says.


func _s() -> GameSession:
	var s := TestCase.new_session()
	s.debug.sites_open_start(7272)
	s.town_open = true
	s.talking.welcomed = true
	for r: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(r["id"])] = true
	s.visit.enter_town()
	s.clock.minute = 660
	s.town.place_everyone()
	return s


func _piece(s: GameSession, id: String) -> Dictionary:
	return s.content.row("spoiler_talk", id)


## Begins a mystery the way play does: a favor taken, or an odd thing seen.
func _begin(s: GameSession, m: String) -> void:
	match m:
		"a":
			s.favors._take_offer({"id": "lyle_weathervane"}, "board")
		"c":
			s.favors._take_offer({"id": "dot_return_to_sender"}, "ask")
		"b":
			for r: Dictionary in s.content.rows("spoiler_talk"):
				if str(r["kind"]) == "start" and str(r["mystery"]) == "b" and r.has("odd"):
					s.weird.witness(str(r["odd"]))


func _days(s: GameSession, n: int) -> void:
	for i in n:
		s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
		s.talking.morning()
	s.clock.minute = 660
	s.town.place_everyone()


func _hearts(s: GameSession, p: String, h: int) -> void:
	s.town.friendship[p] = s.tuning.integer("friendship.points_per_heart") * h


const FAVOR := {"a": "lyle_weathervane", "c": "dot_return_to_sender"}


## A favor's talk step: offered in the person's row, answered there. The
## favor's earlier talk steps are done first, in order, as in play.
func _favor_step(t: TestCase, id: String) -> void:
	var s := _s()
	var r := _piece(s, id)
	var src: Dictionary = r["source"]
	_begin(s, str(r["mystery"]))
	var p := str(src["person"])
	for st: Dictionary in s.jobs.def(str(FAVOR[str(r["mystery"])]))["steps"]:
		if str(st["kind"]) != "talk_to" or str(st["person"]) == p:
			break
		s.convo.begin(str(st["person"]))
		s.talking.answer_row(str(st["person"]), str(s.convo.favor_action(str(st["person"])).get("id", "")))
		s.talking.cancel_talk()
	s.convo.begin(p)
	var step := s.convo.favor_action(p)
	t.equal(str(step.get("id", "")), "fask:" + str(src["topic"]), "%s: the step is offered in the row" % id)
	s.talking.answer_row(p, str(step.get("id", "")))
	t.check(s.weird.pieces.has(id), "%s: held after the talk" % id)


## Someone's "!" opening line: the sign, then the line as the talk opens.
func _opener(t: TestCase, id: String) -> void:
	var s := _s()
	var r := _piece(s, id)
	var src: Dictionary = r["source"]
	var p := str(src.get("person", ""))
	t.equal(str(src.get("kind", "")), "opener", "%s: said as an opening line" % id)
	t.equal(s.talking.sign_of(p), "", "%s: no sign before the mystery begins" % id)
	_begin(s, str(r["mystery"]))
	t.check(s.weird.started.has(str(r["mystery"])), "%s: its mystery has begun" % id)
	if src.has("hearts"):
		_hearts(s, p, int(src["hearts"]) - 1)
		t.check(s.weird.opener_for(p).is_empty(), "%s: not yet, a heart short" % id)
		_hearts(s, p, int(src["hearts"]))
	if bool(src.get("after_talk", false)):
		t.equal(s.talking.sign_of(p), "", "%s: not before being asked" % id)
		s.talking._talk_to(p)
		s.talking.cancel_talk()
		_days(s, s.tuning.integer("weird.gus_days") - 1)
		t.equal(s.talking.sign_of(p), "", "%s: not the day before" % id)
		_days(s, 1)
	# A favor they're asking for comes first under "!": answered as a player
	# would (taken), then the piece is next.
	var fid := s.ledger.ask_id(p)
	if fid != "":
		s.talking._talk_to(p)
		s.answer_choice("favask:%s:%s" % [p, fid], "yes")
		s.talking.cancel_talk()
		t.equal(s.ledger.ask_id(p), "", "%s: their favor answered first" % id)
	t.equal(s.talking.sign_of(p), "need", "%s: the \"!\" sign is up" % id)
	t.equal(s.talking.sign_reason(p), "piece", "%s: for the piece" % id)
	var spoke := []
	s.townsperson_spoke.connect(func(talk: Dictionary) -> void: spoke.append(talk))
	s.talking._talk_to(p)
	t.check(not spoke.is_empty() and str(spoke[-1].get("text", "")) != "", "%s: the talk opens with the line" % id)
	t.check(s.weird.pieces.has(id), "%s: held once said" % id)
	s.talking.cancel_talk()
	t.equal(s.talking.sign_of(p), "", "%s: the sign comes down" % id)


## Agnes looks it up: asked, a few days, collected.
func _research(t: TestCase, id: String) -> void:
	var s := _s()
	var r := _piece(s, id)
	var folder := str(r["source"]["folder"])
	_begin(s, str(r["mystery"]))
	_days(s, 1)   # topics come with the morning
	var topic := ""
	for tr: Dictionary in s.content.rows("research_topics"):
		if str(tr["folder"]) == folder:
			topic = str(tr["id"])
	t.check(s.archive.options().any(func(o: Dictionary) -> bool: return str(o["id"]) == topic), "%s: Agnes can be asked about it" % id)
	s.archive.ask(topic)
	for i in 14:
		if s.archive.ready():
			break
		_days(s, 1)
	t.check(s.archive.ready(), "%s: the folder is ready" % id)
	s.archive.collect()
	t.check(s.weird.pieces.has(id), "%s: held once collected" % id)


# --- the first mystery ------------------------------------------------------------------

func test_piece_a1(t: TestCase) -> void:
	var s := _s()
	_begin(s, "a")
	t.check(s.weird.started.has("a") and s.weird.pieces.has("piece_a1"), "piece_a1: taking the favor begins it and gives the piece")


func test_piece_a2(t: TestCase) -> void:
	_favor_step(t, "piece_a2")


func test_piece_a3(t: TestCase) -> void:
	var s := _s()
	_begin(s, "a")
	s.weird.witness(str(_piece(s, "piece_a3")["source"]["odd"]))
	t.check(s.weird.pieces.has("piece_a3"), "piece_a3: seen")


func test_piece_a4(t: TestCase) -> void:
	_favor_step(t, "piece_a4")


func test_piece_a5(t: TestCase) -> void:
	var s := _s()
	_begin(s, "a")
	for i in 21:
		if s.weird.pieces.has("piece_a5"):
			break
		_days(s, 1)
	t.check(s.weird.pieces.has("piece_a5"), "piece_a5: printed in the Gazette within three weeks")


func test_piece_a6(t: TestCase) -> void:
	_opener(t, "piece_a6")


func test_piece_a7(t: TestCase) -> void:
	var s := _s()
	_begin(s, "a")
	t.check(s.favors.lost.has("lyle_weathervane"), "piece_a7: the lost thing is out in the park")
	t.check(s.favors.pick_lost("lyle_weathervane"), "piece_a7: picked up")
	t.check(s.weird.pieces.has("piece_a7"), "piece_a7: held once found")


func test_piece_a_hs1(t: TestCase) -> void:
	_research(t, "piece_a_hs1")


func test_piece_a_hs2(t: TestCase) -> void:
	_research(t, "piece_a_hs2")


# --- the second mystery -----------------------------------------------------------------

func test_mystery_b_begins(t: TestCase) -> void:
	var s := _s()
	_begin(s, "b")
	t.check(s.weird.started.has("b"), "an odd thing seen begins the second mystery")


func test_piece_b1(t: TestCase) -> void:
	_opener(t, "piece_b1")


func test_piece_b2(t: TestCase) -> void:
	_opener(t, "piece_b2")


func test_piece_b3(t: TestCase) -> void:
	_opener(t, "piece_b3")


func test_piece_b4(t: TestCase) -> void:
	_opener(t, "piece_b4")


func test_piece_b5(t: TestCase) -> void:
	var s := _s()
	_begin(s, "b")
	for w in 40:
		if s.weird.pieces.has("piece_b5"):
			break
		_days(s, 7)
		while s.clock.weekday() != s.tuning.integer("slow.hour_weekday"):
			_days(s, 1)
		s.clock.minute = s.tuning.integer("slow.hour_from") + 10
		s.hands.use_radio()
	t.check(s.weird.pieces.has("piece_b5"), "piece_b5: heard on the Hour within forty weeks")


func test_piece_b6(t: TestCase) -> void:
	_opener(t, "piece_b6")


func test_piece_b_hs1(t: TestCase) -> void:
	_research(t, "piece_b_hs1")


func test_piece_b_hs2(t: TestCase) -> void:
	_research(t, "piece_b_hs2")


# --- the third mystery ------------------------------------------------------------------

func test_piece_c1(t: TestCase) -> void:
	var s := _s()
	_begin(s, "c")
	t.check(s.weird.started.has("c") and s.weird.pieces.has("piece_c1"), "piece_c1: taking the favor begins it and gives the piece")


func test_piece_c2(t: TestCase) -> void:
	_favor_step(t, "piece_c2")


func test_piece_c3(t: TestCase) -> void:
	_favor_step(t, "piece_c3")


func test_piece_c4(t: TestCase) -> void:
	_favor_step(t, "piece_c4")


func test_piece_c5(t: TestCase) -> void:
	_opener(t, "piece_c5")


func test_piece_c6(t: TestCase) -> void:
	var s := _s()
	_begin(s, "c")
	var opened := false
	for minute in range(480, 1320, 30):
		s.clock.minute = minute
		s.town.place_everyone()
		if s.convo.row("esme").any(func(o: Dictionary) -> bool: return str(o["id"]) == "reading"):
			opened = true
			break
	t.check(opened, "piece_c6: Esme offers a reading")
	s.home_life.read_fortune()
	t.check(s.weird.pieces.has("piece_c6"), "piece_c6: held after the reading")


func test_piece_c_hs1(t: TestCase) -> void:
	_research(t, "piece_c_hs1")


func test_piece_c_hs2(t: TestCase) -> void:
	_research(t, "piece_c_hs2")


## Every piece has a test above, so a new piece can't slip in untested.
func test_every_piece_has_its_test(t: TestCase) -> void:
	var s := TestCase.new_session()
	var mine: Array = (get_script() as GDScript).get_script_method_list().map(func(m: Dictionary) -> String: return str(m["name"]))
	for r: Dictionary in s.content.rows("spoiler_talk"):
		if str(r["kind"]) == "piece":
			t.check(mine.has("test_" + str(r["id"])), "%s has a test" % r["id"])
