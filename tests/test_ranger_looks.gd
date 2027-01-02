extends RefCounted
## The Strange addition, piece 1: how the ranger looks
## (docs/Strange Addition Spec.md, lines 1 to 4).

const OLD := "res://tests/fixtures/saves/v%d.json"
const CHOSEN := {"body": "body_b", "skin": "skin_deep", "hair": "hair_long", "color": "color_auburn", "hat": "hat_ranger"}
const HATS: Array[String] = ["ranger_hat", "wool_toque", "knitted_hat"]


func _sprite(s: GameSession) -> RangerSprite:
	var r := RangerSprite.new()
	r.set_clothes(s.wardrobe.base_sheet(), s.wardrobe.overlays(), s.wardrobe.pose_sheets())
	return r


func _colors(name: String) -> Dictionary:
	var out := {}
	var img := Art.image(name)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				out[c.to_html(false)] = int(out.get(c.to_html(false), 0)) + 1
	return out


func _html(s: GameSession, id: String, shade: int) -> String:
	var c: Array = s.content.row("ranger_looks", id)["colors"][shade]
	return Color8(int(c[0]), int(c[1]), int(c[2])).to_html(false)


# --- line 1: the look is worn everywhere -------------------------------------------------------

func test_the_sheet_gives_the_look_it_shows(t: TestCase) -> void:
	var s := TestCase.new_session()
	var sheet := SignInSheet.new()
	sheet.setup(s.content, s.tuning)
	sheet.open()
	t.equal(sheet.look(), {}, "left alone, the ranger is as first drawn")
	sheet.portrait.change("hair", 1)
	t.equal(sheet.look().keys(), Wardrobe.LOOK_KINDS as Array, "one change gives a whole look")
	t.equal(sheet.look()["hair"], "hair_short", "with the hair changed")
	t.equal(sheet.look()["skin"], "skin_light", "and the rest at the first of their kind")
	sheet._on_submit("mabel")
	t.equal(sheet.step, "mode", "the name still goes on to the way to play")
	sheet.open()
	t.equal(sheet.look(), {}, "and the next new game starts afresh")
	sheet.free()


func test_the_look_is_on_foot_and_on_every_vehicle(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.wardrobe.wear_look(CHOSEN)
	var r := _sprite(s)
	for what: String in ["", "wave", "canoe", "cart", "railcar"]:
		if what == "wave":
			r.wave(1.0)
			r.show_state(Vector2.ZERO, 0, false, 0.01)
		else:
			r.set_vehicle(what)
			r.show_state(Vector2.ZERO, 0, false, 0.01)
		var seen := {}
		var texture := r.sprite.texture
		for name: String in Art._made:
			if Art._made[name] == texture:
				seen = _colors(name)
		t.check(seen.has(_html(s, "skin_deep", 0)), "the chosen skin, %s" % what)
		t.check(not seen.has(_html(s, "skin_light", 0)), "and none of the drawn one, %s" % what)
		if what == "wave":
			r.show_state(Vector2.ZERO, 0, true, 2.0)
	r.free()


func test_the_faces_wear_it(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.wardrobe.face_sheet("okay"), "face_ranger_okay", "today's face until it's changed")
	s.wardrobe.wear_look(CHOSEN)
	var all := {}
	for mood: String in RangerSprite.MOODS:
		var name := s.wardrobe.face_sheet(mood)
		t.equal(Art.texture(name).get_size(), Vector2(32, 32), "the %s face" % mood)
		t.check(_colors(name).has(_html(s, "skin_deep", 0)) and _colors(name).has(_html(s, "color_auburn", 1)), "%s in the chosen skin and hair" % mood)
		all[Art.image(name).get_data().hex_encode().md5_text()] = true
	t.equal(all.size(), 5, "five different faces")


# --- line 2: everything goes with everything ---------------------------------------------------

func test_every_choice_has_its_pictures(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n: Array = Wardrobe.LOOK_KINDS.map(func(k: String) -> int: return s.wardrobe.look_choices(k).size())
	t.equal(n, [2, 6, 5, 8, 2], "two bodies, six skins, five hair styles, eight colors, and the hat or none")
	for b: String in ["a", "b"]:
		t.equal(Art.texture("ranger_body_" + b).get_size(), Vector2(64, 128), "body " + b)
		t.equal(Art.texture("face_look_" + b).get_size(), Vector2(160, 32), "its faces")
	for h: String in s.wardrobe.look_choices("hair"):
		var part := str(s.content.row("ranger_looks", h)["part"])
		t.equal(Art.texture("ranger_hair_" + part).get_size(), Vector2(64, 128), h)
		t.equal(Art.texture("face_hair_" + part).get_size(), Vector2(32, 32), h + " on a face")
	# Nothing in the drawn colors is a shade the swap doesn't know.
	for id: String in ["skin_light", "color_brown"]:
		for k in 3:
			t.check(_colors("face_look_a" if id == "skin_light" else "ranger_hair_long").has(_html(s, id, k)), "%s is drawn in shade %d" % [id, k])


## Every body, skin, hair, color and hat, with every coat and every hat worn:
## each picture it needs is there and is the size of a walking sheet. Skin and
## color only swap shades, so they're run through together.
func test_every_combination_is_whole(t: TestCase) -> void:
	var s := TestCase.new_session()
	var w := s.wardrobe
	var coats: Array[String] = []
	var boots: Array[String] = []
	for r: Dictionary in s.content.rows("clothing"):
		if str(r["slot"]) == "coat":
			coats.append(str(r["id"]))
		elif str(r["slot"]) == "boots":
			boots.append(str(r["id"]))
	var bad: Array[String] = []
	var tried := 0
	for body: String in w.look_choices("body"):
		for hair: String in w.look_choices("hair"):
			for hat: String in w.look_choices("hat"):
				for k in 8:
					w.wear_look({"body": body, "hair": hair, "hat": hat, "skin": w.look_choices("skin")[k % 6], "color": w.look_choices("color")[k]})
					w.worn["coat"] = coats[k % coats.size()]
					w.worn["boots"] = boots[k % boots.size()]
					w.worn["hat"] = HATS[k % HATS.size()]
					var sheets := w.overlays()
					sheets.append(w.base_sheet())
					for name: String in sheets:
						tried += 1
						if not Art.has_picture(name) or Art.texture(name).get_size() != Vector2(64, 128):
							bad.append(name)
	t.check(tried > 500, "%d sheets looked at" % tried)
	t.equal(bad, [] as Array[String], "none missing or the wrong size")


func test_a_hat_sits_on_the_head_with_no_hair_through_it(t: TestCase) -> void:
	var s := TestCase.new_session()
	var w := s.wardrobe
	for hair: String in w.look_choices("hair"):
		for hat: String in HATS:
			w.wear_look({"hair": hair, "hat": "hat_ranger"})
			w.worn["hat"] = hat
			var hair_img := Art.image(RangerSprite.look_sheet(w, "hair"))
			var hat_img := Art.image(w.hat_sheet())
			var body_img := Art.image(w.base_sheet())
			for f in 16:
				var at := Vector2i(f % 4 * 16, f / 4 * 32)
				var top := 32
				for y in 32:
					for x in 16:
						if hat_img.get_pixelv(at + Vector2i(x, y)).a > 0.5:
							top = mini(top, y)
				for y in top:
					for x in 16:
						if hair_img.get_pixelv(at + Vector2i(x, y)).a > 0.5 or body_img.get_pixelv(at + Vector2i(x, y)).a > 0.5:
							t.check(false, "%s, %s: frame %d shows over the hat" % [hair, hat, f])
							return
	t.check(true, "nothing shows over any hat")


func test_the_eyes_are_never_covered(t: TestCase) -> void:
	var s := TestCase.new_session()
	var w := s.wardrobe
	for hair: String in w.look_choices("hair"):
		w.wear_look({"hair": hair, "hat": "hat_none"})
		var img := Art.image(RangerSprite.look_sheet(w, "hair"))
		for step in 4:
			for eye: Vector2i in [Vector2i(6, 10), Vector2i(9, 10), Vector2i(10, 42), Vector2i(5, 106)]:
				t.check(img.get_pixelv(Vector2i(step * 16, 0) + eye).a < 0.5, "%s leaves the eye at %s clear" % [hair, eye])


func test_no_hat_shows_when_none_is_wanted(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.wardrobe.wear_look({"hat": "hat_none"})
	t.equal(s.wardrobe.hat_sheet(), "", "bareheaded")
	t.equal(s.wardrobe.worn["hat"], "ranger_hat", "the hat is still worn, as the game counts it")
	s.backpack.add("wool_toque", 1)
	s.hands.put_on("wool_toque")
	t.check(s.wardrobe.overlays().back().begins_with("ranger_wear_wool_toque"), "a hat got later goes over the hair")
	t.check(s.wardrobe.overlays("ranger_wear_crown").back().begins_with("ranger_wear_crown"), "and a festival crown over that")


# --- line 3: an older game keeps its ranger ----------------------------------------------------

func test_an_older_game_keeps_its_ranger(t: TestCase) -> void:
	for v in range(SaveSystem.FIRST_VERSION, SaveSystem.VERSION):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OLD % v))
		t.check(SaveSystem.upgrade(d), "version %d opens" % v)
		var s := GameSession.new()
		s.from_dict(d)
		var w := s.wardrobe
		t.equal(w.look, {}, "version %d: no look chosen" % v)
		t.check(w.base_sheet() in ["ranger", "ranger_nohat"], "the picture it always had")
		t.equal(w.pose_sheets(), {}, "waving and riding too")
		t.equal(w.face_sheet("low"), "face_ranger_low", "and its face")
		t.check(w.overlays().all(func(o: String) -> bool: return o == str(o) and not o.begins_with("look_") and not o.ends_with("_fit")), "in the clothes as they were")
		s.release()


func test_the_step_changes_nothing_else(t: TestCase) -> void:
	var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OLD % 14))
	var d := was.duplicate(true)
	t.check(SaveSystem.upgrade(d, 15), "the step to version 15")
	t.equal(d["wardrobe"]["look"], {}, "adds an empty look")
	(d["wardrobe"] as Dictionary).erase("look")
	for key: String in ["found", "tries"]:
		t.equal(d["wildlife"][key], {}, "no rocks %s" % key)
		(d["wildlife"] as Dictionary).erase(key)
	d["version"] = was["version"]
	t.equal(YearSim.first_difference(was, d), "", "and nothing else")


# --- line 4: changed at the station, kept, and only looks --------------------------------------

func test_a_look_is_kept_and_moves_no_number(t: TestCase) -> void:
	var s := TestCase.new_session()
	var before: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var warmth := s.wardrobe.warmth()
	s.wardrobe.wear_look(CHOSEN)
	var after: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var back := GameSession.new()
	back.from_dict(after.duplicate(true))
	t.equal(back.wardrobe.look, CHOSEN, "the look comes back with the save")
	t.equal(back.wardrobe.warmth(), warmth, "no warmer, no colder")
	before["wardrobe"].erase("look")
	after["wardrobe"].erase("look")
	t.equal(YearSim.first_difference(before, after), "", "nothing else in the game has moved")
	back.release()


func test_it_is_changed_at_the_station(t: TestCase) -> void:
	var s := TestCase.new_session()
	var pack := InventoryScreen.new()
	pack.setup(s)
	pack.open(null, "")
	t.check(not pack.looks_button.visible, "not out in the park")
	TestCase.put(s, {"map": Home.STATION})
	pack.open(null, "")
	t.check(pack.looks_button.visible, "at the station")
	var told := [0]
	s.clothes_changed.connect(func() -> void: told[0] += 1)
	pack.looks_button.pressed.emit()
	pack.portrait.change("body", 1)
	t.equal(s.wardrobe.look["body"], "body_b", "the ranger's own look changes")
	t.equal(told[0], 1, "and they're drawn again")
	pack.portrait.as_it_was()
	t.equal(s.wardrobe.look, {}, "and can go back to how they were")
	pack.close()
	t.check(not pack.looks.visible, "closing the pack closes the card")
	pack.free()


func test_a_look_the_game_no_longer_has(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.wardrobe.wear_look({"body": "body_b", "skin": "skin_deep", "hair": "hair_gone", "color": "color_gray"})
	t.equal(s.wardrobe.look, {"body": "body_b", "skin": "skin_deep", "hair": "hair_today", "color": "color_gray", "hat": "hat_ranger"}, "falls back to the first of its kind")


# --- what the review found ---------------------------------------------------------------------

func test_hair_and_clothes_stay_on_the_railcar_and_after_a_ride(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.wardrobe.wear_look(CHOSEN)
	var r := _sprite(s)
	var on := func() -> bool: return r._overlays.size() > 1 and r._overlays.all(func(o: Sprite2D) -> bool: return o.visible and o.offset == r.sprite.offset)
	for kind: String in ["railcar", "", "canoe", "", "cart", "", "railcar"]:
		r.set_vehicle(kind)
		r.show_state(Vector2.ZERO, 0, false, 0.01)
		if kind in ["", "railcar"]:
			t.check(on.call(), "hair and hat are on, '%s'" % kind)
		else:
			t.check(r._overlays.all(func(o: Sprite2D) -> bool: return not o.visible), "the %s has its own picture" % kind)
			# The rain shell goes on by itself during a ride.
			r.set_clothes(s.wardrobe.base_sheet(), s.wardrobe.overlays(), s.wardrobe.pose_sheets())
	r.free()


func test_only_the_journal_tab_wears_the_face(t: TestCase) -> void:
	var s := TestCase.new_session()
	var tabs := MenuTabs.new()
	tabs.setup(s.content)
	var was := tabs._icons.duplicate()
	s.wardrobe.wear_look(CHOSEN)
	tabs.show_face(s.wardrobe.face_sheet("content"))
	for i in MenuTabs.TABS.size():
		t.equal(tabs._icons[i] != was[i], MenuTabs.TABS[i][0] == "journal", "the %s tab" % MenuTabs.TABS[i][0])
	tabs.free()


func test_the_cart_shows_the_hat_worn(t: TestCase) -> void:
	var s := TestCase.new_session()
	var seen := {}
	for hat: String in ["hat_ranger", "hat_none"]:
		s.wardrobe.wear_look({"hat": hat})
		seen[hat] = Art.image(s.wardrobe.pose_sheets()["cart"]).get_data()
	s.wardrobe.worn["hat"] = "wool_toque"
	seen["toque"] = Art.image(s.wardrobe.pose_sheets()["cart"]).get_data()
	t.check(seen["hat_ranger"] != seen["hat_none"], "the ranger hat, or hair")
	t.check(seen["toque"] != seen["hat_none"] and seen["toque"] != seen["hat_ranger"], "or the toque")


func test_escape_closes_the_card_before_the_pack(t: TestCase) -> void:
	var s := TestCase.new_session()
	TestCase.put(s, {"map": Home.STATION})
	var pack := InventoryScreen.new()
	pack.setup(s)
	pack.open(null, "")
	pack.looks_button.pressed.emit()
	var esc := InputEventAction.new()
	esc.action = "pause"
	esc.pressed = true
	t.check(pack.handle(esc), "Esc is taken by the card")
	t.check(pack.visible and not pack.looks.visible, "which closes, with the pack still open")
	t.check(not pack.handle(esc), "the next one is the pack's")
	pack.free()
