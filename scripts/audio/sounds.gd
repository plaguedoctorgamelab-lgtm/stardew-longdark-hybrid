class_name Sounds
extends Node
## Plays the short sounds and the one quiet layer under the music, from
## data/content/sounds.json (One Game Spec, part 6b). It listens to what the
## game already says has happened (a step, a tool landing, a move, a job
## done); no system plays a sound itself. A row whose file isn't there is
## silent. The volume is the player's own setting (Options: Sound).
##
## Apart from Music because music fades one piece at a time, and sounds
## overlap.

const SILENT := Settings.SILENT

var session: GameSession
var heard: PackedStringArray = []   # each row played, in order: for tests
var _voices: Array[AudioStreamPlayer] = []
var _left: Array[float] = []        # seconds each voice's take still has
var _streams: Dictionary = {}       # file -> AudioStream, or null when it isn't there
var _last_take: Dictionary = {}     # row id -> the take played last
var _since: Dictionary = {}         # row id -> seconds since it last played
var _stride: float = 0.0
var _stood: Vector2 = Vector2.INF
var _coins: int = -1                # the wallet as last seen; -1 to look again without a sound
var _layers: Dictionary = {}        # file -> {player, share}: the background, coming and going
var _layer: String = ""             # the row id of the layer that should be heard
var _look: float = 0.0
var _spoke_with: String = ""        # who was last said hello to, until the talk is over
var _feeling: Dictionary = {}       # "tired", "cold": how the ranger was when last looked
var _on_title: bool = false         # the title is up: what goes on behind it is not heard


func setup(s: GameSession) -> void:
	session = s
	for i in s.tuning.integer("audio.sound_voices"):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
		_left.append(0.0)
	s.place.stepped.connect(_on_step)
	s.place.place_changed.connect(_on_move)
	s.tool_landed.connect(func(tool: String, _t: Vector2i, kind: String) -> void:
		moment("water" if kind == "water" else "tool", tool))
	s.jobs.spot_worked.connect(func(id: String) -> void:
		moment("tool", str(s.jobs.spot_row(id).get("action", ""))))
	s.hand_took.connect(func() -> void: moment("pick_up"))
	s.pickup_toast.connect(func(_item: String, _n: int) -> void: moment("pick_up"))
	s.jobs.job_done.connect(func(_key: String) -> void: moment("job_done"))
	s.sites.trail_joined.connect(func(_site: String) -> void: moment("trail_joined"))
	s.structures.opened.connect(func(_id: String) -> void: moment("built"))
	s.park.pad_built.connect(func(_pad: String) -> void: moment("built"))
	s.needs.ate.connect(func() -> void: moment("ranger", "ate"))
	s.waved.connect(func() -> void: moment("ranger", "hello"))
	s.townsperson_spoke.connect(_on_spoke)
	# A game loaded or begun, or the night's bills: no coins are counted out.
	s.land_replaced.connect(func() -> void:
		_coins = -1
		_feeling.clear())
	s.day_began.connect(func() -> void: _coins = -1)


## The sheets whose opening sounds like a page.
func follow_pages(pages: Array) -> void:
	for p: CanvasItem in pages:
		p.visibility_changed.connect(func() -> void:
			if p.is_visible_in_tree():
				moment("page"))


## Something happened that may have a sound. `of` is the ground or the tool.
func moment(when: String, of: String = "") -> void:
	if _on_title:
		return
	for r: Dictionary in session.content.rows("sounds"):
		if str(r["when"]) == when and (not r.has("of") or (r["of"] as Array).has(of)):
			play(r)
			return


## Plays a row once, in a take other than the last. False if it can't be heard.
func play(r: Dictionary) -> bool:
	var id := str(r["id"])
	var t := session.tuning
	var stream := _stream(r)
	if stream == null or volume_db() <= SILENT or float(_since.get(id, INF)) < t.num("audio.same_sound_seconds"):
		return false
	var takes: Array = r["takes"]
	var n := randi() % takes.size()
	if n == int(_last_take.get(id, -1)):
		n = (n + 1) % takes.size()
	_last_take[id] = n
	_since[id] = 0.0
	var take: Array = takes[n]
	var v := _free_voice()
	var p := _voices[v]
	p.stream = stream
	p.volume_db = volume_db() + float(r["db"]) + (float(take[2]) if take.size() > 2 else 0.0)
	var spread := t.num("audio.pitch_spread") if str(r["when"]) in ["step", "tool"] else 0.0
	p.pitch_scale = 1.0 + randf_range(-spread, spread)
	p.play(float(take[0]))
	_left[v] = float(take[1]) / p.pitch_scale
	heard.append(id)
	return true


## One short sound, for the player to hear how loud the Sound setting is.
func try_out() -> void:
	play(session.content.row("sounds", "pick_up"))


## A voice that isn't playing, or the one nearest its end.
func _free_voice() -> int:
	var best := 0
	for i in _voices.size():
		if _left[i] < _left[best]:
			best = i
	return best


func _stream(r: Dictionary) -> AudioStream:
	var f := str(r["file"])
	if not _streams.has(f):
		var s: AudioStream = load(f) if ResourceLoader.exists(f) else null
		if s is AudioStreamMP3 and str(r["when"]) == "layer":
			(s as AudioStreamMP3).loop = true
		_streams[f] = s
	return _streams[f]


# --- what the game says has happened ------------------------------------------------

func _on_step(at: Vector2) -> void:
	var gone := at.distance_to(_stood) if _stood != Vector2.INF else 0.0
	_stood = at
	if session.place.riding != "":
		return
	_stride += gone
	if _stride < session.tuning.num("audio.stride_tiles"):
		return
	_stride = 0.0
	moment("step", ground(session))


func _on_move(from: Dictionary, to: Dictionary, via: String) -> void:
	_stood = to["pos"]
	_stride = 0.0
	moment("water" if via == "canoe" else via)


## The ground under the ranger's boots, on whatever map they're on: a park
## ground, a town ground's picture, or "floor" in a room.
static func ground(s: GameSession) -> String:
	if not s.place.outdoors():
		return "floor"
	if s.place.in_town():
		return s.town.ground_name(s.place.tile())
	return s.world.ground_at(s.place.tile())


## A hello as a talk begins, not at each line of it.
func _on_spoke(talk: Dictionary) -> void:
	var who := str(talk.get("person", ""))
	if who != _spoke_with:
		moment("townsfolk", who)
	_spoke_with = who


## The talk is over: the next one has its own hello.
func talk_over() -> void:
	_spoke_with = ""


# --- every frame --------------------------------------------------------------------

## m is Music.moment: the title, the season, night, indoors and the place.
func update(delta: float, m: Dictionary) -> void:
	_on_title = m["title"]
	for i in _voices.size():
		if _left[i] > 0.0:
			_left[i] -= delta
			if _left[i] <= 0.0:
				_voices[i].stop()
	for id: String in _since:
		_since[id] += delta
	if not m["title"]:
		_count_coins()
		_feel("tired", session.needs.warned("energy") > 0)
		_feel("cold", session.needs.warned("warmth") > 0)
	_look -= delta
	if _look <= 0.0 or m["title"]:
		_look = session.tuning.num("audio.layer_look_seconds")
		_layer = "" if m["title"] else pick_layer(session.content.rows("sounds"), m, m.get("weather", session.weather.current(session.clock.minute)), not m.has("weather") and near_water(session))
	_fade_layers(delta)


## The ranger yawns or shivers as it starts, not all the while.
func _feel(what: String, now: bool) -> void:
	if now and not bool(_feeling.get(what, now)):
		moment("ranger", what)
	_feeling[what] = now


func _count_coins() -> void:
	var now := session.park.money.wallet
	if _coins >= 0 and now != _coins:
		moment("coins")
	_coins = now


## Running water within earshot. The lake is still, and a frozen one more so.
static func near_water(s: GameSession) -> bool:
	if not s.place.outdoors():
		return false
	var reach := s.tuning.integer("audio.stream_reach_tiles")
	var at := s.place.tile()
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var t := at + Vector2i(x, y)
			var g := s.town.ground_name(t) if s.place.in_town() else s.world.ground_at(t)
			if g in ["shallows", "deep_water", "town_shallows", "town_water"]:
				return true
	return false


## The layer that belongs under the music now, or "": none indoors or on the title.
static func pick_layer(rows: Array, m: Dictionary, weather: String, by_water: bool) -> String:
	if m["title"] or m["indoors"]:
		return ""
	for r: Dictionary in rows:
		if str(r["when"]) != "layer":
			continue
		if r.has("weather") and not (r["weather"] as Array).has(weather):
			continue
		if r.has("seasons") and not (r["seasons"] as Array).has(m["season"]):
			continue
		if r.has("night") and r["night"] != m["night"]:
			continue
		if r.has("near_water") and r["near_water"] != by_water:
			continue
		if r.has("place") and r["place"] != ("town" if m["place"] == "town" else "park"):
			continue
		return str(r["id"])
	return ""


## The layer that should be heard comes up; every other goes down and stops.
func _fade_layers(delta: float) -> void:
	var vol := volume_db()
	var want := session.content.row("sounds", _layer) if _layer != "" else {}
	var file := ""
	if vol > SILENT and not want.is_empty() and _stream(want) != null:
		file = str(want["file"])
		if not _layers.has(file):
			var p := AudioStreamPlayer.new()
			p.stream = _stream(want)
			add_child(p)
			_layers[file] = {"player": p, "share": 0.0, "db": float(want["db"])}
	var move := delta / maxf(delta, session.tuning.num("audio.layer_fade_seconds"))
	for f: String in _layers:
		var l: Dictionary = _layers[f]
		var p: AudioStreamPlayer = l["player"]
		l["share"] = move_toward(l["share"], 1.0 if f == file else 0.0, move)
		if l["share"] <= 0.0 or vol <= SILENT:
			p.stop()
			continue
		p.volume_db = vol + l["db"] + linear_to_db(l["share"])
		if not p.playing:
			p.play()


## The setting's loudness in decibels; SILENT is off.
func volume_db() -> float:
	return Settings.decibels("sound", session.tuning.num("audio.sound_top_db"))


## The background layers sounding now, by file: for tests.
func layers_playing() -> Array[String]:
	var out: Array[String] = []
	for f: String in _layers:
		if (_layers[f]["player"] as AudioStreamPlayer).playing:
			out.append(f)
	return out
