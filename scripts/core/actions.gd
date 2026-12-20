class_name Actions
## Dialogue actions ("verb:arg:arg") run through core rules, so headless tests can drive story beats
## without the scene. Unknown verbs return false (the content test rejects them up front).

const VERBS := ["rel", "haunt", "flag", "clue", "festival", "endgame"]

static func valid(a: String) -> bool:
	if a == "":
		return true
	var p := a.split(":")
	if p[0] in LEGACY:
		return true
	return p[0] in VERBS and p.size() >= 2

const LEGACY := {"begin_memory": 1, "resolve": 1, "retreat": 1, "viv_quest_start": 1, "viv_quest_finish": 1, "viv_accept": 1,
	"viv_decline": 1, "viv_date": 1, "viv_friend_end": 1, "porter_stay": 1, "porter_leave": 1}

static func run(s: GameState, a: String) -> bool:
	if a == "":
		return true
	var p := a.split(":")
	match p[0]:
		"rel": return _rel(s, p)
		"haunt": return _haunt(s, p)
		"flag":
			s.flags[p[1]] = true
			s.changed.emit()
			return true
		"clue":
			if not s.clues.has(p[1]):
				s.clues.append(p[1])
			s.changed.emit()
			return true
		"festival":
			var key := "%s_y%d" % [p[1], Calendar.year(s.day)]
			if not s.festivals_seen.has(key):
				s.festivals_seen.append(key)
			s.changed.emit()
			return true
		"endgame": return _endgame(s, p)
	return false

static func _rel(s: GameState, p: PackedStringArray) -> bool:
	var verb := p[1]
	if verb == "part":
		return bool(Rel.part(s)["ok"])
	var id := p[2] if p.size() > 2 else ""
	if not Rel.ids().has(id):
		return false
	var r: Dictionary
	match verb:
		"quest_start": r = Rel.quest_start(s, id)
		"quest_finish": r = Rel.quest_finish(s, id)
		"accept": r = Rel.answer_invitation(s, id, true)
		"decline": r = Rel.answer_invitation(s, id, false)
		"date": r = Rel.hold_date(s, id)
		"season_date": r = Rel.hold_season_date(s, id)
		"friend_end": r = Rel.do_friend_ending(s, id)
		"future": r = Rel.ask_future(s, id, p[3] if p.size() > 3 else "not_yet")
		"propose": r = Rel.make_proposal(s, id)
		"ceremony": r = Rel.hold_ceremony(s, id)
		"keepsake": r = Rel.deliver_keepsake(s, id)
		"stay": r = Rel.spirit_choice(s, id, true)
		"moveon": r = Rel.spirit_choice(s, id, false)
		"step":
			return Rel.record_step(s, id, p[3] if p.size() > 3 else "")
		_: return false
	return bool(r["ok"])

static func _haunt(s: GameState, p: PackedStringArray) -> bool:
	var id := p[2] if p.size() > 2 else ""
	match p[1]:
		"reach_end":
			return bool((Porter.reach_end(s) if id == "porter" else Haunting.reach_end(s, id))["ok"])
		"choose":
			var ch := p[3] if p.size() > 3 else ""
			if id == "porter":
				return bool(Porter.choose(s, ch == "stay")["ok"])
			return bool(Haunting.choose(s, id, ch)["ok"])
	return false

static func _endgame(s: GameState, p: PackedStringArray) -> bool:
	match p[1]:
		"legacy": return bool(Endgame.choose_legacy(s, p[2] if p.size() > 2 else "")["ok"])
		"stage":
			s.endgame["stage"] = p[2] if p.size() > 2 else "none"
			s.changed.emit()
			return true
	return false
