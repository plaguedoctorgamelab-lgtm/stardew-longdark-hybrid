extends RefCounted
## Ranger bake-off (4 Dec 2026): versions B and C of the walk sheet are
## well formed, and the game's ranger stays version A unless the debug
## switch picks another. Remove with the switch once a winner is picked.

const SHEETS := {"B": "res://art/bakeoff/ranger/B/ranger.png", "C": "res://art/bakeoff/ranger/C/ranger.png"}


func _palette() -> Dictionary:
	var out := {}
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette.json"))
	for c: Array in d["colors"]:
		out[Color8(int(c[0]), int(c[1]), int(c[2])).to_html(false)] = true
	return out


func _sheet(v: String) -> Image:
	var tex: Texture2D = load(SHEETS[v])
	var im := tex.get_image()
	im.convert(Image.FORMAT_RGBA8)
	return im


func test_every_frame_is_16_by_32_and_see_through(t: TestCase) -> void:
	for v: String in SHEETS:
		var im := _sheet(v)
		t.check(im.get_width() == 64 and im.get_height() == 128, "%s is 4 x 4 frames of 16 x 32" % v)
		var soft := 0
		for y in im.get_height():
			for x in im.get_width():
				var a := im.get_pixel(x, y).a8
				if a != 0 and a != 255:
					soft += 1
		t.check(soft == 0, "%s: every pixel is solid or clear (%d half-clear)" % [v, soft])
		for f in 16:
			var fx := (f % 4) * 16
			var fy := (f / 4) * 32
			t.check(im.get_pixel(fx, fy).a8 == 0 and im.get_pixel(fx + 15, fy).a8 == 0, "%s frame %d has a clear background" % [v, f])


func test_every_pixel_is_a_palette_colour(t: TestCase) -> void:
	var pal := _palette()
	for v: String in SHEETS:
		var im := _sheet(v)
		var off := 0
		for y in im.get_height():
			for x in im.get_width():
				var c := im.get_pixel(x, y)
				if c.a8 > 0 and not pal.has(c.to_html(false)):
					off += 1
		t.check(off == 0, "%s: %d pixels off the palette" % [v, off])


func test_feet_on_one_row(t: TestCase) -> void:
	for v: String in SHEETS:
		var im := _sheet(v)
		var rows := {}
		for f in 16:
			var fx := (f % 4) * 16
			var fy := (f / 4) * 32
			var low := -1
			for y in 32:
				for x in 16:
					if im.get_pixel(fx + x, fy + y).a8 > 0:
						low = y
			rows[low] = true
		t.check(rows.size() == 1, "%s: the feet sit on one row in all 16 frames (%s)" % [v, str(rows.keys())])


func test_switch_starts_on_a(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(Art.overrides.is_empty(), "the Ranger art switch starts off")
	t.check(Art.path_for("ranger") == "res://art/final/ranger.png", "the game's ranger is version A")
	t.check(s.wardrobe.base_sheet() == "ranger", "the ranger wears the plain walk sheet")


func test_switch_swaps_and_returns(t: TestCase) -> void:
	var s := TestCase.new_session()
	var a := Art.texture("ranger").get_image()
	DebugPanel.debug_ranger_art(s, "C")
	var c := Art.texture("ranger").get_image()
	t.check(c.get_size() == a.get_size(), "version C fills the same sheet size")
	t.check(c.get_data() != a.get_data(), "the switch shows version C")
	DebugPanel.debug_ranger_art(s, "A")
	t.check(Art.overrides.is_empty() and Art.texture("ranger").get_image().get_data() == a.get_data(), "back on A, the game's own ranger")
