class_name Ferry
## The island crossing (6c): the 13:00 boat, the quay trolley and luggage. Scene-free.
## Luggage per arrival slot: "" (none), "quay" (on the trolley), "carrying" (in your hands),
## "carried" (delivered, tipped once) or "sent" (the harbour boy took it up; no tip, no penalty).

## No boat runs on the Long Night (winter 20-22); the ice stops the ferry.
static func boat_runs(day: int) -> bool:
	return Calendar.festival(day) != "long_night"

## The boat lies at the quay from 13:00 until 09:00 the next morning.
static func boat_in(s: GameState) -> bool:
	if s.minute >= Balance.BOAT_TIME:
		return boat_runs(s.day)
	return s.minute < Balance.BOAT_LEAVES and s.day > 1 and boat_runs(s.day - 1)

## Board text: today's arrivals and departures, plus the next tide turn.
static func board_lines(s: GameState) -> Array[String]:
	var out: Array[String] = []
	if boat_runs(s.day):
		out.append("Departs for the mainland 09:00. Arrives from the mainland 13:00.")
	else:
		out.append("NO SAILINGS. Ice in the sound. The ferry will run again after the Long Night.")
	var names: Array[String] = []
	for slot: int in [1, 2]:
		var a := s.arrival_slot(slot)
		if a["guest"] != "" and boat_runs(s.day):
			names.append(String(Content.guest(a["guest"]).get("name", "a guest")))
	if not names.is_empty():
		out.append("Booked on today's boat: %s." % ", ".join(names))
	out.append(Shore.tide_line(s.day, s.minute))
	return out

static func on_arrival(s: GameState, slot: int) -> void:
	var a := s.arrival_slot(slot)
	a["luggage"] = "quay" if boat_runs(s.day) else ""

## Luggage still on the quay at 21:00 goes up with the harbour boy. No tip, nothing lost.
static func send_up(s: GameState) -> int:
	var n := 0
	for slot: int in [1, 2]:
		var a := s.arrival_slot(slot)
		if String(a.get("luggage", "")) == "quay":
			a["luggage"] = "sent"
			n += 1
	return n

static func waiting_on_quay(s: GameState) -> Array[int]:
	var out: Array[int] = []
	for slot: int in [1, 2]:
		if String(s.arrival_slot(slot).get("luggage", "")) == "quay":
			out.append(slot)
	return out

static func carrying_slot(s: GameState) -> int:
	for slot: int in [1, 2]:
		if String(s.arrival_slot(slot).get("luggage", "")) == "carrying":
			return slot
	return 0

## The room the luggage belongs in, or "" while its owner has not checked in.
static func luggage_room(s: GameState, slot: int) -> String:
	var sid := String(s.arrival_slot(slot).get("stay", ""))
	if sid == "" or not s.stays.has(sid):
		return ""
	return String(s.stays[sid]["room"])

static func take_luggage(s: GameState, slot: int) -> Dictionary:
	var a := s.arrival_slot(slot)
	if String(a.get("luggage", "")) != "quay":
		return s._fail("There is no luggage waiting on the trolley.")
	if s.carrying != "":
		return s._fail("Your hands are full.")
	a["luggage"] = "carrying"
	s.carrying = "luggage"
	var owner := String(Content.guest(a["guest"]).get("name", "a guest"))
	var room := luggage_room(s, slot)
	var where := " Take it up to %s." % room.replace("_", " ").capitalize() if room != "" else " %s hasn't checked in yet." % owner
	return s._ok("You lift %s's suitcase off the trolley.%s" % [owner, where])

## Delivered to the right room after check-in: +5 once, and one line of the guest's story.
## Tips never move a relationship (Phase 4 rule), so affinity is never touched here.
static func deliver_luggage(s: GameState, room_id: String) -> Dictionary:
	var slot := carrying_slot(s)
	if slot == 0 or s.carrying != "luggage":
		return s._fail("You aren't carrying any luggage.")
	var room := luggage_room(s, slot)
	if room == "":
		return s._fail("Its owner hasn't checked in yet.")
	if room != room_id:
		return s._fail("This suitcase belongs in %s." % room.replace("_", " ").capitalize())
	var a := s.arrival_slot(slot)
	a["luggage"] = "carried"
	s.carrying = ""
	s.cash += Balance.LUGGAGE_TIP
	var g := Content.guest(a["guest"])
	var line := String(g.get("luggage_line", "Thank you. I was dreading the hill."))
	return s._ok("%s: \"%s\" +%d coins." % [String(g.get("name", "The guest")), line, Balance.LUGGAGE_TIP], {"line": line})

## Put a carried suitcase back on the trolley (before 21:00) so the hands are free again.
static func return_luggage(s: GameState) -> Dictionary:
	var slot := carrying_slot(s)
	if slot == 0:
		return s._fail("You aren't carrying any luggage.")
	s.arrival_slot(slot)["luggage"] = "quay" if s.minute < Balance.NIGHT_START else "sent"
	s.carrying = ""
	return s._ok("You set the suitcase back on the trolley.")

## At the end of the day anything still in hand or on the quay has gone up already.
static func end_of_day(s: GameState) -> void:
	for slot: int in [1, 2]:
		var a := s.arrival_slot(slot)
		if String(a.get("luggage", "")) in ["quay", "carrying"]:
			a["luggage"] = "sent"
	if s.carrying == "luggage":
		s.carrying = ""
