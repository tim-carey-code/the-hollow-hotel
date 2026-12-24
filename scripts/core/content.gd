class_name Content
## Authored content loaded from data/content.json (stable string IDs).
static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open("res://data/content.json", FileAccess.READ)
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		_data = parsed if parsed is Dictionary else {}
		_merge_fragments()
		_merge_guests()
	return _data

## Phase 6d: data/guests.json overlays the guest layer (items, giftable items, sources, guests,
## candidates' stays, requests, rumours and stories) on top of content.json.
static func _merge_guests() -> void:
	var path := "res://data/guests.json"
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return
	var gd: Dictionary = parsed
	var items: Dictionary = _data.get("items", {})
	for id: String in gd.get("items", {}):
		items[id] = gd["items"][id]
	_data["items"] = items
	_data["giftable"] = gd.get("giftable", [])
	var sources: Dictionary = _data.get("sources", {})
	for id: String in gd.get("sources", {}):
		sources[id] = gd["sources"][id]
	_data["sources"] = sources
	var guests: Dictionary = _data.get("guests", {})
	for id: String in gd.get("guests", {}):
		var base: Dictionary = guests.get(id, {})
		base.merge(gd["guests"][id], true)
		guests[id] = base
	_data["guests"] = guests
	var candidates: Dictionary = _data.get("candidates", {})
	for id: String in gd.get("candidates", {}):
		if not candidates.has(id):
			candidates[id] = {}
		candidates[id].merge(gd["candidates"][id], true)
	_data["candidates"] = candidates
	for key: String in ["requests", "rumours", "rumour_wrap", "stories", "satchel_gifts"]:
		if gd.has(key):
			_data[key] = gd[key]
	var furniture: Dictionary = _data.get("furniture", {})
	for sid: String in gd.get("stories", {}):
		var k: Dictionary = gd["stories"][sid].get("keepsake", {})
		if k.has("furniture"):
			furniture[k["furniture"]] = {"slot": k.get("slot", "wall"),
				"name": k.get("name", k["furniture"]), "trait": k.get("trait", ""), "cost": 0,
				"keepsake": true}
	_data["furniture"] = furniture

static func giftable(item: String) -> bool:
	return item in data().get("giftable", [])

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

## Display name for anything that can be carried: ordinary items, furniture, or a Shore find.
static func item_name(id: String) -> String:
	var d := data()
	if d.get("items", {}).has(id):
		return String(d["items"][id])
	if d.get("finds", {}).has(id):
		return String(d["finds"][id].get("name", id.replace("_", " ")))
	if d.get("furniture", {}).has(id):
		return String(d["furniture"][id].get("name", id.replace("_", " ")))
	return id.replace("_", " ").capitalize()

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
