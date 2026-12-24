class_name Rel
## Data-driven relationships for every recurring candidate (Vivienne, Adrian, Morgan, Isolde).
## Tuning and ids live in data/content.json "candidates"; rules live here.
## Design rules (plan section 5): affinity comes only from freely chosen personal interaction
## (one conversation and one gift a day, authored events once), never from prices, tips or
## reviews; dates and commitment are explicit dialogue choices; nothing is lost by missing a
## visit; friendship-only endings are complete; one committed partner at a time.

static func def(id: String) -> Dictionary:
	return Content.data()["candidates"].get(id, {})

static func ids() -> Array:
	return Content.data()["candidates"].keys()

static func prefix(id: String) -> String:
	return String(def(id).get("prefix", id))

static func default_state(id: String, next_visit: int = 0) -> Dictionary:
	return {"affinity": 0, "stage": "acquaintance", "introduced": false, "talk_day": 0, "gift_day": 0, "talks": 0,
		"visits": 0, "next_visit": next_visit, "missed": false, "letter_read": 0, "hint_given": false,
		"quest": 0, "quest_done": false, "route": "none", "declined": false, "date_day": 0, "ending": "",
		"steps": [], "dates": [], "commit": "", "commit_kind": "", "commit_day": 0, "ceremony_day": 0,
		"presence": String(def(id).get("presence", "stay")), "future_day": 0}

static func ensure(s: GameState, id: String) -> Dictionary:
	## Returns THE stored dictionary (never a copy), so references stay valid across rule calls.
	if not s.relationships.has(id):
		s.relationships[id] = default_state(id)
		return s.relationships[id]
	var r: Dictionary = s.relationships[id]
	var d := default_state(id)
	for k: String in d:
		if not r.has(k):
			r[k] = d[k]
	return r

static func v(s: GameState, id: String) -> Dictionary:
	return ensure(s, id)

static func introduced(s: GameState, id: String) -> bool:
	return s.relationships.has(id) and bool(v(s, id)["introduced"])

static func introduce(s: GameState, id: String, first_visit: int) -> void:
	var r := v(s, id)
	if r["introduced"]:
		return
	r["introduced"] = true
	r["next_visit"] = first_visit

## Introduce every candidate whose condition now holds. Called at the start of each day.
static func maybe_introduce(s: GameState) -> void:
	for id: String in ids():
		if introduced(s, id):
			continue
		var d := def(id)
		if Cond.check(s, d.get("intro", {})):
			var first := int(d.get("first_visit", 0))
			introduce(s, id, first if first > 0 else s.day + int(d.get("delay", 2)))

static func stage_name(r: Dictionary) -> String:
	match String(r["commit"]):
		"committed":
			return {"marriage": "married", "partnership": "partners", "vow": "vow"}.get(String(r["commit_kind"]), "together")
		"engaged": return "engaged"
		"proposal": return "together"
		"parted": return "friendship"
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

## The phase in which a date, proposal or ceremony happens: evening for guests, night for spirits.
static func moment_phase(id: String) -> int:
	return Balance.NIGHT if String(def(id).get("presence", "stay")) == "night" else Balance.EVENING

static func _gain(s: GameState, id: String, n: int) -> int:
	var r := v(s, id)
	var before: int = r["affinity"]
	r["affinity"] = mini(Balance.AFFINITY_MAX, before + n)
	r["stage"] = stage_name(r)
	return int(r["affinity"]) - before

# ---------- visits and presence ----------

static func is_visit_day(s: GameState, id: String) -> bool:
	if not introduced(s, id):
		return false
	var r := v(s, id)
	return r["presence"] == "stay" and int(r["next_visit"]) == s.day

## The candidate arriving today. Two candidates due on the same day never collide: the one
## introduced earlier arrives, the other moves to the next day. Deterministic, no penalty.
static func visitor_today(s: GameState) -> String:
	var due: Array = []
	for id: String in ids():
		if is_visit_day(s, id):
			due.append(id)
	if due.is_empty():
		return ""
	for i in range(1, due.size()):
		v(s, due[i])["next_visit"] = s.day + 1
	return due[0]

static func room(s: GameState, id: String) -> String:
	for sid: String in s.stays:
		var st: Dictionary = s.stays[sid]
		if st["guest"] == id and st["status"] in ["active", "pending_checkout"]:
			return st["room"]
	return ""

static func partner_away(s: GameState) -> bool:
	return s.day % Balance.AWAY_EVERY == 0

static func is_present(s: GameState, id: String) -> bool:
	if not introduced(s, id):
		return false
	var r := v(s, id)
	match String(r["presence"]):
		"resident":
			return r["commit"] == "committed" and not partner_away(s)
		"night":
			var every := int(def(id).get("cadence", [3])[0])
			return not Clock.where(s, id).is_empty() and (s.day + 1) % every == 0 and Cond.check(s, def(id).get("present", {}))
		"gone":
			return false
	return room(s, id) != ""

## Everyone who can be spoken to right now in this place: ids.
static func present_ids(s: GameState) -> Array:
	var out: Array = []
	for id: String in ids():
		if is_present(s, id):
			out.append(id)
	return out

static func on_missed(s: GameState, id: String) -> void:
	var r := v(s, id)
	r["missed"] = true
	r["next_visit"] = s.day + 3

static func _season_pending(s: GameState, id: String) -> bool:
	var r := v(s, id)
	var want: String = String(def(id).get("season", ""))
	return want != "" and r["route"] == "dating" and r["ending"] == "dating" and Calendar.season(s.day) == want and not r["dates"].has(Calendar.season_key(s.day))

static func on_checkout(s: GameState, id: String) -> void:
	var r := v(s, id)
	r["visits"] = int(r["visits"]) + 1
	r["missed"] = false
	var cad: Array = def(id).get("cadence", [4])
	r["next_visit"] = s.day + int(cad[(int(r["visits"]) - 1) % cad.size()])   # Vivienne: 3, 4, 3, 4 ...
	# season-end pull: don't let a pending seasonal date slip past its season
	if _season_pending(s, id) and int(r["next_visit"]) > Calendar.season_end_day(s.day):
		r["next_visit"] = maxi(s.day + 1, Calendar.season_end_day(s.day) - 2)

static func reschedule(s: GameState, id: String) -> Dictionary:
	var r := v(s, id)
	if not r["missed"]:
		return s._fail("There is nothing to reschedule.")
	r["missed"] = false
	r["next_visit"] = s.day + 2
	return s._ok("You write back. %s will try again in two days." % def(id)["name"].split(" ")[0])

# ---------- daily interaction (anti-grind) ----------

static func talk(s: GameState, id: String) -> Dictionary:
	if not is_present(s, id):
		return s._fail("%s is not here." % def(id)["name"].split(" ")[0])
	var r := v(s, id)
	if int(r["talk_day"]) == s.day:
		return s._fail("You have already talked today.")
	r["talk_day"] = s.day
	r["talks"] = int(r["talks"]) + 1
	r["hint_given"] = true
	return s._ok("", {"gained": _gain(s, id, Balance.TALK_GAIN)})

static func gift_value(id: String, item: String) -> int:
	var sg: Dictionary = Content.data().get("satchel_gifts", {}).get(id, {})
	if sg.has(item):
		return int(sg[item])
	return int(def(id).get("gifts", {}).get(item, 1))

## The satchel find this candidate accepts as a present today, or "".
static func satchel_gift_item(s: GameState, id: String) -> String:
	for item: String in Content.data().get("satchel_gifts", {}).get(id, {}):
		if int(s.satchel.get(item, 0)) > 0:
			return item
	return ""

static func is_giftable_hand(s: GameState) -> bool:
	return s.carrying != "" and Content.giftable(s.carrying)

static func give_gift(s: GameState, id: String, from_satchel: String = "") -> Dictionary:
	if not is_present(s, id):
		return s._fail("%s is not here." % def(id)["name"].split(" ")[0])
	var r := v(s, id)
	if int(r["gift_day"]) == s.day:
		return s._fail("You have already given them something today.")
	var item := from_satchel
	if item == "":
		if s.carrying == "":
			return s._fail("You have nothing to give.")
		if not Content.giftable(s.carrying):
			return s._fail("That isn't a present.")
		item = s.carrying
	else:
		if not Content.data().get("satchel_gifts", {}).get(id, {}).has(item):
			return s._fail("That isn't a present for them.")
		if int(s.satchel.get(item, 0)) <= 0:
			return s._fail("You don't have one to give.")
	r["gift_day"] = s.day
	if from_satchel == "":
		s.carrying = ""
	else:
		s.satchel[item] = int(s.satchel.get(item, 0)) - 1
		if int(s.satchel[item]) <= 0:
			s.satchel.erase(item)
	return s._ok("", {"gained": _gain(s, id, gift_value(id, item)), "item": item})

# ---------- personal quest ----------

static func quest_steps(id: String) -> Array:
	return def(id).get("quest", {}).get("steps", [])

static func quest_available(s: GameState, id: String) -> bool:
	var r := v(s, id)
	return quest_steps(id).size() > 0 and int(r["affinity"]) >= Balance.AFFINITY_CLOSE and int(r["quest"]) == 0

static func quest_start(s: GameState, id: String) -> Dictionary:
	if not quest_available(s, id):
		return s._fail("Not now.")
	v(s, id)["quest"] = 1
	_gain(s, id, Balance.QUEST_START_GAIN)
	return s._ok("")

static func step_found(s: GameState, id: String, step: String) -> bool:
	for st_: Dictionary in quest_steps(id):
		if st_["id"] == step and st_.has("source") and Cond.check(s, st_["source"]):
			return true   # derived from another system (e.g. a haunting), not stored
	return v(s, id)["steps"].has(step)

static func record_step(s: GameState, id: String, step: String) -> bool:
	## True the first time. Discoverable whether or not the quest has started.
	var r := v(s, id)
	if r["steps"].has(step):
		return false
	r["steps"].append(step)
	s.changed.emit()
	return true

static func steps_found(s: GameState, id: String) -> int:
	var n := 0
	for st_: Dictionary in quest_steps(id):
		if step_found(s, id, st_["id"]):
			n += 1
	return n

static func quest_ready_to_finish(s: GameState, id: String) -> bool:
	return int(v(s, id)["quest"]) == 1 and steps_found(s, id) == quest_steps(id).size()

static func quest_finish(s: GameState, id: String) -> Dictionary:
	if not quest_ready_to_finish(s, id):
		return s._fail("Not yet.")
	var r := v(s, id)
	r["quest"] = 2
	r["quest_done"] = true
	_gain(s, id, Balance.QUEST_FINISH_GAIN)
	return s._ok("")

# ---------- invitation, dates, endings ----------

static func invitation_ready(s: GameState, id: String) -> bool:
	var r := v(s, id)
	if s.partner != "" and s.partner != id:
		return false
	return int(r["affinity"]) >= Balance.AFFINITY_DATING and r["quest_done"] and r["ending"] == "" and r["route"] == "none"

static func answer_invitation(s: GameState, id: String, accept: bool) -> Dictionary:
	if not invitation_ready(s, id):
		return s._fail("The moment has not come.")
	var r := v(s, id)
	if accept:
		r["route"] = "dating"
		r["declined"] = false
		r["date_day"] = s.day
		r["stage"] = stage_name(r)
		return s._ok("You agree to spend an evening together.")
	r["route"] = "friend"
	r["declined"] = true
	r["stage"] = stage_name(r)
	return s._ok("You stay friends. Nothing changes between you except that it is now said out loud.")

static func date_available(s: GameState, id: String) -> bool:
	var r := v(s, id)
	return r["route"] == "dating" and r["ending"] == "" and is_present(s, id) and s.phase == moment_phase(id) and int(r["date_day"]) <= s.day

static func hold_date(s: GameState, id: String) -> Dictionary:
	if not date_available(s, id):
		return s._fail("It is not the right moment.")
	var r := v(s, id)
	r["ending"] = "dating"
	_gain(s, id, Balance.DATE_GAIN)
	r["stage"] = stage_name(r)
	return s._ok("")

static func season_date_available(s: GameState, id: String) -> bool:
	return _season_pending(s, id) and is_present(s, id) and s.phase == moment_phase(id)

static func hold_season_date(s: GameState, id: String) -> Dictionary:
	if not season_date_available(s, id):
		return s._fail("It is not the right moment.")
	var r := v(s, id)
	r["dates"].append(Calendar.season_key(s.day))
	_gain(s, id, Balance.SEASONAL_DATE_GAIN)   # first time only: later years are flavour
	return s._ok("")

static func friend_ending_available(s: GameState, id: String) -> bool:
	var r := v(s, id)
	var friendly: bool = r["route"] == "friend" or (r["route"] == "none" and s.partner != "" and s.partner != id)   # a committed player is offered friendship, never a dead end
	return friendly and r["quest_done"] and int(r["affinity"]) >= Balance.AFFINITY_DATING and r["ending"] == "" and is_present(s, id)

static func do_friend_ending(s: GameState, id: String) -> Dictionary:
	if not friend_ending_available(s, id):
		return s._fail("Not yet.")
	var r := v(s, id)
	r["route"] = "friend"
	r["ending"] = "friend"
	_gain(s, id, Balance.FRIEND_ENDING_GAIN)
	return s._ok("")

# ---------- commitment (optional, explicit, one partner at a time) ----------

static func future_ready(s: GameState, id: String) -> bool:
	var r := v(s, id)
	return r["route"] == "dating" and r["ending"] == "dating" and r["quest_done"] and int(r["affinity"]) >= Balance.AFFINITY_MAX \
		and s.partner == "" and r["commit"] == "" and is_present(s, id)

## kind: marriage | partnership | vow | as_we_are | not_yet. The last two change nothing and may be repeated.
static func ask_future(s: GameState, id: String, kind: String) -> Dictionary:
	if not future_ready(s, id):
		return s._fail("The moment has not come.")
	var r := v(s, id)
	if kind in ["as_we_are", "not_yet"]:
		r["future_day"] = s.day
		return s._ok("")
	if not (kind in def(id).get("commit", {}).get("kinds", [])):
		return s._fail("That is not an option for this person.")
	r["commit_kind"] = kind
	r["commit_day"] = s.day
	r["commit"] = "proposal" if kind == "marriage" else "engaged"
	r["ceremony_day"] = s.day + 1
	return s._ok("")

static func venue_ready(s: GameState, id: String) -> bool:
	return Wings.restored(s, String(def(id).get("commit", {}).get("venue", "ballroom")))

static func proposal_available(s: GameState, id: String) -> bool:
	return v(s, id)["commit"] == "proposal" and venue_ready(s, id) and is_present(s, id) and s.phase == moment_phase(id)

static func make_proposal(s: GameState, id: String) -> Dictionary:
	if not proposal_available(s, id):
		return s._fail("Not now.")
	var r := v(s, id)
	r["commit"] = "engaged"
	r["ceremony_day"] = maxi(s.day + 1, int(r["ceremony_day"]))
	return s._ok("")

static func ceremony_available(s: GameState, id: String) -> bool:
	var r := v(s, id)
	return r["commit"] == "engaged" and venue_ready(s, id) and is_present(s, id) and s.phase == moment_phase(id) \
		and s.day >= int(r["ceremony_day"]) and Calendar.festival(s.day) == ""

static func hold_ceremony(s: GameState, id: String) -> Dictionary:
	if not ceremony_available(s, id):
		return s._fail("Not now.")
	var r := v(s, id)
	r["commit"] = "committed"
	s.partner = id
	var tours: bool = id == "adrian" and bool(s.flags.get("adr_tour", false))   # his answer: keep touring, visit every fourth day
	if bool(def(id).get("commit", {}).get("resident", true)) and not tours:
		r["presence"] = "resident"
	elif tours:
		r["next_visit"] = s.day + 4
	r["stage"] = stage_name(r)
	# anyone else the player was dating gently becomes a friend; their friendship ending stays complete
	for other: String in ids():
		if other == id or not introduced(s, other):
			continue
		var o := v(s, other)
		if o["route"] == "dating":
			o["route"] = "friend"
			o["ending"] = "friend"
			o["commit"] = ""
	return s._ok("")

static func part(s: GameState) -> Dictionary:
	if s.partner == "":
		return s._fail("You are not committed to anyone.")
	var r := v(s, s.partner)
	r["commit"] = "parted"
	r["route"] = "friend"
	r["ending"] = "friend"
	r["presence"] = String(def(s.partner).get("presence", "stay"))
	s.partner = ""
	return s._ok("It ends gently. You are friends, and nothing the hotel owes either of you changes.")

# ---------- keepsakes and spirit freedom ----------

static func keepsake_available(s: GameState, id: String) -> bool:
	var k: Dictionary = def(id).get("keepsake", {})
	return not k.is_empty() and bool(s.flags.get(k["have"], false)) and not bool(s.flags.get(k["done"], false)) and is_present(s, id)

## Hand over a thing once. The gain is a one-time authored story event, never repeatable.
static func deliver_keepsake(s: GameState, id: String) -> Dictionary:
	if not keepsake_available(s, id):
		return s._fail("Nothing to give.")
	var k: Dictionary = def(id)["keepsake"]
	s.flags[k["done"]] = true
	_gain(s, id, int(k.get("gain", 5)))
	return s._ok("")

## A spirit may stay or move on once her own story (quest) is done. Independent of dating; the player
## only advises. Moving on ends any commitment as "remembered", never "parted", and frees the partner slot.
static func spirit_choice_available(s: GameState, id: String) -> bool:
	var r := v(s, id)
	return String(def(id).get("kind", "guest")) == "spirit" and r["quest_done"] and r["ending"] != "remembered" and not bool(r.get("spirit_set", false)) and is_present(s, id)

static func spirit_choice(s: GameState, id: String, stay: bool) -> Dictionary:
	if not spirit_choice_available(s, id):
		return s._fail("Not now.")
	var r := v(s, id)
	r["spirit_set"] = true
	if stay:
		r["spirit"] = "stay"
		return s._ok("")
	r["spirit"] = "moved_on"
	r["presence"] = "gone"
	r["ending"] = "remembered"
	if s.partner == id:
		s.partner = ""
		r["commit"] = "remembered"
	if id == "isolde" and s.rooms.has("room_109") and s.rooms["room_109"]["condition"] == "locked":
		s.rooms["room_109"]["condition"] = "dirty"   # the Architect's Room becomes rentable
	return s._ok("")

# ---------- letters, talk selection, objective ----------

static func letter_available(s: GameState, id: String) -> bool:
	var r := v(s, id)
	return int(r["visits"]) > int(r["letter_read"])

static func read_letter(s: GameState, id: String) -> String:
	var r := v(s, id)
	r["letter_read"] = r["visits"]
	s.changed.emit()
	return "%s_letter_%d" % [prefix(id), clampi(int(r["visits"]), 1, int(def(id).get("letters", 3)))]

static func next_talk_node(s: GameState, id: String) -> String:
	var r := v(s, id)
	var p := prefix(id)
	if not r["hint_given"]:
		return "%s_first" % p
	if r["commit"] == "committed":
		return "%s_after_%d" % [p, int(r["talks"]) % 5 + 1]
	if r["ending"] == "dating" or r["route"] == "dating":
		return "%s_love_%d" % [p, int(r["talks"]) % int(def(id).get("love_talks", 5)) + 1]
	return "%s_talk_%d" % [p, int(r["talks"]) % int(def(id).get("talks", 5)) + 1]

static func first_name(id: String) -> String:
	return String(def(id)["name"]).split(" ")[0]

static func objective(s: GameState) -> String:
	for id: String in ids():
		var o := _objective_for(s, id)
		if o != "":
			return o
	return ""

static func _objective_for(s: GameState, id: String) -> String:
	if not introduced(s, id):
		return ""
	var r := v(s, id)
	var nm := first_name(id)
	if not is_present(s, id):
		if r["missed"] and r["presence"] == "stay":
			return "You missed %s. Write to them from the reception desk to rearrange the visit." % nm
		return ""
	if proposal_available(s, id):
		return "The ballroom is ready. You could ask %s the question you have been carrying." % nm
	if ceremony_available(s, id):
		return "The ceremony can be held in the ballroom this evening."
	if keepsake_available(s, id):
		return "%s might want something you found." % nm
	if spirit_choice_available(s, id):
		return "%s's story is nearly told. Ask what she wants now." % nm
	if r["commit"] == "engaged" and not venue_ready(s, id):
		return "Restore the ballroom for the ceremony with %s." % nm
	if future_ready(s, id):
		return "%s wants to talk about the future." % nm
	if invitation_ready(s, id):
		return "%s seems to want a word with you." % nm
	if date_available(s, id):
		return "It is evening. %s might like an evening together." % nm
	if season_date_available(s, id):
		return "It is the season for it. %s would like to mark it with you." % nm
	if friend_ending_available(s, id):
		return "%s has something to say about the future." % nm
	if int(r["talk_day"]) != s.day:
		return "%s is here. Take a moment to talk to them." % nm
	if quest_available(s, id):
		return "%s has something they want to ask you. Speak to them." % nm
	if quest_ready_to_finish(s, id):
		return "You have found everything on %s's list. Tell them." % nm
	if int(r["quest"]) == 1:
		return "Help %s with their search (%d of %d)." % [nm, steps_found(s, id), quest_steps(id).size()]
	return ""
