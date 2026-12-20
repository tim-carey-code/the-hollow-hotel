class_name Romance
## Phase 4 compatibility wrapper: Vivienne's route, now running on the data-driven Rel.
## Kept so existing tests and callers keep working; new code should call Rel directly.

const ID := "vivienne"
const CLUES := ["corridor", "sketch", "panel"]

static func default_state(next_visit: int = Balance.FIRST_VISIT_DAY) -> Dictionary:
	var d := Rel.default_state(ID, next_visit)
	d["introduced"] = true
	return d

static func ensure(s: GameState) -> Dictionary:
	var d := Rel.ensure(s, ID)
	d["introduced"] = true
	return d

static func v(s: GameState) -> Dictionary:
	return ensure(s)

static func stage_name(r: Dictionary) -> String:
	return Rel.stage_name(r)

static func room(s: GameState) -> String:
	return Rel.room(s, ID)

static func is_present(s: GameState) -> bool:
	return Rel.is_present(s, ID)

static func on_missed(s: GameState) -> void:
	return Rel.on_missed(s, ID)

static func on_checkout(s: GameState) -> void:
	return Rel.on_checkout(s, ID)

static func reschedule(s: GameState) -> Dictionary:
	return Rel.reschedule(s, ID)

static func talk(s: GameState) -> Dictionary:
	return Rel.talk(s, ID)

static func give_gift(s: GameState) -> Dictionary:
	return Rel.give_gift(s, ID)

static func quest_available(s: GameState) -> bool:
	return Rel.quest_available(s, ID)

static func quest_start(s: GameState) -> Dictionary:
	return Rel.quest_start(s, ID)

static func quest_ready_to_finish(s: GameState) -> bool:
	return Rel.quest_ready_to_finish(s, ID)

static func quest_finish(s: GameState) -> Dictionary:
	return Rel.quest_finish(s, ID)

static func invitation_ready(s: GameState) -> bool:
	return Rel.invitation_ready(s, ID)

static func answer_invitation(s: GameState, accept: bool) -> Dictionary:
	return Rel.answer_invitation(s, ID, accept)

static func date_available(s: GameState) -> bool:
	return Rel.date_available(s, ID)

static func hold_date(s: GameState) -> Dictionary:
	return Rel.hold_date(s, ID)

static func friend_ending_available(s: GameState) -> bool:
	return Rel.friend_ending_available(s, ID)

static func do_friend_ending(s: GameState) -> Dictionary:
	return Rel.do_friend_ending(s, ID)

static func letter_available(s: GameState) -> bool:
	return Rel.letter_available(s, ID)

static func read_letter(s: GameState) -> String:
	return Rel.read_letter(s, ID)

static func next_talk_node(s: GameState) -> String:
	return Rel.next_talk_node(s, ID)

static func is_visit_day(s: GameState) -> bool:
	return Rel.is_visit_day(s, ID)

static func clue_found(s: GameState, id: String) -> bool:
	return Rel.step_found(s, ID, id)

static func record_clue(s: GameState, id: String) -> bool:
	return Rel.record_step(s, ID, id)

static func clues_found(s: GameState) -> int:
	return Rel.steps_found(s, ID)

static func objective(s: GameState) -> String:
	return Rel.objective(s)

static func gift_value(item: String) -> int:
	return Rel.gift_value(ID, item)
