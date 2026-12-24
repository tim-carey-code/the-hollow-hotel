class_name Cond
## Small predicate evaluator over GameState, shared by candidates, hauntings, wings and staff.
## Forms: {"always":true} {"flag":x} {"clue":x} {"relic":x} {"memory":"resolved"} {"day_gte":n}
## {"wing":id} {"haunting":id,"at_least":stage} {"rel":id,"hint":true} {"rel":id,"ending":"dating"}
## {"star_gte":n} {"all":[...]} {"any":[...]} {"not":cond}

static func check(s: GameState, c: Variant) -> bool:
	if not c is Dictionary or (c as Dictionary).is_empty():
		return true
	var d: Dictionary = c
	if d.has("all"):
		for x: Variant in d["all"]:
			if not check(s, x):
				return false
		return true
	if d.has("any"):
		for x: Variant in d["any"]:
			if check(s, x):
				return true
		return false
	if d.has("not"):
		return not check(s, d["not"])
	if d.has("always"):
		return true
	if d.has("flag"):
		return bool(s.flags.get(d["flag"], false))
	if d.has("clue"):
		return s.clues.has(d["clue"])
	if d.has("relic"):
		return s.relics.has(d["relic"])
	if d.has("memory"):
		return s.memory_stage == d["memory"]
	if d.has("day_gte"):
		return s.day >= int(d["day_gte"])
	if d.has("wing"):
		return Wings.restored(s, d["wing"])
	if d.has("haunting"):
		return Haunting.at_least(s, d["haunting"], d.get("at_least", "resolved"))
	if d.has("story"):
		return GuestStory.finished(s, d["story"])
	if d.has("bottle"):
		return s.shore.get("bottles_read", []).has(d["bottle"])
	if d.has("rel"):
		var r: Dictionary = Rel.v(s, d["rel"])
		if d.has("hint"):
			return bool(r["hint_given"]) == bool(d["hint"])
		if d.has("ending"):
			return r["ending"] == d["ending"]
		return bool(r["introduced"])
	if d.has("step"):
		return Rel.v(s, d["step"]["rel"])["steps"].has(d["step"]["id"])
	if d.has("room_open"):
		return s.rooms.has(d["room_open"]) and s.rooms[d["room_open"]]["condition"] != "locked"
	if d.has("piano_ready"):
		return Wings.piano_ready(s)
	if d.has("star_gte"):
		return Wings.stars(s) >= int(d["star_gte"])
	return false
