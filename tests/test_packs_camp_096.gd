extends RefCounted
## 0.9.6: the Outfitters' packs, and the big summer campground at the gate
## (Improvements Spec, sections 4 and 7).


func test_the_packs(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.park.money.earn(0, "test", 5000)
	t.equal(s.backpack.size(), s.tuning.integer("storage.backpack_slots"), "the pack starts at its tuned size (24 since 0.11.12)")
	var ids := s.shops.buy_options("outfitters").map(func(o: Dictionary) -> String: return str(o["id"]))
	t.check(ids.has("buy:pack_frame_kit"), "the Outfitters sells the pack frame")
	t.check(not ids.has("buy:expedition_pack"), "but not the expedition pack before the frame")
	t.equal(s.shops.buy("outfitters", "buy", "pack_frame_kit"), "", "buying the frame")
	t.equal(s.backpack.size(), s.tuning.integer("crafting.pack_frame_slots"), "the frame's tuned size (32 since 0.11.27)")
	t.equal(s.backpack.count("pack_frame_kit"), 0, "worn, not carried")
	ids = s.shops.buy_options("outfitters").map(func(o: Dictionary) -> String: return str(o["id"]))
	t.check(not ids.has("buy:pack_frame_kit"), "the frame isn't sold twice")
	t.equal(s.shops.buy("outfitters", "buy", "expedition_pack"), "", "then the expedition pack")
	var big := s.tuning.integer("storage.expedition_pack_slots")
	t.equal(s.backpack.size(), big, "the expedition pack's tuned size (40 since 0.11.27: the belt and three full rows)")
	s.backpack.add("planks", 5)
	var d := s.to_dict()
	var s2 := TestCase.new_session()
	s2.from_dict(JSON.parse_string(JSON.stringify(d)))
	t.equal(s2.backpack.size(), big, "the big pack is saved")
	t.equal(s2.backpack.count("planks"), 5, "with its things")


func test_the_big_campground_is_offered_in_summer(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(s.content.has("pads", "gate_campground_big"), "the gate meadow has a pad for it")
	t.check(not s.park.pad_offered("gate_campground_big"), "not offered in spring")
	s.clock.season = 1
	s.clock.day = 1
	s.park.start_day()
	t.check(s.park.pad_offered("gate_campground_big"), "the Chief offers it on the 1st of summer")
	var f := s.content.row("facilities", "campground_big")
	t.equal(int(f["price"]), 2500, "for $2,500")
	t.equal(int(f["parties"]), 3, "it holds three camping parties")


func test_the_big_campground_closes_in_winter(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.build("gate_campground_big")
	t.check(s.park.visitors.camp_homes().has("gate_campground_big"), "campers can stay there")
	s.clock.season = 3
	t.check(not s.park.visitors.camp_homes().has("gate_campground_big"), "but not in winter")
