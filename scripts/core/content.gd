class_name Content
## Authored content loaded from data/content.json (stable string IDs).
static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open("res://data/content.json", FileAccess.READ)
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		_data = parsed if parsed is Dictionary else {}
		_merge_fragments()
	return _data

## Writers add dialogue in data/dialogue_<name>.json ({"id": node, ...}); ids must be unique.
static func _merge_fragments() -> void:
	var dir := DirAccess.open("res://data")
	if dir == null:
		return
	var names: Array = []
	for fname in dir.get_files():
		var n: String = fname.trim_suffix(".remap")
		if n.begins_with("dialogue_") and n.ends_with(".json"):
			names.append(n)
	names.sort()
	for n: String in names:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/" + n))
		if parsed is Dictionary:
			for id: String in parsed:
				if _data["dialogue"].has(id):
					push_error("duplicate dialogue id %s in %s" % [id, n])
				_data["dialogue"][id] = parsed[id]

static func guest(id: String) -> Dictionary:
	return data()["guests"].get(id, {})

static func furniture(id: String) -> Dictionary:
	return data()["furniture"].get(id, {})

static func dialogue(id: String) -> Dictionary:
	return data()["dialogue"].get(id, {})

static func guest_for_day(day: int) -> String:
	var fixed: Dictionary = data()["reservations"]
	if fixed.has(str(day)):
		return fixed[str(day)]
	var pool: Array = data()["pool"]
	return pool[day % pool.size()]

## Portrait texture name ("portrait_<id>") for a named speaker, or "" for narration and objects.
## Only speakers listed under content.json -> portraits and with a drawn 64x64 file get one.
static func portrait_for(speaker: String) -> String:
	var id: String = String(data().get("portraits", {}).get(speaker, ""))
	if id == "" or not ResourceLoader.exists("res://assets/art/portrait_%s.png" % id):
		return ""
	return "portrait_" + id

## Spirits (content.json -> spirits) are drawn with the spectral shader and have no feet.
static func is_spirit(tex_name: String) -> bool:
	return tex_name in data().get("spirits", [])
