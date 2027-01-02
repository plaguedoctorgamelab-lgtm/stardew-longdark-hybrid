extends RefCounted
## Phase 2a, step 1: the world is the whole forest region with ring one placed
## in it, saves are version 2, and phase one saves upgrade cleanly.


func test_world_is_the_whole_region(t: TestCase) -> void:
	var s := TestCase.new_session()
	var w := s.world
	t.check(w.width > 384 and w.height > 256, "the world is larger than the test area (%dx%d)" % [w.width, w.height])
	var o := w.ring_one_offset()
	t.equal(w.ground_at(w.r1(221, 62)), "deep_water", "ring one's pool is where ring one says, moved by its offset")
	t.equal(w.spawn("station"), Vector2(17.5, 224.8) + Vector2(o), "the station spawn moved with ring one")
	t.check(w.baked_count() >= 96, "at least ring one's 96 chunks are built (%d)" % w.baked_count())
	t.check(not w.has_chunk_file(Vector2i(w.chunk_count().x - 1, 0)), "the far corner is not built yet")
	t.check(w.is_solid(Vector2i(w.width - 5, 5)), "unbuilt ground cannot be walked")
	t.equal(w.ground_at(Vector2i(w.width - 5, 5)), "rock", "and reads as rock")


func test_map_share_counts_only_built_ground(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.map.explorable_count, s.world.baked_count() * s.world.chunk_size * s.world.chunk_size, "every built tile counts")
	s.debug.reveal_map()
	t.equal(s.map.percent_revealed(), 100.0, "revealing everything is 100%")


func test_map_redraws_only_changed_chunks(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.map.take_dirty()
	s.map.reveal_circle(s.world.spawn("fork"), 5)
	var d := s.map.take_dirty()
	t.check(not d["all"], "a survey does not redraw the whole sheet")
	t.check((d["chunks"] as Array).size() >= 1 and (d["chunks"] as Array).size() <= 4, "only the chunks it touched (%d)" % (d["chunks"] as Array).size())
	t.check(s.map.take_dirty()["chunks"].is_empty(), "nothing left to redraw")
	var screen := MapScreen.new()
	screen.setup(s)
	screen.open()
	var c := s.world.spawn("fork")
	t.equal(roundi(screen.paper._seen.get_image().get_pixelv(Vector2i(c)).r * 255.0), 1, "the map shows the surveyed ground")
	screen.change_zoom(-2)
	t.equal(screen.paper.view, "whole", "zooms out")
	screen.free()
