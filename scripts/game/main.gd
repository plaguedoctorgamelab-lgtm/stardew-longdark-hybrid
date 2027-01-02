extends Node
## The running game. Builds the session and the views, reads input through the
## input map by action name, and keeps the camera on the ranger.

const TILE := 16
const OPEN_BOUNDS := Rect2i(-6000, -6000, 12000, 12000)   # tiles: no camera limit
const VIEW := Vector2i(480, 270)

var world: SubViewport

var session: GameSession
var world_view: WorldView
var interior_view: InteriorView
var town_view: TownView
var ranger: RangerSprite
var camera: Camera2D
var effects: ScreenEffects
var hud: Hud
var menus: CanvasLayer
var ui_theme: Theme
var inventory_screen: InventoryScreen
var map_screen: MapScreen
var choice_screen: ChoiceScreen
var make_sheet: MakeSheet   # crafting, the workbench and cooking on the clipboard (0.7.15)
var shop_sheet: ShopSheet   # a shop on the clipboard (0.7.19)
var debug_panel: DebugPanel
var report_box: ReportBox            # F9 in debug builds: a report onto the tracker
var title_screen: TitleScreen
var sign_in: SignInSheet                 # 0.9.4: the ranger signs in after New Game
var region_sign: Control                 # 0.9.4: the region walked into
var _region_label: Label
var _region_sub: Label
var _after_sign_in: Callable
var title_note: Label
var book_screen: BookScreen
var social_screen: SocialScreen
var guide_screen: GuideScreen   # the field guide (Phase 5a), on G
var journal: JournalScreen      # Phase 7: the check-in page (H) and the weekly page
var vignette: VignetteScreen    # Phase 7b: passing time (T), a still picture while the clock runs
var naming_card: NamingCard     # First Days: carving the park's name
var night_screen: FirstNightScreen   # First Days: the first night's picture (sealed)
var overnight: OvernightScreen  # the night between two days (Polish Pass)
var quiet_card: QuietCard       # First Days: the resume card, and a thing's close-up
var lens: LensView              # binoculars and camera over the screen (Phase 5a)
var menu_tabs: MenuTabs   # the game menu's picture tabs over the open page (0.7.9)
var scene_player: ScenePlayer     # heart events (Phase 4b)
var fortune_screen: FortuneScreen # Esme's cards (Phase 4b)
var clipboard: ClipboardScreen
var job_card: JobCardScreen
var job_note: JobNote
var first_scene: FirstSceneScreen   # a magical first's scene (M2 piece 2)
var up_next := UpNext.new()     # what comes up by itself when play is free
var music: Music
var sounds: Sounds
var stack := ScreenStack.new()   # which screens are open, and where keys go (O6b)
var dialog: TalkBox           # the talk box
var pause_menu: PauseMenu     # and Options in it
var hint_overlay: HintOverlay
var balloons: BalloonLayer      # Dialog Rework: quick lines over heads, out in the world
var _hover_wait: float = 0.0
var _hover_forage: Vector2i = Vector2i(-1, -1)   # forage under the mouse, in reach (tracker #8)
var _cursor: String = ""
var started: bool = false
var saves_dir := SaveSystem.DEFAULT_DIR   # where Continue looks (the tests look elsewhere)


func _ready() -> void:
	Settings.apply_window()
	ui_theme = _make_theme()
	session = GameSession.new()
	# O1: a content mistake stops a debug build at once, naming table and row.
	if OS.is_debug_build() and not ContentDB.boot_stop_message(session.content).is_empty():
		push_error(ContentDB.boot_stop_message(session.content))
		if DisplayServer.get_name() != "headless":   # a box to click; a headless run just stops
			OS.alert(ContentDB.boot_stop_message(session.content))
		get_tree().quit(1)
		return
	music = Music.new()
	add_child(music)
	music.setup(session.content, session.tuning)
	sounds = Sounds.new()
	add_child(sounds)
	sounds.setup(session)
	_build_views()
	_build_hud()
	_build_menus()
	lens = LensView.new()
	hud.root.add_child(lens)
	hud.root.move_child(lens, 0)
	lens.setup(session)
	_hear_the_world()
	_hear_the_talk()
	_hear_the_lists()
	_dress_ranger()
	_show_title()


## The world's own picture: the park, the rooms, the town and the camera.
func _build_views() -> void:
	ranger = RangerSprite.new()
	ranger.bob_delay = session.tuning.num("look.polish.idle_bob_delay")
	ranger.bob_period = session.tuning.num("look.polish.idle_bob_period")
	world = _make_world_viewport()
	world_view = WorldView.new()
	world.add_child(world_view)
	world_view.setup(session, ranger)
	interior_view = InteriorView.new()
	interior_view.visible = false
	world.add_child(interior_view)
	interior_view.setup(session)
	town_view = TownView.new()
	town_view.visible = false
	world.add_child(town_view)
	town_view.setup(session)
	hint_overlay = HintOverlay.new()
	world.add_child(hint_overlay)
	hint_overlay.setup(session)
	camera = Camera2D.new()
	world.add_child(camera)
	camera.make_current()
	effects = ScreenEffects.new()
	world.add_child(effects)
	effects.setup(session)


func _build_hud() -> void:
	hud = Hud.new()
	add_child(hud)
	hud.setup(session, ui_theme)
	job_note = JobNote.new()
	hud.root.add_child(job_note)
	job_note.setup(session)
	hud.face_clicked.connect(func() -> void:
		if not menu_open():
			journal.open_checkin())
	job_note.note_clicked.connect(func(key: String) -> void:
		if not menu_open():
			clipboard.open(key))


## What the views and the HUD follow in the game.
func _hear_the_world() -> void:
	session.place.place_changed.connect(func(from: Dictionary, to: Dictionary, via: String) -> void:
		if from["map"] != to["map"] or via in Place.CARRIED:
			show_place()
		if session.visit.arch_to_see(from["map"], to["map"], via):
			_arch_left = session.tuning.num("look.arch_seconds"))
	session.room_redrawn.connect(show_place)
	session.region_entered.connect(_show_region_sign)
	session.clothes_changed.connect(_dress_ranger)
	session.waved.connect(func() -> void: ranger.wave())
	session.needs.running_low.connect(func(which: String, level: int) -> void:
		if level == 1:
			ranger.feel(which, session.tuning.num("look.feeling_seconds")))
	session.pickup_toast.connect(func(item: String, n: int) -> void:
		var label := session.hands.item_label(item)
		hud.show_toast(str(session.content.row("items", item)["icon"]), "+%d  %s" % [n, label if label != "" else session.content.item_name(item)]))
	session.structures.changed.connect(func(id: String) -> void:
		if interior_view.visible:
			# Decorating changes the station's furniture: build the room again.
			if interior_view.current == id and session.place.building() == id and (id == "ranger_station" or session.shelter_homes.has(id)):
				interior_view.show_room(id, ranger)
			else:
				interior_view.refresh())
	# A tool landed: the ranger holds still a few frames (hit-stop).
	session.tool_landed.connect(func(tool: String, _t: Vector2i, kind: String) -> void:
		var frames: Dictionary = session.tuning.value("look.polish.hitstop_frames")
		ranger.freeze(int(frames.get("fell" if kind == "fell" else tool, frames["other"]))))
	session.forage.patch_picked.connect(func(_t: Vector2i, _n: int) -> void: ranger.stoop(session.tuning.num("forage.patch_seconds")))
	session.crafting.backpack_grew.connect(func() -> void:
		hud.rebuild_slots()
		inventory_screen.rebuild_slots())


## What is said, asked or told: the talk box, and a heart event's scene.
func _hear_the_talk() -> void:
	session.townsperson_spoke.connect(dialog.say)
	session.confirm_requested.connect(dialog.ask)
	session.radio_heard.connect(func(lines: PackedStringArray) -> void: dialog.open("radio", "\n".join(lines)))
	session.rest.collapsed.connect(func(text: String) -> void: dialog.open("notice", text))
	session.note_read.connect(func(text: String) -> void: dialog.open("notice", text))
	session.boards.notes_up.connect(dialog.open_notes)
	session.fortune_read.connect(func(r: Dictionary) -> void: fortune_screen.open(r))
	session.scene_started.connect(_start_scene)
	scene_player.line.connect(dialog.say_scene)
	scene_player.choose.connect(func(title: String, options: Array) -> void: choice_screen.open(scene_player.choice_kind(), title, options))
	dialog.scene_read.connect(scene_player.advance)


## The sheets and lists the game opens, and what is picked from them.
func _hear_the_lists() -> void:
	session.storage_opened.connect(func(title: String, inv: Inventory) -> void: inventory_screen.open(inv, title))
	session.workbench_opened.connect(func() -> void: make_sheet.open("workbench"))
	session.cooking_opened.connect(func() -> void: make_sheet.open("fire"))
	session.choice_requested.connect(func(kind: String, title: String, options: Array) -> void: choice_screen.open(kind, title, options))
	session.list_requested.connect(_open_list)
	choice_screen.chosen.connect(_on_chosen)
	shop_sheet.handed_on.connect(func(nxt: String) -> void:
		if nxt != "" and nxt != "close":
			_open_list(nxt, session.list_title(nxt), session.list_options(nxt)))
	session.backpack.changed.connect(func() -> void:
		choice_screen.refresh()
		make_sheet.refresh()
		shop_sheet.refresh())
	session.surveys.survey_finished.connect(func() -> void:
		if not menu_open():
			map_screen.open(true, map_screen.marks.ranger_pos()))


## A list to pick from: a shop or the catalog on its sheet, any other as rows.
func _open_list(kind: String, title: String, options: Array) -> void:
	if kind.begins_with("shop:") or kind == "catalog":
		choice_screen.visible = false
		shop_sheet.open(kind.trim_prefix("shop:"))
	else:
		choice_screen.reopen(kind, title, options)


## Something was picked. A list shows what comes next, or itself again;
## anything else goes to whoever asked.
func _on_chosen(kind: String, option_id: String) -> void:
	if kind.begins_with("scene:"):
		choice_screen.visible = false
		scene_player.pick_id(option_id)
	elif choice_screen.STATIONS.has(kind):
		session.crafting.choose_recipe(option_id)
		choice_screen.refresh()
	elif session.lists.handles(kind):
		var nxt := session.answer_list(kind, option_id)
		if nxt == "close":
			choice_screen.visible = false
		elif nxt != "" or choice_screen.visible:
			var to := nxt if nxt != "" else kind
			_open_list(to, session.list_title(to), session.list_options(to))
	else:
		session.answer_choice(kind, option_id)


## What X does at the thing under the mouse, for the HUD's hover hint. Looked
## at a few times a second; nothing while a screen is open.
func _update_world_hint(delta: float) -> void:
	_hover_wait -= delta
	if _hover_wait > 0.0:
		return
	_hover_wait = session.tuning.num("ui.hover_look_seconds")
	if menu_open():
		hud.world_hint = ""
		_hover_forage = Vector2i(-1, -1)
		_set_cursor("cursor_arrow")
		return
	# The HUD's layer is the 480 x 270 screen, whatever the window's size.
	var mouse := hud.root.get_local_mouse_position()
	var p := world.get_canvas_transform().affine_inverse() * mouse / TILE
	# What the ranger stands at comes first: the key works there.
	var here := session.guide.stand_hint()
	hud.world_hint = here if here != "" else session.guide.x_hint_at(p)
	# Over forage the ranger can reach, the cursor shows a plus: a click picks it.
	_hover_forage = session.forage.forage_at(p)
	_set_cursor("cursor_pick" if _hover_forage.x >= 0 else "cursor_arrow")


## The mouse pointer: the game's own arrow, or the plus over forage.
func _set_cursor(art_name: String) -> void:
	if art_name == _cursor or not Art.has_picture(art_name):
		return
	_cursor = art_name
	Input.set_custom_mouse_cursor(Art.texture(art_name), Input.CURSOR_ARROW, Vector2.ZERO)


## The world is drawn into its own 480 by 270 picture with nearest filtering,
## then shown scaled up by a whole number, so it stays pixel-perfect. Text and
## menus are drawn outside it at the screen's full resolution, so they stay
## sharp.
func _make_world_viewport() -> SubViewport:
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.size = Vector2(VIEW)
	holder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	var vp := SubViewport.new()
	vp.size = VIEW
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.snap_2d_transforms_to_pixel = true
	vp.snap_2d_vertices_to_pixel = true
	vp.handle_input_locally = false
	holder.add_child(vp)
	return vp


## Every screen shares the ranger's kit theme (KitStyle).
func _make_theme() -> Theme:
	return KitStyle.theme()


func _build_menus() -> void:
	menus = CanvasLayer.new()
	menus.layer = 10
	add_child(menus)
	var root := Control.new()
	root.theme = ui_theme
	root.size = Vector2(VIEW)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menus.add_child(root)
	scene_player = ScenePlayer.new()
	add_child(scene_player)
	scene_player.setup(session)
	stack.hold = scene_player.active
	_build_region_sign(root)
	_build_sheets(root)
	_build_first_days(root)
	_build_cards(root)
	_build_talk(root)
	_build_debug(root)
	_build_title(root)
	pause_menu = PauseMenu.new()
	_put(root, pause_menu).setup(session, version_text())
	pause_menu.left.connect(_leave)
	pause_menu.sound_changed.connect(sounds.try_out)
	report_box = ReportBox.new()   # last: a report (F9) is over everything
	_put(root, report_box).setup(session)
	report_box.finished.connect(func(t: String) -> void:
		if t != "":
			session.tell(t))
	sounds.follow_pages([inventory_screen, map_screen, clipboard, social_screen, guide_screen, journal, book_screen, make_sheet, shop_sheet, choice_screen, pause_menu.menu, pause_menu.options])


## A screen on the menus' layer, over those before it, known to the stack.
func _put(root: Control, screen: Control) -> Control:
	root.add_child(screen)
	stack.add(screen)
	return screen


## The game menu's pages, the lists and the shop.
func _build_sheets(root: Control) -> void:
	inventory_screen = InventoryScreen.new()
	_put(root, inventory_screen).setup(session)
	map_screen = MapScreen.new()
	_put(root, map_screen).setup(session)
	choice_screen = ChoiceScreen.new()
	_put(root, choice_screen).setup(session)
	make_sheet = MakeSheet.new()
	_put(root, make_sheet).setup(session)
	shop_sheet = ShopSheet.new()
	_put(root, shop_sheet).setup(session)
	book_screen = BookScreen.new()
	_put(root, book_screen).setup(session)
	social_screen = SocialScreen.new()
	_put(root, social_screen).setup(session)
	guide_screen = GuideScreen.new()
	_put(root, guide_screen).setup(session)
	journal = JournalScreen.new()
	_put(root, journal).setup(session)
	journal.skills_wanted.connect(_show_skills)
	vignette = VignetteScreen.new()
	_put(root, vignette).setup(session)
	session.pastimes.started.connect(func() -> void: vignette.open())
	session.pastimes.drifted.connect(vignette.show_line)
	session.pastimes.finished.connect(vignette.note_line)
	vignette.closed.connect(func(line: String) -> void:
		if line != "":
			session.tell(line))
	session.rest.evening_journal.connect(func() -> void: journal.open_evening())
	social_screen.friends_asked.connect(func(person: String) -> void:
		social_screen.close()
		session.home_life.ask_just_friends(person))


## First Days (0.10.25): the carving card, the first night, the quiet card.
func _build_first_days(root: Control) -> void:
	naming_card = NamingCard.new()
	_put(root, naming_card).setup(session)
	session.first.naming_requested.connect(func() -> void:
		if make_sheet.visible:
			make_sheet.close()
		naming_card.open())
	naming_card.finished.connect(func(_carved: bool) -> void: world_view.refresh_park_sign())
	night_screen = FirstNightScreen.new()
	_put(root, night_screen).setup(session)
	session.first.night_due.connect(func() -> void: night_screen.open())
	night_screen.closed.connect(func() -> void:
		world_view.refresh_park_sign()
		session.first.after_night())
	quiet_card = QuietCard.new()
	_put(root, quiet_card).setup()
	session.first.picture_shown.connect(func(pic: String, text: String) -> void: quiet_card.open("", PackedStringArray([text]), pic, ""))


## The jobs' clipboard and cards, a magical first, the page tabs over them.
func _build_cards(root: Control) -> void:
	clipboard = ClipboardScreen.new()
	_put(root, clipboard).setup(session)
	clipboard.show_on_map.connect(func(p: Vector2, text: String) -> void: map_screen.open_at(p, text))
	job_card = JobCardScreen.new()
	_put(root, job_card).setup(session)
	first_scene = FirstSceneScreen.new()
	_put(root, first_scene).setup(session)
	up_next.setup(session, first_scene, journal, job_card, map_screen)
	menu_tabs = MenuTabs.new()
	root.add_child(menu_tabs)
	menu_tabs.setup(session.content)
	menu_tabs.chosen.connect(open_tab)
	inventory_screen.want_tab.connect(open_tab)
	fortune_screen = FortuneScreen.new()
	_put(root, fortune_screen).setup(session)


func _build_talk(root: Control) -> void:
	balloons = BalloonLayer.new()
	root.add_child(balloons)
	dialog = TalkBox.new()
	_put(root, dialog).setup(session, choice_screen)
	overnight = OvernightScreen.new()
	_put(root, overnight).setup(session)
	session.rest.night_due.connect(overnight.open_night)
	overnight.closed.connect(session.rest.after_night)


func _build_debug(root: Control) -> void:
	# F1's panel is not a screen: the game runs on beside it.
	debug_panel = DebugPanel.new()
	root.add_child(debug_panel)
	debug_panel.setup(session)
	debug_panel.on_teleport = func() -> void:
		show_place()
		world_view.reset_chunks()


## The title and the sign-in sheet after New Game (0.9.4).
func _build_title(root: Control) -> void:
	# The title sign names the park played last (First Days).
	var last := SaveSystem.latest()
	if last != "":
		session.content.globals["park"] = SaveSystem.peek_park(last, session.content.text("ui_park_default"))
	title_screen = TitleScreen.new()
	var actions: Array = [["ui_new_game", _start_new], ["ui_continue", _continue]]
	# The lab's builds also offer a start with the first sites open.
	if DebugTools.on():
		actions.append(["ui_playtest_start", _start_playtest])
	actions.append(["ui_quit", func() -> void: get_tree().quit()])
	_put(root, title_screen).setup(session.content, version_text(), actions)
	title_note = title_screen.note
	sign_in = SignInSheet.new()
	_put(root, sign_in).setup(session.content, session.tuning)
	sign_in.signed.connect(func(n: String) -> void:
		session.set_ranger_name(n)
		session.wardrobe.wear_look(sign_in.look())
		session.dressed()
		session.wellbeing.sign_in(sign_in.mode, sign_in.day_off, sign_in.season)
		_after_sign_in.call())
	sign_in.cancelled.connect(func() -> void: title_screen.visible = true)


var _fade: ColorRect
var _fade_tween: Tween


## Through a door (in or out of a building, into town and back): a moment
## of black, then the new place fades up (tracker #118).
func _fade_up() -> void:
	if _fade == null:
		var layer := CanvasLayer.new()
		layer.layer = 4   # under the HUD (5), over the world
		add_child(layer)
		_fade = ColorRect.new()
		_fade.color = Color.BLACK
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fade.size = Vector2(VIEW)
		layer.add_child(_fade)
	if _fade_tween != null:
		_fade_tween.kill()
	_fade.modulate.a = 1.0
	_fade_tween = create_tween()
	var times: Array = session.tuning.value("look.door_fade_seconds")   # black, then fading up
	_fade_tween.tween_interval(times[0])
	_fade_tween.tween_property(_fade, "modulate:a", 0.0, times[1])


## The build's version, kept in project.godot (application/config/version).
static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


func version_text() -> String:
	return session.content.text("ui_version", {"v": version()})


## Whether a light at this spot on the screen could be seen, glow and all.
func _glow_shows(at: Vector2) -> bool:
	return Rect2(Vector2.ZERO, Vector2(VIEW)).grow(session.tuning.num("look.glow_margin_px")).has_point(at)


## Warm light at night (Art Request 16): outdoors, each open building's
## windows and doorstep; indoors, the room's lamps and its stove when lit.
func _night_glows() -> Array[Vector4]:
	var out: Array[Vector4] = []
	var t := session.tuning
	if not Daylight.is_night(t, session.clock.season_name(), session.clock.minute):
		return out
	var xf := world_view.get_canvas_transform()
	if session.place.in_town() and not session.place.in_town_room():
		for at: Vector2 in town_view.lamps:
			var sp := xf * at
			if not _glow_shows(sp):
				continue
			out.append(Vector4(sp.x, sp.y, t.num("town_look.lamp_glow_tiles") * TILE, t.num("town_look.lamp_glow_strength")))
		return out
	if session.place.in_building() or session.place.in_town_room():
		var layout: InteriorLayout = session.room_layout(session.place.room())
		for f: Dictionary in layout.furniture:
			var lamp := str(f["sprite"]).begins_with("furniture_oil_lamp")
			var stove := str(f["kind"]) == "stove" and session.structures.stove_lit(session.place.building())
			if lamp or stove:
				var r := Rect2(Vector2(f["pos"][0], f["pos"][1]), Vector2(f["size"][0], f["size"][1]))
				var at := xf * (interior_view.position + r.get_center() * TILE)
				out.append(Vector4(at.x, at.y, t.num("light.lamp_glow_tiles" if lamp else "light.stove_glow_tiles") * TILE, 1.0))
		return out
	for id: String in session.structures.ids():
		if not session.structures.is_open(id) and id != "ranger_station":
			continue
		var at := xf * ((session.door_front(id) + Vector2(0, -1.0)) * TILE)
		if not _glow_shows(at):
			continue
		out.append(Vector4(at.x, at.y, t.num("light.building_glow_tiles") * TILE, t.num("light.building_glow_strength")))
	# Gate Campground: the fire, the tents lit from inside, the lanterns.
	for gl: Array in session.gate_camp.glows() + session.far.glows() + [world_view.arch.glow()] + session.regions.glows() + session.weird.glows():
		var at := xf * ((gl[0] as Vector2) * TILE)
		if not _glow_shows(at):
			continue
		out.append(Vector4(at.x, at.y, float(gl[1]) * TILE, float(gl[2])))
	return out


## First Days: quitting saves the game exactly as it stands, from the
## pause menu or by closing the window. Sleep still saves too.
func _save_on_quit() -> void:
	if started and title_screen != null and not title_screen.visible:
		session.save_game()


## From the pause menu: back to the title, or out of the game.
func _leave(quit_game: bool) -> void:
	_save_on_quit()
	if quit_game:
		get_tree().quit()
		return
	pause_menu.close()
	started = false
	title_note.text = ""
	_show_title()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and session != null:
		_save_on_quit()


func _show_title() -> void:
	title_screen.show_menu()
	title_screen.visible = true
	session.clock.set_paused(true)


## Draws what the ranger wears.
func _dress_ranger() -> void:
	var w := session.wardrobe
	var poses := w.pose_sheets()
	ranger.set_clothes(w.base_sheet(), w.overlays(session.festivals.overlay()), poses)
	world_view.vehicle_view.dress(poses)
	menu_tabs.show_face(w.face_sheet("content"))


func _start_new() -> void:
	session.new_game()
	# Unnamed until the sign is carved; then the file takes the park's name.
	session.save_path = SaveSystem.DEFAULT_DIR + "park_unnamed_%d.json" % session.seed_value
	_sign_in_then(func() -> void:
		_begin()
		session.first.greet())


## The sign-in sheet, then on (0.9.4).
func _sign_in_then(next: Callable) -> void:
	_after_sign_in = next
	title_screen.visible = false
	sign_in.open()


## A line of the region sign: {font, outline, tall}.
func _sign_line(t: Dictionary, top: float, wide: float) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", Color8(252, 240, 214))
	l.add_theme_color_override("font_outline_color", Color8(60, 36, 24))
	l.add_theme_constant_override("outline_size", int(t["outline"]))
	l.add_theme_font_size_override("font_size", int(t["font"]))
	l.position = Vector2(0, top)
	l.size = Vector2(wide, float(t["tall"]))
	region_sign.add_child(l)
	return l


func _build_region_sign(root: Node) -> void:
	region_sign = Control.new()
	region_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = Art.texture("ui_area_banner")
	var sz := Vector2(tex.get_width(), tex.get_height()) if tex != null else Vector2(144, 68)
	region_sign.size = sz
	region_sign.position = Vector2((VIEW.x - sz.x) / 2.0, 6)
	var pic := TextureRect.new()
	pic.texture = tex
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	region_sign.add_child(pic)
	var t: Dictionary = session.tuning.value("look.region_sign")
	var top := roundf(sz.y * float(t["name_at_share"]))
	_region_label = _sign_line(t["name"], top, sz.x)
	_region_sub = _sign_line(t["under"], top + float(t["name"]["tall"]), sz.x)
	region_sign.modulate.a = 0.0
	region_sign.visible = false
	root.add_child(region_sign)   # first, so under every sheet and menu


## A region walked into: its sign fades in, waits, and fades out.
func _show_region_sign(region: String) -> void:
	if menu_open():
		return
	_region_label.text = session.region_banner.name_of(region)
	_region_sub.text = session.content.text("region_sub_" + region)
	region_sign.visible = true
	var times: Array = session.tuning.value("look.region_sign_seconds")   # in, waiting, out
	var tw := create_tween()
	tw.tween_property(region_sign, "modulate:a", 1.0, times[0])
	tw.tween_interval(times[1])
	tw.tween_property(region_sign, "modulate:a", 0.0, times[2])
	tw.tween_callback(func() -> void: region_sign.visible = false)


## Playtest builds: a new game with First Days done and the cabin,
## outlook, pond and tower open (GameSession.debug.sites_open_start).
func _start_playtest() -> void:
	session.debug.sites_open_start()
	session.save_path = SaveSystem.DEFAULT_DIR + "park_playtest.json"
	# Nothing from the work done for the player waits to pop up.
	job_note.feed.clear()
	dialog.drop()
	up_next.clear()
	_sign_in_then(func() -> void:
		hud.feed.clear()   # the First Days hints, for steps already done
		_begin())


func _continue() -> void:
	# One save per park: with more than one, which? (#215)
	var parks := SaveSystem.parks(saves_dir)
	if parks.size() > 1:
		title_screen.show_list(parks.map(func(p: Dictionary) -> Array: return [_park_words(p), _open_park.bind(p["path"])]))
	else:
		_open_park(parks[0]["path"] if not parks.is_empty() else SaveSystem.slot_path(1, saves_dir))


## A park on Continue's list: its name and how far it has got.
func _park_words(p: Dictionary) -> String:
	var c := session.content
	var name := str(p["name"]) if p["name"] != "" else c.text("title_unnamed_park")
	var at: Dictionary = p["clock"]
	if not (at.has("season") and at.has("day") and at.has("year")):
		return name
	return c.text("title_park_row", {"name": name, "season": session.clock.season_name_of(int(at["season"])).capitalize(), "day": at["day"], "year": at["year"]})


func _open_park(path: String) -> void:
	session.save_path = path
	# Nothing the last park was about to say comes up in this one.
	job_note.feed.clear()
	hud.feed.clear()
	dialog.drop()
	up_next.clear()
	var err := session.load_game()
	if err != "":
		title_note.text = session.content.text(err, {"part": session.load_missing})
		return
	_begin()
	_show_resume_card()


## First Days: a resumed game waits on a short card (the park, the day and
## time, the pinned job) until any key.
func _show_resume_card() -> void:
	var c := session.content
	var lines := PackedStringArray()
	lines.append(c.text("fd_resume_day", {"season": session.clock.season_name().capitalize(), "day": session.clock.day, "time": session.clock.time_text()}))
	var k := session.jobs.pages.shown_job()
	lines.append(c.text("fd_resume_job", {"job": session.jobs.def(k)["name"]}) if k != "" else c.text("fd_resume_none"))
	quiet_card.open(session.first.shown_name(), lines, "", c.text("fd_resume_go"))


func _begin() -> void:
	_dress_ranger()   # as this game's ranger is, new or loaded
	title_screen.visible = false
	started = true
	map_screen.get_ready()
	show_place()
	world_view.reset_chunks()


## Shows the ranger's map in the view the registry names for it, with the
## camera held to that view's bounds.
func show_place() -> void:
	_fade_up()
	inventory_screen.close()
	var view := session.place.view()
	world_view.visible = view == "world"
	town_view.visible = view == "town"
	interior_view.visible = view == "room"
	var bounds := OPEN_BOUNDS   # a room sits in the middle of the screen
	match view:
		"world":
			ranger.reparent(world_view.sort_root)
			bounds = session.world.baked_bounds()
			world_view.reset_chunks()
		"town":
			ranger.reparent(town_view.sort_root)
			bounds = Rect2i(Vector2i.ZERO, session.town.size)
		"room":
			interior_view.show_room(session.place.map_id(), ranger)
	camera.limit_left = bounds.position.x * TILE
	camera.limit_top = bounds.position.y * TILE
	camera.limit_right = bounds.end.x * TILE
	camera.limit_bottom = bounds.end.y * TILE


## The name over what the ranger faces and can use: a piece of furniture
## indoors. Hidden while a screen is open.
func _update_look() -> void:
	hud.look_text = ""
	if menu_open():
		return
	if session.place.in_town():
		var who := session.visit.town_person_in_reach()
		if who != "":
			hud.look_text = str(session.content.row("townsfolk", who)["name"]) if session.content.has("townsfolk", who) else session.content.text("cr_name_gord_man")
			var head := interior_view.head_of(who) if session.place.in_town_room() else town_view.head_of(who)
			hud.look_at = world_view.get_canvas_transform() * head
			return
		if not session.place.in_town_room():
			return
	elif not session.place.in_building():
		return
	var f := session.hands.furniture_in_reach()
	var label := session.hands.furniture_label(f)
	if label == "":
		return
	var r := Rect2(Vector2(f["pos"][0], f["pos"][1]), Vector2(f["size"][0], f["size"][1]))
	var tex := Art.texture(str(f["sprite"]))
	var top := r.end.y * TILE - (tex.get_height() if tex != null else TILE)
	hud.look_text = label
	hud.look_at = world_view.get_canvas_transform() * (interior_view.position + Vector2(r.get_center().x * TILE, top))


var _last_page: String = "jobs"   # where Tab opens the menu


## Turns the game menu to one of its pages, closing whichever was open.
func open_tab(id: String) -> void:
	_last_page = id
	stack.close_pages()
	match id:
		"journal":
			journal.open_checkin()
		"backpack":
			inventory_screen.open(null, "")
		"jobs":
			clipboard.open()
		"map":
			map_screen.open()
		"people":
			social_screen.open()
		"crafting":
			make_sheet.open("anywhere")
		"book":
			book_screen.open()
		"guide":
			guide_screen.open()


## A conversation is on screen: a talk line, its reply row, a heart event,
## a favor asked, Esme's reading (0.10.28).
func talk_up() -> bool:
	return scene_player.active() or dialog.in_talk() or (choice_screen.visible and choice_screen.person != "")


func menu_open() -> bool:
	return stack.busy()


## Esc in a text box leaves the box, so the same press goes on to the screen
## it is on, as anywhere else.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and get_viewport().gui_get_focus_owner() is LineEdit:
		get_viewport().gui_release_focus()


## Every key's one path (O6b): the few that work anywhere, then the screen on
## top, then the world.
func _unhandled_input(event: InputEvent) -> void:
	if _anywhere_key(event):
		return
	if stack.busy():
		if event is InputEventKey and event.is_pressed() and not event.is_echo() and (event as InputEventKey).keycode == KEY_TAB and stack.page() != "":
			_turn_page(-1 if (event as InputEventKey).shift_pressed else 1)
		else:
			stack.take(event)
		get_viewport().set_input_as_handled()
		return
	if not started:
		return
	_world_key(event)
	stack.note_opener(event)


## F11 and F12 anywhere, the title included; the report (F9) in a game, and
## F1 in the lab's builds.
func _anywhere_key(event: InputEvent) -> bool:
	if event.is_action_pressed("fullscreen"):   # tracker #37
		Settings.toggle("fullscreen")
		Settings.apply_window()
		pause_menu.show_fullscreen()
		return true
	if event.is_action_pressed("screenshot"):
		var path := Screenshot.take(get_viewport())
		if started:
			session.tell(session.content.text("msg_screenshot", {"file": path.get_file()}) if path != "" else session.content.text("msg_screenshot_failed"))
		return true
	if not started:
		return false
	if DebugTools.on() and event.is_action_pressed("debug_panel"):
		debug_panel.visible = not debug_panel.visible
		return true
	if event.is_action_pressed("report_bug") and not report_box.visible:
		report_box.open(get_viewport())
		return true
	return false


## Tab and Shift+Tab turn the game menu's pages (cozy UI plan).
func _turn_page(by: int) -> void:
	var order := MenuTabs.TABS.map(func(tab: Array) -> String: return str(tab[0]))
	open_tab(order[posmod(order.find(stack.page()) + by, order.size())])


## The keys that open the game menu's pages. R is the pack too, where the
## gear wall is (the old Ranger page's key).
const PAGE_KEYS := {"backpack": "backpack", "character": "backpack", "jobs": "jobs", "open_map": "map", "social": "people", "craft": "crafting", "book": "book", "guide": "guide", "journal": "journal"}


## A key with nothing open: a page, or something the ranger does.
func _world_key(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo() and (event as InputEventKey).keycode == KEY_TAB:
		open_tab(_last_page)
		return
	for action: String in PAGE_KEYS:
		if event.is_action_pressed(action):
			open_tab(PAGE_KEYS[action])
			return
	if event.is_action_pressed("pause"):
		if session.wildlife.looking:
			session.wildlife.stop_looking()
		else:
			pause_menu.open()
	elif event.is_action_pressed("show_version"):
		session.tell(version_text())
	elif event.is_action_pressed("skills"):
		_show_skills()
	elif event.is_action_pressed("turn_bar"):
		session.hands.turn_bar()
	elif event.is_action_pressed("pass_time"):
		session.home_life.request_pastime()
	elif _picks_forage(event):
		session.forage.pick_at(_hover_forage)
		_hover_forage = Vector2i(-1, -1)
		_hover_wait = 0.0
	elif event.is_action_pressed("interact"):
		session.hands.interact()
	elif event.is_action_pressed("use_item"):
		session.hands.use_item()
	elif event.is_action_pressed("wave"):
		session.talking.welcome.wave_and_show()
	else:
		_slot_key(event)


## The skills, or the choice one of them waits for (L, or the journal).
func _show_skills() -> void:
	if not session.skills.offer_specialty():
		dialog.open("notice", session.content.text("ui_skills_title") + "\n\n" + "\n".join(session.skills.skill_lines()))


## A click on forage in reach picks it, whichever button (tracker #8).
func _picks_forage(event: InputEvent) -> bool:
	return event is InputEventMouseButton and event.is_pressed() and _hover_forage.x >= 0 and (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]


## Number keys and the wheel reach the item bar's slots.
func _slot_key(event: InputEvent) -> void:
	var places := session.hands.bar_reach()
	for i in places.size():
		if InputMap.has_action("slot_%d" % (i + 1)) and event.is_action_pressed("slot_%d" % (i + 1)):
			session.hands.hold_at(places[i])
	if event is InputEventMouseButton and event.is_pressed():
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_DOWN:
				session.hands.hold_next(1)
			MOUSE_BUTTON_WHEEL_UP:
				session.hands.hold_next(-1)


## A heart event begins: its people stand beside the ranger in whichever
## view the ranger is in.
func _start_scene(id: String) -> void:
	var parent: Node2D = world_view.sort_root
	var at := session.place.pos()
	match session.place.view():
		"room":
			parent = interior_view.sort_root
		"town":
			parent = town_view.sort_root
	session.moving = false
	scene_player.start(id, parent, at * TILE, session.place.facing)


func _process(delta: float) -> void:
	# A scene's choice closed without a pick comes back: it must be answered.
	if scene_player.waiting == "choice" and not choice_screen.visible and not dialog.visible:
		scene_player.ask()
	menu_tabs.follow(stack.page())
	var now := Music.moment(session, not started or title_screen.visible)
	music.update(delta, now)
	if overnight.visible:   # the night's own sound, as from the bed
		now.merge({"indoors": false, "night": true, "weather": overnight.weather, "place": Place.PARK}, true)
	sounds.update(delta, now)
	if not started:
		return
	session.clock.set_paused(menu_open())
	if not menu_open():
		_what_comes_up()
	dialog.update_backdrop()
	_tell_whos_busy()
	if menu_open():
		session.moving = false
		session.pastimes.run(delta)
	else:
		session.walking_slow = Input.is_action_pressed("walk_slow")
		var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		# A hit-stop holds the ranger still; the world keeps moving.
		# The first walk in from town: the key still held doesn't end the look
		# at the arch; pressing one again does.
		if _arch_left > 0.0:
			_arch_left = 0.0 if _fresh_step() else maxf(0.0, _arch_left - delta)
			dir = Vector2.ZERO if _arch_left > 0.0 else dir
		session.move(dir if ranger.frozen == 0 else Vector2.ZERO, delta)
		session.process(delta)
	_draw_ranger(delta)


## Play is free: what waited for that. Never over a dialog, menu, sleep or a
## collapse.
func _what_comes_up() -> void:
	# Recipes just learned: "you can make this now" (tracker #4), a toast card
	# for each, top right; play goes on (cozy UI plan).
	if not session.crafting.recipes_new.is_empty():
		for id: String in session.crafting.recipes_new:
			hud.show_toast(make_sheet.picture_of(id) if session.content.has("recipes", id) else "", session.content.text(session.content.row("recipes", id)["name"]))
		session.crafting.take_new_recipes_text()
	# Scenes, journal pages and finishing cards, then the Chief's letter
	# offering a dog or a cat (Phase 5a).
	if session.pending_confirm == "":
		up_next.show_next()
	if not menu_open():
		session.pet.offer_if_due()


## Who waits while something is up: visitors, the message plate, the toasts.
func _tell_whos_busy() -> void:
	var sheet_up := menu_open() and not dialog.visible and not choice_screen.visible
	balloons.show_for(session, town_view if session.place.in_town() and not session.place.in_town_room() and not sheet_up else null)
	# Talking and Favors: nobody comes over while a menu, talk or card is up.
	session.talking.set_ui_busy(menu_open() or session.pending_confirm != "")
	# The Chief's first words, too (Polish Pass).
	# 0.10.28 (tracker #138, #142): while someone is talking, the message
	# plate and the job toasts hold their lines for after.
	var talking := talk_up() or first_scene.visible or overnight.visible or dialog.visible
	hud.talk_up = talking
	if not talking:
		sounds.talk_over()
	job_note.talk_up = talking


var _arch_left: float = 0.0   # seconds the view still has for the arch over the road


func _fresh_step() -> bool:
	return ["move_left", "move_right", "move_up", "move_down"].any(func(a: String) -> bool: return Input.is_action_just_pressed(a))


## The first walk in from town: the view goes to the arch, stops there a
## moment and comes back.
func _view_on_arch(px: Vector2) -> Vector2:
	if _arch_left <= 0.0:
		return px
	var whole := session.tuning.num("look.arch_seconds")
	var there := sin(clampf(1.0 - _arch_left / whole, 0.0, 1.0) * PI)
	return px.lerp(world_view.arch_center(), minf(1.0, there * 2.0))


## The ranger, the camera and the lights, where the game has them now.
func _draw_ranger(delta: float) -> void:
	var px := session.place.pos() * TILE
	ranger.motion = Settings.flag("motion")
	ranger.set_vehicle(session.place.riding)
	# On the railcar the ranger stands on its deck, behind the handle.
	var riding_rails := session.place.riding == "railcar"
	var feet := px
	if riding_rails:
		var stand: Array = session.tuning.value("railway.stand_px")
		feet += Vector2(-float(stand[0]) if session.place.facing != GameSession.FACING_LEFT else float(stand[0]), -float(stand[1]))
	ranger.show_state(feet, session.place.facing, session.moving and not riding_rails, delta)
	_update_look()
	if session.place.in_building() or session.place.in_town_room():
		camera.position = interior_view.room_center_px()
	else:
		camera.position = _view_on_arch(px).round()
	# Through the binoculars the view reaches twice as far.
	var z := session.tuning.num("wildlife.binocular_zoom") if session.wildlife.looking and not session.place.in_building() else 1.0
	camera.zoom = Vector2(z, z) if camera.zoom.x != z else camera.zoom
	camera.force_update_scroll()
	_update_world_hint(delta)
	effects.ranger_screen = ranger.get_global_transform_with_canvas().origin
	job_note.bubble_at = effects.ranger_screen
	if not session.camping.camp.is_empty():
		var fire_px := (Vector2(session.camping.camp["fire"]) + Vector2(0.5, 0.5)) * TILE
		effects.fire_screen = world_view.get_canvas_transform() * fire_px
	effects.glows = _night_glows()

