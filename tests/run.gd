extends SceneTree
## godot --headless --path . --script res://tests/run.gd   (exit code 1 on any failure)

var passed := 0
var failed := 0

func _initialize() -> void:
	for t: String in ["test_economy", "test_pay_once", "test_clues_once", "test_haunting_flow", "test_reload_no_duplicates",
			"test_day_close_once", "test_save_files", "test_corrupt_fallback", "test_no_softlock", "test_full_arc", "test_settings_and_ledger", "test_request_objective"]:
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
