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
var _fading_music: AudioStreamPlayer
var _fading_file := ""
var _unease: AudioStreamPlayer
var _unease_gain := 0.0
var _stinger: AudioStreamPlayer
var _stinger_file := ""
var _gull_day := -1
var _gull_maps: Dictionary = {}
var _music_name := ""
var _music_pos: Dictionary = {}  # cue -> seconds, so a cue resumes where it left off
var _played := 0.0               # seconds of the current cue since it last rested
var _rest_left := 0.0
var _beds: Dictionary = {}       # ambience id -> AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _voices: Array = []
var _cache: Dictionary = {}
var _uses: Dictionary = {}       # sound file -> voices currently playing it
var _last_take: Dictionary = {}
var _frame_ids: Dictionary = {}
var _frame := -1
var _last_scare := -100.0
var _duck_tween: Tween
var _hidden := false
var _wanted := ""                # the music the place asks for, also while it is held back
var _music_map := ""             # live map, which can change before the saved location does
var _scene := false
var _quiet_until := -100.0
var _cue_next := -100.0
var _last_story := -100.0
var _clock_running := true
var _at_title := false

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
		p.finished.connect(_voice_finished.bind(i))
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
	## Long sounds only. Godot 4.8 has no script call for this, so the web build asks the engine's own driver.
	var s: AudioStream = _cache.get(file)
	if s == null:
		return
	_cache.erase(file)
	Platform.release_sample(s.get_instance_id())

func _music_ready(name: String) -> bool:
	## A piece the composer has not delivered yet is listed with "pending" and stays silent.
	var def: Dictionary = catalog["music"].get(name, {})
	if def.is_empty() or def.has("pending"):
		return false
	return ResourceLoader.exists("res://assets/audio/%s.ogg" % String(def.get("file", "")))

# ---------- music ----------

func play_music(name: String, map_id: String, forced := false) -> void:
	_wanted = name
	_music_map = map_id
	if _stinger != null or (not forced and (_scene or _now() < _quiet_until)):
		name = ""
	if name == _music_name:
		_sync_unease()
		return
	_stop_music(1.5 if name != "" else 0.8)
	_music_name = name
	_played = 0.0
	_rest_left = 0.0
	_sync_unease()  # drop the layer before decoding an incoming crossfade cue
	if name != "" and _music_ready(name):
		_start_music(1.5)

func scene_start() -> void:
	## A haunting scene: the music leaves before it and stays away for a while after.
	_scene = true
	_stop_music(1.0)
	_music_name = ""
	_sync_unease()

func scene_end() -> void:
	if not _scene:
		return
	_scene = false
	_quiet_until = _now() + AFTER_SCENE
	get_tree().create_timer(AFTER_SCENE + 0.1).timeout.connect(func() -> void:
		if not _scene:
			play_music(_wanted, _music_map))

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

func music_name() -> String:
	return _music_name

func unease_active() -> bool:
	return _unease != null

func _unease_file() -> String:
	return String(catalog["music"]["night_unease"]["file"])

func _sync_unease() -> void:
	## Layer only over the night base, not a waltz or a scene's silence.
	var on := _music_name == "night_base" and _fading_music == null and not _scene and not _at_title and SoundRules.unease_on(_music_map, Game.state) and _music_ready("night_unease")
	if not on:
		if _unease != null:
			# Safe rooms must never play the layer, not even during a fade-out.
			if _unease.has_meta("tween"):
				(_unease.get_meta("tween") as Tween).kill()
			_unease.stop()
			_unease.stream = null
			_unease.queue_free()
			_unease = null
			_unload(_unease_file())
		return
	var def: Dictionary = catalog["music"]["night_unease"]
	var db := float(def["db"]) - (0.0 if SoundRules.unease_near(_music_map, Game.state) else 6.0)
	var g := db_to_linear(db)
	if _unease == null:
		_unease = _player("MusicDuck")
		_unease.stream = _load(def["file"], true)
		_unease.volume_db = SILENT
		_unease.play()
		_fade(_unease, 0.0, g, 1.5)
	elif not is_equal_approx(_unease_gain, g):
		_fade(_unease, _unease.volume_linear, g, 1.0)
	_unease_gain = g

func stinger(name: String) -> void:
	## A single music cue over the scene, never looped (waltz_complete at the ceremony).
	var def: Dictionary = catalog["music"].get(name, {})
	if def.is_empty() or not _music_ready(name):
		return
	if _stinger != null:
		return
	if def.has("caption") and Prefs.on("captions"):
		caption.emit(String(def["caption"]))
	# The finished piece replaces the unfinished music rather than playing on top of it.
	_stop_music(0.8)
	_music_name = ""
	_sync_unease()
	_stinger_file = def["file"]
	_stinger = _player("MusicDuck")
	_stinger.stream = _load(_stinger_file, false)
	_stinger.volume_db = float(def.get("db", -8.0))
	_stinger.finished.connect(func() -> void:
		_release_music_player(_stinger, _stinger_file)
		_stinger = null
		_stinger_file = ""
		play_music(_wanted, _music_map))
	_stinger.play()

func _start_music(secs: float) -> void:
	if not _music_ready(_music_name):
		return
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
	_finish_music_fade()  # interrupt an older crossfade rather than retaining a third cue
	var file := String(catalog["music"].get(_music_name, {}).get("file", ""))
	if file != "" and old.stream != null:
		_music_pos[_music_name] = old.get_playback_position()
	_fading_music = old
	_fading_file = file
	var tw := _fade(old, old.volume_linear, 0.0, secs)
	tw.tween_callback(func() -> void:
		_finish_music_fade()
		_sync_unease())

func _finish_music_fade() -> void:
	if _fading_music == null:
		return
	_release_music_player(_fading_music, _fading_file)
	_fading_music = null
	_fading_file = ""

func _release_music_player(p: AudioStreamPlayer, file: String) -> void:
	var stream := p.stream
	if p.has_meta("tween"):
		(p.get_meta("tween") as Tween).kill()
	p.stop()
	p.stream = null
	p.queue_free()
	if file != "" and (_music == null or _music.stream != stream):
		_unload(file)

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

func enter_title() -> void:
	## The title keeps the current music cue, but the hotel's rooms and night unease stay in the game.
	_at_title = true
	_set_beds({})
	_sync_unease()

func enter_game() -> void:
	_at_title = false

func bed_targets() -> Dictionary:
	var out := {}
	for id: String in _beds:
		var target := float(_beds[id].get_meta("target", 0.0))
		if target > 0.0:
			out[id] = target
	return out

func ambience_for(map: String) -> void:
	_set_beds(SoundRules.map_beds(map, Game.state, catalog))

func gull_cue(map: String) -> void:
	## Gulls are captioned at most once per map per day (docs/AUDIO_PLAN.md section 6).
	var day := int(Game.state.day)
	if _gull_day != day:
		_gull_day = day
		_gull_maps.clear()
	if _gull_maps.has(map):
		return
	_gull_maps[map] = true
	sfx("gull_call")

func set_clock_running(running: bool) -> void:
	## The lobby and library clock ticks only while game time runs (docs/AUDIO_PLAN.md section 3).
	if running == _clock_running:
		return
	_clock_running = running
	var p: AudioStreamPlayer = _beds.get("clock_tick")
	if p == null:
		return
	var target := float(p.get_meta("target", 0.0))
	if target <= 0.0:
		return
	_fade(p, p.volume_linear, target if running else 0.0, 0.2)

func silence_ambience(caption_id := "") -> void:
	var had_rain := false
	for id: String in _beds:
		if id.begins_with("rain") and float(_beds[id].get_meta("target", 0.0)) > 0.0:
			had_rain = true
	if caption_id != "" and had_rain and Prefs.on("captions"):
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
		var level := target if (id != "clock_tick" or _clock_running) else 0.0
		var tw := _fade(p, p.volume_linear, level, 1.0)
		if target == 0.0:
			tw.tween_callback(p.stop)

# ---------- effects ----------

func sfx(id: String, db_offset := 0.0, captioned := true, take := -1) -> void:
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
			get_tree().create_timer(at - now).timeout.connect(_play_voice.bind(id, def, db_offset, true, take))
			return
	_play_voice(id, def, db_offset, soften, take)

func cue(id: String, delay := 0.0, take := -1) -> void:
	## Like sfx(), but spaced so that cues due together do not hide each other.
	var at := maxf(_now() + delay, _cue_next)
	_cue_next = at + CUE_GAP
	if at <= _now():
		sfx(id, 0.0, true, take)
	else:
		get_tree().create_timer(at - _now()).timeout.connect(sfx.bind(id, 0.0, true, take))

func story_just_played() -> bool:
	return _now() - _last_story < CUE_GAP

func _play_voice(id: String, def: Dictionary, db_offset: float, soften: bool, take := -1) -> void:
	var i := Voices.pick(_voices, def["class"], id, int(def["max_voices"]))
	if i < 0:
		return
	var p := _pool[i]
	p.stop()
	if p.has_meta("tween"):
		(p.get_meta("tween") as Tween).kill()
		p.remove_meta("tween")
	_release_voice(i)
	var file := _take(id, def["files"], take)
	p.bus = def["bus"]
	p.stream = _load(file)
	_uses[file] = int(_uses.get(file, 0)) + 1
	_voices[i] = {"id": id, "class": def["class"], "started": Time.get_ticks_usec(), "file": file}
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

func _voice_finished(i: int) -> void:
	if i < 0 or i >= _pool.size():
		return
	_release_voice(i)

func _release_voice(i: int) -> void:
	## A finished effect gives its decoded sample back; the pool never keeps every sound ever played.
	var v: Dictionary = _voices[i]
	if v.is_empty():
		return
	_voices[i] = {}
	_pool[i].stream = null
	var file := String(v.get("file", ""))
	if file == "":
		return
	var left := int(_uses.get(file, 0)) - 1
	if left > 0:
		_uses[file] = left
	else:
		_uses.erase(file)
		_unload(file)

func _take(id: String, files: Array, take := -1) -> String:
	## Never the same take twice running. An explicit take is used for ordered notes (lamp_light).
	var n := files.size()
	var k := randi() % n
	if take >= 0:
		k = clampi(take, 0, n - 1)
	elif n > 1 and k == int(_last_take.get(id, -1)):
		k = (k + 1) % n
	_last_take[id] = k
	return files[k]
