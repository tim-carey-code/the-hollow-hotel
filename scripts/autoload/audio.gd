extends Node
## Autoload "Audio": plays everything listed in data/audio.json. Plan: docs/AUDIO_PLAN.md section 6.
## Web notes: bus effects do nothing there, so ducking is a volume tween, and a decoded track stays in
## browser memory until _unload() removes it from the engine's sample driver.

signal caption(text: String)

const REDUCE_DB := -6.0
const SCARE_GAP := 1.0          # seconds between scares when sudden sounds are reduced
const SILENT := -80.0
const CUE_GAP := 2.5            # cues due together play this far apart
const AFTER_SCENE := 10.0       # seconds without music after a haunting scene

var catalog: Dictionary = {}
var _music: AudioStreamPlayer
var _music_name := ""
var _music_pos: Dictionary = {}  # cue -> seconds, so a cue resumes where it left off
var _played := 0.0               # seconds of the current cue since it last rested
var _rest_left := 0.0
var _beds: Dictionary = {}       # ambience id -> AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _voices: Array = []
var _cache: Dictionary = {}
var _last_take: Dictionary = {}
var _frame_ids: Dictionary = {}
var _frame := -1
var _last_scare := -100.0
var _duck_tween: Tween
var _hidden := false
var _wanted := ""                # the music the place asks for, also while it is held back
var _scene := false
var _quiet_until := -100.0
var _cue_next := -100.0
var _last_story := -100.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	catalog = JSON.parse_string(FileAccess.get_file_as_string("res://data/audio.json"))
	for pair: Array in [["Music", "Master"], ["MusicDuck", "Music"], ["Ambience", "Master"], ["SFX", "Master"], ["UI", "Master"]]:
		if AudioServer.get_bus_index(pair[0]) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, pair[0])
			AudioServer.set_bus_send(i, pair[1])
	for i in Voices.COUNT:
		var p := _player("SFX")
		p.finished.connect(func() -> void: _voices[i] = {})
		_pool.append(p)
		_voices.append({})
	set_hidden(not Game.page_visible)

func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p

# ---------- settings ----------

func apply_prefs() -> void:
	if AudioServer.get_bus_index("UI") < 0:
		return   # Game loads settings before this autoload is ready; _ready applies them
	for pair: Array in [["Master", "master"], ["Music", "music"], ["Ambience", "ambience"], ["SFX", "sfx"], ["UI", "ui"]]:
		var bus := AudioServer.get_bus_index(pair[0])
		var v := Prefs.volume(pair[1])
		var off := v <= 0.0
		if pair[0] == "Master":
			off = off or not Prefs.on("sound") or (_hidden and Prefs.on("mute_hidden"))
		AudioServer.set_bus_mute(bus, off)
		if v > 0.0:
			AudioServer.set_bus_volume_linear(bus, v)

func set_hidden(hidden: bool) -> void:
	_hidden = hidden
	apply_prefs()

# ---------- streams ----------

func _load(file: String, loop := false) -> AudioStream:
	if not _cache.has(file):
		# Not from the resource cache: _unload must be able to drop the last reference.
		var s: AudioStream = ResourceLoader.load("res://assets/audio/%s.ogg" % file, "", ResourceLoader.CACHE_MODE_IGNORE)
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = loop
		_cache[file] = s
	return _cache[file]

func _unload(file: String) -> void:
	## Music only. Godot 4.8 has no script call for this, so the web build asks the engine's own driver.
	var s: AudioStream = _cache.get(file)
	if s == null:
		return
	_cache.erase(file)
	Platform.release_sample(s.get_instance_id())

# ---------- music ----------

func play_music(name: String, forced := false) -> void:
	_wanted = name
	if not forced and (_scene or _now() < _quiet_until):
		name = ""
	if name == _music_name:
		return
	_stop_music(1.5 if name != "" else 0.8)
	_music_name = name
	_played = 0.0
	_rest_left = 0.0
	if name != "":
		_start_music(1.5)

func scene_start() -> void:
	## A haunting scene: the music leaves before it and stays away for a while after.
	_scene = true
	_stop_music(1.0)
	_music_name = ""

func scene_end() -> void:
	if not _scene:
		return
	_scene = false
	_quiet_until = _now() + AFTER_SCENE
	get_tree().create_timer(AFTER_SCENE + 0.1).timeout.connect(func() -> void:
		if not _scene:
			play_music(_wanted))

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

func music_name() -> String:
	return _music_name

func _start_music(secs: float) -> void:
	var def: Dictionary = catalog["music"][_music_name]
	_music = _player("MusicDuck")
	_music.stream = _load(def["file"], true)
	_music.volume_db = SILENT
	_music.play(float(_music_pos.get(_music_name, 0.0)))
	_fade(_music, 0.0, db_to_linear(float(def["db"])), secs)

func _stop_music(secs: float) -> void:
	var old := _music
	_music = null
	if old == null:
		return
	var file := String(catalog["music"][_music_name]["file"])
	_music_pos[_music_name] = old.get_playback_position()
	var tw := _fade(old, old.volume_linear, 0.0, secs)
	tw.tween_callback(func() -> void:
		old.stop()
		old.stream = null
		old.queue_free()
		if _music == null or _music.stream != _cache.get(file):   # the same cue may have come back meanwhile
			_unload(file))

func _fade(p: AudioStreamPlayer, from: float, to: float, secs: float) -> Tween:
	## Equal power: a sine up and a cosine down, so a crossfade doesn't dip in the middle.
	if p.has_meta("tween"):
		(p.get_meta("tween") as Tween).kill()
	var tw := create_tween()
	p.set_meta("tween", tw)
	tw.tween_method(func(t: float) -> void:
		var g := from + (to - from) * sin(t * PI / 2.0) if to > from else to + (from - to) * cos(t * PI / 2.0)
		p.volume_db = linear_to_db(maxf(g, 0.0001)), 0.0, 1.0, secs)
	return tw

func _process(delta: float) -> void:
	if _music_name == "" or not bool(catalog["music"][_music_name].get("rests", false)):
		return
	if _rest_left > 0.0:
		_rest_left -= delta
		if _rest_left <= 0.0:
			_music_pos.erase(_music_name)
			_start_music(2.0)
	elif _music != null:
		_played += delta
		if _played >= _music.stream.get_length() * 2.0:   # after two passes the tune rests a while
			_played = 0.0
			_rest_left = randf_range(20.0, 60.0)
			_stop_music(3.0)

func _duck(secs: float) -> void:
	var bus := AudioServer.get_bus_index("MusicDuck")
	var set_v := func(v: float) -> void: AudioServer.set_bus_volume_linear(bus, v)
	if _duck_tween != null:
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_method(set_v, AudioServer.get_bus_volume_linear(bus), 0.4, 0.15)
	_duck_tween.tween_interval(secs)
	_duck_tween.tween_method(set_v, 0.4, 1.0, 1.0)

# ---------- ambience ----------

func ambience_for(map: String) -> void:
	_set_beds(catalog["maps"].get(map, catalog["maps"]["default"]))

func silence_ambience(caption_id := "") -> void:
	var rain: AudioStreamPlayer = _beds.get("rain")
	if caption_id != "" and rain != null and float(rain.get_meta("target", 0.0)) > 0.0 and Prefs.on("captions"):
		caption.emit(String(catalog["captions"][caption_id]))
	_set_beds({})

func _set_beds(levels: Dictionary) -> void:
	for id: String in catalog["ambience"]:
		var target := db_to_linear(float(levels[id])) if levels.has(id) else 0.0
		var p: AudioStreamPlayer = _beds.get(id)
		if p == null:
			if target == 0.0:
				continue
			p = _player("Ambience")
			p.volume_db = SILENT
			p.stream = _load(catalog["ambience"][id]["file"], true)
			p.play()
			_beds[id] = p
		if is_equal_approx(float(p.get_meta("target", -1.0)), target):
			continue
		if target > 0.0 and float(p.get_meta("target", 0.0)) == 0.0 and catalog["ambience"][id].has("caption") and Prefs.on("captions"):
			caption.emit(String(catalog["ambience"][id]["caption"]))
		p.set_meta("target", target)
		if target > 0.0 and not p.playing:
			p.play()
		var tw := _fade(p, p.volume_linear, target, 1.0)
		if target == 0.0:
			tw.tween_callback(p.stop)

# ---------- effects ----------

func sfx(id: String, db_offset := 0.0, captioned := true) -> void:
	var def: Dictionary = catalog["sounds"].get(id, {})
	if def.is_empty():
		push_error("Unknown sound: " + id)
		return
	if _scene and def["class"] == "ui":
		return   # no interface clicks during a haunting scene
	if def["class"] in ["scare", "story"]:
		_last_story = _now()
	if Engine.get_process_frames() != _frame:
		_frame = Engine.get_process_frames()
		_frame_ids.clear()
	if _frame_ids.has(id):
		return
	_frame_ids[id] = true
	if captioned and def.has("caption") and Prefs.on("captions"):
		caption.emit(String(def["caption"]))
	var soften: bool = bool(def.get("startle", false)) and Prefs.on("reduce_loud")
	if soften:
		var now := Time.get_ticks_msec() / 1000.0
		var at := maxf(now, _last_scare + SCARE_GAP)
		_last_scare = at
		if at > now:   # late, but never dropped
			get_tree().create_timer(at - now).timeout.connect(_play_voice.bind(id, def, db_offset, true))
			return
	_play_voice(id, def, db_offset, soften)

func cue(id: String, delay := 0.0) -> void:
	## Like sfx(), but spaced so that cues due together do not hide each other.
	var at := maxf(_now() + delay, _cue_next)
	_cue_next = at + CUE_GAP
	if at <= _now():
		sfx(id)
	else:
		get_tree().create_timer(at - _now()).timeout.connect(sfx.bind(id))

func story_just_played() -> bool:
	return _now() - _last_story < CUE_GAP

func _play_voice(id: String, def: Dictionary, db_offset: float, soften: bool) -> void:
	var i := Voices.pick(_voices, def["class"], id, int(def["max_voices"]))
	if i < 0:
		return
	var p := _pool[i]
	p.stop()
	if p.has_meta("tween"):
		(p.get_meta("tween") as Tween).kill()
		p.remove_meta("tween")
	_voices[i] = {"id": id, "class": def["class"], "started": Time.get_ticks_usec()}
	p.bus = def["bus"]
	p.stream = _load(_take(id, def["files"]))
	var semis := float(def.get("pitch_semitones", 0.0))
	p.pitch_scale = pow(2.0, randf_range(-semis, semis) / 12.0)
	var jitter := float(def.get("volume_jitter_db", 0.0))
	var db := float(def["db"]) + db_offset + randf_range(-jitter, jitter)
	if soften:
		p.volume_db = SILENT
		p.play()
		_fade(p, 0.0, db_to_linear(db + REDUCE_DB), 0.15)
	else:
		p.volume_db = db
		p.play()
	if def["class"] in ["scare", "story"]:
		_duck(minf(p.stream.get_length(), 3.0))

func _take(id: String, files: Array) -> String:
	## Never the same take twice running.
	var n := files.size()
	var k := randi() % n
	if n > 1 and k == int(_last_take.get(id, -1)):
		k = (k + 1) % n
	_last_take[id] = k
	return files[k]
