extends RefCounted
## O6a (docs/O6 Screens and Coins Spec.md): money is coins, written one way,
## and no words or digits run past the tag or tile they sit in. Measured on
## the real screens, in the game's own theme.

const AMOUNTS := [0, 1, 7, 10, 99, 500, 1000, 4750, 10000, 99999]
const TILE_MOST := Vector2(125, 80)   # a tag, tile or card: anything larger is a page


func _frames(n: int) -> void:
	for i in n:
		await (Engine.get_main_loop() as SceneTree).process_frame


func _main() -> Node:
	DirAccess.make_dir_recursive_absolute("user://saves")
	var m: Node = load("res://scenes/main.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	await _frames(2)
	m.session.save_path = "user://test_saves/o6_coins.json"
	m.session.new_game(11)
	m._begin()
	await _frames(2)
	return m


## How far the green sprig reaches in from the right end of the tag's art.
func _sprig_from_right() -> int:
	var art := Art.image("ui_chip")
	for x in range(art.get_width() / 2, art.get_width()):
		for y in art.get_height():
			var p := art.get_pixel(x, y)
			if p.a > 0.5 and p.g > p.r + 0.02 and p.g > p.b + 0.1:
				return art.get_width() - x
	return 0


func _tile_of(l: Control) -> Control:
	var up := l.get_parent()
	while up is Control:
		if up is Panel or up is PanelContainer:
			var c := up as Control
			return c if c.size.x <= TILE_MOST.x and c.size.y <= TILE_MOST.y else null
		up = up.get_parent()
	return null


## Every word in a tag, tile or card under `root`: inside it, and all shown.
func _words_fit(t: TestCase, root: Node, where: String) -> int:
	var seen := 0
	for n: Node in root.find_children("*", "Label", true, false):
		var l := n as Label
		if not l.is_visible_in_tree() or l.text.strip_edges() == "":
			continue
		var tile := _tile_of(l)
		if tile == null:
			continue
		seen += 1
		var words := l.get_global_rect()
		var room := tile.get_global_rect().grow(0.6)
		t.check(words.position.x >= room.position.x and words.end.x <= room.end.x and words.end.y <= room.end.y + 2.0,
			"%s: \"%s\" stays in its tile (%s in %s)" % [where, l.text, words, room])
		if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
			var need := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
			t.check(need <= l.size.x + 0.6, "%s: \"%s\" is all there (%.0f in %.0f)" % [where, l.text, need, l.size.x])
		else:
			t.equal(l.get_visible_line_count(), l.get_line_count(), "%s: every line of \"%s\" shows" % [where, l.text])
	return seen


func test_one_way_to_say_money(t: TestCase) -> void:
	var c := TestCase.new_session().content
	t.equal(c.text("jt_r_money", {"n": 1}), "1 coin", "one coin")
	t.equal(c.text("jt_r_money", {"n": 40}), "40 coins", "a few")
	t.equal(c.text("jt_r_money", {"n": 4750}), "4,750 coins", "thousands")
	t.equal(c.text("shop_sold", {"item": "honey", "price": 1}), "Sold honey for 1 coin.", "in a sentence")
	t.equal(c.text("ledger_line", {"name": "Parking", "sign": "-", "n": 1200}).strip_edges(), "Parking: -1,200 coins", "with a sign")


func test_digits_inside_the_frame(t: TestCase) -> void:
	var m: Node = await _main()
	var shop: Sheet = m.shop_sheet
	shop.open("grocery")
	await _frames(2)
	# Mark's tag has a sprig at each end: digits stay off it.
	var sprig := _sprig_from_right()
	t.check(sprig > 5, "the sprig was found (%d px)" % sprig)
	for n: int in AMOUNTS:
		for ok: bool in [true, false]:
			var tag: Control = shop._price_chip(n, ok)
			shop.add_child(tag)
			await _frames(2)
			var l := tag.find_children("*", "Label", true, false)[0] as Label
			t.equal(l.text.replace(",", ""), str(n), "the whole number")
			var edge := float(sprig) if ok else 2.0
			t.check(l.get_global_rect().end.x <= tag.get_global_rect().end.x - edge + 0.1, "%d ends inside the frame" % n)
			tag.free()
	shop.close()
	for n: int in AMOUNTS:
		m.session.debug.money(n - m.session.park.money.wallet)
		await _frames(2)
		var l: Label = m.hud.money_label
		t.equal(l.text.replace(",", ""), str(n), "the wallet by the clock")
		t.check(l.get_global_rect().end.x <= 476.0, "%d fits the wallet patch" % n)
	m.free()


func test_words_stay_in_their_tiles(t: TestCase) -> void:
	var m: Node = await _main()
	var s: GameSession = m.session
	var c := s.content
	s.debug.money(4250)
	# The longest there is of each: an item, a job's name, a reward.
	var item := ""
	for r: Dictionary in c.rows("items"):
		if c.item_name(str(r["id"])).length() > c.item_name(item).length() if item != "" else true:
			item = str(r["id"])
	var job := ""
	var reward := ""
	for r: Dictionary in c.rows("jobs"):
		if job == "" or c.text(r["name"]).length() > c.text(c.row("jobs", job)["name"]).length():
			job = str(r["id"])
	for r: Dictionary in c.rows("text"):
		if (str(r["id"]).begins_with("jt_r_") or str(r["id"]).begins_with("jr_")) and str(r["text"]).length() > reward.length():
			reward = str(r["text"])
	for place: String in ["grocery", "general_store", "catalog"]:
		if place != "catalog" and not c.has("shops", place):
			continue
		m.shop_sheet.open(place)
		if place == "grocery":
			m.shop_sheet.list.add_child(m.shop_sheet.card(str(c.row("items", item)["icon"]), c.item_name(item), m.shop_sheet._price_chip(99999, true), false, func() -> void: pass))
		await _frames(4)
		t.check(_words_fit(t, m.shop_sheet, place) > 3, "%s was measured" % place)
		m.shop_sheet.close()
	s.jobs.add("open_outlook", "given")
	for k: String in s.jobs.known.keys():
		m.clipboard.open(k)
		m.clipboard._detail.add_child(m.clipboard._reward_tiles([{"icon": "reward_money", "text": reward}], ""))
		await _frames(4)
		t.check(_words_fit(t, m.clipboard, "clipboard, " + k) > 3, "the clipboard was measured")
		m.clipboard.close()
	s.jobs.add(job, "given")
	if s.jobs.known.has(job):
		m.clipboard.open(job)
		await _frames(4)
		_words_fit(t, m.clipboard, "the longest job")
		m.clipboard.close()
	m.inventory_screen.open(null, "")
	await _frames(4)
	t.check(_words_fit(t, m.inventory_screen, "the pack") > 1, "the pack was measured")
	m.inventory_screen.close()
	m.free()


## The longest job name there is, wherever a job is named: the pinned note and
## the finished card hold all of it.
func test_long_job_names_on_the_note_and_the_card(t: TestCase) -> void:
	var m: Node = await _main()
	var s: GameSession = m.session
	var job := ""
	for r: Dictionary in s.content.rows("jobs"):
		var nm := s.content.text(r["name"])
		if not nm.contains("{") and (job == "" or nm.length() > s.content.text(s.content.row("jobs", job)["name"]).length()):
			job = str(r["id"])
	s.jobs.add(job, "given")
	t.check(s.jobs.known.has(job), "%s was given" % job)
	if s.jobs.pinned != job:
		s.jobs.toggle_pin(job)
	await _frames(4)
	var note: JobNote = m.job_note
	t.equal(note._name.text, s.jobs.def(job)["name"], "the note names it")
	t.equal(note._name.get_visible_line_count(), note._name.get_line_count(), "every line of the name shows")
	t.check(note._name.autowrap_mode != TextServer.AUTOWRAP_OFF, "a long name wraps on the note")
	t.check(note._name.get_global_rect().end.y <= note._step.get_global_rect().position.y + 3.0, "the step is below the name")
	t.check(note._step.get_global_rect().end.y <= note._note.get_global_rect().end.y + 2.0, "and still on the note")
	m.job_card.open({"kind": "done", "key": job, "lines": [{"icon": "reward_money", "text": "40"}], "unlocked": []})
	await _frames(4)
	var title: Label = m.job_card._title
	t.check(title.autowrap_mode != TextServer.AUTOWRAP_OFF, "a long name wraps on the card")
	t.equal(title.get_visible_line_count(), title.get_line_count(), "every line of the title shows")
	t.check(title.get_global_rect().end.y <= m.job_card._lines.get_global_rect().position.y + 3.0, "the rewards are below the title")
	m.free()


## S down a long list with two-line names: the chosen card is all in view.
func test_the_chosen_card_is_in_view(t: TestCase) -> void:
	var m: Node = await _main()
	var s: GameSession = m.session
	var given := 0
	for r: Dictionary in s.content.rows("jobs"):
		if given < 14 and s.content.text(r["name"]).length() > 20 and not s.content.text(r["name"]).contains("{"):
			s.jobs.add(str(r["id"]), "given")
			given += 1
	m.clipboard.open()
	await _frames(3)
	var down := InputEventAction.new()
	down.action = "move_down"
	down.pressed = true
	for i in s.jobs.pages.list("current").size():
		m.clipboard.handle(down)
		await _frames(5)
		var card: Control = m.clipboard._cards[m.clipboard.selected]
		var view: Rect2 = m.clipboard._list_scroll.get_global_rect().grow(1.0)
		t.check(view.encloses(card.get_global_rect()), "%s is in view (%s in %s)" % [m.clipboard.selected, card.get_global_rect(), view])
	t.check(given > 6, "a long list")
	m.free()
