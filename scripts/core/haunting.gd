class_name Haunting
## Generic haunting state: stage none -> active -> walked -> resolved, plus a "tonight" cue.
## Definitions live in data/content.json "hauntings". Porter and Eleanor keep their own rules;
## this holds the shared state and unlock logic for the Phase 5 hauntings.

const ORDER: Array[String] = ["none", "active", "walked", "resolved"]
## Own their rules and state elsewhere (GameState.haunt_tonight, Porter); content.json only holds their texts.
const SPECIAL: Array[String] = ["eleanor", "porter"]
const MEMORY_PURCHASES := {
	"keeper_mechanism": ["keeper", "rowan", 120],
	"keeper_lens": ["keeper", "lucien", 40],
	"dog_letters": ["dog", "lucien", 15],
}

static func def(id: String) -> Dictionary:
	return Content.data().get("hauntings", {}).get(id, {})

static func st(s: GameState, id: String) -> Dictionary:
	if not s.hauntings.has(id):
		s.hauntings[id] = {"stage": "none", "choice": "", "tonight": false}
	return s.hauntings[id]

static func stage(s: GameState, id: String) -> String:
	return st(s, id)["stage"]

static func at_least(s: GameState, id: String, wanted: String) -> bool:
	return ORDER.find(stage(s, id)) >= ORDER.find(wanted)

static func unlocked(s: GameState, id: String) -> bool:
	return Cond.check(s, def(id).get("unlock", {})) and stage(s, id) != "resolved"

static func ready_for_night(s: GameState, id: String) -> bool:
	var d := def(id)
	return unlocked(s, id) and (d.get("kind") != "memory" or bool(s.flags.get("memory_object_" + id, false)))

static func record_memory_clue(s: GameState, id: String, clue: String) -> Dictionary:
	var d := def(id)
	var clues: Dictionary = d.get("clues", {}) if d.get("kind") == "memory" else {}
	if not clues.has(clue) or not unlocked(s, id):
		return s._fail("")
	if clue == "dog_letters" and not bool(s.flags.get("dog_letters_paid", false)):
		return s._fail("")
	if id == "keeper" and clue in ["keeper_log_1", "keeper_log_2"] and not s.clues.has(clue) and not keeper_page_available(s, clue):
		return s._fail("")
	if id == "keeper" and not s.clues.has(clue):
		var following: String = {"keeper_nell": "keeper_log_1", "keeper_log_1": "keeper_log_2"}.get(clue, "")
		if following != "":
			s.flags[following + "_at"] = _next_low(s.day, s.minute)
	return s.inspect_clue(clue)

static func buy_memory_part(s: GameState, part: String, seller: String) -> Dictionary:
	var offer: Array = MEMORY_PURCHASES.get(part, [])
	if offer.is_empty() or seller != offer[1] or not unlocked(s, offer[0]) or not Clock.shop_open(s):
		return s._fail("")
	var key := part + "_paid" if part == "dog_letters" else part
	if s.flags.get(key, false):
		return s._fail("")
	var cost: int = offer[2]
	if s.cash < cost:
		return s._fail("That costs %d coins. You have %d." % [cost, s.cash])
	s.cash -= cost
	s.flags[key] = true
	if part == "dog_letters":
		return record_memory_clue(s, "dog", part)
	return s._ok("")

static func open_conjuror_trunk(s: GameState) -> Dictionary:
	if not unlocked(s, "conjuror") or s.flags.get("conjuror_trunk", false):
		return s._fail("")
	for clue: String in ["trick_ledger", "trick_teacup", "trick_piano"]:
		if not s.clues.has(clue):
			return s._fail("")
	s.flags["conjuror_trunk"] = true
	return s._ok("")

static func keeper_page_available(s: GameState, clue: String) -> bool:
	var when: int = int(s.flags.get(clue + "_at", -1))
	return when >= 0 and not s.clues.has(clue) and _business_minute(s.day, s.minute) >= when

static func _business_minute(day: int, minute: int) -> int:
	return day * 1440 + minute

## Once washed up, a page persists even if the player skipped the low tide.
static func _next_low(day: int, minute: int) -> int:
	for d: int in range(day, day + 3):
		var first := minute + 1 if d == day else Balance.DAY_START
		for m: int in range(first, Balance.DAY_END):
			if Shore.is_low(d, m) and (m == Balance.DAY_START or not Shore.is_low(d, m - 1)):
				return _business_minute(d, m)
	return -1

static func keeper_windows(s: GameState) -> Array[String]:
	var windows: Array[String] = []
	for room: String in s.rooms:
		if s.room_condition(room) != "locked":
			windows.append(room)
	for wing: String in Content.data().get("wings", {}):
		if Wings.restored(s, wing):
			windows.append(wing)
	return windows

static func answer_keeper(s: GameState, count: int) -> Dictionary:
	if resume_point(s, "keeper") != "choice":
		return s._fail("")
	if count != keeper_windows(s).size():
		return s._fail("Count again. The west wing has its own row.")
	return _resolve(s, "keeper", "counted")

static func answer_conjuror(s: GameState, sequence: Array) -> Dictionary:
	if resume_point(s, "conjuror") != "choice":
		return s._fail("")
	if sequence != ["silk", "lantern", "dove_cage"]:
		return s._fail("The silk always goes first.")
	return _resolve(s, "conjuror", "sequence")

static func place_memory_object(s: GameState, id: String, prop: String) -> Dictionary:
	var d := def(id)
	var key := "memory_object_" + id
	if d.get("kind") != "memory" or not unlocked(s, id) or bool(s.flags.get(key, false)):
		return s._fail("")
	var object: Dictionary = d.get("object", {})
	if String(object.get("prop", "")) != prop or prop.is_empty() or not Cond.check(s, object.get("requires", {})):
		return s._fail("")
	for clue: String in d.get("clues", {}):
		if not s.clues.has(clue):
			return s._fail("")
	s.flags[key] = true
	return s._ok("")

## Called when night falls: sets tonight cues for every unlocked haunting.
static func on_night(s: GameState) -> Array:
	var cues: Array = []
	for id: String in Content.data().get("hauntings", {}):
		if id in SPECIAL:
			continue   # Eleanor and the Porter keep their own cue logic (haunt_ready, Porter.unlocked)
		if not st(s, id)["tonight"] and ready_for_night(s, id) and String(def(id).get("night_cue", "")) != "":
			st(s, id)["tonight"] = true
			cues.append(def(id).get("night_cue", ""))
	return cues

static func clear_tonight(s: GameState) -> void:
	for id: String in s.hauntings:
		s.hauntings[id]["tonight"] = false

static func tonight(s: GameState, id: String) -> bool:
	return bool(st(s, id)["tonight"]) and s.is_night() and stage(s, id) != "resolved"

## What the haunting offers right now: "open" (begin or restart the set piece), "choice" (it was
## left at stage "walked", e.g. "Step back into the hall."; offer the choice again) or "" (nothing).
## Same night and every later night: `tonight` is re-armed at 21:00 while the haunting is unresolved.
static func resume_point(s: GameState, id: String) -> String:
	if not tonight(s, id):
		return ""
	match stage(s, id):
		"none", "active": return "open"
		"walked": return "choice"
	return ""

static func enter(s: GameState, id: String) -> Dictionary:
	if not tonight(s, id):
		return s._fail("Nothing stirs.")
	if stage(s, id) == "none":
		st(s, id)["stage"] = "active"
	return s._ok("")

static func reach_end(s: GameState, id: String) -> Dictionary:
	if stage(s, id) != "active":
		return s._fail("")
	st(s, id)["stage"] = "walked"
	if def(id).get("kind") == "memory":
		return s._ok("")  # authored memory clues come from their own sources
	for c: String in def(id).get("clues", []):
		if not s.clues.has(c):
			s.clues.append(c)
	return s._ok("")

## Resolve with a named choice from the definition: rewards are clues, relics, flags (once each).
static func choose(s: GameState, id: String, choice: String) -> Dictionary:
	if id in ["keeper", "conjuror"]:
		return s._fail("")  # these puzzles validate their actual answer, not a choice ID
	return _resolve(s, id, choice)

static func _resolve(s: GameState, id: String, choice: String) -> Dictionary:
	if stage(s, id) != "walked":
		return s._fail("Not ready to answer.")
	var d := def(id)
	var ch: Dictionary = d.get("choices", {}).get(choice, {})
	if ch.is_empty():
		return s._fail("Unknown choice.")
	if d.get("kind") == "memory":
		if not tonight(s, id):
			return s._fail("")
		if not bool(ch.get("correct", false)):
			return s._fail(String(ch.get("hint", "")))
		ch = d.get("rewards", {})
	st(s, id)["stage"] = "resolved"
	st(s, id)["choice"] = choice
	st(s, id)["tonight"] = false
	for c: String in ch.get("clues", []):
		if not s.clues.has(c):
			s.clues.append(c)
	for r: String in ch.get("relics", []):
		if not s.relics.has(r):
			s.relics.append(r)
	for f: String in ch.get("flags", []):
		s.flags[f] = true
	if d.get("kind") == "memory":
		for item: String in ch.get("furniture", []):
			if not s.owned_furniture.has(item):
				s.owned_furniture.append(item)
	return s._ok(String(d.get("done_msg", "")))

# ---------- the soft deadline: what is waiting tonight, and how the player is told ----------

static func place(id: String) -> String:
	return String(def(id).get("place", id))

## Every haunting the player can still visit tonight, in a stable order: Eleanor, the Porter, then
## the generic hauntings in content order. Eleanor only counts while Room 103 is free to enter.
static func pending_tonight(s: GameState) -> Array[String]:
	var out: Array[String] = []
	if not s.is_night():
		return out
	if s.can_enter_memory():
		out.append("eleanor")
	if Porter.tonight(s):
		out.append("porter")
	for id: String in Content.data().get("hauntings", {}):
		if not id in SPECIAL and tonight(s, id):
			out.append(id)
	return out

## Hauntings that will arm at the next 21:00 (the day's "Tonight from 21:00" line).
static func upcoming(s: GameState) -> Array[String]:
	var out: Array[String] = []
	if s.haunt_ready():
		out.append("eleanor")
	if Porter.unlocked(s):
		out.append("porter")
	for id: String in Content.data().get("hauntings", {}):
		if not id in SPECIAL and ready_for_night(s, id) and String(def(id).get("night_cue", "")) != "":
			out.append(id)
	return out

static func _places(ids: Array[String]) -> String:
	var names: Array[String] = []
	for id: String in ids:
		names.append(place(id))
	return ", ".join(names)

## The night objective: one line per haunting if alone, otherwise a short list of places.
static func night_objective(s: GameState) -> String:
	var ids: Array[String] = []
	for id: String in pending_tonight(s):
		if id == "eleanor" and s.memory_stage == "active":
			continue   # already inside her memory: the memory's own objective applies
		ids.append(id)
	if ids.is_empty():
		return ""
	if ids.size() == 1:
		return String(def(ids[0]).get("objective", "%s is waiting. Go before 01:00." % place(ids[0])))
	return "Before 01:00: %s." % _places(ids)

static func day_objective(s: GameState) -> String:
	if s.is_night():
		return ""
	var ids := upcoming(s)
	if ids.is_empty():
		return ""
	var line := "Tonight from 21:00: %s." % _places(ids)
	if ids.size() == 1 and s.minute < Balance.NIGHT_START:
		line += " Rest on the lobby bench if you like."
	return line

## 23:00: speaks only while something is pending.
static func late_note(s: GameState) -> String:
	var ids := pending_tonight(s)
	if ids.is_empty():
		return ""
	var names := _places(ids)
	return "The night is getting on. %s will not wait past one." % (names.substr(0, 1).to_upper() + names.substr(1))

## Morning after a miss. Derived from the ids sleep() reports; nothing is saved.
static func missed_note(ids: Array) -> String:
	if ids.is_empty():
		return ""
	if ids.size() == 1:
		return String(def(ids[0]).get("missed", "%s went unvisited. It will return tonight." % place(ids[0])))
	var typed: Array[String] = []
	for id: String in ids:
		typed.append(id)
	var names := _places(typed)
	return "%s went unvisited. They will return tonight." % (names.substr(0, 1).to_upper() + names.substr(1))

## True while the 23:00 warning applies, for the HUD clock tint.
static func late_now(s: GameState) -> bool:
	return s.minute >= Balance.HAUNT_WARN and not pending_tonight(s).is_empty()
