class_name Music
extends Node
## Plays Mark's music. Which piece plays comes from data/content/music.json:
## the first row whose "when" matches the moment (title, festival, indoors,
## night, winter, region, outdoors). A "region" row plays out of doors by day
## where its "region" is: a park region id, or "town" for Humdrum's streets.
## A change of piece fades across; a piece that ends is played again after a
## little quiet. The volume is the player's own setting (Options: Music), kept
## in user://settings.json, evened out by each row's own "db".

var content: ContentDB
var tuning: Tuning
var _players: Array[AudioStreamPlayer] = []
var _active: int = 0
var _file: String = ""
var _db: Array[float] = [0.0, 0.0]   # each player's own piece, louder or quieter by this
var _fade: float = 1.0          # 0 to 1: how far the latest fade has come
var _quiet_left: float = -1.0   # counting down the gap before a replay
var _streams: Dictionary = {}   # file -> AudioStream


func setup(c: ContentDB, t: Tuning) -> void:
	content = c
	tuning = t
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		p.volume_db = -80.0
		p.finished.connect(_on_finished.bind(i))
		add_child(p)
		_players.append(p)


## Where the ranger is and when, as the music and the background sounds ask it:
## {title, season, night, indoors, festival, place}. place is the park region,
## or "town" anywhere in Humdrum.
static func moment(session: GameSession, on_title: bool) -> Dictionary:
	if on_title:
		return {"title": true, "season": "", "night": false, "indoors": false, "festival": false, "place": ""}
	var season := session.clock.season_name()
	return {
		"title": false,
		"season": season,
		"night": Daylight.is_night(session.tuning, season, session.clock.minute),
		"indoors": not session.place.outdoors(),
		"festival": session.place.in_town() and session.place.outdoors() and session.festivals.on_now(),
		"place": "town" if session.place.in_town() else session.regions.region_at(session.place.park_pos()),
	}


## The row id that matches the moment, or "".
static func pick(rows: Array, m: Dictionary) -> String:
	for r: Dictionary in rows:
		var ok := false
		match str(r["when"]):
			"title":
				ok = m["title"]
			"festival", "indoors", "night":
				ok = m[r["when"]]
			"winter":
				ok = m["season"] == "winter"
			"region":
				ok = not m["title"] and m["place"] == r["region"]
			"outdoors":
				ok = not m["title"]
		if ok:
			return str(r["id"])
	return ""


## Called every frame with the moment; fades to the right piece.
func update(delta: float, m: Dictionary) -> void:
	if _players.is_empty():
		return
	var id := pick(content.rows("music"), m)
	var row := content.row("music", id) if id != "" else {}
	if str(row.get("file", "")) != _file:
		_switch(row)
	var fade_s := maxf(0.05, tuning.num("audio.fade_seconds"))
	_fade = minf(1.0, _fade + delta / fade_s)
	var vol := volume_db()
	var cur := _players[_active]
	var old := _players[1 - _active]
	cur.volume_db = lerpf(-60.0, vol + _db[_active], _fade) if vol > -79.0 else -80.0
	old.volume_db = lerpf(vol + _db[1 - _active], -60.0, _fade) if vol > -79.0 else -80.0
	if _fade >= 1.0 and old.playing:
		old.stop()
	if _quiet_left >= 0.0:
		_quiet_left -= delta
		if _quiet_left < 0.0 and _file != "":
			cur.play()


func _switch(row: Dictionary) -> void:
	var file := str(row.get("file", ""))
	_file = file
	_active = 1 - _active
	_db[_active] = float(row.get("db", 0.0))
	_fade = 0.0 if _players[1 - _active].playing else 1.0
	_quiet_left = -1.0
	var p := _players[_active]
	p.stop()
	if file == "":
		return
	if not _streams.has(file):
		_streams[file] = load(file) if ResourceLoader.exists(file) else null
	p.stream = _streams[file]
	if p.stream != null:
		p.volume_db = -60.0
		p.play()


func _on_finished(i: int) -> void:
	if i == _active:
		_quiet_left = tuning.num("audio.gap_seconds")


## The setting's loudness in decibels; -80 is off.
func volume_db() -> float:
	var level := Settings.music()
	if level == "off":
		return -80.0
	return float((tuning.value("audio.music_db") as Dictionary)[level])


## The file playing now ("" for none): for tests.
func current_file() -> String:
	return _file
