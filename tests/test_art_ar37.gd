extends RefCounted
## Art Request 37: Mark's Talking and Favors pictures are in and used.


func test_every_piece_is_in(t: TestCase) -> void:
	var names := ["npc_dot", "portrait_dot_neutral", "portrait_dot_happy", "int_post_parcel_shelf", "int_post_sorting_desk", "int_post_mail_sacks",
		"int_post_scales", "obj_parcel_cubby", "obj_post_box", "item_parcel_small", "item_parcel_medium", "item_parcel_large", "ranger_wave",
		"emote_wave", "sign_news", "sign_favor", "sign_thanks", "sign_odd", "town_notice_board", "board_note", "page_topics", "page_gazette",
		"page_whos_who", "page_whos_who_frame", "ui_heart_quarter", "ui_heart_half", "ui_heart_three", "ui_heart_locked", "vig_humdrum_hour",
		"item_camp_radio", "item_wild_mint", "item_cedar_bough", "item_bunting", "item_weathervane", "item_copper_fox", "map_rumor_label"]
	for p: String in ["wren", "rosa", "teo", "marge", "nell", "agnes", "bev", "gus", "sol", "lyle", "esme", "pip", "dot"]:
		names.append("vig_st_" + p)
		names.append("board_pin_" + p)
	names.append("vig_st_trip")
	for n: String in names:
		t.check(Art.has_picture(n), "%s is in" % n)


func test_pictures_are_used(t: TestCase) -> void:
	var s := TestCase.new_session()
	for r: Dictionary in s.content.rows("items"):
		t.check(Art.has_picture(str(r["icon"])), "%s has its picture" % r["id"])
	for r: Dictionary in s.content.rows("town_details"):
		t.check(Art.has_picture(str(r["sprite"])), "detail %s has its picture" % r["id"])
	for r: Dictionary in s.content.rows("introductions"):
		if r.has("token"):
			t.check(Art.has_picture(str(r["token"]["icon"])), "%s's welcome token has its picture" % r["id"])
	var q := Hearts.piece(2, 8)
	t.check(q is TextureRect and (q as TextureRect).texture == Art.texture("ui_heart_half"), "half a heart is Mark's half heart")
	q.free()


func test_town_details_show_at_their_times(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.town_open = true
	s.visit.enter_town()
	var ids := s.weird.town_details().map(func(d: Dictionary) -> String: return str(d["id"]))
	t.check(ids.has("post_box") and ids.has("parcel_cubby"), "the post box and the parcel cubby stand by the post office")
	s.weather.today.assign(["rain", "rain", "rain"])
	ids = s.weird.town_details().map(func(d: Dictionary) -> String: return str(d["id"]))
	t.check(ids.has("puddle"), "a puddle in the rain")
	t.check(not ids.has("bicycle"), "and the bicycle is put away")
