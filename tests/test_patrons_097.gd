extends RefCounted
## 0.9.7: Mark's whole park patrons, and the oddballs (Improvements Spec,
## section 2).


func test_each_party_has_its_people(t: TestCase) -> void:
	var s := TestCase.new_session()
	var pv := ParkView.new()
	pv.session = s
	var fam := {"kind": "family", "size": 4, "guide": 0, "look": 7}
	t.check(pv.patron_sheet(fam, 0) in ["patron_mum", "patron_dad_carrier"], "a family's grown-ups")
	t.check(pv.patron_sheet(fam, 3) in ["patron_kid_boots", "patron_kid_net"], "and its kids")
	var tour := {"kind": "tour_group", "size": 6, "guide": 1, "look": 3}
	t.equal(pv.patron_sheet(tour, 6), "patron_tour_guide", "a tour's guide has her flag")
	var scouts := {"kind": "scout_troop", "size": 7, "guide": 0, "look": 5}
	t.equal(pv.patron_sheet(scouts, 6), "patron_scout_leader", "the troop's leader")
	t.equal(pv.patron_sheet(scouts, 0), "patron_scout", "and the scouts")
	t.equal(pv.patron_sheet({"kind": "anglers", "size": 1, "guide": 0, "look": 1}, 0), "patron_angler", "an angler in waders")
	pv.free()


func test_an_oddball_now_and_then(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.content.rows("oddballs").size(), 8, "eight oddballs")
	var p := s.park.visitors.spawn("oddball", 1)
	t.check(not p.is_empty(), "an oddball comes to the park")
	t.check(str(p.get("oddball", "")) != "", "as one of them")
	t.equal(s.park.office.spot_oddballs(p["pos"] + Vector2(3, 0), 8.0), str(p["oddball"]), "seen when the ranger is close")
	t.check(s.park.office.oddballs_seen.has(str(p["oddball"])), "and remembered for the Log")
	t.equal(s.park.office.spot_oddballs(p["pos"], 8.0), "", "seen once")
	for o: Dictionary in s.content.rows("oddballs"):
		s.park.office.oddballs_seen[str(o["id"])] = 1
	t.check(s.park.office.all_oddballs_seen(), "all of them: the badge")
	var d := s.to_dict()
	var s2 := TestCase.new_session()
	s2.from_dict(JSON.parse_string(JSON.stringify(d)))
	t.equal(s2.park.office.oddballs_seen.size(), 8, "and saved")
