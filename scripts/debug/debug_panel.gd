class_name DebugPanel
extends Panel
## F1 debug panel, test builds only. Every button calls a debug method on the
## game session, and the automated tests call the same methods.

var _creature_pick: OptionButton
var _far_pick: OptionButton
var _creature_hearts: SpinBox
var session: GameSession
var _vbox: VBoxContainer
var _spins: Array[SpinBox] = []
var _weather_pick: OptionButton
var _next_pick: OptionButton
var _item_pick: OptionButton
var _hour: SpinBox
var _energy: SpinBox
var _warmth: SpinBox
var _fast: CheckBox
var _drain: CheckBox
var _overlay: CheckBox
var _forage_pick: OptionButton
var _skill_pick: OptionButton
var _skill_level: SpinBox
var _spoilers: CheckBox
var _magic_pick: OptionButton
var _spec_pick: OptionButton
var _money: SpinBox
var _party_pick: OptionButton
var _pad_pick: OptionButton
var _clean: SpinBox
var _can: SpinBox
var _place_pick: OptionButton
var _days: SpinBox
var _job_pick: OptionButton
var _tpl_pick: OptionButton
var on_teleport: Callable = func() -> void: pass
var _person_pick: OptionButton
var _hearts: SpinBox
var _event_pick: OptionButton
var _fest_pick: OptionButton
var _day_pick: OptionButton
var _wb_pick: OptionButton
var _wb_value: SpinBox


func setup(s: GameSession) -> void:
	session = s
	position = Vector2(2, 2)
	size = Vector2(250, 266)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(2, 2)
	scroll.size = size - Vector2(4, 4)
	add_child(scroll)
	_vbox = VBoxContainer.new()
	_vbox.add_theme_constant_override("separation", 1)
	scroll.add_child(_vbox)
	var title := Label.new()
	title.text = s.content.text("ui_debug_title") + " (F1)  ·  " + s.content.text("ui_version", {"v": str(ProjectSettings.get_setting("application/config/version", "0.0.0"))})
	_vbox.add_child(title)

	# Phase 7: A full life. The hidden state shows here only, never in play.
	var r := _row()
	_btn(r, "Full life now", func() -> void: session.wellbeing.debug_mode_now("full"))
	_btn(r, "Job now", func() -> void: session.wellbeing.debug_mode_now("job"))
	_btn(r, "Day off today", func() -> void: session.wellbeing.debug_day_off_today(true))
	_btn(r, "Work today", func() -> void: session.wellbeing.debug_day_off_today(false))
	_btn(r, "Week page", func() -> void:
		session.wellbeing.weeks_shown.erase(session.wellbeing.week_start)
		session.wellbeing.weekly_due = true)
	r = _row()
	_wb_pick = _pick(r, ["body", "mind", "heart"])
	_wb_value = _spin(r, -1.0, 1.0, 0.0)
	_wb_value.step = 0.05
	_btn(r, "Set thread", func() -> void: session.wellbeing.debug_set_thread(_wb_pick.get_item_text(_wb_pick.selected), _wb_value.value))
	_btn(r, "Threads?", func() -> void: session.message.emit(session.wellbeing.debug_text()))
	# Phase 7b: a low spell (the slow day's warnings follow on waking), or a
	# slow day at once.
	r = _row()
	_btn(r, "Low spell", func() -> void: session.wellbeing.debug_low_spell())
	_btn(r, "Slow day now", func() -> void: session.wellbeing.debug_slow_day())
	_btn(r, "Pass time (T)", func() -> void: session.home_life.request_pastime())

	r = _row()
	_hour = _spin(r, 6, 26, 6)
	_btn(r, "Set hour", func() -> void: session.debug.set_time(int(_hour.value) * 60))
	_btn(r, "+block", session.debug.skip_block)
	# Player Bot Spec, Stage 1: the newest bot failure's save, to see it.
	_btn(r, "Load test failure", func() -> void: session.message.emit(load_test_failure(session)))
	_btn(r, "+day", session.debug.skip_day)
	_btn(r, "+season", session.debug.skip_season)
	r = _row()
	_fast = CheckBox.new()
	_fast.text = "Clock x10"
	_fast.toggled.connect(session.debug.fast)
	r.add_child(_fast)
	_overlay = CheckBox.new()
	_overlay.text = "Tile/chunk info"
	_overlay.toggled.connect(func(on: bool) -> void: session.debug_overlay = on)
	r.add_child(_overlay)

	r = _row()
	_weather_pick = _pick(r, session.content.ids("weather_types"))
	_btn(r, "Force now", func() -> void: session.debug.force_weather(_weather_pick.get_item_text(_weather_pick.selected)))
	_next_pick = _pick(r, session.content.ids("weather_types"))
	_btn(r, "Set next", func() -> void: session.debug.set_next_weather(_next_pick.get_item_text(_next_pick.selected)))

	r = _row()
	_energy = _spin(r, 0, 270, 270)
	_warmth = _spin(r, 0, 100, 100)
	_btn(r, "Set E/W", func() -> void: session.debug.set_needs(_energy.value, _warmth.value))
	_drain = CheckBox.new()
	_drain.text = "Drain"
	_drain.button_pressed = true
	_drain.toggled.connect(func(on: bool) -> void: session.debug.drain(on, on))
	r.add_child(_drain)

	r = _row()
	for spot: String in ["station", "fork", "outlook", "cabin", "pond", "tower", "bridge"]:
		_btn(r, spot.capitalize(), func() -> void:
			session.visit.leave_town()
			session.debug.teleport(spot)
			on_teleport.call())
	# Phase 4: Humdrum, and friendship to try the heart lines.
	_btn(r, "Town", func() -> void:
		if session.place.in_building():
			session.leave_building()
		session.visit.enter_town())
	_btn(r, "+1 heart all", func() -> void:
		for id: String in session.content.ids("townsfolk"):
			session.town.add_points(id, session.tuning.integer("friendship.points_per_heart"))
		session.message.emit("Everyone in town: +1 heart."))

	r = _row()
	_btn(r, "Clear in front", func() -> void: session.debug.clear_obstacle(session.place.park_tile() + session.facing_vector()))
	_btn(r, "Restore", func() -> void: session.debug.clear_obstacle(session.place.park_tile() + session.facing_vector(), false))
	_btn(r, "Dig in front", func() -> void: session.debug.dig(session.place.park_tile() + session.facing_vector()))
	_btn(r, "Undig", func() -> void: session.debug.dig(session.place.park_tile() + session.facing_vector(), false))
	_btn(r, "Sign in front", func() -> void: session.debug.put_up(session.place.park_tile() + session.facing_vector(), "trail_sign", "ranger_station"))

	r = _row()
	for step: String in GameSession.SITE_STEPS:
		_btn(r, step.capitalize(), func() -> void: session.debug.site_step("static_tower", step, not session.sites.site_step_done("static_tower", step)))
	_btn(r, "Open site", func() -> void: session.debug.open_site("static_tower"))
	_btn(r, "Site status", func() -> void: session.message.emit(" | ".join(session.sites.site_lines())))
	_btn(r, "Spoilers: finds", func() -> void: session.message.emit(session.debug.finds_text()))

	r = _row()
	_item_pick = _pick(r, session.content.ids("items"))
	_btn(r, "Add item", func() -> void: session.debug.add_item(_item_pick.get_item_text(_item_pick.selected), 1))
	_btn(r, "Add x5", func() -> void: session.debug.add_item(_item_pick.get_item_text(_item_pick.selected), 5))

	for step: Dictionary in session.content.row("structures", "test_cabin")["repair_steps"]:
		r = _row()
		var sid: String = step["id"]
		var l := Label.new()
		l.text = "Cabin " + sid
		l.custom_minimum_size = Vector2(70, 0)
		r.add_child(l)
		_btn(r, "Done", func() -> void: session.debug.cabin_step(sid, true))
		_btn(r, "Undo", func() -> void: session.debug.cabin_step(sid, false))

	r = _row()
	var tl := Label.new()
	tl.text = "Fire tower"
	tl.custom_minimum_size = Vector2(70, 0)
	r.add_child(tl)
	_btn(r, "Repair all", func() -> void: session.debug.repair_all("static_tower", true))
	_btn(r, "Undo all", func() -> void: session.debug.repair_all("static_tower", false))

	r = _row()
	_forage_pick = _pick(r, session.content.ids("forage"))
	_btn(r, "Forage in front", func() -> void:
		session.debug.spawn_forage(session.place.park_tile() + session.facing_vector(), _forage_pick.get_item_text(_forage_pick.selected)))
	_btn(r, "Regrow forage", session.debug.regrow_forage)
	_btn(r, "Unlock recipes", session.debug.unlock_recipes)

	# Magical ingredients: counts only, unless spoilers are ticked.
	r = _row()
	_spoilers = CheckBox.new()
	_spoilers.text = "Show spoilers"
	_spoilers.focus_mode = Control.FOCUS_NONE
	r.add_child(_spoilers)
	_btn(r, "Magic info", func() -> void: session.note_read.emit(session.debug.magic_text(_spoilers.button_pressed)))
	_btn(r, "Why?", func() -> void: session.note_read.emit(session.town.why_text(_spoilers.button_pressed)))
	# Jobs (jobs spec "Debug tools"). Noticed jobs and something-mores stay
	# hidden unless spoilers are ticked.
	var jr := _row()
	_job_pick = OptionButton.new()
	_job_pick.focus_mode = Control.FOCUS_NONE
	_job_pick.custom_minimum_size = Vector2(90, 0)
	jr.add_child(_job_pick)
	_btn(jr, "Jobs list", func() -> void:
		_fill_job_pick()
		session.note_read.emit("
".join(session.jobs.debug_lines(_spoilers.button_pressed))))
	_btn(jr, "Finish", func() -> void: session.jobs.debug_finish(_picked_job()))
	_btn(jr, "Reset", func() -> void: session.jobs.debug_reset(_picked_job()))
	jr = _row()
	var tids: Array[String] = []
	for t: Dictionary in session.content.rows("job_templates"):
		tids.append(str(t["id"]))
	_tpl_pick = _pick(jr, tids)
	_btn(jr, "Draw template", func() -> void:
		var tid := _tpl_pick.get_item_text(_tpl_pick.selected)
		var c := session.jobs.candidates(tid)
		session.message.emit(("Drawn: " + session.jobs.draw(tid, c[0])) if not c.is_empty() else "It fits nowhere in the park now")
		_fill_job_pick())
	_btn(jr, "Notice all", func() -> void:
		if not _spoilers.button_pressed:
			session.message.emit("Tick Show spoilers first")
			return
		for n: Dictionary in session.content.rows("noticeables"):
			session.jobs.noticed_seen[str(n["id"])] = true
			session.jobs.add(str(n["job"]), "noticed")
		_fill_job_pick())
	_btn(jr, "Season turn", func() -> void: session.jobs.morning(true))
	var magic_ids: Array[String] = []
	for id: String in session.forage.magic_places:
		magic_ids.append(id)
	_magic_pick = _pick(r, magic_ids)
	_btn(r, "Go to it", func() -> void:
		if _spoilers.button_pressed and session.debug.go_to_magic(_magic_pick.get_item_text(_magic_pick.selected)):
			on_teleport.call())

	# Phase 3: the park. Spoiler pads and places are listed only with
	# "Show spoilers" ticked.
	r = _row()
	_money = _spin(r, 0, 5000, 100)
	_btn(r, "+gold", func() -> void: session.debug.money(int(_money.value)))
	_btn(r, "-gold", func() -> void: session.debug.money(-int(_money.value)))
	_btn(r, "To 7th day", func() -> void: session.debug.skip_to_week_end())
	var vis := CheckBox.new()
	vis.text = "Visitors on map"
	vis.focus_mode = Control.FOCUS_NONE
	vis.toggled.connect(func(on: bool) -> void: session.debug_show_visitors = on)
	r.add_child(vis)
	r = _row()
	_party_pick = _pick(r, session.content.ids("visitor_types"))
	_btn(r, "Spawn party", func() -> void:
		var p := session.debug.spawn_party(_party_pick.get_item_text(_party_pick.selected))
		session.message.emit("Spawned" if not p.is_empty() else "No campground or no trail from the gate"))
	_btn(r, "Lose a party", func() -> void: session.message.emit("A party is lost" if session.debug.lose_party() else "No walking party to lose"))
	_btn(r, "Ready cabin+outlook", func() -> void:
		for site: String in ["old_cabin", "outlook"]:
			for step in GameSession.SITE_STEPS:
				session.debug.site_step(site, step, true)
		session.park.changed.emit())
	r = _row()
	_pad_pick = OptionButton.new()
	_pad_pick.focus_mode = Control.FOCUS_NONE
	r.add_child(_pad_pick)
	_btn(r, "Build", func() -> void:
		session.debug.build(_pad_pick.get_item_text(_pad_pick.selected))
		session.park.changed.emit())
	_clean = _spin(r, 0, 100, 10)
	_btn(r, "Set clean", func() -> void: session.debug.set_clean(_pad_pick.get_item_text(_pad_pick.selected), _clean.value))
	r = _row()
	_can = _spin(r, 0, 20, 20)
	_btn(r, "Can in front", func() -> void: session.debug.set_can(session.place.park_tile() + session.facing_vector(), int(_can.value)))
	_place_pick = OptionButton.new()
	_place_pick.focus_mode = Control.FOCUS_NONE
	r.add_child(_place_pick)
	_btn(r, "Send badger", func() -> void: session.message.emit("Badger sent" if session.debug.send_badger(_place_pick.get_item_text(_place_pick.selected)) else "No room for a badger there"))
	r = _row()
	_days = _spin(r, 1, 112, 28)
	_btn(r, "Run unattended", func() -> void:
		session.note_read.emit(session.debug.run_unattended(int(_days.value)))
		on_teleport.call())
	_spoilers.toggled.connect(func(_on: bool) -> void: _fill_park_picks())
	_fill_park_picks()

	r = _row()
	_skill_pick = _pick(r, session.content.ids("skills"))
	_skill_level = _spin(r, 0, 10, 5)
	_btn(r, "Set level", func() -> void: session.debug.set_skill(_skill_pick.get_item_text(_skill_pick.selected), int(_skill_level.value)))
	_spec_pick = _pick(r, session.content.ids("specialties"))
	_btn(r, "Give", func() -> void: session.debug.choose_specialty(_spec_pick.get_item_text(_spec_pick.selected)))

	# Phase 4b: hearts, heart events (behind "show spoilers"), festivals, the
	# station's upgrades, the garden and the day of the week.
	r = _row()
	_person_pick = _pick(r, session.content.ids("townsfolk"))
	_hearts = _spin(r, 0, 10, 8)
	_btn(r, "Set hearts", func() -> void: session.debug.set_hearts(_person_pick.get_item_text(_person_pick.selected), int(_hearts.value)))
	_btn(r, "To routine", func() -> void: session.debug.person_to_routine(_person_pick.get_item_text(_person_pick.selected)))
	r = _row()
	_event_pick = OptionButton.new()
	_event_pick.focus_mode = Control.FOCUS_NONE
	r.add_child(_event_pick)
	_btn(r, "Play event", func() -> void:
		if _event_pick.item_count > 0 and _spoilers.button_pressed:
			session.debug.play_event(_event_pick.get_item_text(_event_pick.selected)))
	_spoilers.toggled.connect(func(_on: bool) -> void: _fill_event_pick())
	_fill_event_pick()
	r = _row()
	_fest_pick = _pick(r, session.content.ids("festivals"))
	_btn(r, "Start festival", func() -> void:
		session.debug.start_festival(_fest_pick.get_item_text(_fest_pick.selected))
		on_teleport.call())
	_btn(r, "Finish upgrade", session.debug.finish_upgrade)
	_btn(r, "Grow crops", session.debug.grow_crops)
	r = _row()
	var days: Array[String] = []
	days.assign(Town.DAYS)
	_day_pick = _pick(r, days)
	_btn(r, "Set weekday", func() -> void: session.debug.set_weekday(_day_pick.get_item_text(_day_pick.selected)))

	# Phase 5b: the moon, the aurora, creature hearts and steps, the second pet.
	r = _row()
	_btn(r, "Next full moon", func() -> void:
		session.debug.next_full_moon()
		on_teleport.call())
	_btn(r, "Aurora tonight", func() -> void: session.creatures.forced_aurora = session.clock.absolute_day())
	_creature_pick = _pick(r, session.creatures.all_ids)
	_creature_hearts = _spin(r, 0, 5, 2)
	_btn(r, "Set paw hearts", func() -> void: session.debug.creature_hearts(_creature_pick.get_item_text(_creature_pick.selected), int(_creature_hearts.value)))
	_btn(r, "Next creature step", func() -> void: session.message.emit(session.debug.creature_step(_creature_pick.get_item_text(_creature_pick.selected))))
	_btn(r, "Second pet", func() -> void:
		if session.pet.has_pet() and session.pet.spare.is_empty():
			session.pet.adopt_spare())
	_btn(r, "Hear all events", func() -> void:
		for ev: String in session.content.ids("calendar_events"):
			session.creatures.heard[ev] = true)

	# Phase 6a: the far bank, its seasons, the canoe and the cart.
	r = _row()
	_btn(r, "Mend bridge", func() -> void: session.message.emit(session.debug.far_bank("bridge")))
	_btn(r, "Canoe at landing", func() -> void:
		session.message.emit(session.debug.far_bank("canoe"))
		on_teleport.call())
	_btn(r, "Cart at camp", func() -> void:
		session.message.emit(session.debug.far_bank("cart"))
		on_teleport.call())
	_btn(r, "Spring melt", func() -> void: session.message.emit(session.debug.far_bank("melt")))
	_btn(r, "Summer low water", func() -> void: session.message.emit(session.debug.far_bank("summer")))
	_btn(r, "Lake frozen", func() -> void: session.message.emit(session.debug.far_bank("freeze")))

	# Phase 6b: the far bank's sites (go to, open), the time of day, a lost visitor.
	r = _row()
	var far_ids: Array[String] = []
	for fr: Dictionary in session.far.rows():
		if session.content.has("sites", str(fr["id"])):
			far_ids.append(str(fr["id"]))
	_far_pick = _pick(r, far_ids)
	_btn(r, "Go to site", func() -> void:
		session.message.emit(session.debug.far_site(_far_pick.get_item_text(_far_pick.selected), "go"))
		on_teleport.call())
	_btn(r, "Open it", func() -> void: session.message.emit(session.debug.far_site(_far_pick.get_item_text(_far_pick.selected), "open")))
	for ph: String in ["dawn", "day", "dusk", "night"]:
		_btn(r, ph.capitalize(), func() -> void: session.message.emit(session.debug.far_site("", ph)))
	_btn(r, "Lost visitor", func() -> void: session.message.emit(session.far.debug_lose()))
	# Phase 6c: the year's mysteries, status, the review, the hidden things.
	r = _row()
	_btn(r, "Pages 1-8", func() -> void: session.message.emit(session.debug.year("pages")))
	_btn(r, "Page 9", func() -> void: session.message.emit(session.debug.year("page", 9)))
	_btn(r, "Sign wanders", func() -> void: session.message.emit(session.debug.year("sign")))
	_btn(r, "Review now", func() -> void: session.message.emit(session.debug.year("review")))
	r = _row()
	for k in 5:
		var lv := k
		_btn(r, "Status %d" % lv, func() -> void: session.message.emit(session.debug.year("status", lv)))
	r = _row()
	for c: String in ["wisps", "elves", "raccoons"]:
		var cc := c
		_btn(r, "Settle " + c, func() -> void: session.message.emit(session.debug.settle(cc)))
	_btn(r, "Midsummer night", func() -> void: session.message.emit(session.debug.year("midsummer")))
	_btn(r, "Bigfoot", func() -> void: session.message.emit(session.debug.year("bigfoot")))
	_btn(r, "Midwinter shadow", func() -> void: session.message.emit(session.debug.year("solstice")))
	_btn(r, "Turning day", func() -> void: session.message.emit(session.debug.far_site("", "turning")))

	r = _row()
	_btn(r, "Reveal map", session.debug.reveal_map)
	_btn(r, "Wipe map", session.debug.wipe_map)
	_btn(r, "Reload tuning", func() -> void:
		var ok := session.debug.reload_tuning()
		session.message.emit("Tuning reloaded" if ok else "Tuning reload FAILED"))
	visible = false


## The pads and places listed for the park tools: ring one's always, the
## rest only when spoilers are shown.
func _fill_park_picks() -> void:
	var show := _spoilers.button_pressed
	_pad_pick.clear()
	for r: Dictionary in session.content.rows("pads"):
		if not bool(r.get("built", false)):
			_pad_pick.add_item(r["id"])
	if show:
		for r: Dictionary in session.content.rows("spoiler_pads"):
			_pad_pick.add_item(r["id"])
	_place_pick.clear()
	for place: String in ["gate", "old_cabin", "outlook"]:
		_place_pick.add_item(place)
	if show:
		for r: Dictionary in session.content.rows("sites"):
			if not r["id"] in ["old_cabin", "outlook"]:
				_place_pick.add_item(r["id"])


func _fill_event_pick() -> void:
	_event_pick.clear()
	if not _spoilers.button_pressed:
		_event_pick.add_item("(show spoilers)")
		return
	for id: String in session.content.ids("spoiler_heart_events"):
		_event_pick.add_item(id)


func _fill_job_pick() -> void:
	_job_pick.clear()
	for k: String in session.jobs.order:
		if bool(session.jobs.known[k]["noticed"]) and not _spoilers.button_pressed:
			continue
		_job_pick.add_item(k)


func _picked_job() -> String:
	if _job_pick.item_count == 0:
		_fill_job_pick()
	return _job_pick.get_item_text(_job_pick.selected) if _job_pick.item_count > 0 else ""


func _row() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 2)
	_vbox.add_child(h)
	return h


func _btn(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	# The buttons never take focus, so a number typed into a box is not
	# applied on its own (#162): apply every box first, then act.
	b.pressed.connect(func() -> void:
		_apply_spins()
		cb.call())
	parent.add_child(b)
	return b


func _spin(parent: Control, lo: float, hi: float, v: float) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = lo
	s.max_value = hi
	s.value = v
	s.custom_minimum_size = Vector2(44, 0)
	parent.add_child(s)
	_spins.append(s)
	return s


## Commits whatever is typed in each number box (#162).
func _apply_spins() -> void:
	for s in _spins:
		if is_instance_valid(s):
			s.apply()


func _pick(parent: Control, options: Array[String]) -> OptionButton:
	var o := OptionButton.new()
	for x in options:
		o.add_item(x)
	o.focus_mode = Control.FOCUS_NONE
	parent.add_child(o)
	return o


## The newest user://test_failures/<name>/save.json, or "".
static func newest_failure() -> String:
	var best := ""
	var best_t := -1
	var dir := DirAccess.open("user://test_failures")
	if dir == null:
		return ""
	for nm: String in dir.get_directories():
		var p := "user://test_failures/%s/save.json" % nm
		if FileAccess.file_exists(p):
			var t := FileAccess.get_modified_time(p)
			if t > best_t:
				best_t = t
				best = p
	return best


## Loads the newest bot failure into this session. Says what happened.
static func load_test_failure(g: GameSession) -> String:
	var p := newest_failure()
	if p == "":
		return "No test failure saved."
	var res := SaveSystem.read(p, {"size": Vector2i(g.world.width, g.world.height), "ring_one_offset": g.world.ring_one_offset()})
	if not res["ok"]:
		return "Couldn't load %s: %s" % [p, res["error"]]
	g.from_dict(res["data"])
	return "Loaded " + p.get_base_dir().get_file()
