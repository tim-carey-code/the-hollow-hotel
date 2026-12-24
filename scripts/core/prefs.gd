class_name Prefs
## Device settings (volume, captions, comfort). They live in user://settings.cfg, never in the save,
## so New Game, Import and cloud saves keep the player's choices. See docs/AUDIO_PLAN.md section 6.

const PATH := "user://settings.cfg"
const DEFAULTS := {"master": 1.0, "music": 1.0, "ambience": 1.0, "sfx": 1.0, "ui": 1.0, "sound": true,
	"captions": true, "large_captions": false, "large_text": false, "mute_hidden": true, "reduce_loud": false,
	"reduce_flashes": false, "reduce_shake": false}
const VOLUMES: Array[String] = ["master", "music", "ambience", "sfx", "ui"]

static var data: Dictionary = DEFAULTS.duplicate()

static func sanitize(raw: Dictionary) -> Dictionary:
	## Unknown keys are dropped; a wrong type or a non-finite number falls back to the default.
	var out := DEFAULTS.duplicate()
	for k: String in DEFAULTS:
		var v: Variant = raw.get(k)
		if DEFAULTS[k] is bool:
			if v is bool:
				out[k] = v
		elif (v is float or v is int) and is_finite(float(v)):
			out[k] = clampf(float(v), 0.0, 1.0)
	return out

static func load_file(path := PATH) -> bool:
	## False when there is no readable file yet (the caller may then seed from an older save).
	data = DEFAULTS.duplicate()
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK or not cfg.has_section("settings"):
		return false
	var raw := {}
	for k: String in cfg.get_section_keys("settings"):
		raw[k] = cfg.get_value("settings", k)
	data = sanitize(raw)
	return true

static func save_file(path := PATH) -> bool:
	var cfg := ConfigFile.new()
	for k: String in data:
		cfg.set_value("settings", k, data[k])
	return cfg.save(path) == OK

static func seed_from_save(old: Dictionary) -> void:
	## Once, on the first run after settings moved out of the save.
	var raw := {}
	for k: String in ["reduce_flashes", "reduce_shake", "captions", "sound"]:
		if old.has(k):
			raw[k] = old[k]
	data = sanitize(raw)

static func on(key: String) -> bool:
	return bool(data.get(key, false))

static func volume(key: String) -> float:
	return float(data.get(key, 1.0))
