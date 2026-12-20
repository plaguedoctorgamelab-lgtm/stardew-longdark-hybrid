extends RefCounted
## Tracker #195 (Mark, 18 Dec): with the pack at 24, the pack frame should
## add a meaningful number of slots again, and so should the expedition pack
## after it. Each adds 8 (the frame first added 9), and the biggest pack
## still fits on the pack screen.

const STEP := 8


func test_each_bigger_pack_adds_a_good_step(t: TestCase) -> void:
	var s := TestCase.new_session()
	var plain := s.tuning.integer("storage.backpack_slots")
	var framed := s.tuning.integer("crafting.pack_frame_slots")
	var expedition := s.tuning.integer("storage.expedition_pack_slots")
	t.check(framed - plain >= STEP, "the frame adds %d (%d to %d)" % [framed - plain, plain, framed])
	t.check(expedition - framed >= STEP, "the expedition pack adds %d (%d to %d)" % [expedition - framed, framed, expedition])
	s.crafting._set_pack_frame(true)
	t.equal(s.backpack.size(), framed, "the made frame grows the pack")


func test_the_biggest_pack_fits_the_screen(t: TestCase) -> void:
	var s := TestCase.new_session()
	var biggest := s.tuning.integer("storage.expedition_pack_slots")
	var rows := ceili(float(biggest - InventoryScreen.COLS) / InventoryScreen.COLS)
	var bottom := InventoryScreen.MAIN_Y + rows * (InventoryScreen.SLOT + InventoryScreen.GAP) + 2
	t.check(bottom <= InventoryScreen.STRIP.position.y, "the expedition pack's rows end above the strip (%d <= %d)" % [bottom, InventoryScreen.STRIP.position.y])


## The Outfitters' lines say the sizes the tuning gives (they said 27 and 36).
func test_the_shop_says_the_tuned_sizes(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(s.content.text("item_use_pack_frame_kit").contains(str(s.tuning.integer("crafting.pack_frame_slots"))), "the frame's line")
	t.check(s.content.text("item_use_expedition_pack").contains(str(s.tuning.integer("storage.expedition_pack_slots"))), "the expedition pack's line")
