class_name Romance
## Relationship rules for recurring guests (Phase 4: Vivienne). Static functions over a GameState.
## Design rules from the plan: affinity comes only from freely chosen personal interaction
## (one conversation and one gift per day, authored story events), never from prices, tips,
## reviews or stay quality. Progress is never lost, visits can be rescheduled, dates are chosen.

const ID := "vivienne"
const CLUES := ["corridor", "sketch", "panel"]

static func default_state(next_visit: int = Balance.FIRST_VISIT_DAY) -> Dictionary:
	return {"affinity": 0, "stage": "acquaintance", "talk_day": 0, "gift_day": 0, "talks": 0, "visits": 0,
		"next_visit": next_visit, "missed": false, "letter_read": 0, "hint_given": false,
		"quest": 0, "quest_done": false, "route": "none", "declined": false, "date_day": 0, "ending": ""}

static func ensure(s: GameState) -> Dictionary:
	if not s.relationships.has(ID):
		s.relationships[ID] = default_state()
	else:
		var d := default_state()
		d.merge(s.relationships[ID], true)
		s.relationships[ID] = d
	return s.relationships[ID]

static func v(s: GameState) -> Dictionary:
	return ensure(s)

static func stage_name(r: Dictionary) -> String:
	if r["ending"] == "dating":
		return "together"
	if r["route"] == "dating":
		return "dating"
	var a: int = r["affinity"]
	if a >= Balance.AFFINITY_CLOSE:
		return "close bond"
	if a >= Balance.AFFINITY_FRIEND:
		return "friendship"
	return "acquaintance"

static func _gain(s: GameState, n: int) -> int:
	var r := v(s)
	var before: int = r["affinity"]
	r["affinity"] = mini(Balance.AFFINITY_MAX, before + n)
	r["stage"] = stage_name(r)
	return int(r["affinity"]) - before

# ---------- presence and visits ----------

static func is_visit_day(s: GameState) -> bool:
	return int(v(s)["next_visit"]) == s.day

## Room she is staying in right now ("" if none).
static func room(s: GameState) -> String:
	for sid: String in s.stays:
		var st: Dictionary = s.stays[sid]
		if st["guest"] == ID and st["status"] in ["active", "pending_checkout"]:
			return st["room"]
	return ""

static func is_present(s: GameState) -> bool:
	return room(s) != ""

static func on_missed(s: GameState) -> void:
	## She arrived and nobody could take her; no penalty, she simply returns in a few days.
	var r := v(s)
	r["missed"] = true
	r["next_visit"] = s.day + 3

static func on_checkout(s: GameState) -> void:
	var r := v(s)
	r["visits"] = int(r["visits"]) + 1
	r["missed"] = false
	r["next_visit"] = s.day + (3 if int(r["visits"]) % 2 == 1 else 4)

static func reschedule(s: GameState) -> Dictionary:
	var r := v(s)
	if not r["missed"]:
		return s._fail("There is nothing to reschedule.")
	r["missed"] = false
	r["next_visit"] = s.day + 2
	return s._ok("You write back. Vivienne will try again in two days.")

# ---------- daily interaction (anti-grind) ----------

static func talk(s: GameState) -> Dictionary:
	if not is_present(s):
		return s._fail("Vivienne is not here.")
	var r := v(s)
	if int(r["talk_day"]) == s.day:
		return s._fail("You have already talked today.")
	r["talk_day"] = s.day
	r["talks"] = int(r["talks"]) + 1
	r["hint_given"] = true
	var g := _gain(s, Balance.TALK_GAIN)
	return s._ok("", {"gained": g})

static func gift_value(item: String) -> int:
	return int(Content.data()["gift_prefs"][ID].get(item, 1))

static func give_gift(s: GameState) -> Dictionary:
	if not is_present(s):
		return s._fail("Vivienne is not here.")
	if s.carrying == "":
		return s._fail("You have nothing to give.")
	var r := v(s)
	if int(r["gift_day"]) == s.day:
		return s._fail("You have already given her something today.")
	var item := s.carrying
	r["gift_day"] = s.day
	s.carrying = ""
	var g := _gain(s, gift_value(item))
	return s._ok("", {"gained": g, "item": item})

# ---------- personal quest: "The Rooms I Haven't Seen Yet" ----------

static func quest_available(s: GameState) -> bool:
	var r := v(s)
	return int(r["affinity"]) >= Balance.AFFINITY_CLOSE and int(r["quest"]) == 0

static func quest_start(s: GameState) -> Dictionary:
	if not quest_available(s):
		return s._fail("Not now.")
	v(s)["quest"] = 1
	_gain(s, Balance.QUEST_START_GAIN)
	return s._ok("")

static func clue_found(s: GameState, id: String) -> bool:
	if id == "corridor":
		return s.porter_stage in ["walked", "resolved"]
	return bool(s.flags.get("vq_" + id, false))

static func record_clue(s: GameState, id: String) -> bool:
	## Returns true the first time. Discoverable whether or not the quest has started.
	if bool(s.flags.get("vq_" + id, false)):
		return false
	s.flags["vq_" + id] = true
	s.changed.emit()
	return true

static func clues_found(s: GameState) -> int:
	var n := 0
	for c: String in CLUES:
		if clue_found(s, c):
			n += 1
	return n

static func quest_ready_to_finish(s: GameState) -> bool:
	var r := v(s)
	return int(r["quest"]) == 1 and clues_found(s) == CLUES.size()

static func quest_finish(s: GameState) -> Dictionary:
	if not quest_ready_to_finish(s):
		return s._fail("Not yet.")
	var r := v(s)
	r["quest"] = 2
	r["quest_done"] = true
	_gain(s, Balance.QUEST_FINISH_GAIN)
	return s._ok("")

# ---------- invitation, date, endings ----------

static func invitation_ready(s: GameState) -> bool:
	var r := v(s)
	return int(r["affinity"]) >= Balance.AFFINITY_DATING and r["quest_done"] and r["ending"] == "" and r["route"] == "none"

static func answer_invitation(s: GameState, accept: bool) -> Dictionary:
	if not invitation_ready(s):
		return s._fail("The moment has not come.")
	var r := v(s)
	if accept:
		r["route"] = "dating"
		r["declined"] = false
		r["date_day"] = s.day
		r["stage"] = stage_name(r)
		return s._ok("You and Vivienne agree to spend an evening together.")
	r["route"] = "friend"
	r["declined"] = true
	r["stage"] = stage_name(r)
	return s._ok("You stay friends. Nothing changes between you except that it is now said out loud.")

static func date_available(s: GameState) -> bool:
	var r := v(s)
	return r["route"] == "dating" and r["ending"] == "" and is_present(s) and s.phase == 2 and int(r["date_day"]) <= s.day

static func hold_date(s: GameState) -> Dictionary:
	if not date_available(s):
		return s._fail("It is not the right moment.")
	var r := v(s)
	r["ending"] = "dating"
	_gain(s, Balance.DATE_GAIN)
	r["stage"] = stage_name(r)
	return s._ok("")

static func friend_ending_available(s: GameState) -> bool:
	var r := v(s)
	return r["route"] == "friend" and r["quest_done"] and int(r["affinity"]) >= Balance.AFFINITY_DATING and r["ending"] == "" and is_present(s)

static func do_friend_ending(s: GameState) -> Dictionary:
	if not friend_ending_available(s):
		return s._fail("Not yet.")
	var r := v(s)
	r["ending"] = "friend"
	_gain(s, Balance.FRIEND_ENDING_GAIN)
	return s._ok("")

# ---------- letters ----------

static func letter_available(s: GameState) -> bool:
	var r := v(s)
	return int(r["visits"]) > int(r["letter_read"])

static func read_letter(s: GameState) -> String:
	## Flavour only: reading a letter never changes affinity.
	var r := v(s)
	r["letter_read"] = r["visits"]
	s.changed.emit()
	return "viv_letter_%d" % clampi(int(r["visits"]), 1, 3)

# ---------- talk topic selection ----------

static func next_talk_node(s: GameState) -> String:
	var r := v(s)
	if not r["hint_given"]:
		return "viv_first"
	return "viv_talk_%d" % (int(r["talks"]) % 5 + 1)

## Hint line for the "Next:" objective, or "".
static func objective(s: GameState) -> String:
	var r := v(s)
	if not is_present(s):
		if r["missed"]:
			return "You missed Vivienne. Write to her from the reception desk to rearrange her visit."
		return ""
	if invitation_ready(s):
		return "Vivienne seems to want a word with you."
	if date_available(s):
		return "It is evening. Vivienne might like tea in the lobby."
	if friend_ending_available(s):
		return "Vivienne has something to say about the future."
	if int(r["talk_day"]) != s.day:
		return "Vivienne is staying with you. Take a moment to talk to her."
	if quest_available(s):
		return "Vivienne has something she wants to ask you. Speak to her."
	if quest_ready_to_finish(s):
		return "You have found all three of Vivienne's rooms. Tell her."
	if int(r["quest"]) == 1:
		return "Find the rooms from Vivienne's pages (%d of 3)." % clues_found(s)
	return ""
