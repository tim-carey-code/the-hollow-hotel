class_name Word
## Rumours that get out once the thing they describe has happened (6d section 5).
## Truth is never stored: it is derived from the save so that older saves catch up.

static func rumours() -> Array:
	return Content.data().get("rumours", [])

static func line_of(s: GameState, r: Dictionary) -> String:
	var by_choice: Dictionary = r.get("by_choice", {})
	if not by_choice.is_empty():
		var hid := String(r.get("id", ""))
		var choice := String(s.hauntings.get(hid, {}).get("choice", ""))
		if choice != "" and by_choice.has(choice):
			return String(by_choice[choice])
		if r.has("line"):
			return String(r["line"])
		for k: String in by_choice:
			return String(by_choice[k])
	return String(r.get("line", ""))

static func heard(s: GameState, id: String) -> bool:
	return bool(s.flags.get("heard_" + id, false))

static func all_true(s: GameState) -> Array:
	var out: Array = []
	for r: Dictionary in rumours():
		if Cond.check(s, r.get("when", {})):
			out.append(r)
	return out

## The first true rumour Nell has not told the player yet.
static func next(s: GameState) -> Dictionary:
	for r: Dictionary in all_true(s):
		if not heard(s, String(r.get("id", ""))):
			return r
	return {}

static func unlocked(s: GameState, guest_id: String) -> bool:
	for r: Dictionary in all_true(s):
		if (r.get("unlocks", []) as Array).has(guest_id):
			return true
	return false

## Nell tells one rumour a day, before her usual shipping news. Empty if she has none new.
static func tell(s: GameState) -> String:
	if int(s.flags.get("word_told_day", 0)) == s.day:
		return ""
	var r := next(s)
	if r.is_empty():
		return ""
	var id := String(r.get("id", ""))
	s.flags["heard_" + id] = true
	s.flags["word_told_day"] = s.day
	s.flags["word_last"] = id
	var wraps: Array = Content.data().get("rumour_wrap", {}).get("nell", [])
	if wraps.is_empty():
		return line_of(s, r)
	var count := 0
	for k: String in s.flags:
		if k.begins_with("heard_"):
			count += 1
	var tmpl := String(wraps[maxi(0, count - 1) % wraps.size()])
	return tmpl % line_of(s, r)

## What the harbour board shows: the one Nell will tell next, or the last one told.
static func board_line(s: GameState) -> String:
	var r := next(s)
	if r.is_empty():
		var last_id := String(s.flags.get("word_last", ""))
		var all := rumours()
		for cand: Dictionary in all:
			if String(cand.get("id", "")) == last_id and not heard(s, last_id):
				last_id = ""
		if last_id != "":
			for cand: Dictionary in all:
				if String(cand.get("id", "")) == last_id:
					r = cand
					break
		if r.is_empty():
			for cand: Dictionary in all:
				if heard(s, String(cand.get("id", ""))):
					r = cand   # last on the list that has been told
	if r.is_empty():
		return ""
	var tmpl := String(Content.data().get("rumour_wrap", {}).get("board", "%s"))
	return tmpl % line_of(s, r)
