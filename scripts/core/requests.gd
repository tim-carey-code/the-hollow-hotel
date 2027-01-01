class_name Requests
extends RefCounted
## Phase 6d requests: definitions in data/guests.json, entries on each stay as
## {id, state}. Section 3 of docs/PHASE6D_PLAN.md.
##
## Each stay carries one set from the guest's stays list. The six kinds share
## one state machine, cap, timing, reward, hand-over and migration path.

const SINGLE := false
const OPEN_STATES := ["open", "taken", "ready"]
const STATES := ["waiting", "open", "taken", "ready", "done", "missed", "dropped"]
const KINDS := ["fetch", "find", "wake", "post", "recommend", "meet"]

static func all_defs() -> Dictionary:
	return Content.data().get("requests", {})

static func def(id: String) -> Dictionary:
	return all_defs().get(id, {})

static func entry(stay: Dictionary, id: String) -> Dictionary:
	for e: Dictionary in stay.get("requests", []):
		if e.get("id", "") == id:
			return e
	return {}

static func first_open(stay: Dictionary) -> Dictionary:
	for e: Dictionary in stay.get("requests", []):
		if e.get("state", "") in OPEN_STATES:
			return e
	return {}

static func is_open(stay: Dictionary, id: String) -> bool:
	return entry(stay, id).get("state", "") in OPEN_STATES

static func is_done(stay: Dictionary, id: String) -> bool:
	return entry(stay, id).get("state", "") == "done"

static func has_open(s: GameState) -> bool:
	for sid: String in s.stays:
		var stay: Dictionary = s.stays[sid]
		if not _stays_live(stay):
			continue
		for e: Dictionary in stay.get("requests", []):
			if e.get("state", "") in OPEN_STATES:
				return true
	return false

static func wants_fetch(s: GameState, item: String) -> bool:
	for sid: String in s.stays:
		var stay: Dictionary = s.stays[sid]
		if not _stays_live(stay):
			continue
		for e: Dictionary in stay.get("requests", []):
			if e.get("state", "") != "open":
				continue
			var d := def(e["id"])
			if d.get("kind", "") == "fetch" and d.get("item", "") == item:
				return true
	return false

static func has_done(stay: Dictionary) -> bool:
	for e: Dictionary in stay.get("requests", []):
		if e.get("state", "") == "done":
			return true
	return false

static func is_story_key(id: String) -> bool:
	for sid: String in Content.data().get("stories", {}):
		for visit: Dictionary in Content.data()["stories"][sid].get("visits", []):
			if visit.get("key", "") == id:
				return true
	return false

static func stays_for(gid: String) -> Array:
	var g := Content.guest(gid)
	var sets: Variant = g.get("stays", [])
	if sets is Array:
		return sets
	var cand: Dictionary = Content.data().get("candidates", {})
	var c: Dictionary = cand.get(gid, {})
	sets = c.get("stays", [])
	return sets if sets is Array else []

static func item_cost(item: String) -> int:
	for src: Dictionary in Content.data().get("sources", {}).get(item, []):
		if src.has("cost"):
			return int(src["cost"])
	return 0

static func reward_for(id: String) -> int:
	var d := def(id)
	var base := Balance.STORY_REQUEST_REWARD if is_story_key(id) else Balance.REQUEST_REWARD
	if d.get("kind", "") == "fetch":
		base += item_cost(d.get("item", ""))
	return base

static func due_minute(_stay: Dictionary, d: Dictionary) -> int:
	if d.get("at", "checkin") == "checkin":
		return Balance.DAY_START
	return Clock._parse_time(d["at"])

static func _to_minute(d: Dictionary) -> int:
	return Clock._parse_time(d.get("to", "21:00"))

static func _item_name(item: String) -> String:
	var data := Content.data()
	if data.get("items", {}).has(item):
		return String(data["items"][item])
	if data.get("finds", {}).has(item):
		return Shore.find_name(item)
	return item.replace("_", " ").capitalize()

static func _guest_name(gid: String) -> String:
	return Content.guest(gid).get("name", gid)

# ---------- check-in ----------

## Plan the request ids for a new stay and create their waiting entries.
static func prepare(s: GameState, stay: Dictionary) -> Array[String]:
	var ids := _plan_ids(s, stay["guest"], String(stay.get("room", "")), int(stay.get("checkin_day", s.day)))
	var list: Array = []
	for id: String in ids:
		if not def(id).is_empty():
			list.append({"id": id, "state": "waiting"})
	stay["requests"] = list
	return ids

static func _plan_ids(s: GameState, gid: String, room_id: String = "", day: int = -1) -> Array[String]:
	if day < 0:
		day = s.day
	if GuestStory.story_stay(s, gid, day):
		var ids := GuestStory.requests_for(s, gid, room_id)
		var story_ids := _set_ids(s, ids)
		if SINGLE and story_ids.size() > 1:
			story_ids = story_ids.slice(0, 1)
		return story_ids
	var sets: Array = stays_for(gid)
	if sets.is_empty():
		return []
	var chosen: Array[String] = []
	var start := _visit_index(s, gid) % sets.size()
	for offset: int in sets.size():
		var setv: Variant = sets[(start + offset) % sets.size()]
		if not setv is Array:
			continue
		chosen = _set_ids(s, setv)
		if not chosen.is_empty():
			break
	if SINGLE and chosen.size() > 1:
		chosen = chosen.slice(0, 1)
	return chosen

## Ordinary guests work through their stays list, one set per settled visit.
static func _visit_index(s: GameState, gid: String) -> int:
	var n := 0
	for sid: String in s.stays:
		var stay: Dictionary = s.stays[sid]
		if stay.get("guest", "") != gid or stay.get("status", "") != "settled":
			continue
		if bool(stay.get("story", false)):
			continue         # marked at checkout; story visits never advance the rotation
		if GuestStory.story_stay(s, gid, int(stay.get("checkin_day", 0))):
			continue         # legacy saves: a story stay with no marker, while its story is unfinished
		n += 1
	return n

static func plan_for(s: GameState, gid: String, room_id: String = "") -> Array[String]:
	return _plan_ids(s, gid, room_id)

static func _set_ids(s: GameState, setv: Array) -> Array[String]:
	var out: Array[String] = []
	for entryv: Variant in setv:
		if entryv is String:
			if _askable(s, entryv):
				out.append(entryv)
		elif entryv is Array:
			for alt: Variant in entryv:
				if alt is String and _askable(s, alt):
					out.append(alt)
					break
	return out

static func _askable(s: GameState, id: String) -> bool:
	var d := def(id)
	if d.is_empty():
		return false
	if d.has("when") and not Cond.check(s, d["when"]):
		return false
	if bool(d.get("needs_boat", false)) and not Ferry.boat_runs(s.day):
		return false
	if d.get("kind", "") == "post" and not Ferry.boat_runs(s.day):
		return false
	var service: String = d.get("service", "")
	if service != "" and int(s.flags.get(service + "_service_day", 0)) == s.day:
		return false
	if Calendar.festival(s.day) == "long_night" and _outdoors(s, d):
		return false
	if d.get("kind", "") in ["recommend", "meet"] and s.minute >= _to_minute(d):
		return false
	return true

static func _outdoors(_s: GameState, d: Dictionary) -> bool:
	## Places the town, the stalls and the Shore are shut on the Long Night.
	var mp: String = String(d.get("map", ""))
	if mp in ["town", "harbour", "stall", "seafront"]:
		return true
	if d.get("kind", "") == "meet" and d.get("service", "") == "" and not d.has("map"):
		return true
	for src: Dictionary in Content.data().get("sources", {}).get(d.get("item", ""), []):
		var where: String = String(src.get("where", "")).to_lower()
		if where.find("cafe") >= 0 or where.find("shop") >= 0 or where.find("stall") >= 0:
			return true
	return false

## Called after a stay is created. Opens what the guest asks at check-in and
## refreshes the rest of the hotel.
static func on_checkin(s: GameState) -> Array[String]:
	return refresh(s, "checkin")

# ---------- refresh ----------

## Open, close and drop requests in order of time. Returns toast lines.
static func refresh(s: GameState, trigger: String = "") -> Array[String]:
	var notes: Array[String] = []
	if Content.data().get("requests", {}).is_empty():
		return notes
	# 1. Windows that have closed: open/taken/ready become missed.
	for sid: String in s.stays:
		var stay: Dictionary = s.stays[sid]
		if not stay.get("status", "") in ["active", "pending_checkout"]:
			continue
		for e: Dictionary in stay.get("requests", []):
			var d := def(e["id"])
			if d.is_empty():
				e["state"] = "dropped"
				continue
			if e.get("state", "") in OPEN_STATES and _missed_now(s, stay, d):
				e["state"] = "missed"
				if d.get("kind", "") == "wake":
					var note := missed_toast(String(stay["guest"]), d)
					if note != "":
						notes.append(note)
	# 2. Waiting requests whose window closed before they were asked.
	for sid: String in s.stays:
		var stay: Dictionary = s.stays[sid]
		if not stay.get("status", "") in ["active", "pending_checkout"]:
			continue
		for e: Dictionary in stay.get("requests", []):
			if e.get("state", "") != "waiting":
				continue
			var d := def(e["id"])
			if d.is_empty() or _closed_before_ask(s, stay, d):
				e["state"] = "dropped"
	# 3. Open what is due, respecting the hotel-wide cap.
	for sid: String in s.stays:
		var stay: Dictionary = s.stays[sid]
		if not stay.get("status", "") in ["active", "pending_checkout"]:
			continue
		for e: Dictionary in stay.get("requests", []):
			if e.get("state", "") != "waiting":
				continue
			var d := def(e["id"])
			if d.is_empty():
				continue
			if not _due_now(s, stay, d, trigger):
				continue
			if not _may_open(s, e["id"], d):
				continue
			e["state"] = "open"
			notes.append(_open_line(s, stay, d))
	# 4. At night, unasked post/recommend/meet are dropped (normal nights).
	if s.minute >= Balance.NIGHT_START and not (trigger == "checkin" and s.minute >= Balance.NIGHT_START):
		for sid: String in s.stays:
			var stay: Dictionary = s.stays[sid]
			for e: Dictionary in stay.get("requests", []):
				if e.get("state", "") == "waiting":
					var d := def(e["id"])
					if d.get("kind", "") in ["post", "recommend", "meet"] and s.minute >= Balance.NIGHT_START:
						e["state"] = "dropped"
	return notes

static func _due_now(s: GameState, stay: Dictionary, d: Dictionary, trigger: String) -> bool:
	var cd: int = int(stay.get("checkin_day", s.day))
	var kind: String = d.get("kind", "")
	if s.day > cd:
		# Held overnight: next morning fetch, find and wake open at 07:00.
		return kind in ["fetch", "find", "wake"] and s.minute >= Balance.DAY_START
	if s.minute < due_minute(stay, d):
		return false
	if s.minute >= Balance.NIGHT_START:
		# Nothing new from 21:00 to 07:00 unless the guest just checked in late.
		return trigger == "checkin" and s.minute >= Balance.NIGHT_START and s.day == cd
	return true

static func _may_open(s: GameState, id: String, d: Dictionary) -> bool:
	if not _askable(s, id):
		return false
	if d.get("kind", "") == "wake" or is_story_key(id):
		return true
	return _open_count(s) < Balance.REQUEST_OPEN_CAP

static func _open_count(s: GameState) -> int:
	var n := 0
	for sid: String in s.stays:
		var stay: Dictionary = s.stays[sid]
		for e: Dictionary in stay.get("requests", []):
			if e.get("state", "") in OPEN_STATES:
				var d := def(e["id"])
				if not d.is_empty() and d.get("kind", "") != "wake" and not is_story_key(e["id"]):
					n += 1
	return n

static func _missed_now(s: GameState, stay: Dictionary, d: Dictionary) -> bool:
	var kind: String = d.get("kind", "")
	var cd: int = int(stay.get("checkin_day", s.day))
	var out: int = int(stay.get("checkout_day", cd + 1))
	match kind:
		"wake":
			return s.day > cd and s.minute >= Balance.WAKE_END
		"post":
			if s.day > out:
				return true
			return s.day > cd and s.minute >= Balance.BOAT_LEAVES
		"recommend", "meet":
			if s.day > cd:
				return true
			return s.minute >= _to_minute(d)
		"fetch", "find":
			if s.day > out:
				return true
			return s.day == out and s.minute >= Balance.GUEST_LEAVES
	return false

static func _closed_before_ask(s: GameState, stay: Dictionary, d: Dictionary) -> bool:
	var kind: String = d.get("kind", "")
	var cd: int = int(stay.get("checkin_day", s.day))
	var out: int = int(stay.get("checkout_day", cd + 1))
	match kind:
		"wake":
			return s.day > cd and s.minute >= Balance.WAKE_END
		"post":
			if s.day > out:
				return true
			if s.day > cd and s.minute >= Balance.BOAT_LEAVES:
				return true
			# Unasked at 21:00 is dropped by step 4 of refresh.
			return false
		"recommend", "meet":
			if s.day > cd:
				return true
			return s.minute >= _to_minute(d)
		"fetch", "find":
			if s.day > out:
				return true
			return s.day == out and s.minute >= Balance.GUEST_LEAVES
	return false

static func _open_line(s: GameState, stay: Dictionary, d: Dictionary) -> String:
	var nm := _guest_name(stay["guest"])
	var kind: String = d.get("kind", "")
	if kind == "fetch":
		return "%s asks for %s." % [nm, _item_name(d.get("item", ""))]
	if kind == "find":
		return "%s has lost %s." % [nm, d.get("what", "something")]
	if kind == "wake":
		return "%s asks for a morning knock." % nm
	if kind == "post":
		return "%s has a letter to post." % nm
	return "%s would like a word." % nm

## Where to find or deliver a request, for the board and room conversation.
static func where_for(s: GameState, stay: Dictionary, d: Dictionary) -> String:
	var kind: String = d.get("kind", "")
	var room: String = String(stay.get("room", "")).replace("_", " ").capitalize()
	var guest: String = _guest_name(stay.get("guest", ""))
	match kind:
		"fetch":
			var item: String = d.get("item", "")
			for src: Dictionary in Content.data().get("sources", {}).get(item, []):
				if src.has("when") and not Cond.check(s, src["when"]):
					continue
				var w: String = String(src.get("where", ""))
				return "%s → %s (%s)" % [w, room, guest]
			return _item_name(item)
		"find":
			return "%s → %s (%s)" % [String(d.get("where", "Somewhere in the hotel")), room, guest]
		"wake":
			return "%s's door (Room %s), 07:00–09:00" % [guest, String(room).replace("Room ", "")]
		"post":
			return "Collect from %s (%s), post in the harbour mailbag while the boat is in (13:00–09:00), then tell %s" % [guest, room, guest]
		"recommend":
			return "Talk to %s in %s" % [guest, room]
		"meet":
			return String(d.get("where", "See the guest"))
	return String(d.get("where", ""))

static func state_label(e: Dictionary, d: Dictionary) -> String:
	var st: String = e.get("state", "")
	match st:
		"waiting":
			return "Not yet asked"
		"open":
			if d.get("kind", "") == "find" and bool(d.get("look", false)):
				return "Go and look"
			return "Open"
		"taken":
			return "In hand — take it to the guest"
		"ready":
			return "Done — tell the guest"
		"done":
			return "Done"
		"missed", "dropped":
			return "Missed"
	return st

static func _when_for(stay: Dictionary, d: Dictionary) -> String:
	var kind: String = d.get("kind", "")
	match kind:
		"wake":
			return "Tomorrow 07:00–09:00"
		"recommend":
			var cd := int(stay.get("checkin_day", 0))
			return "Day %d, %s–%s" % [cd, String(d.get("from", "16:00")), String(d.get("to", "21:00"))]
		"meet":
			var cd2 := int(stay.get("checkin_day", 0))
			return "Day %d, %s–%s" % [cd2, String(d.get("from", "17:00")), String(d.get("to", "21:00"))]
		"post":
			return "Today; the boat leaves at 09:00"
		"fetch", "find":
			var out := int(stay.get("checkout_day", 0))
			return "By checkout, day %d, %s" % [out, _clock_text(Balance.GUEST_LEAVES)]
	return ""

## Full board text: who, what, where, window and state for every live open request.
static func board_text(s: GameState) -> String:
	var blocks: Array[String] = []
	for sid: String in s.stays:
		var stay: Dictionary = s.stays[sid]
		if not _stays_live(stay):
			continue
		for e: Dictionary in stay.get("requests", []):
			if e.get("state", "") not in OPEN_STATES:
				continue
			var d := def(e["id"])
			if d.is_empty():
				continue
			var guest: String = _guest_name(stay["guest"])
			var room: String = String(stay.get("room", "")).replace("_", " ").capitalize()
			var what: String = String(d.get("what", ""))
			if what == "":
				what = String(d.get("ask", ""))
			blocks.append("%s · %s\n%s\nWhere: %s\nWhen: %s\n%s" % [
				guest, room, what, where_for(s, stay, d), _when_for(stay, d), state_label(e, d)])
	if blocks.is_empty():
		return "The request board is empty. Guests pin up what they need; it stays here until they have it."
	return "\n\n".join(blocks)

static func notified_text() -> String:
	return "The request board, in the lobby. Pinned notes hang from two brass hooks."

static func open_count(s: GameState) -> int:
	var n := 0
	for sid: String in s.stays:
		var stay: Dictionary = s.stays[sid]
		if not _stays_live(stay):
			continue
		for e: Dictionary in stay.get("requests", []):
			if e.get("state", "") in OPEN_STATES:
				n += 1
	return n

static func _deadline_rank(s: GameState, stay: Dictionary, d: Dictionary) -> int:
	var cd := int(stay.get("checkin_day", s.day))
	var out := int(stay.get("checkout_day", cd))
	match String(d.get("kind", "")):
		"fetch":
			return out * 1440 + Balance.GUEST_LEAVES
		"find":
			return out * 1440 + Balance.GUEST_LEAVES
		"wake":
			return (cd + 1) * 1440 + Balance.WAKE_END
		"post":
			return (cd + 1) * 1440 + Balance.BOAT_LEAVES
		"recommend":
			return cd * 1440 + _to_minute(d)
		"meet":
			return cd * 1440 + _to_minute(d)
	return out * 1440 + Balance.GUEST_LEAVES

static func _deadline_text(s: GameState, stay: Dictionary, d: Dictionary) -> String:
	var cd := int(stay.get("checkin_day", s.day))
	match String(d.get("kind", "")):
		"wake":
			return "by %s, day %d" % [_clock_text(Balance.WAKE_END), cd + 1]
		"post":
			return "boat leaves %s" % _clock_text(Balance.BOAT_LEAVES)
		"recommend", "meet":
			return "%s–%s" % [String(d.get("from", "16:00")), String(d.get("to", "21:00"))]
		"find":
			return "by checkout, day %d, %s" % [int(stay.get("checkout_day", cd)), _clock_text(Balance.GUEST_LEAVES)]
	return "by checkout, day %d, %s" % [int(stay.get("checkout_day", cd)), _clock_text(Balance.GUEST_LEAVES)]

static func _board_where(s: GameState, stay: Dictionary, e: Dictionary, d: Dictionary) -> String:
	if e.get("state", "") == "ready":
		return "Tell them"
	match String(d.get("kind", "")):
		"wake":
			return "Knock at their door"
		"post":
			return "Their room, then the harbour mailbag"
		"recommend":
			return "Talk to them"
		"meet":
			return String(d.get("where", ""))
		"find":
			return String(d.get("where", ""))
		"fetch":
			var item := String(d.get("item", ""))
			for src: Dictionary in Content.data().get("sources", {}).get(item, []):
				if src.has("when") and not Cond.check(s, src["when"]):
					continue
				return String(src.get("where", _item_name(item)))
			return _item_name(item)
	return ""

## Rows for the HUD board and the ledger, ordered: already holding it, then
## nearest deadline, then oldest request.
static func board_rows(s: GameState) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var ord := 0
	for sid: String in s.stays:
		var stay: Dictionary = s.stays[sid]
		if not _stays_live(stay):
			continue
		for e: Dictionary in stay.get("requests", []):
			ord += 1
			if e.get("state", "") not in OPEN_STATES:
				continue
			var d := def(e["id"])
			if d.is_empty():
				continue
			var item := String(d.get("item", ""))
			var holding: bool = String(e.get("state", "")) == "ready" or (item != "" and s.carrying == item)
			var gid := String(stay.get("guest", ""))
			var what := String(d.get("what", ""))
			if what == "":
				match String(d.get("kind", "")):
					"fetch":
						what = "Wants %s" % _item_name(item)
					"wake":
						what = "Wake-up call"
					"post":
						what = "A letter to post"
					"recommend":
						what = "Asks your advice"
					"find":
						what = "Looking for %s" % _item_name(item)
					_:
						what = String(d.get("ask", ""))
			rows.append({
				"sid": sid, "id": e["id"], "guest": _guest_name(gid), "gid": gid,
				"room": String(stay.get("room", "")).replace("_", " ").capitalize(),
				"what": what, "where": _board_where(s, stay, e, d),
				"deadline": _deadline_text(s, stay, d),
				"kind": String(d.get("kind", "")), "state": String(e.get("state", "")),
				"item": item,
				"rank": 0 if holding else 1,
				"due": _deadline_rank(s, stay, d), "order": ord,
			})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["rank"] != b["rank"]:
			return a["rank"] < b["rank"]
		if a["due"] != b["due"]:
			return a["due"] < b["due"]
		return a["order"] < b["order"])
	return rows

static func _clock_text(total: int) -> String:
	var m := posmod(total, 1440)
	return "%02d:%02d" % [int(m / 60), m % 60]

## Objective for something held in hand: the guest who asked for it, or a
## letter that needs posting. Empty when nobody wants what is carried.
static func carrying_line(s: GameState, carried: String) -> String:
	if carried == "":
		return ""
	for sid: String in s.stays:
		var stay: Dictionary = s.stays[sid]
		if not _stays_live(stay):
			continue
		var guest := _guest_name(stay["guest"])
		var room := String(stay.get("room", "")).replace("_", " ").capitalize()
		for e: Dictionary in stay.get("requests", []):
			if e.get("state", "") not in OPEN_STATES:
				continue
			var d := def(e["id"])
			if d.is_empty():
				continue
			var kind := String(d.get("kind", ""))
			var item := String(d.get("item", ""))
			if item != "" and item == carried:
				return "Bring %s to %s in %s." % [_item_name(carried), guest, room]
			if kind == "post" and carried == "letter" and e.get("state", "") != "ready":
				return "Post %s's letter in the harbour mailbag, then tell them in %s." % [guest, room]
	return ""

## A morning knock that is due today comes before everything except nothing.
static func pending_wake_line(s: GameState) -> String:
	if s.minute >= Balance.WAKE_END:
		return ""
	for sid: String in s.stays:
		var stay: Dictionary = s.stays[sid]
		if not _stays_live(stay):
			continue
		var cd := int(stay.get("checkin_day", s.day))
		if s.day <= cd:
			continue
		for e: Dictionary in stay.get("requests", []):
			if e.get("state", "") != "open":
				continue
			var d := def(e["id"])
			if d.get("kind", "") == "wake":
				return "Knock at %s's door in %s: their wake-up call is due before %s." % [
					_guest_name(stay["guest"]),
					String(stay.get("room", "")).replace("_", " ").capitalize(),
					_clock_text(Balance.WAKE_END)]
	return ""

static func _row_line(r: Dictionary) -> String:
	var guest := String(r["guest"])
	var room := String(r["room"])
	var kind := String(r["kind"])
	var state := String(r["state"])
	var item := String(r["item"])
	if state == "ready":
		match kind:
			"fetch", "find":
				return "Tell %s in %s: %s is ready." % [guest, room, _item_name(item)]
			"post":
				return "Tell %s in %s the letter is posted." % [guest, room]
			"recommend":
				return "Tell %s in %s your answer." % [guest, room]
			"meet":
				return "Tell %s in %s that you came to meet them." % [guest, room]
		return "Tell %s in %s the request is done." % [guest, room]
	if state == "taken":
		if kind == "post":
			return "Post %s's letter in the harbour mailbag, then tell them in %s." % [guest, room]
		if item != "":
			return "Bring %s to %s in %s." % [_item_name(item), guest, room]
	match kind:
		"fetch":
			if item != "":
				return "%s in %s would like %s. You'll find it at %s." % [guest, room, _item_name(item), String(r["where"]).to_lower()]
			return "%s in %s asks: %s (%s)." % [guest, room, r["what"], r["where"]]
		"find":
			return "%s in %s is looking for %s. Look: %s." % [guest, room, _item_name(item) if item != "" else String(r["what"]), r["where"]]
		"wake":
			return "%s in %s asked for a morning knock before %s." % [guest, room, _clock_text(Balance.WAKE_END)]
		"post":
			return "%s in %s has a letter to post. Take it to the harbour mailbag, then tell them." % [guest, room]
		"recommend":
			return "%s in %s asks where to eat in town. Answer at the desk." % [guest, room]
		"meet":
			return "%s in %s wants to meet you at %s (%s)." % [guest, room, r["where"], r["deadline"]]
	return "%s in %s: %s — %s." % [guest, room, r["what"], r["where"]]

## The soonest ordinary request, for when the main story has nothing to say.
static func any_line(s: GameState) -> String:
	var rows := board_rows(s)
	if rows.is_empty():
		return ""
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["due"] != b["due"]:
			return int(a["due"]) < int(b["due"])
		return int(a["order"]) < int(b["order"]))
	return _row_line(rows[0])

## A request with fewer than two hours left outranks the main story.
static func urgent_line(s: GameState) -> String:
	var rows := board_rows(s)
	var now := s.day * 1440 + s.minute
	var best: Dictionary = {}
	for r: Dictionary in rows:
		var left := int(r["due"]) - now
		if left < 0 or left >= 120:
			continue
		if best.is_empty() or int(r["due"]) < int(best["due"]):
			best = r
	if best.is_empty():
		return ""
	return "Hurry — " + _row_line(best)

static func ledger_text(s: GameState) -> String:
	var rows := board_rows(s)
	var lines: Array[String] = ["", "REQUESTS"]
	if rows.is_empty():
		lines.append("  Nothing on the board.")
	else:
		for r: Dictionary in rows:
			lines.append("  %s, %s — %s" % [r["guest"], r["room"], r["what"]])
			lines.append("    %s (%s)" % [r["where"], r["deadline"]])
	var visits: Array[String] = []
	for id: String in Rel.ids():
		var r: Dictionary = s.relationships.get(id, {})
		if r.is_empty() or not bool(r.get("introduced", false)):
			continue
		if String(r.get("presence", "")) == "stay" and int(r.get("next_visit", 0)) > s.day:
			visits.append("%s — day %d" % [String(Rel.def(id).get("name", id)), int(r["next_visit"])])
	if not visits.is_empty():
		lines.append("  Booked visits:")
		for b: String in visits:
			lines.append("  • " + b)
	return "\n".join(lines)

# ---------- transitions ----------

## Hand a fetched or found item to the guest. The caller removes it from the
## hand or satchel; payment is recorded here exactly once.
static func deliver(s: GameState, stay: Dictionary, item: String) -> Dictionary:
	for e: Dictionary in stay.get("requests", []):
		var d := def(e["id"])
		var kind: String = d.get("kind", "")
		if not kind in ["fetch", "find"] or d.get("item", "") != item:
			continue
		if e.get("state", "") not in ["open", "taken"]:
			continue
		if kind == "find" and bool(d.get("look", false)):
			continue
		return _pay(s, e, d)
	return {"ok": false, "msg": "That isn't what they asked for."}

## Hand over a fetched or found item from the satchel. The caller refreshes
## the hotel after this.
static func deliver_from_satchel(s: GameState, stay: Dictionary) -> Dictionary:
	for e: Dictionary in stay.get("requests", []):
		if e.get("state", "") not in ["open", "taken"]:
			continue
		var d := def(e["id"])
		if d.get("kind", "") not in ["fetch", "find"] or bool(d.get("look", false)):
			continue
		var item: String = d.get("item", "")
		if item == "" or int(s.satchel.get(item, 0)) <= 0:
			continue
		var r := _pay(s, e, d)
		s.satchel[item] = int(s.satchel[item]) - 1
		if int(s.satchel[item]) <= 0:
			s.satchel.erase(item)
		return r
	return {"ok": false, "msg": "You aren't carrying anything they lost."}

static func _pay(s: GameState, e: Dictionary, d: Dictionary) -> Dictionary:
	if e.get("state", "") == "done":
		return {"ok": false, "msg": "That request is already done."}
	e["state"] = "done"
	var pay := reward_for(e["id"])
	s.cash += pay
	if pay > 0:
		s.request_paid.emit(String(d.get("guest", "")), pay)
	return {"ok": true, "paid": pay, "id": e["id"], "thanks": String(d.get("thanks", "")),
		"scene": String(d.get("scene", "")),
		"msg": "Request fulfilled: +%d coins." % pay}

## Find the open/taken request with this id on the stay.
static func _live_entry(stay: Dictionary, id: String) -> Dictionary:
	var e := entry(stay, id)
	if e.is_empty() or not e.get("state", "") in OPEN_STATES:
		return {}
	return e

## Pick up an authored lost item (find without look). The caller puts it in hand.
static func take_lost(s: GameState, stay: Dictionary, id: String) -> Dictionary:
	var e := _live_entry(stay, id)
	var d := def(id)
	if e.is_empty() or d.get("kind", "") != "find" or bool(d.get("look", false)) or d.get("item", "") == "":
		return {"ok": false, "msg": "There is nothing to pick up there."}
	if e.get("state", "") != "open":
		return {"ok": false, "msg": "You have already picked that up."}
	if s.carrying != "":
		return {"ok": false, "msg": "Your hands are full."}
	e["state"] = "taken"
	var item: String = d.get("item", "")
	return {"ok": true, "item": item, "id": id,
		"msg": "You pick up %s." % Content.data().get("items", {}).get(item, item)}

## Look and learn (find with look: true), or look at a named prop. Goes to `ready`.
static func look_at(s: GameState, stay: Dictionary, id: String) -> Dictionary:
	var e := _live_entry(stay, id)
	var d := def(id)
	if e.is_empty() or d.get("kind", "") != "find" or not bool(d.get("look", false)):
		return {"ok": false, "msg": "There is nothing to see there."}
	if e.get("state", "") != "open":
		return {"ok": false, "msg": "You have already had your look."}
	e["state"] = "ready"
	return {"ok": true, "id": id, "look_text": String(d.get("look_text", d.get("thanks", ""))),
		"msg": String(d.get("look_text", ""))}

## Take the letter (post open -> taken). The caller puts "letter" in hand.
static func take_letter(s: GameState, stay: Dictionary, id: String) -> Dictionary:
	var e := _live_entry(stay, id)
	var d := def(id)
	if e.is_empty() or d.get("kind", "") != "post":
		return {"ok": false, "msg": "There is no letter to take."}
	if e.get("state", "") != "open":
		return {"ok": false, "msg": "You already have the letter."}
	if s.carrying != "":
		return {"ok": false, "msg": "Your hands are full."}
	e["state"] = "taken"
	s.carrying = "letter"
	return {"ok": true, "id": id, "msg": "You take %s's letter." % _guest_name(stay["guest"])}

## Put the held letter in the harbour mailbag while the boat is in.
static func post_letter(s: GameState) -> Dictionary:
	if s.carrying != "letter":
		return {"ok": false, "msg": "You have no letter to post."}
	if not Ferry.boat_in(s):
		return {"ok": false, "msg": "The mailbag isn't out. The boat lies at the quay from 13:00 until 09:00."}
	for sid: String in s.stays:
		var stay: Dictionary = s.stays[sid]
		if not stay.get("status", "") in ["active", "pending_checkout"]:
			continue
		for e: Dictionary in stay.get("requests", []):
			if e.get("state", "") == "taken" and def(e["id"]).get("kind", "") == "post":
				e["state"] = "ready"
				s.carrying = ""
				return {"ok": true, "id": e["id"], "stay": sid,
					"msg": "The letter is in the mailbag. Go and tell %s it's gone." % _guest_name(stay["guest"])}
	return {"ok": false, "msg": "That letter isn't ready to post."}

## Tell a guest that a looked-at find or a posted letter is done (ready -> done).
static func tell_done(s: GameState, stay: Dictionary, id: String) -> Dictionary:
	var e := _live_entry(stay, id)
	var d := def(id)
	if e.is_empty() or e.get("state", "") != "ready":
		return {"ok": false, "msg": ""}
	if d.get("kind", "") != "post" and not (d.get("kind", "") == "find" and bool(d.get("look", false))):
		return {"ok": false, "msg": ""}
	return _pay(s, e, d)

## True while a stay's morning knock is still due: a wake request is open and the
## clock has not yet reached the end of the knock window (09:00). A guest waiting
## for the knock is still in their room, so the bill is not settled yet.
static func wake_pending(s: GameState, stay: Dictionary) -> bool:
	if s.minute >= Balance.WAKE_END:
		return false
	for e: Dictionary in stay.get("requests", []):
		if e.get("state", "") in OPEN_STATES and def(e["id"]).get("kind", "") == "wake":
			return true
	return false

## The toast form of a missed wake-up call: the guest's first sentence, so it fits the HUD's
## one-line toast. The whole line is spoken in the room (missed_wake_line).
static func missed_toast(gid: String, d: Dictionary) -> String:
	var line := String(d.get("missed", ""))
	if line == "":
		return ""
	var cut := line.find(". ")
	if cut > 0:
		line = line.substr(0, cut + 1)
	return "%s: \"%s\"" % [_guest_name(gid), line]

## The guest's own line for a wake-up call that went unanswered.
static func missed_wake_line(stay: Dictionary) -> String:
	for e: Dictionary in stay.get("requests", []):
		if e.get("state", "") == "missed":
			var d := def(e["id"])
			if d.get("kind", "") == "wake":
				return String(d.get("missed", ""))
	return ""

## A knock at their room door, 07:00-09:00.
static func knock(s: GameState, stay: Dictionary, id: String) -> Dictionary:
	var e := _live_entry(stay, id)
	var d := def(id)
	if e.is_empty() or d.get("kind", "") != "wake":
		return {"ok": false, "msg": "They didn't ask for a knock."}
	if e.get("state", "") != "open":
		return {"ok": false, "msg": "You have already knocked."}
	if s.minute < Balance.DAY_START or s.minute >= Balance.WAKE_END:
		return {"ok": false, "msg": "A knock is for the morning, between 07:00 and 09:00."}
	return _pay(s, e, d)

## Pick one of the four places. A wrong answer is a hint and the request stays open.
static func recommend(s: GameState, stay: Dictionary, id: String, option: Variant) -> Dictionary:
	var e := _live_entry(stay, id)
	var d := def(id)
	if e.is_empty() or d.get("kind", "") != "recommend":
		return {"ok": false, "right": false, "msg": "They aren't asking for advice."}
	if e.get("state", "") != "open":
		return {"ok": false, "right": false, "msg": "You have already advised them."}
	var opts: Array = d.get("options", [])
	var picked: Dictionary = {}
	if option is int or option is float:
		var idx := int(option)
		if idx >= 0 and idx < opts.size():
			picked = opts[idx]
	elif option is String:
		for o: Dictionary in opts:
			if String(o.get("text", "")) == String(option):
				picked = o
				break
	if picked.is_empty():
		return {"ok": false, "right": false, "msg": "That isn't one of the choices."}
	if bool(picked.get("right", false)):
		var r := _pay(s, e, d)
		r["right"] = true
		r["reply"] = String(picked.get("reply", ""))
		return r
	return {"ok": true, "right": false, "paid": 0, "id": id,
		"reply": String(picked.get("reply", "")), "msg": "Not quite. They tell you why, and you can try again."}

static func _meet_window(s: GameState, stay: Dictionary, d: Dictionary) -> bool:
	var cd := int(stay.get("checkin_day", s.day))
	if s.day != cd:
		return false
	var from := Clock._parse_time(String(d.get("from", "00:00")))
	var to := _to_minute(d)
	return s.minute >= from and s.minute < to

## Keep an appointment (meet without a service). A required cup of tea is spent.
static func meet_now(s: GameState, stay: Dictionary, id: String) -> Dictionary:
	var e := _live_entry(stay, id)
	var d := def(id)
	if e.is_empty() or d.get("kind", "") != "meet":
		return {"ok": false, "msg": "There is no appointment to keep."}
	if e.get("state", "") != "open":
		return {"ok": false, "msg": "You have already kept this appointment."}
	if String(d.get("service", "")) != "":
		return {"ok": false, "msg": "This one is kept by hosting the evening."}
	if not _meet_window(s, stay, d):
		return {"ok": false, "msg": "They are not there at this hour."}
	var need := String(d.get("with", ""))
	if need != "":
		if s.carrying != need:
			return {"ok": false, "msg": "You need to bring %s." % Content.data().get("items", {}).get(need, need)}
		s.carrying = ""
	return _pay(s, e, d)

## A dinner or ballroom evening ran: every open service meet in its window is done.
static func service_ran(s: GameState, service: String) -> Dictionary:
	var paid := 0
	var done: Array[String] = []
	var thanks: Array[String] = []
	for sid: String in s.stays:
		var stay: Dictionary = s.stays[sid]
		if not stay.get("status", "") in ["active", "pending_checkout"]:
			continue
		for e: Dictionary in stay.get("requests", []):
			if e.get("state", "") != "open":
				continue
			var d := def(e["id"])
			if d.get("kind", "") != "meet" or String(d.get("service", "")) != service:
				continue
			if not _meet_window(s, stay, d):
				continue
			var r := _pay(s, e, d)
			if r.get("ok", false):
				paid += int(r.get("paid", 0))
				done.append(String(e["id"]))
				thanks.append(String(r.get("thanks", "")))
	var notes: Array[String] = []
	if not done.is_empty():
		notes.append("Request fulfilled: +%d coins." % paid)
	return {"ok": not done.is_empty(), "paid": paid, "done": done, "thanks": thanks, "notes": notes}

# ---------- request props on the maps ----------

static func _p(id: String, label: String, pos: Array, tex: String, kind: String) -> Dictionary:
	var x: float = float(pos[0])
	var y: float = float(pos[1])
	var rect: Rect2
	var stand: Vector2
	if kind == "actor":
		rect = Rect2(x - 8, y - 22, 16, 24)
		stand = Vector2(x, y + 8)
	else:
		rect = Rect2(x - 8, y - 16, 16, 16)
		stand = Vector2(x, y + 8)
	return {"id": id, "label": label, "rect": rect, "tex": tex, "solid": false,
		"stand": stand, "kind": kind}

static func _tex_for_item(item: String, fallback: String) -> String:
	for candidate: String in ["find_" + item, "lost_" + item]:
		if ResourceLoader.exists("res://assets/art/%s.png" % candidate):
			return candidate
	return fallback

static func _stays_live(stay: Dictionary) -> bool:
	return stay.get("status", "") in ["active", "pending_checkout"]

## Request-owned props visible on a map: lost items, places to look, people to
## meet, and the tideline's third spot for a wanted find.
static func props(s: GameState, map_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sid: String in s.stays:
		var stay: Dictionary = s.stays[sid]
		if not _stays_live(stay):
			continue
		for e: Dictionary in stay.get("requests", []):
			if e.get("state", "") != "open":
				continue
			var d := def(e["id"])
			var kind: String = d.get("kind", "")
			if String(d.get("map", "")) != map_id:
				continue
			var pos: Array = d.get("pos", [])
			if pos.size() < 2:
				continue
			var rid: String = e["id"]
			if kind == "find":
				if bool(d.get("look", false)):
					if d.get("prop", "") != "":
						continue
					out.append(_p("req_look_" + rid, String(d.get("what", "Look")), pos,
						_tex_for_item(String(d.get("item", "")), "find_amber"), "item"))
				else:
					out.append(_p("req_find_" + rid, String(d.get("what", "Lost item")), pos,
						_tex_for_item(String(d.get("item", "")), "find_amber"), "item"))
			elif kind == "meet" and String(d.get("service", "")) == "" and _meet_window(s, stay, d):
				out.append(_p("req_meet_" + rid, _guest_name(stay["guest"]), pos,
					"char_" + String(stay["guest"]), "actor"))
	if map_id == "seafront":
		var w := wanted_tide(s)
		if not w.is_empty():
			var item: String = w["item"]
			out.append(_p("req_tide", "Something at the tideline", [478, 228],
				_tex_for_item(item, "find_driftwood"), "item"))
	return out

## The first open fetch/find for a Shore find that you don't already carry.
static func wanted_tide(s: GameState) -> Dictionary:
	for sid: String in s.stays:
		var stay: Dictionary = s.stays[sid]
		if not _stays_live(stay):
			continue
		for e: Dictionary in stay.get("requests", []):
			if e.get("state", "") != "open":
				continue
			var d := def(e["id"])
			if d.get("kind", "") not in ["fetch", "find"]:
				continue
			var item: String = d.get("item", "")
			if int(Shore.find_value(item)) <= 0:
				continue
			if s.carrying == item or int(s.satchel.get(item, 0)) > 0:
				continue
			return {"stay": sid, "id": e["id"], "item": item}
	return {}

## Interaction with a request prop. The caller puts a returned item in hand,
## removes a returned satchel item, refreshes and shows the message.
static func interact(s: GameState, stay: Dictionary, rid: String) -> Dictionary:
	var e := _live_entry(stay, rid)
	var d := def(rid)
	if e.is_empty():
		return {"ok": false, "msg": ""}
	var kind: String = d.get("kind", "")
	if kind == "find" and not bool(d.get("look", false)):
		return take_lost(s, stay, rid)
	if kind == "find" and bool(d.get("look", false)):
		return look_at(s, stay, rid)
	if kind == "meet":
		return meet_now(s, stay, rid)
	return {"ok": false, "msg": ""}

static func interact_tide(s: GameState) -> Dictionary:
	if s.carrying != "":
		return {"ok": false, "msg": "Your hands are full."}
	var w := wanted_tide(s)
	if w.is_empty():
		return {"ok": false, "msg": "Nothing here but shingle and a quiet line of weed."}
	var item: String = w["item"]
	s.carrying = item
	var d := def(w["id"])
	if d.get("kind", "") == "find":
		var e := entry(s.stays[w["stay"]], w["id"])
		if not e.is_empty():
			e["state"] = "taken"
	return {"ok": true, "item": item, "id": w["id"], "stay": w["stay"],
		"msg": "Under the upturned boat, in the wrack: %s. You pick it up." % _item_name(item)}

## A prop-based look such as the library register. Returns {"handled", ...}.
static func look_prop(s: GameState, map_id: String, prop_id: String) -> Dictionary:
	if prop_id == "":
		return {"handled": false}
	for sid: String in s.stays:
		var stay: Dictionary = s.stays[sid]
		if not _stays_live(stay):
			continue
		for e: Dictionary in stay.get("requests", []):
			if e.get("state", "") != "open":
				continue
			var d := def(e["id"])
			if d.get("kind", "") != "find" or not bool(d.get("look", false)):
				continue
			if String(d.get("prop", "")) != prop_id or String(d.get("map", "")) != map_id:
				continue
			var r := look_at(s, stay, e["id"])
			r["handled"] = true
			return r
	return {"handled": false}

## Settle every request of a leaving guest. Anything of theirs in your hands or
## in lost property is handed over and paid; unposted letters go home. Returns
## {"paid": int, "notes": [String]}.
static func on_checkout(s: GameState, stay: Dictionary) -> Dictionary:
	var paid := 0
	var notes: Array[String] = []
	var gid: String = stay["guest"]
	var nm := _guest_name(gid)
	for e: Dictionary in stay.get("requests", []):
		var id: String = e["id"]
		var d := def(id)
		if d.is_empty():
			e["state"] = "dropped"
			continue
		var state: String = e.get("state", "waiting")
		if state == "done":
			continue
		var kind: String = d.get("kind", "")
		if kind in ["fetch", "find"] and state in ["waiting", "open", "taken"]:
			var item: String = d.get("item", "")
			if item != "" and s.carrying == item:
				s.carrying = ""
				e["state"] = "done"
				var pay := reward_for(id)
				paid += pay
				notes.append("You hand %s's %s over at the door. +%d coins." % [nm, _item_name(item), pay])
				continue
			if item != "" and s.lost_property.has(item):
				s.lost_property.erase(item)
				e["state"] = "done"
				var pay2 := reward_for(id)
				paid += pay2
				notes.append("%s's %s is sent up from lost property. +%d coins." % [nm, _item_name(item), pay2])
				continue
		if kind == "find" and bool(d.get("look", false)) and state == "ready":
			e["state"] = "done"
			var pay3 := reward_for(id)
			paid += pay3
			notes.append("You tell %s what you saw. +%d coins." % [nm, pay3])
			continue
		if kind == "post" and state in ["open", "taken"]:
			e["state"] = "missed"
			if s.carrying == "letter":
				s.carrying = ""
			notes.append("%s's letter goes home unposted." % nm)
			continue
		if state in OPEN_STATES:
			e["state"] = "missed"
			if kind == "wake":
				var note := missed_toast(gid, d)
				if note != "":
					notes.append(note)
		else:
			e["state"] = "dropped"
	return {"paid": paid, "notes": notes}

## Legacy helper: the first request id a guest brings (for migration and tests).
static func first_id_for_guest(gid: String) -> String:
	var ids := _plan_ids_for_migration(gid)
	return ids[0] if not ids.is_empty() else ""

static func _plan_ids_for_migration(gid: String) -> Array[String]:
	var sets: Array = stays_for(gid)
	var out: Array[String] = []
	for setv: Variant in sets:
		if not setv is Array:
			continue
		for entryv: Variant in setv:
			if entryv is String:
				out.append(entryv)
				break
			elif entryv is Array and not entryv.is_empty():
				out.append(entryv[0])
				break
		if not out.is_empty():
			break
	if SINGLE and out.size() > 1:
		out = out.slice(0, 1)
	return out
