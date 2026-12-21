class_name Haunting
## Generic haunting state: stage none -> active -> walked -> resolved, plus a "tonight" cue.
## Definitions live in data/content.json "hauntings". Porter and Eleanor keep their own rules;
## this holds the shared state and unlock logic for the Phase 5 hauntings.

const ORDER: Array[String] = ["none", "active", "walked", "resolved"]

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

## Called when night falls: sets tonight cues for every unlocked haunting.
static func on_night(s: GameState) -> Array:
	var cues: Array = []
	for id: String in Content.data().get("hauntings", {}):
		if id == "porter":
			continue   # the Porter keeps its own cue logic (Porter.unlocked)
		if not st(s, id)["tonight"] and unlocked(s, id) and String(def(id).get("night_cue", "")) != "":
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
	for c: String in def(id).get("clues", []):
		if not s.clues.has(c):
			s.clues.append(c)
	return s._ok("")

## Resolve with a named choice from the definition: rewards are clues, relics, flags (once each).
static func choose(s: GameState, id: String, choice: String) -> Dictionary:
	if stage(s, id) != "walked":
		return s._fail("Not ready to answer.")
	var d := def(id)
	var ch: Dictionary = d.get("choices", {}).get(choice, {})
	if ch.is_empty():
		return s._fail("Unknown choice.")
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
	return s._ok(String(d.get("done_msg", "")))
