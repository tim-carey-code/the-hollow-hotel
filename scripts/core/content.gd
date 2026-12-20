class_name Content
## Authored content loaded from data/content.json (stable string IDs).
static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open("res://data/content.json", FileAccess.READ)
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		_data = parsed if parsed is Dictionary else {}
	return _data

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
