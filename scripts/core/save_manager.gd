class_name SaveManager
## Versioned JSON saves: atomic write, previous-save fallback, portable import/export.

const DIR := "user://saves"
const CURRENT := "user://saves/slot1.json"
const PREV := "user://saves/slot1.prev.json"
const TMP := "user://saves/slot1.tmp"

static func _ensure_dir() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)

static func migrate(d: Dictionary) -> Dictionary:
	## Hook for future schema versions: upgrade step by step to Balance.SAVE_VERSION.
	d["version"] = Balance.SAVE_VERSION
	return d

static func write(state: Dictionary) -> bool:
	_ensure_dir()
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(state))
	f.close()
	if FileAccess.file_exists(CURRENT):
		DirAccess.copy_absolute(CURRENT, PREV)
	return DirAccess.rename_absolute(TMP, CURRENT) == OK

static func parse(text: String) -> Dictionary:
	var j := JSON.new()
	if j.parse(text) != OK:
		return {}
	var parsed: Variant = j.data
	if GameState.validate(parsed) != "":
		return {}
	return migrate(parsed)

static func _read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	return parse(FileAccess.get_file_as_string(path))

static func read() -> Dictionary:
	## Current save, falling back to the previous one when it is missing or corrupt.
	var d := _read_file(CURRENT)
	if d.is_empty():
		d = _read_file(PREV)
	return d

static func has_save() -> bool:
	return not read().is_empty()

static func delete_all() -> void:
	for p: String in [CURRENT, PREV, TMP]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
