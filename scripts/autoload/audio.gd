extends Node
## Autoload "Audio": music moods, ambience loops, one-shot effects, captions and mute.
## Browsers only allow audio after a user gesture; nothing plays until the title screen is used.

signal caption(text: String)

var _music: AudioStreamPlayer
var _music_name := ""
var _rain: AudioStreamPlayer
var _fire: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = _player(-10.0)
	_rain = _player(-17.0)
	_fire = _player(-14.0)
	_rain.stream = _load("rain", true)
	_fire.stream = _load("fire", true)
	for i in 6:
		_pool.append(_player(-4.0))

func _player(db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = db
	add_child(p)
	return p

func _load(name: String, loop := false) -> AudioStream:
	if not _cache.has(name):
		var s: AudioStream = load("res://assets/audio/%s.ogg" % name)
		if loop and s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		_cache[name] = s
	return _cache[name]

func set_enabled(on: bool) -> void:
	AudioServer.set_bus_mute(0, not on)

func play_music(name: String) -> void:
	if name == _music_name:
		return
	_music_name = name
	var old := _music
	var tw := create_tween().set_parallel(true)
	if name == "":   # silence: fade the music out and leave nothing playing
		tw.tween_property(old, "volume_db", -80.0, 0.8)
		return
	var fresh := _player(-80.0)
	fresh.stream = _load("music_" + name, true)
	fresh.play()
	_music = fresh
	tw.tween_property(fresh, "volume_db", -10.0, 1.5)
	tw.tween_property(old, "volume_db", -80.0, 1.5)
	tw.chain().tween_callback(old.queue_free)

func ambience(rain_db: float, fire_on: bool) -> void:
	if not _rain.playing:
		_rain.play()
	_rain.volume_db = rain_db
	if fire_on and not _fire.playing:
		_fire.play()
	elif not fire_on and _fire.playing:
		_fire.stop()

func sfx(name: String, cap := "", db := -4.0) -> void:
	for p in _pool:
		if not p.playing:
			p.stream = _load(name)
			p.volume_db = db
			p.play()
			break
	if cap != "" and bool(Game.state.settings.get("captions", true)):
		caption.emit(cap)
