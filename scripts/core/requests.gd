class_name Requests
extends RefCounted
## Phase 6d requests: definitions in data/guests.json, entries on each stay as
## {id, state}. Section 3 of docs/PHASE6D_PLAN.md.
##
## Build order step 4 keeps one request per guest (SINGLE = true): the first
## askable request of the guest's first stay set. Step 5 flips SINGLE to false
## and lets the six kinds run in full. The state machine, cap, timing, rewards,
## checkout hand-over and migration live here from the start.

const SINGLE := true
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
	return Content.data().get("items", {}).get(item, item)

static func _guest_name(gid: String) -> String:
	return Content.guest(gid).get("name", gid)

# ---------- check-in ----------

## Plan the request ids for a new stay and create their waiting entries.
static func prepare(s: GameState, stay: Dictionary) -> Array[String]:
	var ids := _plan_ids(s, stay["guest"])
	var list: Array = []
	for id: String in ids:
		if not def(id).is_empty():
			list.append({"id": id, "state": "waiting"})
	stay["requests"] = list
	return ids

static func _plan_ids(s: GameState, gid: String) -> Array[String]:
	var sets: Array = stays_for(gid)
	if sets.is_empty():
		return []
	var chosen: Array[String] = []
	for set_idx: int in sets.size():
		var setv: Variant = sets[set_idx]
		if not setv is Array:
			continue
		chosen = _set_ids(s, setv)
		if not chosen.is_empty():
			break
	if SINGLE and chosen.size() > 1:
		chosen = chosen.slice(0, 1)
	return chosen

static func plan_for(s: GameState, gid: String) -> Array[String]:
	return _plan_ids(s, gid)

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
	if bool(d.get("needs_boat", false)) and d.get("kind", "") == "post" and not Ferry.boat_runs(s.day):
		return false
	var service: String = d.get("service", "")
	if service != "" and int(s.flags.get(service + "_service_day", 0)) == s.day:
		return false
	if Calendar.festival(s.day) == "long_night" and _outdoors(s, d):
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
				if not d.is_empty() and d.get("kind", "") != "wake":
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

# ---------- transitions ----------

## Hand a fetched item to the guest staying in this room.
static func deliver(s: GameState, stay: Dictionary, item: String) -> Dictionary:
	for e: Dictionary in stay.get("requests", []):
		var d := def(e["id"])
		if d.get("kind", "") != "fetch" or d.get("item", "") != item:
			continue
		if e.get("state", "") != "open":
			continue
		e["state"] = "done"
		var pay := reward_for(e["id"])
		s.cash += pay
		return {"ok": true, "paid": pay, "id": e["id"], "msg": "Request fulfilled: +%d coins." % pay}
	return {"ok": false, "msg": "That isn't what they asked for."}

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
		if kind == "fetch" and state in ["waiting", "open", "taken"]:
			var item: String = d.get("item", "")
			if s.carrying == item:
				s.carrying = ""
				e["state"] = "done"
				var pay := reward_for(id)
				paid += pay
				notes.append("You hand %s's %s over at the door. +%d coins." % [nm, _item_name(item), pay])
				continue
			if s.lost_property.has(item):
				s.lost_property.erase(item)
				e["state"] = "done"
				var pay2 := reward_for(id)
				paid += pay2
				notes.append("%s's %s is sent up from lost property. +%d coins." % [nm, _item_name(item), pay2])
				continue
		if kind == "post" and state in ["open", "taken"]:
			e["state"] = "missed"
			if s.carrying == "letter":
				s.carrying = ""
			notes.append("%s's letter goes home unposted." % nm)
			continue
		if state in OPEN_STATES:
			e["state"] = "missed"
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
