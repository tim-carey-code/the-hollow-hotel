class_name Wings
## Hotel wings: restored once for a fixed price, each adding a daily-loop activity and gating story.
## Definitions in data/content.json "wings". State: GameState.wings = {id: {state, parts}}.

static func def(id: String) -> Dictionary:
	return Content.data().get("wings", {}).get(id, {})

static func st(s: GameState, id: String) -> Dictionary:
	if not s.wings.has(id):
		s.wings[id] = {"state": "sealed", "parts": []}
	return s.wings[id]

static func restored(s: GameState, id: String) -> bool:
	return st(s, id)["state"] == "restored"

static func unlockable(s: GameState, id: String) -> bool:
	return not restored(s, id) and Cond.check(s, def(id).get("unlock", {}))

static func restore(s: GameState, id: String) -> Dictionary:
	var d := def(id)
	if d.is_empty():
		return s._fail("Unknown wing.")
	if restored(s, id):
		return s._fail("That wing is already restored.")
	if not Cond.check(s, d.get("unlock", {})):
		return s._fail(String(d.get("locked_msg", "Not yet.")))
	var cost := int(d["cost"])
	if s.cash < cost:
		return s._fail("Restoring the %s costs %d coins. You have %d." % [d["name"], cost, s.cash])
	s.cash -= cost
	st(s, id)["state"] = "restored"
	for rid: String in d.get("opens_rooms", []):
		if s.rooms.has(rid) and s.rooms[rid]["condition"] == "locked":
			s.rooms[rid]["condition"] = "dirty"
	return s._ok("The %s is restored. -%d coins." % [d["name"], cost])

## Parts (e.g. the piano's strings and action): bought once each, only after the wing is restored.
static func buy_part(s: GameState, id: String, part: String) -> Dictionary:
	var p: Dictionary = def(id).get("parts", {}).get(part, {})
	if p.is_empty():
		return s._fail("Nothing like that.")
	if not restored(s, id):
		return s._fail("Restore the %s first." % def(id)["name"])
	var parts: Array = st(s, id)["parts"]
	if parts.has(part):
		return s._fail("That is already done.")
	var cost := int(p["cost"])
	if s.cash < cost:
		return s._fail("%s costs %d coins. You have %d." % [p["name"], cost, s.cash])
	s.cash -= cost
	parts.append(part)
	return s._ok("%s done. -%d coins." % [p["name"], cost])

static func parts_complete(s: GameState, id: String) -> bool:
	var need: Array = def(id).get("parts", {}).keys()
	if need.is_empty():
		return restored(s, id)
	for p: String in need:
		if not st(s, id)["parts"].has(p):
			return false
	return restored(s, id)

static func piano_ready(s: GameState) -> bool:
	return parts_complete(s, "ballroom")

# ---------- evening event ----------

static func staying_count(s: GameState) -> int:
	var n := 0
	for sid: String in s.stays:
		if s.stays[sid]["status"] in ["active", "pending_checkout"]:
			n += 1
	return n

static func evening_event_available(s: GameState) -> bool:
	return restored(s, "ballroom") and s.phase == Balance.EVENING and int(s.flags.get("ballroom_day", 0)) != s.day and staying_count(s) > 0

static func evening_event(s: GameState) -> Dictionary:
	if not evening_event_available(s):
		return s._fail("There is no evening to host right now.")
	s.flags["ballroom_day"] = s.day
	var gain := 5 * staying_count(s)
	if piano_ready(s) and Rel.is_present(s, "adrian"):
		gain += 10 * staying_count(s)
	s.cash += gain
	return s._ok("Guests drift into the ballroom. The evening earns %d coins." % gain, {"gain": gain})

# ---------- reputation stars (high-water mark; never touches affinity) ----------

static func guest_rooms_open(s: GameState) -> int:
	var n := 0
	for id: String in s.rooms:
		if s.rooms[id]["condition"] != "locked":
			n += 1
	return n

static func amenities(s: GameState) -> int:
	var n := 0
	for id: String in ["ballroom", "library", "kitchen", "courtyard"]:
		if restored(s, id):
			n += 1
	return n

static func satisfied_recent(s: GameState) -> bool:
	var settled: Array = []
	for sid: String in s.stays:
		if s.stays[sid]["status"] == "settled":
			settled.append(s.stays[sid])
	if settled.size() < 6:
		return false
	var last := settled.slice(maxi(0, settled.size() - 10))
	var good := 0
	for st_: Dictionary in last:
		if bool(st_.get("matched", false)) or bool(st_.get("request_done", false)) or Requests.has_done(st_):
			good += 1
	return good >= 6

static func stars_now(s: GameState) -> int:
	var n := 1
	if guest_rooms_open(s) >= 3:
		n += 1
	if amenities(s) >= 2:
		n += 1
	if satisfied_recent(s):
		n += 1
	if guest_rooms_open(s) >= 5:
		n += 1
	return mini(n, 5)

static func stars(s: GameState) -> int:
	var now := stars_now(s)
	if now > s.stars_best:
		s.stars_best = now
	return s.stars_best
