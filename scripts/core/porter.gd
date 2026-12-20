class_name Porter
## The Porter's Corridor haunting (Phase 4). Rules only; the walk itself lives in the world code.
## stage: none -> active (entered once) -> walked (reached the end) -> resolved (choice made).
## No fail state: retreat is always possible and nothing is lost by leaving.

const GAP := 560.0          # corridor walk length in pixels, entrance to cellar door

static func unlocked(s: GameState) -> bool:
	## Needs Eleanor resolved (the player is comfortable with hauntings) and Vivienne's pages.
	return s.memory_stage == "resolved" and bool(Romance.v(s)["hint_given"]) and s.porter_stage != "resolved"

static func tonight(s: GameState) -> bool:
	return s.porter_tonight and s.is_night() and s.porter_stage != "resolved"

static func enter(s: GameState) -> Dictionary:
	if not tonight(s):
		return s._fail("The cupboard is only a cupboard.")
	if s.porter_stage == "none":
		s.porter_stage = "active"
	return s._ok("")

static func reach_end(s: GameState) -> Dictionary:
	if s.porter_stage != "active":
		return s._fail("")
	s.porter_stage = "walked"
	if not s.clues.has("clue_porter"):
		s.clues.append("clue_porter")
	return s._ok("")

static func choose(s: GameState, stay: bool) -> Dictionary:
	if s.porter_stage != "walked":
		return s._fail("Ambrose is not ready to answer.")
	s.porter_stage = "resolved"
	s.porter_choice = "stay" if stay else "leave"
	s.porter_tonight = false
	for c: String in ["clue_cellar_orders", "clue_lamps_ritual"]:
		if not s.clues.has(c):
			s.clues.append(c)
	if stay:
		s.flags["porter_on_duty"] = true
	elif not s.relics.has("lamp_key"):
		s.relics.append("lamp_key")
	return s._ok("Ambrose Quill's story is complete.")

static func on_duty(s: GameState) -> bool:
	return s.porter_stage == "resolved" and s.porter_choice == "stay"

## Hint line shown by the night porter after he stays: the hotel's next useful step.
static func night_hint(s: GameState) -> String:
	var o := s.objective()
	return o if o != "" else "All is quiet, as it should be."

static func objective(s: GameState) -> String:
	if s.porter_stage == "resolved":
		return ""
	if tonight(s):
		return "A thin line of light shows under the linen cupboard door. Open it."
	if unlocked(s):
		return "Something strange waits behind the linen cupboard. Wait for nightfall."
	return ""
