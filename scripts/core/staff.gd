class_name Staff
## Hireable staff. Unlocked by reputation stars (high-water mark), paid per day in sleep().
## Never a softlock: an unpaid wage means a day off, never debt or quitting; every chore stays doable by hand.

static func def(id: String) -> Dictionary:
	return Content.data().get("staff", {}).get(id, {})

static func ids() -> Array:
	return Content.data().get("staff", {}).keys()

static func st(s: GameState, id: String) -> Dictionary:
	if not s.staff.has(id):
		s.staff[id] = {"hired": false, "off_day": 0}
	return s.staff[id]

static func hired(s: GameState, id: String) -> bool:
	return bool(st(s, id)["hired"])

static func unlocked(s: GameState, id: String) -> bool:
	return Wings.stars(s) >= int(def(id).get("stars", 99))

static func on_duty(s: GameState, id: String) -> bool:
	return hired(s, id) and int(st(s, id)["off_day"]) != s.day

static func hire(s: GameState, id: String) -> Dictionary:
	if def(id).is_empty():
		return s._fail("Nobody by that name.")
	if hired(s, id):
		return s._fail("%s already works here." % def(id)["name"])
	if not unlocked(s, id):
		return s._fail("The hotel needs %d stars before %s will join." % [int(def(id)["stars"]), def(id)["name"]])
	st(s, id)["hired"] = true
	return s._ok("%s joins the staff. Wage: %d coins a day." % [def(id)["name"], int(def(id)["wage"])])

static func dismiss(s: GameState, id: String) -> Dictionary:
	if not hired(s, id):
		return s._fail("They don't work here.")
	st(s, id)["hired"] = false
	return s._ok("%s goes back to their own affairs, with thanks." % def(id)["name"])

## Morning: the housekeeper cleans and restocks up to two dirty, unoccupied rooms.
## The rooms she tidied are remembered for the day so the hotel can show her at work.
static func morning(s: GameState) -> int:
	if not on_duty(s, "housekeeper"):
		return 0
	var n := 0
	var tidied: Array = []
	for rid: String in s.rooms:
		if n >= 2:
			break
		var c: String = s.rooms[rid]["condition"]
		if c == "dirty" or c == "needs_prep":
			s.rooms[rid]["condition"] = "ready"
			tidied.append(rid)
			n += 1
	if not tidied.is_empty():
		s.flags["hettie_tidy_day"] = s.day
		s.flags["hettie_tidy_rooms"] = tidied
	return n

## Rooms the housekeeper tidied at day start.
static func tidy_rooms(s: GameState) -> Array:
	if int(s.flags.get("hettie_tidy_day", 0)) != s.day:
		return []
	return s.flags.get("hettie_tidy_rooms", [])

## True while Hettie is tidying this room this morning (07:00-10:00).
static func tidying(s: GameState, room_id: String) -> bool:
	return on_duty(s, "housekeeper") and s.minute >= Balance.DAY_START and s.minute < Balance.TIDY_END and tidy_rooms(s).has(room_id)

## Evening: the concierge seats waiting POOL guests in the best ready room (never a romance candidate,
## and never Room 103 while Eleanor is due: haunt_ready()).
static func evening(s: GameState) -> int:
	if not on_duty(s, "concierge"):
		return 0
	var n := 0
	for slot: int in [1, 2]:
		var a: Dictionary = s.arrival_slot(slot)
		if a["status"] != "waiting" or Rel.ids().has(a["guest"]):
			continue
		var pref: String = Content.guest(a["guest"])["pref"]
		var best := ""
		for rid: String in s.ready_rooms():
			if rid == "room_103" and s.haunt_ready():
				continue   # Eleanor is due tonight: Room 103 stays free for her
			if best == "" or (s.room_traits(rid).has(pref) and not s.room_traits(best).has(pref)):
				best = rid
		if best != "" and s.assign_guest(best, slot)["ok"]:
			n += 1
	return n

## Holds waiting candidates in the lobby until night so they are never "missed".
static func holds_candidates(s: GameState) -> bool:
	return on_duty(s, "concierge")

static func pay_wages(s: GameState) -> int:
	var paid := 0
	for id: String in ids():
		if not hired(s, id):
			continue
		var w := int(def(id)["wage"])
		if s.cash >= w:
			s.cash -= w
			paid += w
		else:
			st(s, id)["off_day"] = s.day + 1   # takes the next day off, unpaid; no debt
	return paid
