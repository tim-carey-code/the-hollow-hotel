extends SceneTree
## godot --headless --path . --script res://tests/run.gd   (exit code 1 on any failure)

var passed := 0
var failed := 0

func _initialize() -> void:
	for t: String in ["test_economy", "test_pay_once", "test_clues_once", "test_haunting_flow", "test_reload_no_duplicates",
			"test_day_close_once", "test_save_files", "test_corrupt_fallback", "test_no_softlock", "test_full_arc", "test_settings_and_ledger", "test_request_objective", "test_affinity_once", "test_missed_visit", "test_declined_date", "test_review_not_romance", "test_migration", "test_porter", "test_shops", "test_dialogue_graph", "test_vivienne_cadence"]:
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
