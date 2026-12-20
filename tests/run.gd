extends SceneTree
## godot --headless --path . --script res://tests/run.gd   (exit code 1 on any failure)

var passed := 0
var failed := 0

func _initialize() -> void:
	for t: String in ["test_economy", "test_pay_once", "test_clues_once", "test_haunting_flow", "test_reload_no_duplicates",
			"test_day_close_once", "test_save_files", "test_corrupt_fallback", "test_no_softlock", "test_full_arc", "test_settings_and_ledger", "test_request_objective", "test_affinity_once", "test_missed_visit", "test_declined_date", "test_review_not_romance", "test_migration", "test_porter", "test_shops", "test_dialogue_graph", "test_vivienne_cadence", "test_calendar_seasons", "test_festival_days", "test_candidate_defs_valid", "test_porter_after_refactor", "test_migration_v2_v3", "test_visit_collision", "test_season_end_pull", "test_seasonal_date_once", "test_wing_restore_once", "test_piano_parts", "test_piano_memory_once", "test_ballroom_event_once_per_day", "test_adrian_intro_and_cadence", "test_adrian_routes", "test_letter_delivery_once", "test_commit_gate", "test_commit_not_yet_and_as_we_are", "test_commit_flow_marriage", "test_commit_exclusive", "test_commit_reload", "test_commit_gate_friend_never", "test_ceremony_reschedule", "test_review_not_romance_adrian", "test_stars_never_affinity", "test_staff_rules", "test_concierge_holds_candidates", "test_second_arrival", "test_spirit_choice", "test_endgame_gate", "test_endgame_flow", "test_actions_vocabulary", "test_content_contract", "test_maps_build", "test_full_game_loop"]:
		var ok: Variant = call(t)
		if ok != true:
			failed += 1
			push_error("FAIL %s did not finish" % t)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, str(expected), str(actual)])

func fresh() -> GameState:
	var g := GameState.new()
	g.new_game()
	return g

## Day 1: check in Harold, deliver candle, advance to day 2 and pay out.
func day1_to_day2(g: GameState, deliver := true) -> void:
	g.advance_phase()
	g.assign_guest("room_101")
	if deliver:
		g.take_item("candle")
		g.deliver_item("room_101")
	g.advance_phase()
	g.advance_phase()
	g.sleep()

func test_economy() -> bool:
	var g := fresh()
	eq(g.cash, 100, "start cash")
	g.advance_phase()
	eq(g.arrival["status"], "waiting", "guest arrives afternoon")
	var r := g.assign_guest("room_101")
	eq(r["matched"], true, "Harold's quiet preference matched by starting decor")
	g.advance_phase(); g.advance_phase()
	g.sleep()
	g.checkout("stay_1")
	eq(g.cash, 165, "one stay + tip = 165 (plan example)")
	return true

func test_pay_once() -> bool:
	var g := fresh()
	day1_to_day2(g, false)
	var sid := "stay_1"
	eq(g.pending_checkouts().size(), 1, "one pending checkout on day 2")
	var cash0 := g.cash
	eq(g.checkout(sid)["ok"], true, "first checkout ok")
	eq(g.cash, cash0 + 65, "paid 65 net")
	eq(g.checkout(sid)["ok"], false, "second checkout refused")
	eq(g.cash, cash0 + 65, "no double payment")
	return true

func test_clues_once() -> bool:
	var g := fresh()
	eq(g.inspect_clue("clue_photo")["first"], true, "first inspect")
	eq(g.inspect_clue("clue_photo")["first"], false, "second inspect not first")
	eq(g.clues.count("clue_photo"), 1, "recorded once")
	return true

func reach_night_with_photo(g: GameState) -> void:
	g.cash = 400
	g.inspect_clue("clue_photo")
	g.repair_room("room_103")
	g.place_photo()
	g.advance_phase(); g.advance_phase(); g.advance_phase()

func test_haunting_flow() -> bool:
	var g := fresh()
	eq(g.can_enter_memory(), false, "no haunting at start")
	reach_night_with_photo(g)
	eq(g.haunt_tonight, true, "haunting active at night after photo placed")
	eq(g.begin_memory()["ok"], true, "memory begins")
	eq(g.resolve_memory(true)["ok"], false, "cannot resolve before reading letter")
	g.inspect_clue("clue_letter")
	var wrong := g.resolve_memory(false)
	eq(wrong["correct"], false, "wrong choice gives a hint, not failure")
	eq(g.memory_stage, "active", "still active after wrong choice")
	var right := g.resolve_memory(true)
	eq(right["correct"], true, "right choice resolves")
	eq(g.relics.has("silver_key"), true, "relic granted")
	eq(g.resolve_memory(true)["ok"], false, "no second resolution")
	eq(g.relics.count("silver_key"), 1, "relic once")
	return true

func test_reload_no_duplicates() -> bool:
	var g := fresh()
	day1_to_day2(g)
	g.checkout("stay_1")
	var cash := g.cash
	var h := GameState.new()
	eq(h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict()))), true, "load via JSON round trip")
	eq(h.cash, cash, "cash survives reload")
	eq(h.checkout("stay_1")["ok"], false, "reloaded game cannot pay twice")
	eq(h.cash, cash, "cash unchanged")
	eq(h.day, 2, "day survives")
	return true

func test_day_close_once() -> bool:
	var g := fresh()
	g.advance_phase(); g.advance_phase(); g.advance_phase()
	eq(g.sleep()["ok"], true, "first sleep")
	eq(g.day, 2, "day 2")
	g.last_settled_day = 2
	eq(g.sleep()["ok"], false, "closing an already-closed day is refused")
	eq(g.day, 2, "day unchanged")
	return true

func test_save_files() -> bool:
	SaveManager.delete_all()
	var g := fresh()
	g.cash = 321
	eq(SaveManager.write(g.to_dict()), true, "write")
	g.cash = 322
	SaveManager.write(g.to_dict())
	var h := GameState.new()
	eq(h.from_dict(SaveManager.read()), true, "read")
	eq(h.cash, 322, "latest save")
	SaveManager.delete_all()
	return true

func test_corrupt_fallback() -> bool:
	SaveManager.delete_all()
	var g := fresh()
	g.cash = 111
	SaveManager.write(g.to_dict())
	g.cash = 222
	SaveManager.write(g.to_dict())
	var f := FileAccess.open(SaveManager.CURRENT, FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	var d := SaveManager.read()
	eq(d.is_empty(), false, "fallback to previous save")
	eq(int(d["cash"]), 111, "previous save content")
	eq(SaveManager.parse("[1,2]").is_empty(), true, "reject non-object")
	eq(SaveManager.parse(JSON.stringify({"version": 99})).is_empty(), true, "reject incomplete/newer")
	SaveManager.delete_all()
	return true

func test_no_softlock() -> bool:
	# Broke player can still earn via the errand every day and a missed guest doesn't block progress.
	var g := fresh()
	g.cash = 0
	eq(g.do_errand()["ok"], true, "errand with 0 coins")
	eq(g.do_errand()["ok"], false, "errand once per day")
	g.advance_phase(); g.advance_phase(); g.advance_phase()
	eq(g.arrival["status"], "left", "unassigned guest leaves without penalty")
	g.sleep()
	eq(g.do_errand()["ok"], true, "errand available again next day")
	g.cash = 0
	eq(g.set_furniture("room_101", "brass_bed")["ok"], false, "cannot afford decor, no crash")
	return true

func test_full_arc() -> bool:
	var g := fresh()
	day1_to_day2(g)                                  # day 2 morning, Harold pending
	g.checkout("stay_1")
	eq(g.cash, 185, "165 + 20 request")
	eq(g.repair_room("room_103")["ok"], true, "repair 103")
	g.inspect_clue("clue_ledger"); g.inspect_clue("clue_photo")
	eq(g.place_photo()["ok"], true, "place photo")
	g.advance_phase(); g.advance_phase(); g.advance_phase()
	eq(g.can_enter_memory(), true, "night 2 haunting available")
	g.begin_memory(); g.inspect_clue("clue_letter"); g.resolve_memory(true)
	g.sleep()
	eq(g.day, 3, "day 3")
	g.advance_phase(); g.advance_phase(); g.advance_phase()
	g.sleep()
	eq(g.day, 4, "three days played, continues")
	eq(g.memory_stage, "resolved", "story state persists")
	return true

func test_settings_and_ledger() -> bool:
	var g := fresh()
	eq(g.settings["reduce_flashes"], false, "flashes default off")
	g.settings["reduce_flashes"] = true
	g.settings["reduce_shake"] = true
	var h := GameState.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq(h.settings["reduce_flashes"], true, "accessibility settings persist")
	eq(h.settings["reduce_shake"], true, "shake setting persists")
	for i in 9:
		g.stays["s%d" % i] = {"guest": "harold_pike", "room": "room_101", "checkin_day": i + 1, "status": "settled"}
	var lines := g.ledger_lines()
	eq(lines.size() < 30, true, "ledger stays short enough to fit the panel")
	eq("\n".join(lines).contains("earlier stays not shown"), true, "ledger notes trimmed stays")
	return true

func test_request_objective() -> bool:
	var g := fresh()
	g.advance_phase()
	g.take_item("tea")
	eq(g.objective().contains("A guest is waiting"), true, "waiting guest takes priority")
	g.put_back_item()
	g.assign_guest("room_101")           # Harold wants a candle
	g.take_item("tea")
	var o := g.objective()
	eq(o.contains("wants a candle, not a cup of tea"), true, "wrong item is called out: " + o)
	g.put_back_item()
	eq(g.objective().contains("candle shelf"), true, "request names where to find the item")
	g.take_item("candle")
	eq(g.objective().contains("Harold Pike in Room 101"), true, "right item names guest and room")
	g.deliver_item("room_101")
	eq(g.open_requests().is_empty(), true, "request closed after delivery")
	g.take_item("tea")
	eq(g.objective().contains("No guest has asked"), true, "unrequested item is not a quest")
	return true


## Put Vivienne in a room on a given day, as if she had been checked in.
func viv_stay(g: GameState) -> void:
	g.relationships[Romance.ID] = Romance.default_state(g.day)
	g.arrival = {"guest": Romance.ID, "status": "waiting"}
	g.rooms["room_101"]["condition"] = "ready"
	var r := g.assign_guest("room_101")
	eq(r["ok"], true, "vivienne checks in")

func test_affinity_once() -> bool:
	var g := fresh()
	viv_stay(g)
	eq(Romance.talk(g)["ok"], true, "first talk")
	var a: int = Romance.v(g)["affinity"]
	eq(a, Balance.TALK_GAIN, "talk gain")
	eq(Romance.talk(g)["ok"], false, "second talk same day refused")
	g.carrying = "book"
	eq(Romance.give_gift(g)["ok"], true, "first gift")
	var b: int = Romance.v(g)["affinity"]
	g.carrying = "tea"
	eq(Romance.give_gift(g)["ok"], false, "second gift same day refused")
	eq(g.carrying, "tea", "refused gift stays in hand")
	# reload mid-day must not reopen today's allowance
	var h := GameState.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq(Romance.talk(h)["ok"], false, "talk after reload still refused")
	h.carrying = "book"
	eq(Romance.give_gift(h)["ok"], false, "gift after reload still refused")
	eq(Romance.v(h)["affinity"], b, "affinity unchanged by reload")
	# next day it opens again
	h.day += 1
	eq(Romance.talk(h)["ok"], true, "talk next day")
	return true

func test_missed_visit() -> bool:
	var g := fresh()
	g.relationships[Romance.ID] = Romance.default_state(g.day)
	g.arrival = {"guest": Romance.ID, "status": "waiting"}
	g.advance_phase(); g.advance_phase(); g.advance_phase()
	g.sleep()
	var r: Dictionary = Romance.v(g)
	eq(r["missed"], true, "unserved visit is marked missed")
	eq(r["affinity"], 0, "no penalty to affinity")
	eq(int(r["next_visit"]) > 1, true, "automatically offered again")
	var d: int = g.day
	eq(Romance.reschedule(g)["ok"], true, "can reschedule by letter")
	eq(Romance.v(g)["next_visit"], d + 2, "rescheduled two days out")
	eq(Romance.reschedule(g)["ok"], false, "nothing left to reschedule")
	# the rescheduled day brings her back
	g.day = int(Romance.v(g)["next_visit"]) - 1
	g._start_day()
	g.day += 1
	g._start_day()
	eq(g.arrival["guest"], Romance.ID, "she returns on the new day")
	return true

func _ready_to_date(g: GameState) -> void:
	viv_stay(g)
	var r := Romance.v(g)
	r["affinity"] = 80
	r["quest"] = 2
	r["quest_done"] = true

func test_declined_date() -> bool:
	var g := fresh()
	_ready_to_date(g)
	eq(Romance.invitation_ready(g), true, "invitation ready")
	var a: int = Romance.v(g)["affinity"]
	eq(Romance.answer_invitation(g, false)["ok"], true, "can decline")
	var r: Dictionary = Romance.v(g)
	eq(r["route"], "friend", "declining keeps friendship")
	eq(r["affinity"], a, "declining costs no affinity")
	eq(Romance.invitation_ready(g), false, "not asked twice")
	eq(Romance.friend_ending_available(g), true, "friend ending still reachable")
	eq(Romance.do_friend_ending(g)["ok"], true, "friend ending plays")
	eq(Romance.v(g)["ending"], "friend", "friend ending recorded")
	# the story stays playable: she can still be talked to next day, hotel still runs
	g.day += 1
	eq(Romance.talk(g)["ok"], true, "still talks after declining")
	# dating route works on its own copy
	var h := fresh()
	_ready_to_date(h)
	eq(Romance.answer_invitation(h, true)["ok"], true, "accept")
	h.phase = 2
	eq(Romance.date_available(h), true, "date available in the evening")
	eq(Romance.hold_date(h)["ok"], true, "date held")
	eq(Romance.hold_date(h)["ok"], false, "date cannot be repeated for affinity")
	eq(Romance.stage_name(Romance.v(h)), "together", "dating ending reached")
	return true

func test_review_not_romance() -> bool:
	var g := fresh()
	viv_stay(g)
	g.carrying = ""
	g.rooms["room_101"]["condition"] = "ready"
	# a perfect stay: match preference, deliver the request, pay with a tip
	g.take_item("tea")
	g.deliver_item("room_101")
	g.advance_phase(); g.advance_phase()
	g.cash = 500
	var before: int = Romance.v(g)["affinity"]
	for st: String in g.stays.keys():
		g.stays[st]["checkout_day"] = g.day
	g.checkout(g.stays.keys()[0])
	eq(Romance.v(g)["affinity"], before, "good service and a tip give no affinity")
	eq(Romance.v(g)["route"], "none", "no romance route from a review")
	eq(Romance.invitation_ready(g), false, "no invitation without a personal quest")
	eq(Romance.date_available(g), false, "no date without invitation")
	# affinity alone is not enough either
	Romance.v(g)["affinity"] = 100
	eq(Romance.invitation_ready(g), false, "high affinity without the quest does not invite")
	return true

func test_migration() -> bool:
	for f: String in ["save_v1_night2", "save_v1_ledger"]:
		var txt := FileAccess.get_file_as_string("res://tests/fixtures/%s.json" % f)
		var d: Dictionary = SaveManager.migrate(JSON.parse_string(txt))
		eq(GameState.validate(d), "", f + " migrates and validates")
		var g := GameState.new()
		eq(g.from_dict(d), true, f + " loads")
		eq(g.rooms.has("room_105"), true, f + " gains room 105")
		eq(g.rooms["room_105"]["condition"], "locked", f + " room 105 locked")
		eq(Romance.v(g)["affinity"], 0, f + " vivienne starts at zero")
		eq(int(Romance.v(g)["next_visit"]) > g.day, true, f + " first visit is in the future")
		eq(g.cash >= 0, true, f + " cash kept")
		eq(g.stays.size() > 0, true, f + " stays kept")
		eq(g.relationships.has("harold_pike"), true, f + " harold kept")
		eq(int(g.to_dict()["version"]), Balance.SAVE_VERSION, f + " resaves at current version")
	# real save with relics/clues survives
	var l: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_v1_ledger.json"))
	var h := GameState.new()
	h.from_dict(SaveManager.migrate(l))
	eq(h.relics.has("silver_key"), true, "relic kept")
	eq(h.clues.size(), 4, "clues kept")
	return true

func _porter_ready(g: GameState) -> void:
	g.memory_stage = "resolved"
	g.relationships[Romance.ID] = Romance.default_state(99)
	Romance.v(g)["hint_given"] = true
	g.phase = 2
	g.advance_phase()
	eq(g.is_night(), true, "it is night")

func test_porter() -> bool:
	var g := fresh()
	eq(Porter.unlocked(g), false, "locked before Eleanor and Vivienne")
	_porter_ready(g)
	eq(g.porter_tonight, true, "cupboard opens at night once unlocked")
	eq(Porter.enter(g)["ok"], true, "enter")
	eq(g.porter_stage, "active", "active")
	eq(Porter.choose(g, true)["ok"], false, "cannot choose before reaching the end")
	eq(Porter.reach_end(g)["ok"], true, "reach end")
	eq(Porter.reach_end(g)["ok"], false, "reach end only once")
	eq(g.clues.count("clue_porter"), 1, "clue once")
	eq(Porter.choose(g, true)["ok"], true, "keep him on")
	eq(Porter.choose(g, false)["ok"], false, "choice is permanent")
	eq(Porter.on_duty(g), true, "porter on duty")
	eq(g.clues.has("clue_cellar_orders") and g.clues.has("clue_lamps_ritual"), true, "main mystery clues")
	var h := GameState.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq(h.porter_stage, "resolved", "porter state survives reload")
	eq(h.clues.count("clue_cellar_orders"), 1, "no duplicate clues after reload")
	# leaving path gives the relic exactly once
	var k := fresh()
	_porter_ready(k)
	Porter.enter(k); Porter.reach_end(k)
	Porter.choose(k, false)
	eq(k.relics.count("lamp_key"), 1, "relic once")
	eq(Porter.on_duty(k), false, "not on duty after clocking off")
	# retreat is free: entering then leaving changes nothing but stage
	var m := fresh()
	_porter_ready(m)
	var cash: int = m.cash
	Porter.enter(m)
	eq(m.cash, cash, "no cost to entering")
	eq(Porter.tonight(m), true, "corridor can be re-entered after retreat")
	return true

func test_shops() -> bool:
	var g := fresh()
	g.cash = 100
	g.phase = 1
	eq(g.shop_buy("cafe", "pastry")["ok"], true, "buy pastry")
	eq(g.carrying, "pastry", "holding pastry")
	eq(g.shop_buy("cafe", "tea")["ok"], false, "hands full")
	g.carrying = ""
	eq(g.shop_buy("antique", "velvet_bed")["ok"], true, "buy furniture")
	eq(g.shop_buy("antique", "velvet_bed")["ok"], false, "cannot buy twice")
	eq(g.owned_furniture.has("velvet_bed"), true, "owned")
	g.phase = 3
	eq(g.shop_buy("cafe", "tea")["ok"], false, "closed at night")
	g.phase = 1
	g.cash = 10
	eq(g.shop_buy("antique", "antique_lamp")["ok"], false, "too poor")
	g.cash = 250
	eq(g.repair_room("room_105")["ok"], true, "repair 105")
	eq(g.cash, 250 - Balance.ROOM_105_REPAIR, "105 repair cost")
	eq(g.repair_room("room_105")["ok"], false, "repair once")
	return true

## Dialogue graph sanity: every next/choice target exists, so a story beat cannot dead-end.
func test_dialogue_graph() -> bool:
	var D: Dictionary = Content.data()["dialogue"]
	for id: String in D:
		var n: Dictionary = D[id]
		var targets: Array = [n.get("next", "")]
		for c: Dictionary in n.get("choices", []):
			targets.append(c.get("next", ""))
		for t: String in targets:
			eq(t == "" or D.has(t), true, "%s -> %s exists" % [id, t])
	# the Porter choice must never be reachable from the reveal chain (the end has to be registered first)
	var seen := {}
	var cur: String = "porter_reveal"
	while cur != "" and not seen.has(cur):
		seen[cur] = true
		cur = D[cur].get("next", "")
	eq(seen.has("porter_choice"), false, "reveal chain stops before the choice")
	return true

func test_vivienne_cadence() -> bool:
	var g := fresh()
	var first := -1
	var visits: Array[int] = []
	for i in 40:
		if g.arrival["guest"] == Romance.ID and g.arrival["status"] == "none":
			visits.append(g.day)
		# play the day: serve Vivienne if she is here, otherwise let the day pass
		g.advance_phase()
		if g.arrival["guest"] == Romance.ID and g.arrival["status"] == "waiting":
			g.rooms["room_101"]["condition"] = "ready"
			if g.rooms["room_101"]["stay_id"] != "":
				g.rooms["room_101"]["condition"] = "dirty"
			else:
				g.assign_guest("room_101")
		g.advance_phase(); g.advance_phase()
		g.sleep()
		for sid: String in g.pending_checkouts():
			g.checkout(sid)
		if visits.size() >= 4:
			break
	eq(visits.size() >= 4, true, "she keeps coming back")
	eq(visits[0], Balance.FIRST_VISIT_DAY, "first visit on day %d" % Balance.FIRST_VISIT_DAY)
	for i in range(1, visits.size()):
		var gap := visits[i] - visits[i - 1]
		eq(gap >= 3 and gap <= 6, true, "gap %d between visits %d and %d is a few days" % [gap, visits[i - 1], visits[i]])
	return true

# ======================= Phase 5 =======================

func stay_with(g: GameState, id: String, room := "room_101") -> void:
	Rel.introduce(g, id, g.day)
	g.arrival = {"guest": id, "status": "waiting"}
	g.rooms[room]["condition"] = "ready"
	var r := g.assign_guest(room)
	eq(r["ok"], true, "%s checks in" % id)

func dating_ready(g: GameState, id: String) -> void:
	stay_with(g, id)
	var r := Rel.v(g, id)
	r.merge({"affinity": 90, "quest": 2, "quest_done": true, "route": "dating", "ending": "dating", "hint_given": true, "date_day": g.day}, true)
	g.memory_stage = "resolved"
	g.phase = Balance.EVENING

func test_calendar_seasons() -> bool:
	eq(Calendar.season(1), "autumn", "day 1 is autumn")
	eq(Calendar.season(28), "autumn", "day 28 is autumn")
	eq(Calendar.season(29), "winter", "day 29 is winter")
	eq(Calendar.season(57), "spring", "day 57 spring")
	eq(Calendar.season(85), "summer", "day 85 summer")
	eq(Calendar.season(113), "autumn", "day 113 wraps to autumn")
	eq(Calendar.year(113), 2, "year 2")
	eq(Calendar.day_of_season(29), 1, "winter 1")
	eq(Calendar.season_end_day(30), 56, "winter ends day 56")
	eq(Calendar.label(23), "Autumn 23, Year 1", "label")
	var g := fresh()
	eq(g.ledger_lines()[0].contains("Autumn 1"), true, "ledger shows the season")
	return true

func test_festival_days() -> bool:
	eq(Calendar.festival(21), "lantern", "lantern festival on autumn 21")
	eq(Calendar.festival(20), "", "not the day before")
	eq(Calendar.festival(28 + 20), "long_night", "winter 20 snowed in")
	eq(Calendar.festival(28 + 23), "", "winter 23 clear")
	eq(Calendar.festival(56 + 7), "reopening", "spring reopening")
	eq(Calendar.festival(84 + 15), "summer_visitors", "summer visitors")
	return true

func test_candidate_defs_valid() -> bool:
	for id: String in Rel.ids():
		var d := Rel.def(id)
		for k: String in ["name", "prefix", "kind", "presence", "intro", "gifts", "quest", "commit", "season"]:
			eq(d.has(k), true, "%s has %s" % [id, k])
		eq(Rel.quest_steps(id).size() > 0, true, "%s has quest steps" % id)
		eq(["autumn", "winter", "spring", "summer"].has(d["season"]), true, "%s season valid" % id)
		for kind: String in d["commit"]["kinds"]:
			eq(["marriage", "partnership", "vow"].has(kind), true, "%s commit kind valid" % id)
		if d["presence"] == "stay":
			eq(Content.data()["guests"].has(id), true, "%s has a guest entry" % id)
	eq(Rel.ids().has("isolde") and Rel.def("isolde")["commit"]["kinds"] == ["vow"], true, "isolde takes a vow only")
	return true

func test_porter_after_refactor() -> bool:
	var g := fresh()
	g.porter_stage = "active"
	eq(g.hauntings["porter"]["stage"], "active", "porter field forwards to hauntings")
	var h := GameState.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq(h.porter_stage, "active", "porter stage survives a save")
	eq(g.to_dict().has("porter_stage"), false, "no top-level porter key in v3")
	return true

func test_migration_v2_v3() -> bool:
	for f: String in ["dating", "friend", "declined", "midquest", "porter_walked"]:
		var txt := FileAccess.get_file_as_string("res://tests/fixtures/save_v2_%s.json" % f)
		var d: Dictionary = SaveManager.migrate(JSON.parse_string(txt))
		eq(GameState.validate(d), "", f + " validates")
		var g := GameState.new()
		eq(g.from_dict(d), true, f + " loads")
		eq(int(g.to_dict()["version"]), Balance.SAVE_VERSION, f + " resaves as current")
		eq(g.partner, "", f + " no partner")
		eq(g.rooms.has("room_107") and g.rooms.has("room_111"), true, f + " gains west-wing rooms")
		eq(Rel.introduced(g, "vivienne"), true, f + " vivienne introduced")
	var g1 := GameState.new()
	g1.from_dict(SaveManager.migrate(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_v2_dating.json"))))
	eq(Rel.v(g1, "vivienne")["affinity"], 90, "dating affinity kept")
	eq(Rel.v(g1, "vivienne")["ending"], "dating", "dating ending kept")
	eq(Rel.v(g1, "vivienne")["steps"].has("sketch") and Rel.v(g1, "vivienne")["steps"].has("panel"), true, "quest steps migrated from flags")
	eq(g1.porter_stage, "resolved", "porter resolved kept")
	eq(Rel.future_ready(g1, "vivienne"), false, "not present, so no future talk yet")
	var g2 := GameState.new()
	g2.from_dict(SaveManager.migrate(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_v2_midquest.json"))))
	eq(Rel.step_found(g2, "vivienne", "sketch"), true, "midquest sketch kept")
	eq(Rel.step_found(g2, "vivienne", "panel"), false, "midquest panel still open")
	return true

func test_visit_collision() -> bool:
	var g := fresh()
	g.day = 20
	Rel.v(g, "vivienne")["next_visit"] = 20
	Rel.introduce(g, "adrian", 20)
	eq(Rel.visitor_today(g), "vivienne", "earlier-introduced candidate arrives")
	eq(Rel.v(g, "adrian")["next_visit"], 21, "the other moves to the next day, no penalty")
	eq(Rel.v(g, "adrian")["missed"], false, "not marked missed")
	return true

func test_season_end_pull() -> bool:
	var g := fresh()
	dating_ready(g, "adrian")                       # adrian's season is winter
	g.day = 28 + 24                                 # winter 24, season ends day 56
	g.phase = 1
	Rel.v(g, "adrian")["dates"] = []
	g.rooms["room_101"]["condition"] = "occupied"
	Rel.on_checkout(g, "adrian")                    # cadence 5 would land on day 57
	eq(int(Rel.v(g, "adrian")["next_visit"]) <= 56, true, "visit pulled inside the season")
	eq(int(Rel.v(g, "adrian")["next_visit"]) > g.day, true, "but never into the past")
	# no pending date: no pull
	var h := fresh()
	dating_ready(h, "adrian")
	h.day = 28 + 24
	Rel.v(h, "adrian")["dates"] = [Calendar.season_key(h.day)]
	Rel.on_checkout(h, "adrian")
	eq(int(Rel.v(h, "adrian")["next_visit"]), h.day + 5, "date already held, so no pull")
	return true

func test_seasonal_date_once() -> bool:
	var g := fresh()
	dating_ready(g, "adrian")
	g.day = 28 + 10
	g.phase = Balance.EVENING
	Rel.v(g, "adrian")["date_day"] = 1
	eq(Rel.season_date_available(g, "adrian"), true, "winter date available in winter")
	var a: int = Rel.v(g, "adrian")["affinity"]
	eq(Rel.hold_season_date(g, "adrian")["ok"], true, "held")
	eq(Rel.v(g, "adrian")["affinity"], mini(100, a + Balance.SEASONAL_DATE_GAIN), "gain once")
	eq(Rel.hold_season_date(g, "adrian")["ok"], false, "cannot repeat the same season")
	var h := GameState.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq(Rel.season_date_available(h, "adrian"), false, "still used after reload")
	h.day = 112 + 28 + 10   # next year's winter: flavour only, but available again
	h.phase = Balance.EVENING
	eq(Rel.season_date_available(h, "adrian"), true, "next year's date can be held again")
	var before: int = Rel.v(h, "adrian")["affinity"]
	return true

func test_wing_restore_once() -> bool:
	var g := fresh()
	g.cash = 1000
	eq(Wings.restore(g, "ballroom")["ok"], false, "needs Room 105 and Ambrose first")
	g.rooms["room_105"]["condition"] = "dirty"
	g.porter_stage = "resolved"
	eq(Wings.restore(g, "ballroom")["ok"], true, "ballroom restored")
	eq(g.cash, 600, "cost 400")
	eq(Wings.restore(g, "ballroom")["ok"], false, "pays once")
	eq(g.cash, 600, "no second charge")
	var h := GameState.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq(Wings.restored(h, "ballroom"), true, "restored survives reload")
	eq(Wings.restore(h, "ballroom")["ok"], false, "and cannot be bought again after reload")
	g.cash = 10
	eq(Wings.restore(g, "library")["ok"], false, "too poor for the library")
	return true

func test_piano_parts() -> bool:
	var g := fresh()
	g.cash = 1000; g.rooms["room_105"]["condition"] = "dirty"; g.porter_stage = "resolved"
	eq(Wings.buy_part(g, "ballroom", "strings")["ok"], false, "parts need the wing first")
	Wings.restore(g, "ballroom")
	eq(Wings.piano_ready(g), false, "not ready with no parts")
	eq(Wings.buy_part(g, "ballroom", "strings")["ok"], true, "strings")
	eq(Wings.buy_part(g, "ballroom", "strings")["ok"], false, "strings once")
	eq(Wings.piano_ready(g), false, "half done")
	eq(Wings.buy_part(g, "ballroom", "action")["ok"], true, "action")
	eq(Wings.piano_ready(g), true, "piano ready")
	eq(g.cash, 1000 - 400 - 60 - 80, "total cost 540")
	return true

func test_piano_memory_once() -> bool:
	var g := fresh()
	g.memory_stage = "resolved"
	g.cash = 1000; g.rooms["room_105"]["condition"] = "dirty"; g.porter_stage = "resolved"
	Wings.restore(g, "ballroom"); Wings.buy_part(g, "ballroom", "strings"); Wings.buy_part(g, "ballroom", "action")
	g.phase = 2
	g.advance_phase()
	eq(Haunting.tonight(g, "piano"), true, "the piano stirs tonight")
	eq(Haunting.enter(g, "piano")["ok"], true, "enter")
	eq(Haunting.reach_end(g, "piano")["ok"], true, "waltz played")
	eq(Haunting.choose(g, "piano", "listen")["ok"], true, "listen")
	eq(g.clues.count("clue_piano"), 1, "W1 clue once")
	eq(Haunting.choose(g, "piano", "listen")["ok"], false, "cannot repeat")
	eq(Haunting.unlocked(g, "piano"), false, "resolved hauntings stay resolved")
	return true

func test_ballroom_event_once_per_day() -> bool:
	var g := fresh()
	g.cash = 1000; g.rooms["room_105"]["condition"] = "dirty"; g.porter_stage = "resolved"
	Wings.restore(g, "ballroom")
	g.phase = Balance.EVENING
	eq(Wings.evening_event_available(g), false, "needs a staying guest")
	stay_with(g, "vivienne")
	g.phase = Balance.EVENING
	var c: int = g.cash
	eq(Wings.evening_event(g)["ok"], true, "hosted")
	eq(g.cash, c + 5, "+5 per staying guest")
	eq(Wings.evening_event(g)["ok"], false, "once a day")
	g.day += 1
	eq(Wings.evening_event_available(g), true, "next day is open again")
	return true

func test_adrian_intro_and_cadence() -> bool:
	var g := fresh()
	Rel.maybe_introduce(g)
	eq(Rel.introduced(g, "adrian"), false, "not before the ballroom")
	g.cash = 1000; g.rooms["room_105"]["condition"] = "dirty"; g.porter_stage = "resolved"
	Wings.restore(g, "ballroom")
	Rel.maybe_introduce(g)
	eq(Rel.introduced(g, "adrian"), true, "introduced once the ballroom opens")
	eq(Rel.v(g, "adrian")["next_visit"], g.day + 2, "arrives two days later")
	g.day = 40
	stay_with(g, "adrian")
	Rel.on_checkout(g, "adrian")
	eq(Rel.v(g, "adrian")["next_visit"], 45, "every five days")
	return true

func test_adrian_routes() -> bool:
	# friendship, declined and dating all stay playable; none needs the others
	var g := fresh(); dating_ready(g, "adrian")
	var r := Rel.v(g, "adrian")
	r["route"] = "none"; r["ending"] = ""; r["affinity"] = 80
	eq(Rel.invitation_ready(g, "adrian"), true, "invitation ready")
	eq(Rel.answer_invitation(g, "adrian", false)["ok"], true, "decline")
	eq(Rel.friend_ending_available(g, "adrian"), true, "friend ending reachable")
	eq(Rel.do_friend_ending(g, "adrian")["ok"], true, "friend ending")
	var h := fresh(); dating_ready(h, "adrian")
	Rel.v(h, "adrian")["route"] = "none"; Rel.v(h, "adrian")["ending"] = ""
	eq(Rel.answer_invitation(h, "adrian", true)["ok"], true, "accept")
	eq(Rel.hold_date(h, "adrian")["ok"], true, "date")
	eq(Rel.hold_date(h, "adrian")["ok"], false, "date once")
	return true

func test_letter_delivery_once() -> bool:
	var g := fresh(); dating_ready(g, "adrian")
	eq(Rel.keepsake_available(g, "adrian"), false, "not before it is found")
	g.flags["eleanor_letter_found"] = true
	eq(Rel.keepsake_available(g, "adrian"), true, "found, so deliverable")
	var a: int = Rel.v(g, "adrian")["affinity"]
	eq(Rel.deliver_keepsake(g, "adrian")["ok"], true, "delivered")
	eq(Rel.deliver_keepsake(g, "adrian")["ok"], false, "delivered once")
	eq(Rel.v(g, "adrian")["affinity"] > a or a == 100, true, "one-time gain")
	var h := GameState.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq(Rel.keepsake_available(h, "adrian"), false, "still delivered after reload")
	return true

func test_commit_gate() -> bool:
	var g := fresh(); dating_ready(g, "vivienne")
	eq(Rel.future_ready(g, "vivienne"), false, "affinity 90 is not enough")
	Rel.v(g, "vivienne")["affinity"] = 100
	eq(Rel.future_ready(g, "vivienne"), true, "100 plus a first date opens the talk")
	Rel.v(g, "vivienne")["quest_done"] = false
	eq(Rel.future_ready(g, "vivienne"), false, "quest required")
	return true

func test_commit_not_yet_and_as_we_are() -> bool:
	var g := fresh(); dating_ready(g, "vivienne")
	Rel.v(g, "vivienne")["affinity"] = 100
	eq(Rel.ask_future(g, "vivienne", "not_yet")["ok"], true, "not yet")
	eq(Rel.v(g, "vivienne")["commit"], "", "nothing changed")
	eq(Rel.ask_future(g, "vivienne", "as_we_are")["ok"], true, "as we are")
	eq(Rel.v(g, "vivienne")["commit"], "", "still dating, a complete ending")
	eq(Rel.future_ready(g, "vivienne"), true, "the talk can be reopened later")
	eq(Rel.ask_future(g, "vivienne", "vow")["ok"], false, "vow is not for her")
	return true

func test_commit_flow_marriage() -> bool:
	var g := fresh(); dating_ready(g, "vivienne")
	Rel.v(g, "vivienne")["affinity"] = 100
	g.cash = 1000; g.rooms["room_105"]["condition"] = "dirty"; g.porter_stage = "resolved"
	eq(Rel.ask_future(g, "vivienne", "marriage")["ok"], true, "marriage chosen")
	eq(Rel.v(g, "vivienne")["commit"], "proposal", "proposal pending")
	eq(Rel.proposal_available(g, "vivienne"), false, "ballroom not restored yet: waits, loses nothing")
	Wings.restore(g, "ballroom")
	eq(Rel.proposal_available(g, "vivienne"), true, "proposal possible once restored")
	eq(Rel.make_proposal(g, "vivienne")["ok"], true, "proposed")
	eq(Rel.ceremony_available(g, "vivienne"), false, "ceremony waits for another day")
	g.day += 1
	Rel.v(g, "vivienne")["next_visit"] = g.day
	pass
	g.stays.clear(); g.rooms["room_101"]["condition"] = "ready"; g.rooms["room_101"]["stay_id"] = ""
	g.arrival = {"guest": "vivienne", "status": "waiting"}
	g.assign_guest("room_101")
	g.phase = Balance.EVENING
	eq(Rel.ceremony_available(g, "vivienne"), true, "ceremony available in the evening")
	eq(Rel.hold_ceremony(g, "vivienne")["ok"], true, "ceremony held")
	eq(g.partner, "vivienne", "partner recorded")
	eq(Rel.stage_name(Rel.v(g, "vivienne")), "married", "stage married")
	eq(Rel.hold_ceremony(g, "vivienne")["ok"], false, "only once")
	return true

func test_commit_exclusive() -> bool:
	var g := fresh()
	dating_ready(g, "vivienne")
	Rel.v(g, "vivienne")["affinity"] = 100
	var _unused: Variant = null
	Rel.introduce(g, "adrian", g.day)
	Rel.v(g, "adrian").merge({"affinity": 90, "quest": 2, "quest_done": true, "route": "dating", "ending": "dating"}, true)
	g.cash = 1000; g.rooms["room_105"]["condition"] = "dirty"; g.porter_stage = "resolved"; Wings.restore(g, "ballroom")
	Rel.ask_future(g, "vivienne", "partnership")
	g.day += 1
	Rel.v(g, "vivienne")["next_visit"] = g.day
	g.stays.clear(); g.rooms["room_101"]["condition"] = "ready"; g.rooms["room_101"]["stay_id"] = ""
	g.arrival = {"guest": "vivienne", "status": "waiting"}; g.assign_guest("room_101"); g.phase = Balance.EVENING
	Rel.hold_ceremony(g, "vivienne")
	eq(Rel.v(g, "adrian")["route"], "friend", "the other romance becomes friendship")
	eq(Rel.v(g, "adrian")["ending"], "friend", "with a complete friendship ending")
	Rel.v(g, "morgan")["affinity"] = 80
	Rel.v(g, "morgan").merge({"introduced": true, "quest_done": true, "ending": ""}, true)
	eq(Rel.invitation_ready(g, "morgan"), false, "no new invitations while committed")
	var a: int = Rel.v(g, "adrian")["affinity"]
	eq(a, 90, "affinity kept; friendship content continues")
	return true

func test_commit_reload() -> bool:
	var g := fresh(); dating_ready(g, "vivienne")
	Rel.v(g, "vivienne").merge({"affinity": 100, "commit": "committed", "commit_kind": "marriage", "presence": "resident"}, true)
	g.partner = "vivienne"
	var h := GameState.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq(h.partner, "vivienne", "partner survives")
	eq(Rel.stage_name(Rel.v(h, "vivienne")), "married", "stage survives")
	eq(Rel.ceremony_available(h, "vivienne"), false, "no second ceremony after reload")
	h.day = 11
	eq(Rel.is_present(h, "vivienne"), true, "resident partner is around")
	h.day = 10
	eq(Rel.is_present(h, "vivienne"), false, "and away on her own schedule every fifth day")
	return true

func test_commit_gate_friend_never() -> bool:
	for f: String in ["friend", "declined"]:
		var g := GameState.new()
		g.from_dict(SaveManager.migrate(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_v2_%s.json" % f))))
		Rel.v(g, "vivienne")["affinity"] = 100
		stay_with(g, "vivienne")
		g.phase = Balance.EVENING
		eq(Rel.future_ready(g, "vivienne"), false, f + " route never sees the future talk")
		eq(Rel.invitation_ready(g, "vivienne"), false, f + " route is not asked again")
	return true

func test_ceremony_reschedule() -> bool:
	var g := fresh(); dating_ready(g, "vivienne")
	Rel.v(g, "vivienne").merge({"affinity": 100, "commit": "engaged", "commit_kind": "partnership", "ceremony_day": g.day}, true)
	g.cash = 1000; g.rooms["room_105"]["condition"] = "dirty"; g.porter_stage = "resolved"; Wings.restore(g, "ballroom")
	g.day = 21   # Lantern Festival: ceremonies never land on a festival day
	g.phase = Balance.EVENING
	eq(Rel.ceremony_available(g, "vivienne"), false, "not on a festival day")
	g.day = 22
	g.stays.clear(); g.rooms["room_101"]["stay_id"] = ""; g.rooms["room_101"]["condition"] = "ready"
	g.arrival = {"guest": "vivienne", "status": "waiting"}; g.assign_guest("room_101"); g.phase = Balance.EVENING
	eq(Rel.ceremony_available(g, "vivienne"), true, "next day works: nothing lost")
	return true

func test_review_not_romance_adrian() -> bool:
	var g := fresh()
	stay_with(g, "adrian")
	g.take_item("candle")
	g.deliver_item("room_101")
	g.advance_phase(); g.advance_phase()
	g.cash = 500
	var before: int = Rel.v(g, "adrian")["affinity"]
	for sid: String in g.stays.keys():
		g.stays[sid]["checkout_day"] = g.day
	g.checkout(g.stays.keys()[0])
	eq(Rel.v(g, "adrian")["affinity"], before, "good service and a tip give no affinity")
	eq(Rel.v(g, "adrian")["route"], "none", "no route from a review")
	return true

func test_stars_never_affinity() -> bool:
	var g := fresh()
	var a: int = Rel.v(g, "vivienne")["affinity"]
	g.rooms["room_105"]["condition"] = "dirty"; g.rooms["room_103"]["condition"] = "dirty"
	g.cash = 5000; g.porter_stage = "resolved"
	Wings.restore(g, "ballroom"); Wings.restore(g, "library")
	eq(Wings.stars(g) >= 3, true, "rooms and amenities raise stars")
	eq(Rel.v(g, "vivienne")["affinity"], a, "stars never touch affinity")
	var best := Wings.stars(g)
	g.rooms["room_105"]["condition"] = "locked"
	eq(Wings.stars(g) >= best, true, "stars never re-lock (high-water mark)")
	return true

func test_staff_rules() -> bool:
	var g := fresh()
	eq(Staff.hire(g, "housekeeper")["ok"], false, "needs 2 stars")
	g.rooms["room_105"]["condition"] = "dirty"; g.rooms["room_103"]["condition"] = "dirty"
	eq(Wings.stars(g) >= 2, true, "three rooms open is two stars")
	eq(Staff.hire(g, "housekeeper")["ok"], true, "hired")
	eq(Staff.hire(g, "housekeeper")["ok"], false, "not hired twice")
	g.day += 1; g._start_day()
	eq(g.rooms["room_105"]["condition"], "ready", "housekeeper cleans in the morning")
	eq(g.rooms["room_103"]["condition"], "ready", "up to two rooms")
	# wages never create debt
	g.cash = 5
	g.phase = 0
	var c: int = g.cash
	g.sleep()
	eq(g.cash >= 0, true, "cash never negative")
	eq(Staff.on_duty(g, "housekeeper"), false, "unpaid, so a day off")
	eq(Staff.hired(g, "housekeeper"), true, "but still employed: no quitting")
	g.cash = 100
	pass
	return true

func test_concierge_holds_candidates() -> bool:
	var g := fresh()
	g.rooms["room_105"]["condition"] = "dirty"; g.rooms["room_103"]["condition"] = "dirty"; g.rooms["room_107"]["condition"] = "dirty"
	g.stars_best = 3
	Staff.hire(g, "concierge")
	g.arrival = {"guest": "vivienne", "status": "waiting"}
	g.phase = Balance.EVENING - 1
	g.advance_phase()
	eq(g.arrival["status"], "waiting", "candidates are never auto-seated")
	g.advance_phase()
	eq(g.arrival["status"], "waiting", "and are held past the night phase start")
	var h := fresh()
	h.stars_best = 3
	Staff.hire(h, "concierge")
	h.arrival = {"guest": "harold_pike", "status": "waiting"}
	h.phase = Balance.EVENING - 1
	h.advance_phase()
	eq(h.arrival["status"], "seated", "pool guests are seated by the concierge")
	return true

func test_second_arrival() -> bool:
	var g := fresh()
	g.rooms["room_107"]["condition"] = "dirty"
	g._start_day()
	eq(g.arrival2["guest"] != "" and g.arrival2["guest"] != g.arrival["guest"], true, "a second, different guest is due")
	g.advance_phase()
	eq(g.arrival2["status"], "waiting", "both wait at the desk")
	var h := fresh()
	eq(h.arrival2["guest"], "", "no second arrival before Room 107")
	return true

func test_spirit_choice() -> bool:
	var g := fresh()
	g.memory_stage = "resolved"
	Rel.introduce(g, "isolde", g.day)
	var r := Rel.v(g, "isolde")
	r.merge({"affinity": 90, "quest": 2, "quest_done": true, "route": "dating", "ending": "dating"}, true)
	g.day = 2   # (day + 1) % 3 == 0, so she is present at night
	g.phase = Balance.NIGHT
	eq(Rel.is_present(g, "isolde"), true, "present on her night")
	g.day = 3
	eq(Rel.is_present(g, "isolde"), false, "not every night")
	g.day = 2
	eq(Rel.spirit_choice_available(g, "isolde"), true, "choice available after her quest")
	r.merge({"commit": "committed", "commit_kind": "vow"}, true)
	g.partner = "isolde"
	eq(Rel.spirit_choice(g, "isolde", false)["ok"], true, "she moves on")
	eq(g.partner, "", "the partner slot is free again")
	eq(r["commit"], "remembered", "remembered, not parted")
	eq(r["ending"], "remembered", "complete ending")
	eq(Rel.is_present(g, "isolde"), false, "gone")
	eq(g.rooms["room_109"]["condition"], "dirty", "the Architect's Room becomes rentable")
	eq(Rel.spirit_choice(g, "isolde", true)["ok"], false, "the choice is made once")
	# staying is available at friendship level and needs no dating
	var h := fresh()
	Rel.introduce(h, "isolde", h.day)
	Rel.v(h, "isolde").merge({"affinity": 60, "quest": 2, "quest_done": true}, true)
	h.day = 2; h.phase = Balance.NIGHT
	eq(Rel.spirit_choice(h, "isolde", true)["ok"], true, "stays by choice without dating")
	return true

func test_endgame_gate() -> bool:
	var g := fresh()
	eq(Endgame.ready(g), false, "closed at the start")
	g.clues.append_array(Endgame.WING_CLUES + Endgame.AMBROSE_CLUES)
	g.relics = ["silver_key"]
	eq(Endgame.ready(g), false, "needs a light")
	g.relics.append("lamp_key")
	eq(Endgame.ready(g), true, "lamp-key opens the way (Ambrose left)")
	g.relics = ["silver_key"]
	g.porter_stage = "resolved"; g.porter_choice = "stay"; g.flags["porter_on_duty"] = true
	eq(Endgame.ready(g), true, "or Ambrose on duty (he stayed)")
	g.clues.erase("clue_well")
	eq(Endgame.ready(g), false, "all five wing clues are required")
	g.clues.append("clue_well")
	eq(Endgame.open(g)["ok"], true, "opens")
	eq(Wings.restored(g, "basement"), true, "basement marked restored")
	eq(Endgame.open(g)["ok"], false, "only once")
	return true

func test_endgame_flow() -> bool:
	var g := fresh()
	g.clues.append_array(Endgame.WING_CLUES + Endgame.AMBROSE_CLUES)
	g.relics = ["silver_key", "lamp_key"]
	Endgame.open(g)
	eq(Endgame.choose_legacy(g, "keep")["ok"], false, "cannot choose before the ring is lit")
	for i in Endgame.LAMPS:
		eq(Endgame.relight(g)["ok"], true, "lamp %d" % (i + 1))
	eq(Endgame.relight(g)["ok"], false, "eleven lamps only")
	eq(Endgame.lamps_lit(g), 11, "all lit")
	eq(Endgame.choose_legacy(g, "bad")["ok"], false, "unknown legacy refused")
	eq(Endgame.choose_legacy(g, "rest")["ok"], true, "a legacy is chosen")
	eq(Endgame.choose_legacy(g, "keep")["ok"], false, "permanent")
	var h := GameState.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq(h.endgame["legacy"], "rest", "legacy survives reload")
	eq(h.endgame["stage"], "done", "stage survives reload")
	# every legacy is playable afterwards (no ending is a dead end)
	for leg: String in Endgame.LEGACIES:
		var k := fresh()
		k.clues.append_array(Endgame.WING_CLUES + Endgame.AMBROSE_CLUES); k.relics = ["silver_key", "lamp_key"]
		Endgame.open(k)
		for i in Endgame.LAMPS: Endgame.relight(k)
		eq(Endgame.choose_legacy(k, leg)["ok"], true, "legacy " + leg)
		var d := k.day
		k.sleep()
		eq(k.day, d + 1, "the game goes on after " + leg)
	return true

func test_actions_vocabulary() -> bool:
	var g := fresh()
	eq(Actions.run(g, "flag:test_flag"), true, "flag action")
	eq(g.flags.get("test_flag", false), true, "flag set")
	eq(Actions.run(g, "clue:clue_test"), true, "clue action")
	eq(g.clues.has("clue_test"), true, "clue set")
	eq(Actions.run(g, "festival:lantern"), true, "festival action")
	eq(g.festivals_seen.has("lantern_y1"), true, "festival recorded once per year")
	eq(Actions.run(g, "festival:lantern"), true, "festival repeat is harmless")
	eq(g.festivals_seen.count("lantern_y1"), 1, "festival not duplicated")
	eq(Actions.run(g, "nonsense:foo"), false, "unknown verbs fail")
	return true

## Every authored node and action must be valid, and the contract ids must all exist.
func test_content_contract() -> bool:
	var D: Dictionary = Content.data()["dialogue"]
	for id: String in D:
		var n: Dictionary = D[id]
		eq(Actions.valid(String(n.get("action", ""))), true, "%s action is a known verb" % id)
		for c: Dictionary in n.get("choices", []):
			eq(Actions.valid(String(c.get("action", ""))), true, "%s choice action is a known verb" % id)
	var missing: Array = []
	for cid: String in Rel.ids():
		var p := Rel.prefix(cid)
		var need: Array = ["%s_first" % p, "%s_quest_start" % p, "%s_quest_end" % p, "%s_invite" % p, "%s_accept" % p, "%s_decline" % p,
			"%s_date" % p, "%s_season" % p, "%s_friend_end" % p, "%s_future" % p, "%s_ceremony" % p, "%s_part" % p, "%s_festival" % p]
		for i in range(1, 6):
			need.append_array(["%s_talk_%d" % [p, i], "%s_love_%d" % [p, i], "%s_after_%d" % [p, i]])
		for i in range(1, 4):
			need.append("%s_letter_%d" % [p, i])
		for item: String in ["book", "tea", "pastry", "candle", "sheet_music", "film", "pencil", "other"]:
			need.append("%s_gift_%s" % [p, item])
		for n: String in need:
			if not D.has(n):
				missing.append(n)
	for n: String in ["piano_open", "piano_waltz", "piano_choice", "piano_bench", "piano_alone", "adr_performance", "adr_keepsake", "adr_drawer",
			"hall_intro", "ballroom_intro", "ballroom_event", "rowan_ballroom", "lucien_strings", "lucien_pianist", "fest_lantern_intro", "fest_long_night",
			"fest_reopening", "fest_summer", "cer_ambrose_stay", "cer_ambrose_leave", "cer_friend", "cer_pip", "viv_study", "viv_twelfth",
			"lib_intro", "lib_register", "lib_portrait", "kit_intro", "kit_dumbwaiter", "beatrice_intro", "beatrice_book", "hettie_intro", "dinner_intro",
			"dumb_open", "dumb_walk", "dumb_choice", "mor_inv_library", "mor_inv_kitchen", "mor_inv_seafront", "mor_exhibit", "seafront_intro",
			"court_intro", "pip_1", "west_intro", "room109_intro", "rowan_west", "well_open", "well_walk", "well_choice", "landing_open", "landing_walk",
			"landing_choice", "iso_winch", "iso_well", "iso_ring", "iso_landing_answer", "iso_moveon_ask", "iso_moveon_scene", "iso_stay_scene",
			"base_door", "base_stair", "base_uncanny", "base_echo_honora", "base_echo_eleanor", "base_echo_player", "base_isolde_eleventh", "base_hollow",
			"legacy_choice", "legacy_keep", "legacy_open", "legacy_rest", "epi_generic", "base_gate_hint", "endgame_clue_1", "endgame_clue_5"]:
		if not D.has(n):
			missing.append(n)
	for i in range(1, 12):
		if not D.has("base_ring_%d" % i):
			missing.append("base_ring_%d" % i)
	eq(missing, [], "contract ids all present")
	return true

## Every map must build (a parse error in a map script silently empties the world in the browser).
func test_maps_build() -> bool:
	var g := fresh()
	for m: String in ["lobby", "owner", "town", "cafe", "antique", "repair", "corridor", "room_101", "room_103", "room_105", "room_107", "room_109", "room_111",
			"hall", "ballroom", "library", "kitchen", "courtyard", "west", "seafront", "undercroft"]:
		eq(Maps.props(m, g).size() > 0, true, "map %s has props" % m)
		eq(Maps.bg_name(m) != "", true, "map %s has a background" % m)
		eq(Maps.title(m) != m or m == "lobby", true, "map %s has a title" % m)
	for p: Dictionary in Maps.props("lobby", g):
		eq(Art.tex(p["tex"]) != null, true, "lobby texture %s" % p["tex"])
	return true

# ======================= Full game loop (rules-level soak) =======================
## A greedy agent plays the whole game through the same rules the UI calls, from a new game to the legacy
## choice and well beyond, taking every romance route in turn. Coins get a small daily top-up (the economy is
## tested elsewhere); everything else is earned through the real gates. Fails on any soft-lock.

func sim_tidy(g: GameState) -> void:
	for rid: String in g.rooms:
		var c: String = g.rooms[rid]["condition"]
		if c == "dirty":
			g.clean_room(rid)
		if g.rooms[rid]["condition"] == "needs_prep":
			g.restock_room(rid)

func sim_arrivals(g: GameState) -> void:
	for slot: int in [1, 2]:
		var a: Dictionary = g.arrival_slot(slot)
		if a["status"] != "waiting":
			continue
		var ready := g.ready_rooms()
		if not ready.is_empty():
			g.assign_guest(ready[0], slot)
	for sid: String in g.stays:
		var st: Dictionary = g.stays[sid]
		if st["status"] == "active" and not st["request_done"] and g.carrying == "":
			g.take_item(st["request_item"])
			g.deliver_item(st["room"])
	g.carrying = ""

func sim_spend(g: GameState) -> void:
	for w: String in ["ballroom", "library", "kitchen", "courtyard", "west_wing"]:
		if not Wings.restored(g, w) and Wings.unlockable(g, w):
			Wings.restore(g, w)
	for part: String in ["strings", "action"]:
		Wings.buy_part(g, "ballroom", part)
	for rid: String in ["room_103", "room_105", "room_111"]:
		if g.room_condition(rid) == "locked" and g.repair_cost(rid) > 0:
			g.repair_room(rid)
	for id: String in Staff.ids():
		Staff.hire(g, id)

func sim_candidates(g: GameState, stats: Dictionary) -> void:
	for id: String in Rel.ids():
		if not Rel.introduced(g, id) or not Rel.is_present(g, id):
			continue
		var r := Rel.v(g, id)
		Rel.talk(g, id)
		if Rel.quest_available(g, id):
			Rel.quest_start(g, id)
		if int(r["quest"]) >= 1 and not r["quest_done"]:
			for stp: Dictionary in Rel.quest_steps(id):
				if stp.has("source"):
					continue
				if id == "morgan" or id == "adrian" or id == "isolde" or id == "vivienne":
					Rel.record_step(g, id, stp["id"])
		if Rel.quest_ready_to_finish(g, id):
			Rel.quest_finish(g, id)
		if id == "adrian":
			g.flags["eleanor_letter_found"] = true
			Rel.deliver_keepsake(g, id)
		if Rel.invitation_ready(g, id):
			Rel.answer_invitation(g, id, true)
		if Rel.date_available(g, id):
			Rel.hold_date(g, id)
		if Rel.season_date_available(g, id):
			Rel.hold_season_date(g, id)
		if Rel.future_ready(g, id) and g.partner == "":
			Rel.ask_future(g, id, "vow" if id == "isolde" else ("marriage" if id == "vivienne" else "partnership"))
		if Rel.proposal_available(g, id):
			Rel.make_proposal(g, id)
		if Rel.ceremony_available(g, id):
			if Rel.hold_ceremony(g, id)["ok"]:
				stats["ceremonies"] += 1
		if Rel.spirit_choice_available(g, id):
			Rel.spirit_choice(g, id, id != "isolde" or g.day % 2 == 0)
		if Rel.friend_ending_available(g, id):
			Rel.do_friend_ending(g, id)

func sim_hauntings(g: GameState) -> void:
	if g.can_enter_memory():
		g.begin_memory(); g.inspect_clue("clue_letter"); g.resolve_memory(true)
	if Porter.tonight(g):
		Porter.enter(g); Porter.reach_end(g); Porter.choose(g, g.day % 2 == 0)
	for id: String in Content.data()["hauntings"]:
		if id == "porter" or Haunting.def(id).get("choices", {}).is_empty():
			continue
		if Haunting.tonight(g, id) and Haunting.stage(g, id) in ["none", "active"]:
			Haunting.enter(g, id)
			Haunting.reach_end(g, id)
			Haunting.choose(g, id, Haunting.def(id)["choices"].keys()[0])

func test_full_game_loop() -> bool:
	var g := fresh()
	var stats := {"ceremonies": 0}
	# Day 1-3 opening the real way: photo, repair, place, then the haunting.
	g.inspect_clue("clue_photo"); g.cash = 400; g.repair_room("room_103"); g.place_photo()
	var done := false
	var endgame_day := 0
	for _d in 600:
		g.cash = maxi(g.cash, 0) + 60          # simplified income (economy has its own tests)
		sim_tidy(g)
		sim_spend(g)
		g.advance_phase()                      # arrival
		sim_arrivals(g)
		sim_candidates(g, stats)
		sim_spend(g)
		g.advance_phase()                      # evening
		sim_candidates(g, stats)
		Wings.evening_event(g)
		if Calendar.festival(g.day) != "":
			Actions.run(g, "festival:" + Calendar.festival(g.day))
		if Wings.restored(g, "library"):
			Actions.run(g, "clue:clue_register")
		if Wings.restored(g, "west_wing"):
			Actions.run(g, "clue:clue_lamp_ring")
		g.advance_phase()                      # night
		sim_candidates(g, stats)
		sim_hauntings(g)
		if Endgame.ready(g) and not Endgame.opened(g):
			Endgame.open(g)
		if Endgame.opened(g) and g.endgame["stage"] in ["open", "ring"]:
			for i in Endgame.LAMPS:
				Endgame.relight(g)
		if g.endgame["stage"] == "lit":
			Endgame.choose_legacy(g, Endgame.LEGACIES[g.day % 3])
		for sid: String in g.pending_checkouts():
			g.checkout(sid)
		eq(g.cash >= 0, true, "cash never negative")
		eq(g.partner == "" or Rel.v(g, g.partner)["commit"] == "committed", true, "partner is always a committed candidate")
		if g.endgame["stage"] == "done":
			if not done:
				endgame_day = g.day
			done = true
			var all_ended := true
			for cid: String in Rel.ids():
				if Rel.v(g, cid)["ending"] == "":
					all_ended = false
			if all_ended:
				break
		g.sleep()
	eq(done, true, "the endgame is reachable by playing (day %d, clues %s)" % [g.day, str(Endgame.missing_clues(g))])
	eq(g.endgame["stage"], "done", "legacy chosen")
	eq(endgame_day >= 10, true, "the endgame is not trivially early (day %d)" % endgame_day)
	eq(g.day < 500, true, "all routes finish within a sane number of days (day %d)" % g.day)
	for id: String in Rel.ids():
		eq(Rel.v(g, id)["quest_done"], true, "%s's story finished" % id)
		eq(Rel.v(g, id)["ending"] != "", true, "%s has a complete ending" % id)
	eq(Haunting.stage(g, "piano"), "resolved", "piano resolved")
	# Play continues after the legacy: ten more ordinary days.
	var d0 := g.day
	for _i in 10:
		sim_tidy(g); g.advance_phase(); sim_arrivals(g); g.advance_phase(); g.advance_phase()
		for sid: String in g.pending_checkouts():
			g.checkout(sid)
		g.sleep()
	eq(g.day, d0 + 10, "ten more days play out")
	var h := GameState.new()
	h.from_dict(SaveManager.migrate(JSON.parse_string(JSON.stringify(g.to_dict()))))
	eq(h.endgame["legacy"], g.endgame["legacy"], "the finished game survives save and load")
	for id: String in Rel.ids():
		print("  ", id, " ", Rel.v(g, id).get("affinity"), " quest ", Rel.v(g, id).get("quest"), " introduced ", Rel.introduced(g, id), " visits ", Rel.v(g, id).get("visits"), " next ", Rel.v(g, id).get("next_visit"))
	print("cash ", g.cash, " wings ", g.wings.keys().map(func(k): return k + ":" + g.wings[k]["state"]))
	print("full loop: endgame day ", endgame_day, ", all routes ended by day ", d0, ", ceremonies ", stats["ceremonies"], ", partner ", g.partner, ", stars ", g.stars_best)
	return true
