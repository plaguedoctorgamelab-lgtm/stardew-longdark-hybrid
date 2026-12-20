extends RefCounted
## Tracker #178 (Mark's play test, 0.11.7): a knit cap can't be worn. The
## knitted hat that comes as a gift (a neighbour's, the family parcel) was a
## keepsake, so the wardrobe didn't know it. It is a hat now: X with it in
## hand puts it on, it warms a little, and the ranger is drawn with a cap.


func test_the_knitted_hat_can_be_worn(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(s.wardrobe.is_clothing("knitted_hat"), "the wardrobe knows the knitted hat")
	t.equal(str(s.content.row("items", "knitted_hat")["kind"]), "clothing", "it is clothing")
	var warm_before := s.wardrobe.warmth()
	s.backpack.add("knitted_hat", 1)
	t.check(s.hands.put_on("knitted_hat"), "it goes on from the pack")
	t.equal(str(s.wardrobe.worn["hat"]), "knitted_hat", "it is the hat worn")
	t.equal(s.backpack.count("knitted_hat"), 0, "it left the pack")
	t.check(s.wardrobe.spare.has("ranger_hat"), "the ranger hat went to the spare pegs")
	t.check(s.wardrobe.warmth() > warm_before, "it warms more than the ranger hat")
	t.check(s.wardrobe.overlays().size() > 0, "the ranger is drawn with a cap")
	t.equal(s.wardrobe.base_sheet(), "ranger_nohat", "and without the ranger hat under it")


func test_the_overlay_has_a_picture(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(Art.has_picture(str(s.wardrobe.row("knitted_hat")["overlay"])), "its overlay is drawn")
