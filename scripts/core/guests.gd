class_name Guests
## Who arrives on a given day (6d section 4). Pure: the answer depends only on the save,
## so reloading cannot change it and "Expected tomorrow" uses the same rule.

static func _cooled(s: GameState, gid: String, day: int) -> bool:
	var last := int(s.guest_log.get(gid, 0))
	return last <= 0 or day - last >= 3

## A rumour guest only steps off the boat once their sheet and portrait are drawn.
static func has_art(gid: String) -> bool:
	for prefix: String in ["char_", "portrait_"]:
		if not ResourceLoader.exists("res://assets/art/%s%s.png" % [prefix, gid]):
			return false
	return true

static func _eligible(s: GameState, gid: String, day: int, avoid: String) -> bool:
	if gid == avoid or gid == "":
		return false
	if not Content.data().get("guests", {}).has(gid) and not Rel.ids().has(gid):
		return false
	if not _cooled(s, gid, day):
		return false
	return true

static func _fixed(s: GameState, day: int, avoid: String) -> String:
	var r: Dictionary = Content.data().get("reservations", {})
	var gid := String(r.get(str(day), ""))
	return gid if _eligible(s, gid, day, avoid) else ""

static func _candidate(s: GameState, day: int, avoid: String) -> String:
	var best := ""
	var best_due := 1 << 30
	for id: String in Rel.ids():
		if id == avoid:
			continue
		var r: Dictionary = s.relationships.get(id, {})
		if r.is_empty() or not bool(r.get("introduced", false)):
			continue
		if String(r.get("presence", "stay")) != "stay":
			continue
		var due := int(r.get("next_visit", 0))
		if due > 0 and due <= day and _eligible(s, id, day, avoid) and due < best_due:
			best_due = due
			best = id
	return best

static func _story_due(s: GameState, id: String, day: int) -> bool:
	var d: Dictionary = Content.data().get("stories", {}).get(id, {})
	if d.is_empty():
		return false
	var visits: Array = d.get("visits", [])
	var st: Dictionary = s.guest_stories.get(id, {})
	var done := int(st.get("visit", 0))
	if done >= visits.size():
		return false
	var first := int(d.get("first_day", 1))
	if done == 0:
		var retry := int(st.get("next_visit", 0))
		return day >= first and (retry <= 0 or day >= retry)
	var next_day := int(st.get("next_visit", 0))
	return next_day > 0 and day >= next_day

static func _story(s: GameState, day: int, avoid: String) -> String:
	if not Ferry.boat_runs(day):
		return ""
	for id: String in Content.data().get("stories", {}):
		if _story_due(s, id, day) and _eligible(s, id, day, avoid):
			return id
	return ""

static func _rumour(s: GameState, day: int, avoid: String) -> String:
	for id: String in Content.data().get("guests", {}):
		var g: Dictionary = Content.data()["guests"][id]
		if String(g.get("from", "")) != "rumour":
			continue
		if s.guest_log.has(id):
			continue
		if not Word.unlocked(s, id):
			continue
		if not has_art(id):
			continue
		if _eligible(s, id, day, avoid):
			return id
	return ""

## Away longest: the guest whose last stay was furthest back. Ties follow content order.
static func _away(s: GameState, day: int, avoid: String) -> String:
	var best := ""
	var best_last := 1 << 30
	var ids: Array = []
	for id: String in Content.data().get("guests", {}):
		var g: Dictionary = Content.data()["guests"][id]
		var from := String(g.get("from", ""))
		if from == "start":
			if GuestStory.active(s, id):
				continue         # Harold waits for his story day; not the ordinary away pool
			ids.append(id)
		elif from == "story":
			var d: Dictionary = Content.data().get("stories", {}).get(id, {})
			if not d.is_empty() and not d.has("afterwards") and GuestStory.finished(s, id):
				ids.append(id)          # Ivy and Harold join the pool; Theo (afterwards) never does
		elif from == "rumour":
			if s.guest_log.has(id):
				ids.append(id)
	for id: String in ids:
		if not _eligible(s, id, day, avoid):
			continue
		var last := int(s.guest_log.get(id, 0))
		if last < best_last:
			best_last = last
			best = id
	return best

## Slot 1 uses the whole order. Slot 2 (Room 107 open) uses the order from step 3 and then
## falls back to away-longest like slot 1: once the west wing is open, returning regulars
## can fill the second room on an ordinary day.
static func for_day(s: GameState, day: int, slot: int = 1, avoid: String = "") -> String:
	var gid := ""
	if slot <= 1:
		gid = _fixed(s, day, avoid)
		if gid == "":
			gid = _candidate(s, day, avoid)
		if gid != "":
			return gid
	gid = _story(s, day, avoid)
	if gid != "":
		return gid
	gid = _rumour(s, day, avoid)
	if gid != "":
		return gid
	return _away(s, day, avoid)
