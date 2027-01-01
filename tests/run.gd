extends SceneTree
## godot --headless --path . --script res://tests/run.gd   (exit code 1 on any failure)

var passed := 0
var failed := 0

func _initialize() -> void:
	var clock_tests: Array[String] = ["test_clock_phase_from_minute", "test_clock_event_once",
		"test_clock_jump_in_order", "test_clock_reload_no_refire", "test_clock_paused", "test_doze_off_no_loss",
		"test_rest_same_as_wait", "test_daily_limits_hold", "test_migration_v3_v4", "test_economy_soak"]
	for t: String in ["test_input_glyphs", "test_economy", "test_pay_once", "test_clues_once", "test_haunting_flow", "test_reload_no_duplicates",
			"test_day_close_once", "test_save_files", "test_corrupt_fallback", "test_no_softlock", "test_full_arc", "test_settings_and_ledger", "test_request_objective", "test_affinity_once", "test_missed_visit", "test_declined_date", "test_review_not_romance", "test_migration", "test_porter", "test_shops", "test_dialogue_graph", "test_vivienne_cadence", "test_calendar_seasons", "test_festival_days", "test_market_days", "test_market_trade", "test_townsfolk_mornings", "test_shop_talk_rotation", "test_candidate_defs_valid", "test_porter_after_refactor", "test_migration_v2_v3", "test_visit_collision", "test_season_end_pull", "test_seasonal_date_once", "test_wing_restore_once", "test_piano_parts", "test_piano_memory_once", "test_ballroom_event_once_per_day", "test_adrian_intro_and_cadence", "test_adrian_routes", "test_letter_delivery_once", "test_commit_gate", "test_commit_not_yet_and_as_we_are", "test_commit_flow_marriage", "test_commit_exclusive", "test_commit_reload", "test_commit_gate_friend_never", "test_ceremony_reschedule", "test_review_not_romance_adrian", "test_stars_never_affinity", "test_staff_rules", "test_concierge_holds_candidates", "test_second_arrival", "test_second_arrival_regulars", "test_second_guest_income", "test_housekeeper_tidy_actor", "test_spirit_choice", "test_endgame_gate", "test_endgame_flow", "test_actions_vocabulary", "test_content_contract", "test_maps_build", "test_spawn_from", "test_spirits_have_art", "test_portraits_have_art", "test_full_game_loop"]:
		run_test(t)
	for t: String in ["test_haunt_miss_keeps_progress", "test_haunt_resume_walked", "test_haunt_late_warning", "test_haunt_objective_tonight",
			"test_room_103_occupied_waits", "test_concierge_skips_103", "test_sleep_reports_missed"]:
		run_test(t)
	for t: String in clock_tests:
		run_test(t)
	for t: String in ["test_migration_v4_v5", "test_luggage_once", "test_luggage_sent_up_no_penalty", "test_no_boat_long_night",
			"test_tide_deterministic", "test_finds_once_per_day", "test_satchel_cap", "test_bottles_read_once", "test_nell_trade",
			"test_tip_never_affinity", "test_older_saves_reach_v5", "test_migration_v5_v6", "test_lost_property",
			"test_gift_only_giftable", "test_request_pay_once", "test_checkout_hands_over",
			"test_request_kinds_pay_once", "test_satchel_fetch_delivery", "test_request_open_cap", "test_request_hours",
			"test_request_unavailable", "test_wake_missed_no_penalty", "test_wake_blocks_checkout",
			"test_lobby_leaving_actor_waits_for_the_knock", "test_wake_missed_line_played", "test_objective_order",
			"test_word_unlocks", "test_no_guest_before_rumour", "test_nell_tells_once", "test_guest_pool_deterministic",
			"test_story_beat_once", "test_story_missed_reschedule", "test_story_first_missed_waits_both_slots", "test_story_fixed_reservation_no_retry", "test_story_priority_after_candidates",
			"test_away_pool_skips_unfinished_story", "test_visit_index_skips_story_stays",
			"test_story_scene_survives_sleep", "test_ivy_room_101", "test_theo_stall_hours",
			"test_guest_art_and_keepsake_furniture", "test_rejected_import_atomic", "test_save_write_failure"]:
		run_test(t)
	for t: String in ["test_prefs_file", "test_prefs_repair", "test_prefs_seeded_from_save", "test_old_save_settings", "test_voices",
			"test_sound_music_states", "test_sound_unease_rules", "test_sound_every_map_follows_section3", "test_sound_weather_beds"]:
		run_test(t)
	for t: String in ["test_room_mystery_rules", "test_keeper_pages_persist", "test_conjuror_cards", "test_request_board_contrast",
			"test_menu_rules"]:
		run_test(t)
	for t: String in ["test_cloud_sync_empty_offline_and_invalid", "test_cloud_sync_coalesce_retry_and_idempotency", "test_cloud_sync_conflict_requires_choice", "test_cloud_sync_generation_and_new_game_confirmation", "test_cloud_sync_reauth_preserves_pending", "test_cloud_sync_cache_and_migration_and_recovery", "test_cloud_sync_cache_ack_status", "test_cloud_sync_rebind_reload_and_recovery_clear"]:
		run_test(t)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func run_test(t: String) -> void:
	var ok: Variant = call(t)
	if ok != true:
		failed += 1
		push_error("FAIL %s did not finish" % t)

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

func test_room_mystery_rules() -> bool:
	var g := fresh()
	eq(Haunting.unlocked(g, "dog"), false, "dog waits for west wing")
	Wings.st(g, "west_wing")["state"] = "restored"
	eq(Haunting.unlocked(g, "dog"), true, "west wing opens dog mystery")
	eq(Haunting.ready_for_night(g, "dog"), false, "no cue before placing lead")
	eq(Haunting.place_memory_object(g, "dog", "bed_foot")["ok"], false, "lead needs clues")
	for clue: String in ["dog_lead", "dog_book"]:
		eq(Haunting.record_memory_clue(g, "dog", clue)["first"], true, clue)
		eq(Haunting.record_memory_clue(g, "dog", clue)["first"], false, clue + " only once")
	eq(Haunting.record_memory_clue(g, "dog", "dog_letters")["ok"], false, "letters require purchase")
	Clock.jump(g, Balance.SHOP_OPEN)
	var cash := g.cash
	eq(Haunting.buy_memory_part(g, "dog_letters", "lucien")["ok"], true, "buy letters")
	eq(Haunting.buy_memory_part(g, "dog_letters", "lucien")["ok"], false, "cannot buy letters twice")
	eq(g.cash, cash - 15, "letters charged once")
	eq(Haunting.place_memory_object(g, "dog", "bed_foot")["ok"], true, "place lead")
	Clock.jump(g, Balance.NIGHT_START)
	eq(Haunting.pending_tonight(g).has("dog"), true, "dog appears in tonight list")
	eq(Haunting.enter(g, "dog")["ok"], true, "enter dog mystery")
	eq(Haunting.reach_end(g, "dog")["ok"], true, "reach Bramble")
	var wrong := Haunting.choose(g, "dog", "sit")
	eq(wrong["ok"], false, "wrong answer rejected")
	eq(String(wrong["msg"]).is_empty(), false, "wrong answer hints")
	eq(Haunting.resume_point(g, "dog"), "choice", "wrong answer preserves progress")
	eq(Haunting.choose(g, "dog", "lead")["ok"], true, "lead resolves dog mystery")
	eq(Haunting.choose(g, "dog", "lead")["ok"], false, "no repeated reward")
	eq(g.relics.count("bramble_tag"), 1, "one collar tag")
	eq(g.owned_furniture.count("spaniel_portrait"), 1, "one keepsake")
	eq(g.memory_stage, "none", "Eleanor unaffected")
	return true

func test_keeper_pages_persist() -> bool:
	var g := fresh()
	g.memory_stage = "resolved"
	g.flags["seen_seafront"] = true
	var initial := Haunting.keeper_windows(g).size()
	g.rooms["room_103"]["condition"] = "ready"
	Wings.st(g, "library")["state"] = "restored"
	eq(Haunting.keeper_windows(g).size(), initial + 2, "count follows room and wing restoration")
	Haunting.record_memory_clue(g, "keeper", "keeper_nell")
	eq(Haunting.keeper_page_available(g, "keeper_log_1"), false, "page waits for low tide")
	g.day += 3
	eq(Haunting.keeper_page_available(g, "keeper_log_1"), true, "missed low tide does not lose page")
	eq(Haunting.record_memory_clue(g, "keeper", "keeper_log_1")["ok"], true, "collect washed-up page")
	eq(Haunting.keeper_page_available(g, "keeper_log_2"), false, "second page waits for its own tide")
	g.day += 3
	eq(Haunting.keeper_page_available(g, "keeper_log_2"), true, "second page persists")
	return true

func test_conjuror_cards() -> bool:
	var g := fresh()
	eq(Haunting.unlocked(g, "conjuror"), false, "conjuror waits for room repair")
	g.rooms["room_111"]["condition"] = "dirty"
	for clue: String in ["trick_ledger", "trick_teacup"]:
		Haunting.record_memory_clue(g, "conjuror", clue)
	eq(Haunting.open_conjuror_trunk(g)["ok"], false, "two cards insufficient")
	Haunting.record_memory_clue(g, "conjuror", "trick_piano")
	eq(Haunting.open_conjuror_trunk(g)["ok"], true, "three cards open trunk")
	Haunting.record_memory_clue(g, "conjuror", "trick_poster")
	eq(Haunting.place_memory_object(g, "conjuror", "dressing_table")["ok"], true, "deck on dressing table")
	Clock.jump(g, Balance.NIGHT_START)
	Haunting.enter(g, "conjuror")
	Haunting.reach_end(g, "conjuror")
	eq(Haunting.answer_conjuror(g, ["lantern", "silk", "dove_cage"])["ok"], false, "wrong order only hints")
	eq(Haunting.resume_point(g, "conjuror"), "choice", "puzzle retries")
	eq(Haunting.answer_conjuror(g, ["silk", "lantern", "dove_cage"])["ok"], true, "correct order resolves")
	return true

## Day 1: check in Harold, deliver candle, advance to day 2 and pay out.
func day1_to_day2(g: GameState, deliver := true) -> void:
	Clock.jump(g, Balance.ARRIVAL_TIME)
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
	Clock.jump(g, Balance.ARRIVAL_TIME)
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

func test_save_write_failure() -> bool:
	SaveManager.delete_all()
	var g := fresh()
	g.cash = 77
	# A directory where the temp file belongs blocks FileAccess.open, simulating a full/read-only profile.
	SaveManager._ensure_dir()
	if FileAccess.file_exists(SaveManager.TMP):
		DirAccess.remove_absolute(SaveManager.TMP)
	DirAccess.make_dir_recursive_absolute(SaveManager.TMP)
	eq(SaveManager.write(g.to_dict()), false, "blocked save write reports failure")
	eq(SaveManager.read().is_empty(), true, "failed save write leaves no save")
	DirAccess.remove_absolute(SaveManager.TMP)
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

func test_rejected_import_atomic() -> bool:
	SaveManager.delete_all()
	var g := fresh()
	g.cash = 150
	SaveManager.write(g.to_dict())
	var slot := FileAccess.get_file_as_string(SaveManager.CURRENT)
	var bad: Dictionary = g.to_dict()
	bad["cash"] = 999
	bad["guest_log"] = []
	eq(g.from_dict(bad), false, "from_dict rejects a malformed v6 save before adopting it")
	eq(g.cash, 150, "direct rejected load leaves live coins")
	var parsed := SaveManager.parse(JSON.stringify(bad))
	eq(parsed.is_empty() or not g.from_dict(parsed), true, "malformed v6 import is rejected")
	eq(g.cash, 150, "rejected import leaves live coins")
	eq(g.guest_log is Dictionary, true, "rejected import leaves live guest log")
	eq(g.day, 1, "rejected import leaves live clock")
	eq(FileAccess.get_file_as_string(SaveManager.CURRENT), slot, "rejected import leaves save slot")
	var bad_stories: Array = [
		{"visit": [], "again": false, "next_visit": 0, "scene": ""},
		{"visit": 0, "again": false, "next_visit": {}, "scene": ""},
		{"visit": -1, "again": false, "next_visit": 0, "scene": ""},
		{"visit": 0, "again": "no", "next_visit": 0, "scene": ""},
		{"visit": 0, "again": false, "next_visit": 0, "scene": 3},
	]
	for i: int in bad_stories.size():
		var bad_story: Dictionary = g.to_dict()
		bad_story["guest_stories"] = {"ivy_penhallow": bad_stories[i]}
		eq(g.from_dict(bad_story), false, "malformed guest story entry %d is rejected" % i)
		eq(SaveManager.parse(JSON.stringify(bad_story)).is_empty(), true, "malformed guest story entry %d fails import parsing" % i)
		eq(g.guest_stories.has("ivy_penhallow"), false, "rejected guest story entry %d is not adopted" % i)
	eq(FileAccess.get_file_as_string(SaveManager.CURRENT), slot, "rejected story import leaves save slot")
	SaveManager.delete_all()
	return true

func test_no_softlock() -> bool:
	# Broke player can still earn via the errand every day and a missed guest doesn't block progress.
	var g := fresh()
	g.cash = 0
	eq(g.do_errand()["ok"], true, "errand with 0 coins")
	eq(g.do_errand()["ok"], false, "errand once per day")
	Clock.jump(g, 22 * 60)
	eq(g.arrival["status"], "left", "unassigned guest leaves at 22:00 without penalty")
	g.sleep()
	eq(g.do_errand()["ok"], true, "errand available again next day")
	g.cash = 0
	eq(g.set_furniture("room_101", "brass_bed")["ok"], false, "cannot afford decor, no crash")
	return true

func test_full_arc() -> bool:
	var g := fresh()
	day1_to_day2(g)                                  # day 2 morning, Harold pending
	g.checkout("stay_1")
	eq(g.cash, 177, "165 + 12 request")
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

func test_input_glyphs() -> bool:
	## Glyphs (Steam Deck work): device-aware prompt labels. Keyboard labels must stay
	## byte-identical to the pre-gamepad strings (e2e ui_audit asserts "Requests 0 (R)").
	Glyphs.last_device = Glyphs.KEYBOARD
	eq(Glyphs.label(&"interact"), "E", "keyboard interact glyph is E")
	eq(Glyphs.label(&"cancel"), "Esc", "keyboard cancel glyph is Esc")
	eq(Glyphs.label(&"ledger"), "J", "keyboard ledger glyph is J")
	eq(Glyphs.label(&"requests"), "R", "keyboard requests glyph is R")
	eq(Glyphs.label(&"scroll"), "W/S or mouse wheel", "keyboard scroll hint text")
	Glyphs.last_device = Glyphs.GAMEPAD
	eq(Glyphs.label(&"interact"), "A", "pad interact glyph is A")
	eq(Glyphs.label(&"cancel"), "B", "pad cancel glyph is B")
	eq(Glyphs.label(&"ledger"), "R1", "pad ledger glyph is R1")
	eq(Glyphs.label(&"requests"), "L1", "pad requests glyph is L1")
	eq(Glyphs.label(&"scroll"), "stick or D-pad", "pad scroll hint text")
	var pad := InputEventJoypadMotion.new()
	Glyphs.note_device(pad)
	eq(Glyphs.last_device, Glyphs.GAMEPAD, "joypad motion switches labels to pad")
	var key := InputEventKey.new()
	Glyphs.note_device(key)
	eq(Glyphs.last_device, Glyphs.KEYBOARD, "key event switches labels back to keyboard")
	Glyphs.last_device = Glyphs.KEYBOARD
	return true

func test_settings_and_ledger() -> bool:
	eq(Prefs.DEFAULTS["reduce_flashes"], false, "flashes default off")
	eq(Prefs.DEFAULTS["reduce_loud"], false, "reduce sudden loud sounds default off")
	var g := fresh()
	eq(g.to_dict()["settings"].keys(), ["clock_speed"], "comfort settings are not in the save")
	for i in 9:
		g.stays["s%d" % i] = {"guest": "harold_pike", "room": "room_101", "checkin_day": i + 1, "status": "settled"}
	var lines := g.ledger_lines()
	eq(lines.size() < 30, true, "ledger stays short enough to fit the panel")
	eq("\n".join(lines).contains("earlier stays not shown"), true, "ledger notes trimmed stays")
	return true

func test_request_objective() -> bool:
	var g := fresh()
	Clock.jump(g, Balance.ARRIVAL_TIME)
	g.take_item("tea")
	eq(g.objective().contains("A guest is waiting"), true, "waiting guest takes priority")
	g.put_back_item()
	g.assign_guest("room_101")           # Harold wants a candle
	g.take_item("tea")
	var o := g.objective()
	eq(o.contains("wants a candle, not a cup of tea"), true, "wrong item is called out: " + o)
	g.put_back_item()
	g.clues.append("clue_ledger")
	g.clues.append("clue_photo")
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
	Clock.jump(g, 22 * 60 - 1)
	eq(g.arrival["status"], "waiting", "unserved candidate remains just before 22:00")
	Clock.tick(g, 1)
	eq(g.arrival["status"], "left", "the candidate leaves at 22:00 before sleep")
	var r: Dictionary = Romance.v(g)
	eq(r["missed"], true, "unserved visit is marked missed")
	eq(r["affinity"], 0, "no penalty to affinity")
	eq(int(r["next_visit"]) > 1, true, "automatically offered again")
	var next_visit := int(r["next_visit"])
	g.sleep()
	eq(int(r["next_visit"]), next_visit, "sleep does not reschedule the same departure again")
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
	Clock.jump(g, 8 * 60 + 59)
	eq(g.shop_buy("cafe", "pastry")["ok"], false, "shops closed until 09:00")
	eq(Clock.where(g, "barista"), {}, "barista absent before opening")
	Clock.tick(g, 1)
	eq(Clock.where(g, "barista").get("map", ""), "cafe", "barista appears at opening")
	eq(g.shop_buy("cafe", "pastry")["ok"], true, "buy pastry")
	eq(g.carrying, "pastry", "holding pastry")
	eq(g.shop_buy("cafe", "tea")["ok"], false, "hands full")
	g.carrying = ""
	eq(g.shop_buy("antique", "velvet_bed")["ok"], true, "buy furniture")
	eq(g.shop_buy("antique", "velvet_bed")["ok"], false, "cannot buy twice")
	eq(g.owned_furniture.has("velvet_bed"), true, "owned")
	Clock.jump(g, 18 * 60)
	eq(g.shop_buy("cafe", "tea")["ok"], false, "closed at 18:00 even during evening")
	eq(Clock.where(g, "barista"), {}, "barista leaves at closing")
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
		Clock.jump(g, Balance.ARRIVAL_TIME)
		if g.arrival["guest"] == Romance.ID:
			eq(g.arrival["status"], "waiting", "Vivienne actually reaches the desk on her due date")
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

## Market Day: every seventh day of a season (days 5, 12, 19, 26), chosen so it never
## lands on the Lantern Festival, the Long Night or the Spring Reopening.
func test_market_days() -> bool:
	eq(Calendar.is_market_day(5), true, "autumn 5 is a market day")
	eq(Calendar.is_market_day(4), false, "autumn 4 is not")
	eq(Calendar.is_market_day(12), true, "autumn 12")
	eq(Calendar.is_market_day(19), true, "autumn 19")
	eq(Calendar.is_market_day(26), true, "autumn 26")
	eq(Calendar.is_market_day(27), false, "autumn 27 is not")
	eq(Calendar.is_market_day(28 + 5), true, "winter 5 is the next market day")
	eq(Calendar.is_market_day(56 + 5), true, "spring 5 (day 61) is a market day")
	eq(Calendar.is_market_day(56 + 7), false, "the spring reopening flea market (spring 7) is its own day")
	var clash: Array = []
	for d in range(1, 113):
		if Calendar.is_market_day(d) and not (Calendar.festival(d) in ["", "summer_visitors"]):
			clash.append(d)
	eq(clash, [], "market days never land on the lantern, long night or reopening festivals")
	var count := 0
	for d in range(1, 29):
		if Calendar.is_market_day(d):
			count += 1
	eq(count, 4, "four market days in a season")
	return true

## The market's trade rules: better find prices than Nell, a rotating half-price deal,
## one line of gossip and one shift at the hotel's stall a market day (once-guards in flags).
func test_market_trade() -> bool:
	var g := fresh()
	g.day = 5
	g.minute = Balance.SHOP_OPEN + 30
	eq(Market.is_open(g), true, "the market opens at 09:00 on a market day")
	g.minute = Balance.SHOP_OPEN - 30
	eq(Market.is_open(g), false, "closed before 09:00")
	g.minute = Balance.SHOP_CLOSE
	eq(Market.is_open(g), false, "closed at shop close")
	g.day = 6
	g.minute = Balance.SHOP_OPEN + 30
	eq(Market.is_open(g), false, "no market on an ordinary day")
	# Finds fetch twice Nell's price.
	g.day = 5
	g.minute = Balance.SHOP_OPEN + 30
	g.satchel = {"sea_glass": 1, "driftwood": 1}
	eq(Market.find_price("sea_glass") > Shore.find_value("sea_glass"), true, "the market pays more than Nell")
	var c := g.cash
	var r := Market.sell_find(g, "sea_glass")
	eq(r.get("ok", false), true, "selling a find at the market works")
	eq(g.cash, c + Market.find_price("sea_glass"), "the market price is paid")
	eq(int(g.satchel.get("sea_glass", 0)), 0, "the find leaves the satchel")
	eq(Market.sell_find(g, "sea_glass").get("ok", false), false, "cannot sell what you don't have")
	g.day = 6
	eq(Market.sell_find(g, "driftwood").get("ok", false), false, "no sales when the market is shut")
	# Deal of the day: deterministic, from the antique shop stock, about half price.
	g.day = 5
	var deal := Market.deal_item(g)
	eq(deal != "", true, "there is a deal of the day")
	eq(Content.data()["shop"]["antique"].has(deal), true, "the deal comes from the antique shop stock: " + deal)
	eq(Market.deal_item(g), deal, "the deal is stable through the day")
	var cost: int = int(Content.data()["shop"]["antique"][deal])
	eq(Market.deal_price(deal) * 2 <= cost + 1, true, "the deal is about half price")
	eq(Market.deal_price(deal) > 0, true, "the deal costs something")
	var other := fresh()
	other.day = 6
	eq(Market.deal_item(other) != deal, true, "the deal rotates from day to day")
	var is_furniture: bool = Content.data()["furniture"].has(deal)
	g.cash = 200
	var before_owned := g.owned_furniture.duplicate()
	var br := Market.buy_deal(g)
	eq(br.get("ok", false), true, "buying the deal works: " + String(br.get("msg", "")))
	eq(g.cash, 200 - Market.deal_price(deal), "the deal costs its discounted price")
	if is_furniture:
		eq(g.owned_furniture.has(deal), true, "the furniture deal joins the owned list")
	else:
		eq(g.carrying, deal, "the item deal goes into your hands")
	eq(g.owned_furniture.size() >= before_owned.size(), true, "owned list is sane")
	eq(Market.buy_deal(g).get("ok", false), false, "the deal can be bought once")
	# Gossip once per market day; the hotel's stall pays a wage once a market day.
	var gl := Market.gossip(g)
	eq(gl != "", true, "a market day has a line of gossip")
	eq(Market.gossip(g), "", "the gossip is told once a day")
	g.cash = 100
	var mr := Market.man_stall(g)
	eq(mr.get("ok", false), true, "manning the hotel stall works")
	eq(g.cash, 100 + Balance.MARKET_STALL_PAY, "the stall pays its wage")
	eq(Market.man_stall(g).get("ok", false), false, "the stall is manned once a day")
	var n := fresh()
	n.day = 12
	n.minute = Balance.SHOP_OPEN + 30
	eq(Market.man_stall(n).get("ok", false), true, "a new market day can be manned again")
	eq(Market.gossip(n) != gl, true, "the gossip moves on the next market day")
	# The square has stalls and vendors only while the market is open.
	var t := fresh()
	t.day = 6
	t.minute = Balance.SHOP_OPEN + 30
	eq(_market_props(t) == 0, true, "no stalls on an ordinary day")
	t.day = 5
	eq(_market_props(t) >= 3, true, "stalls stand on a market day")
	t.minute = Balance.SHOP_OPEN - 30
	eq(_market_props(t) == 0, true, "stalls are gone before opening")
	# Waking on a market day says so.
	var w := fresh()
	w.day = 4
	var sr := w.sleep()
	eq(sr.get("ok", false), true, "sleep advances the day")
	eq(w.day, 5, "day 5 begins")
	eq(String(sr.get("msg", "")).contains("market in the square"), true, "the day-start notes the market: " + String(sr.get("msg", "")))
	var w2 := fresh()
	w2.day = 5
	w2.sleep()
	eq(w2.day, 6, "day 6 begins")
	return true

func _market_props(s: GameState) -> int:
	var n := 0
	for p: Dictionary in Maps.props("town", s):
		if String(p["id"]).begins_with("market_"):
			n += 1
	return n

func _prop_ids(map_id: String, s: GameState) -> Array:
	var out: Array = []
	for p: Dictionary in Maps.props(map_id, s):
		out.append(p["id"])
	return out

## Morning town life: tables and 1-3 seated patrons in the cafe and square 09:00-13:00
## (derived from the day, nothing saved), villagers on their morning rounds, and a
## once-a-day line from each of them.
func test_townsfolk_mornings() -> bool:
	var g := fresh()
	g.minute = 8 * 60
	eq(Townsfolk.morning_life(g), false, "no patrons before the cafe opens at 09:00")
	eq(Townsfolk.patrons(g).is_empty(), true, "no patrons at 08:00")
	var m := fresh()
	m.minute = 10 * 60
	eq(Townsfolk.morning_life(m), true, "morning life runs at 10:00")
	var ps := Townsfolk.patrons(m)
	eq(ps.size() >= 1 and ps.size() <= 4, true, "one to four patrons are out at 10:00")
	var cafe_n := 0
	var square_n := 0
	var seen := {}
	for p: Dictionary in ps:
		seen[String(p["id"])] = true
		if String(p["map"]) == "cafe":
			cafe_n += 1
		else:
			eq(String(p["map"]), "town", "a patron sits in the cafe or the square")
			square_n += 1
	eq(cafe_n >= 1 and cafe_n <= 3, true, "1-3 patrons in the cafe")
	eq(square_n <= 2, true, "0-2 patrons in the square")
	eq(seen.size(), ps.size(), "each patron is in one seat only")
	eq(JSON.stringify(Townsfolk.patrons(m)), JSON.stringify(ps), "the morning is deterministic")
	m.minute = 13 * 60
	eq(Townsfolk.patrons(m).is_empty(), true, "patrons are gone when the ferry docks at 13:00")
	var saw_square := false
	var counts := {}
	for d in range(1, 15):
		var day := fresh()
		day.day = d
		day.minute = 10 * 60
		var list := Townsfolk.patrons(day)
		counts[list.size()] = true
		for p: Dictionary in list:
			if String(p["map"]) == "town":
				saw_square = true
			eq(Townsfolk.patron_def(String(p["id"])).is_empty(), false, "patron def exists: " + String(p["id"]))
	eq(saw_square, true, "some mornings put a patron at a square table")
	eq(counts.size() > 1, true, "how many patrons come out varies by day")
	# Map props: tables always, patrons only in the morning.
	var cafe_props := _prop_ids("cafe", m)
	var town_props := _prop_ids("town", m)
	eq(cafe_props.has("cafe_table_a") and cafe_props.has("cafe_table_b") and cafe_props.has("cafe_table_c"), true, "the cafe has its tables")
	eq(town_props.has("town_table_a") and town_props.has("town_table_b"), true, "the square has its tables")
	var morning := fresh()
	morning.minute = 10 * 60
	var saw_patron_prop := false
	for p: Dictionary in Townsfolk.patrons(morning):
		if String(p["map"]) == "cafe":
			saw_patron_prop = saw_patron_prop or _prop_ids("cafe", morning).has("patron_" + String(p["id"]))
		if String(p["map"]) == "town":
			saw_patron_prop = saw_patron_prop or _prop_ids("town", morning).has("patron_" + String(p["id"]))
	eq(saw_patron_prop, true, "patrons show as actors on the map")
	var evening := fresh()
	evening.minute = 14 * 60
	for id: Variant in _prop_ids("cafe", evening):
		eq(String(id).begins_with("patron_"), false, "no patrons in the cafe after 13:00")
	# Patron talk: a line once a day, then a nod.
	var pstate := fresh()
	pstate.minute = 10 * 60
	var pid := String(ps[0]["id"])
	var line := Townsfolk.patron_talk(pstate, pid)
	eq(line != "", true, "a patron has a line to say")
	eq(line != Townsfolk.patron_talk(pstate, pid), true, "the second talk of the day is a nod")
	pstate.day = 2
	eq(Townsfolk.patron_talk(pstate, pid) != Townsfolk.patron_talk(pstate, pid), true, "a new day brings a line again")
	# Villagers keep their morning rounds.
	var v := fresh()
	v.minute = 8 * 60
	eq(Clock.where(v, "mira_todd").get("map", ""), "town", "Mira is in the square at 08:00")
	eq(Clock.where(v, "bram_cotter").get("map", ""), "harbour", "Bram is at the harbour at 08:00")
	eq(Clock.where(v, "june_hale").get("map", ""), "seafront", "June is on the shore at 08:00")
	eq(_prop_ids("town", v).has("mira_todd"), true, "Mira shows in the square")
	eq(_prop_ids("harbour", v).has("bram_cotter"), true, "Bram shows at the harbour")
	eq(_prop_ids("seafront", v).has("june_hale"), true, "June shows on the shore")
	v.minute = 14 * 60
	eq(_prop_ids("town", v).has("mira_todd"), false, "Mira is gone by 14:00")
	eq(_prop_ids("harbour", v).has("bram_cotter"), false, "Bram is gone by 14:00")
	eq(_prop_ids("seafront", v).has("june_hale"), false, "June is gone by 14:00")
	# Villager talk: a line once a day, then busy; the gossipy one passes on today's rumour.
	v.minute = 8 * 60
	var mira_line := Townsfolk.villager_talk(v, "mira_todd")
	eq(mira_line != "", true, "Mira has a morning line")
	eq(Townsfolk.villager_talk(v, "mira_todd"), String(Townsfolk.villager_def("mira_todd").get("busy", "")), "Mira is busy on a second talk")
	v.day = 2
	eq(Townsfolk.villager_talk(v, "mira_todd") != String(Townsfolk.villager_def("mira_todd").get("busy", "")), true, "a new day brings a line again")
	var r := fresh()
	r.minute = 8 * 60
	r.memory_stage = "resolved"
	eq(Word.next(r).is_empty(), false, "Eleanor's rumour is going around")
	eq(Townsfolk.villager_talk(r, "bram_cotter").contains("forty years"), true, "Bram passes on the day's rumour")
	eq(Word.heard(r, "eleanor"), false, "the villager does not spend Nell's rumour")
	eq(bool(Townsfolk.villager_def("bram_cotter").get("rumour", false)), true, "Bram is the gossipy villager")
	return true

## Shopkeepers rotate a few lines of small talk by day instead of one frozen line.
func test_shop_talk_rotation() -> bool:
	var g := fresh()
	var d1 := Townsfolk.shop_talk_node(g, "cafe_talk")
	eq(d1, "cafe_talk", "day 1 starts on the first line")
	g.day = 2
	var d2 := Townsfolk.shop_talk_node(g, "cafe_talk")
	eq(d2 != d1, true, "day 2 brings another line")
	eq(Content.dialogue(d2).is_empty(), false, "the picked node exists")
	eq(Townsfolk.shop_talk_node(g, "rowan_talk") != "rowan_talk", true, "Rowan rotates too")
	eq(Townsfolk.shop_talk_node(g, "lucien_talk") != "lucien_talk", true, "Lucien rotates too")
	g.day = 1
	eq(Townsfolk.shop_talk_node(g, "missing_talk"), "missing_talk", "a missing base falls back to itself")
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
	Clock.jump(g, 22 * 60)
	eq(g.arrival["status"], "waiting", "concierge still holds candidates at ordinary guest departure")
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
	g.day = 4
	g.memory_stage = "resolved"
	g._start_day()
	eq(g.arrival["guest"], "ivy_penhallow", "the first arrival is Ivy's story visit")
	eq(g.arrival2["guest"], "dorothea_pembrook", "a second, different guest is due")
	Clock.jump(g, Balance.ARRIVAL_TIME)
	eq(g.arrival["status"], "waiting", "first arrival is waiting at the desk")
	eq(g.arrival2["status"], "waiting", "second arrival is waiting at the desk")
	var h := fresh()
	eq(h.arrival2["guest"], "", "no second arrival before Room 107")
	return true

## Once Room 107 is open, an ordinary day fills the second room with a returning regular:
## slot 2 falls back to the away-longest pool instead of staying empty (playtest 2026-12-31).
func test_second_arrival_regulars() -> bool:
	var g := fresh()
	GuestStory.st(g, "ivy_penhallow")["visit"] = 3       # her story is finished: no story guest due
	g.guest_log = {"margaret_soames": 1, "oswin_tate": 1}
	var first := Guests.for_day(g, 6, 1)
	eq(first != "", true, "slot 1 still has a guest")
	var second := Guests.for_day(g, 6, 2, first)
	eq(second != "", true, "slot 2 takes a returning regular instead of staying empty")
	eq(second != first, true, "the same guest is never sent twice in a day")
	eq(second, Guests._away(g, 6, first), "slot 2 falls back to the away-longest pool")
	# A day with a story and a rumour guest still fills the second place from step 3 first.
	var k := fresh()
	k.memory_stage = "resolved"                         # tells Eleanor's rumour: Dorothea is known
	var s1 := Guests.for_day(k, 4, 1)
	eq(s1, "ivy_penhallow", "the story guest leads slot 1 on her first day")
	eq(Guests.for_day(k, 4, 2, s1), "dorothea_pembrook", "a rumour guest still takes slot 2 before the away pool")
	# The morning start fills arrival2 once Room 107 is open, and leaves it empty before.
	var h := fresh()
	eq(h.arrival2["guest"], "", "no second arrival before Room 107")
	h.rooms["room_107"]["condition"] = "dirty"
	h.day = 6
	h._start_day()
	eq(h.arrival["guest"] != "", true, "first arrival filled")
	eq(h.arrival2["guest"] != "", true, "second arrival filled once Room 107 is open")
	eq(h.arrival2["guest"] != h.arrival["guest"], true, "two different guests arrive")
	# The ledger explains how to earn a second guest, then names tomorrow's second guest.
	var l := fresh()
	eq("\n".join(l.ledger_lines()).contains("second guest a day needs the west wing"), true, "ledger says the second guest needs Room 107")
	l.rooms["room_107"]["condition"] = "dirty"
	l.day = 6
	GuestStory.st(l, "ivy_penhallow")["visit"] = 3
	l.guest_log = {"margaret_soames": 1, "oswin_tate": 1}
	var opened := "\n".join(l.ledger_lines())
	eq(opened.contains("second guest a day needs the west wing"), false, "goal line goes once Room 107 is open")
	eq(opened.contains("(second room)"), true, "ledger names the second expected guest")
	return true

## Slot 2's economy after the west wing: a week of ordinary two-guest days past day 35 fills
## both rooms, and each second stay nets between 50 and the 65 coins PHASE5_PLAN budgets
## for a second arrival (playtest follow-up balance check; no runaway late-game income).
func test_second_guest_income() -> bool:
	var g := fresh()
	g.day = 36
	for rid: String in ["room_101", "room_103", "room_105", "room_107"]:
		g.rooms[rid]["condition"] = "ready"
	g.guest_log = {"margaret_soames": 20, "oswin_tate": 21, "clara_dunn": 22,
		"dorothea_pembrook": 30, "silas_wren": 31, "agnes_thrale": 32, "basil_crump": 33, "rosalind_kemp": 34}
	g._start_day()
	var low := Balance.STAY_REVENUE - Balance.PREP_COST
	var high := low + Balance.TIP
	eq(high, 65, "a matched stay nets the 65 coins PHASE5_PLAN budgets for the second arrival")
	var two_days := 0
	var week_second := 0
	for _d in 7:
		# Let the morning knock window pass (09:00) before settling yesterday's guests.
		Clock.jump(g, Balance.WAKE_END)
		for sid: String in g.pending_checkouts():
			g.checkout(sid)
		var second_guest := String(g.arrival2["guest"])
		var first_guest := String(g.arrival["guest"])
		eq(first_guest != "", true, "slot 1 filled on day %d" % g.day)
		eq(second_guest != first_guest, true, "slot 2 differs from slot 1 when filled")
		sim_tidy(g)
		Clock.jump(g, Balance.ARRIVAL_TIME)
		sim_arrivals(g)
		var day_net := 0
		var second_net := 0
		var guests := 0
		for sid: String in g.stays:
			var st: Dictionary = g.stays[sid]
			if int(st["checkin_day"]) != g.day:
				continue
			guests += 1
			day_net += g.stay_net(sid)
			if String(st["guest"]) == second_guest:
				second_net += g.stay_net(sid)
		if second_guest != "":
			two_days += 1
			eq(second_net >= low and second_net <= high, true, "second stay on day %d nets %d (budget %d-%d)" % [g.day, second_net, low, high])
			week_second += second_net
			eq(guests, 2, "two guests stay on day %d" % g.day)
			eq(day_net >= low * 2 and day_net <= high * 2, true, "two-guest day %d nets %d" % [g.day, day_net])
		else:
			eq(guests, 1, "one guest stays on day %d" % g.day)
		eq(g.cash >= 0, true, "cash stays out of debt on day %d" % g.day)
		g.sleep()
	eq(two_days >= 6, true, "ordinary days past day 35 carry two guests (%d of 7)" % two_days)
	eq(week_second >= low * two_days, true, "the second arrival adds at least %d coins a day" % low)
	return true

## With Hettie hired, the rooms she tidied at day start show her tidying them 07:00-10:00,
## so the hired-staff perk is something you watch.
func test_housekeeper_tidy_actor() -> bool:
	var g := fresh()
	g.rooms["room_103"]["condition"] = "dirty"
	g.rooms["room_105"]["condition"] = "dirty"
	eq(Staff.hire(g, "housekeeper")["ok"], true, "Hettie is on the staff")
	g.day = 2
	g._start_day()
	eq(g.room_condition("room_105"), "ready", "she cleans the dirty room at day start")
	g.minute = Balance.DAY_START + 30
	eq(_prop_ids("room_103", g).has("hettie"), true, "room 103 shows Hettie tidying it in the morning")
	eq(_prop_ids("room_105", g).has("hettie"), true, "room 105 shows Hettie tidying it in the morning")
	eq(_prop_ids("room_101", g).has("hettie"), false, "a room she did not tidy shows no Hettie")
	g.minute = Balance.TIDY_END
	eq(Staff.tidying(g, "room_105"), false, "Hettie is done by 10:00")
	eq(_prop_ids("room_105", g).has("hettie"), false, "no Hettie actor from 10:00")
	# Not hired: nothing to see.
	var h := fresh()
	h.rooms["room_105"]["condition"] = "dirty"
	h.day = 2
	h._start_day()
	h.minute = Balance.DAY_START + 30
	eq(_prop_ids("room_105", h).has("hettie"), false, "no Hettie when she is not hired")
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

## A map with several doors puts you back at the door you came in by (spawn at the used
## door's walk-up spot). The lighthouse is the far right of the shore; the harbour door is the far left.
func test_spawn_from() -> bool:
	eq(Maps.spawn_from("seafront", "lighthouse"), Vector2(532, 150), "leaving the lighthouse returns you to the lighthouse door")
	eq(Maps.spawn_from("seafront", "harbour"), Vector2(42, 130), "leaving the harbour returns you to the harbour door")
	eq(Maps.spawn_from("lobby", "room_101"), Vector2(487, 130), "lobby keeps its per-door spawns")
	return true

## Every spirit has a 4x4 sheet of 32x48 cells whose edge pixels are transparent (the spectral shader's
## glow and shimmer sample neighbouring texels; docs/PHASE6_PLAN.md 2.5).
func test_spirits_have_art() -> bool:
	var spirits: Array = Content.data().get("spirits", [])
	eq(spirits.size() > 0, true, "content.json lists spirits")
	for tex: String in spirits:
		var path := "res://assets/art/%s.png" % tex
		eq(ResourceLoader.exists(path), true, "spirit sheet %s exists" % tex)
		eq(Content.is_spirit(tex), true, "%s is a spirit" % tex)
		var img: Image = (load(path) as Texture2D).get_image()
		eq(img.get_size(), Vector2i(128, 192), "%s is 4x4 cells of 32x48" % tex)
		var edge := 0
		for y in img.get_height():
			for x in img.get_width():
				if (x % 32 == 0 or x % 32 == 31 or y % 48 == 0 or y % 48 == 47) and img.get_pixel(x, y).a > 0.0:
					edge += 1
		eq(edge, 0, "%s has a transparent 1 px margin in every cell" % tex)
	return true

## Every named speaker in content.json -> portraits resolves to a drawn 64x64 portrait.
func test_portraits_have_art() -> bool:
	var portraits: Dictionary = Content.data().get("portraits", {})
	eq(portraits.size() > 0, true, "content.json lists portraits")
	for speaker: String in portraits:
		var tex := Content.portrait_for(speaker)
		eq(tex != "", true, "%s has a portrait" % speaker)
		if tex != "":
			eq((load("res://assets/art/%s.png" % tex) as Texture2D).get_size(), Vector2(64, 64), "%s portrait is 64x64" % speaker)
	return true

# ======================= Phase 6a =======================

func test_clock_phase_from_minute() -> bool:
	var g := fresh()
	eq(g.minute, 7 * 60, "a new day starts at 07:00")
	for row: Array in [[420, 0], [719, 0], [720, 1], [1019, 1], [1020, 2], [1259, 2], [1260, 3], [1499, 3]]:
		g.minute = row[0]
		eq(g.phase, row[1], "phase boundary at minute %d" % g.minute)
		eq(g.is_night(), row[1] == Balance.NIGHT, "night predicate at minute %d" % g.minute)
	g.minute = 24 * 60 + 17
	eq(g.clock(), "00:17", "clock label wraps at midnight without changing day")
	g = fresh()
	g.advance_phase()
	eq(g.minute, 12 * 60, "phase advance stops at noon")
	eq(g.arrival["status"], "none", "noon does not call the arrival event")
	Clock.jump(g, 13 * 60 + 29)
	eq(g.arrival["status"], "none", "not before 13:30")
	Clock.tick(g, 1)
	eq(g.arrival["status"], "waiting", "arrival at exactly 13:30")
	return true

func test_clock_event_once() -> bool:
	var g := fresh()
	var first := Clock.jump(g, 22 * 60)
	eq(g.arrival["status"], "left", "the unseated guest leaves")
	eq(g.fired_today.count("arrivals"), 1, "arrivals recorded once")
	eq(g.fired_today.count("guest_leaves"), 1, "departure recorded once")
	g.phase = 0
	eq(g.minute, Balance.DAY_START, "phase setter can rewind for tests")
	eq(Clock.jump(g, 22 * 60)["events"], [], "recrossing fired minutes cannot replay events")
	eq(g.fired_today, first["events"], "rewind leaves the day's event ledger intact")
	eq(g.arrival["status"], "left", "the guest is not brought back")
	g.sleep()
	eq(g.fired_today, [], "new day clears the event ledger")
	eq(Clock.jump(g, Balance.ARRIVAL_TIME)["events"], ["shop_open", "boat", "arrivals"], "new day fires its own arrivals")
	return true

func test_clock_jump_in_order() -> bool:
	var g := fresh()
	eq(Clock.shop_open(g), false, "shops closed at 07:00")
	eq(Clock.jump(g, 21 * 60)["events"], ["shop_open", "boat", "arrivals", "asks_afternoon", "evening", "shop_close", "asks_evening", "night"], "normal day's events are chronological")
	eq(g.arrival["status"], "waiting", "unseated guest remains through 21:00")
	eq(Clock.jump(g, 22 * 60)["events"], ["guest_leaves"], "the guest leaves at 22:00, not nightfall")
	var lantern := fresh()
	lantern.day = 21
	lantern._start_day()
	eq(Clock.jump(lantern, 9 * 60)["events"], ["shop_open"], "shops open at 09:00")
	eq(Clock.shop_open(lantern), true, "shop query opens on the boundary")
	eq(Clock.jump(lantern, 22 * 60 + 59)["events"], ["boat", "arrivals", "asks_afternoon", "evening", "asks_evening", "night", "guest_leaves"], "festival skips the usual closing event")
	eq(Clock.shop_open(lantern), true, "Lantern Festival shops still open at 22:59")
	eq(Clock.where(lantern, "lucien").get("map", ""), "antique", "festival extends the shopkeeper's schedule")
	eq(Clock.tick(lantern, 1)["events"], ["festival_shop_close", "late"], "festival shops close at exactly 23:00, then the haunt warning passes")
	eq(Clock.shop_open(lantern), false, "festival shops now closed")
	eq(Clock.where(lantern, "lucien"), {}, "shopkeeper leaves at festival closing")
	Clock.jump(lantern, 24 * 60 + 59)
	eq(Clock.where(lantern, "ambrose").get("map", ""), "lobby", "Ambrose's 21:00–01:00 schedule includes 00:59")
	return true

func test_clock_reload_no_refire() -> bool:
	var g := fresh()
	Clock.jump(g, Balance.ARRIVAL_TIME)
	g.assign_guest("room_101")
	Clock.tick(g, 3)
	g.settings["clock_speed"] = "relaxed"
	var h := GameState.new()
	eq(h.from_dict(SaveManager.parse(JSON.stringify(g.to_dict()))), true, "reload a current-version mid-afternoon save")
	eq(h.minute, g.minute, "exact minute persists through JSON")
	eq(h.fired_today, g.fired_today, "already-fired events persist through JSON")
	eq(h.settings["clock_speed"], "relaxed", "relaxed clock persists through JSON")
	h.phase = 0
	eq(Clock.jump(h, Balance.ARRIVAL_TIME)["events"], [], "loaded event ledger prevents a re-fire after rewind")
	eq(h.arrival["status"], "seated", "the checked-in guest stays seated")
	eq(h.stays.keys(), g.stays.keys(), "reload and recross do not add stays")
	eq(h.stay_in_room("room_101").get("guest", ""), "harold_pike", "Harold remains in his assigned room")
	return true

func test_clock_paused() -> bool:
	for blocked: bool in [false, true]:
		for focused: bool in [false, true]:
			for visible: bool in [false, true]:
				eq(Clock.can_tick(blocked, focused, visible), not blocked and focused and visible,
					"clock gate: blocked=%s focused=%s visible=%s" % [blocked, focused, visible])
	return true

func test_doze_off_no_loss() -> bool:
	var g := fresh()
	day1_to_day2(g)
	g.checkout("stay_1")
	g.take_item("tea")
	g.inspect_clue("clue_photo")
	g.location = {"map": "town", "x": 200.0, "y": 100.0}
	Clock.jump(g, Balance.DAY_END - 1)
	var prior := g.to_dict().duplicate(true)
	var result := Clock.tick(g, 1)
	eq(result["events"], ["doze"], "only the 01:00 doze event fires")
	eq(result["day_ended"], true, "clock reports the overnight transition")
	eq(g.day, int(prior["day"]) + 1, "doze settles precisely one day")
	eq(g.last_settled_day, prior["day"], "settlement stamp advances precisely once")
	eq(g.minute, Balance.DAY_START, "wake at 07:00")
	eq(g.location["map"], "owner", "wake in the owner's quarters")
	for key: String in ["cash", "carrying", "clues", "stays", "paid_stays"]:
		eq(g.to_dict()[key], prior[key], "dozing preserves %s" % key)
	eq(Clock.tick(g, 1)["day_ended"], false, "next minute does not settle again")
	return true

func test_rest_same_as_wait() -> bool:
	for target: int in [Balance.EVENING_START, Balance.NIGHT_START]:
		var rested := fresh()
		var waited := fresh()
		for g: GameState in [rested, waited]:
			g.inspect_clue("clue_photo")
			g.do_errand()
			# Fund the repair through the same stay payout used by the normal opening loop.
			day1_to_day2(g)
			g.checkout("stay_1")
			g.repair_room("room_103")
			g.place_photo()
		var jumped := Clock.jump(rested, target)
		var slowly: Array = []
		for _minute in range(waited.minute, target):
			var result := Clock.tick(waited, 1)
			slowly.append_array(result["events"])
		eq(rested.minute, target, "rest stops at its target")
		eq(jumped["events"], slowly, "rest emits the same ordered events as waiting")
		eq(rested.to_dict(), waited.to_dict(), "rest and waiting leave identical saved state")
		eq(rested.haunt_tonight, target == Balance.NIGHT_START, "night rest rings the haunting cue")
	return true

func test_daily_limits_hold() -> bool:
	var g := fresh()
	Wings.st(g, "ballroom")["state"] = "restored"
	Wings.st(g, "library")["state"] = "restored"
	Wings.st(g, "kitchen")["state"] = "restored"
	Clock.jump(g, Balance.ARRIVAL_TIME)
	stay_with(g, "vivienne")
	eq(g.do_errand()["ok"], true, "first daily errand")
	eq(Rel.talk(g, "vivienne")["ok"], true, "first daily talk")
	g.take_item("book")
	eq(Rel.give_gift(g, "vivienne")["ok"], true, "first daily gift")
	eq(g.service_available("tea"), false, "tea unavailable before 14:00")
	Clock.jump(g, 14 * 60)
	eq(g.serve("tea")["ok"], true, "tea available at 14:00")
	Clock.tick(g, 20)
	eq(g.serve("tea")["ok"], false, "tea cannot repeat later in its window")
	eq(g.service_available("dinner"), false, "dinner unavailable before 17:00")
	Clock.jump(g, Balance.EVENING_START)
	eq(g.do_errand()["ok"], false, "phase change does not reopen errand")
	eq(Rel.talk(g, "vivienne")["ok"], false, "phase change does not reopen talk")
	g.take_item("book")
	eq(Rel.give_gift(g, "vivienne")["ok"], false, "phase change does not reopen gift")
	eq(g.serve("dinner")["ok"], true, "dinner available at 17:00")
	eq(Wings.evening_event(g)["ok"], true, "ballroom available at 17:00")
	Clock.tick(g, 1)
	var h := GameState.new()
	eq(h.from_dict(SaveManager.parse(JSON.stringify(g.to_dict()))), true, "reload after daily services")
	eq(h.serve("dinner")["ok"], false, "dinner cannot repeat after reload")
	eq(Wings.evening_event(h)["ok"], false, "ballroom cannot repeat after reload")
	h.sleep()
	eq(h.do_errand()["ok"], true, "next day reopens errand")
	eq(Rel.talk(h, "vivienne")["ok"], true, "next day reopens talk")
	eq(Rel.give_gift(h, "vivienne")["ok"], true, "next day reopens gift")
	Clock.jump(h, 16 * 60 + 59)
	eq(h.service_available("tea"), true, "next day reopens tea through 16:59")
	Clock.jump(h, 17 * 60)
	eq(h.service_available("tea"), false, "fresh allowance does not extend tea beyond 17:00")
	eq(h.service_available("dinner"), true, "next day reopens dinner")
	eq(Wings.evening_event_available(h), true, "next day reopens ballroom while a guest is present")
	Clock.jump(h, 20 * 60)
	eq(h.service_available("dinner"), false, "unserved dinner closes at 20:00")
	Clock.jump(h, Balance.NIGHT_START)
	eq(Wings.evening_event_available(h), false, "unhosted ballroom closes at 21:00")
	return true

func _without_luggage(a: Dictionary) -> Dictionary:
	var c := a.duplicate()
	c.erase("luggage")
	return c

func test_migration_v3_v4() -> bool:
	for row: Array in [["morning", 480, []], ["waiting", 720, ["shop_open"]],
			["night_haunt", 1260, ["shop_open", "boat", "arrivals", "asks_afternoon", "evening", "shop_close", "asks_evening", "night"]],
			["midgame", 1020, ["shop_open", "boat", "arrivals", "asks_afternoon", "evening"]]]:
		var id: String = row[0]
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_v3_%s.json" % id))
		eq(int(raw["version"]), 3, id + " is a historical v3 save")
		var migrated := SaveManager.migrate(raw.duplicate(true))
		eq(GameState.validate(migrated), "", id + " migrates and validates")
		eq(migrated.has("phase"), false, id + " drops the obsolete phase key")
		var g := GameState.new()
		eq(g.from_dict(migrated), true, id + " loads after migration")
		eq(g.minute, row[1], id + " maps phase to a representative minute")
		eq(g.fired_today, row[2], id + " marks only already-passed events as fired")
		eq(g.settings["clock_speed"], "normal", id + " defaults to normal clock speed")
		eq(g.to_dict()["version"], Balance.SAVE_VERSION, id + " resaves at the current version")
		eq(g.phase, int(raw["phase"]), id + " retains its gameplay phase")
		eq(g.day, int(raw["day"]), id + " retains day")
		eq(g.cash, int(raw["cash"]), id + " retains cash")
		eq(_without_luggage(g.arrival), raw["arrival"], id + " retains desk state")
		eq(g.haunt_tonight, raw["haunt_tonight"], id + " retains the haunting cue")
		match id:
			"waiting":
				Clock.jump(g, Balance.ARRIVAL_TIME)
				eq(_without_luggage(g.arrival), raw["arrival"], "13:30 cannot overwrite the migrated waiting guest")
			"night_haunt":
				eq(g.can_enter_memory(), true, "the real night save can still enter Eleanor's memory")
			"midgame":
				eq(Wings.restored(g, "ballroom"), true, "the real midgame save keeps the ballroom")
				eq(g.met.has("adrian"), true, "the real midgame save remembers Adrian")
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
		if st["status"] == "active" and g.carrying == "":
			for entry: Dictionary in st.get("requests", []):
				if not Requests.OPEN_STATES.has(entry.get("state", "")):
					continue
				var req := Requests.def(entry.get("id", ""))
				if req.get("kind", "") == "fetch":
					g.take_item(req.get("item", ""))
					g.deliver_item(st["room"])
					break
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

## Follow the real income and expense rules from a fresh save, without the story soak's grants.
func test_economy_soak() -> bool:
	var g := fresh()
	g.inspect_clue("clue_photo")
	var gate_day := 0
	for _d in 45:
		for sid: String in g.pending_checkouts():
			g.checkout(sid)
		g.do_errand()
		sim_spend(g)
		if not g.flags.get("photo_placed", false) and g.room_condition("room_103") != "locked":
			g.place_photo()
		sim_tidy(g)
		Clock.jump(g, Balance.ARRIVAL_TIME)
		sim_arrivals(g)
		for id: String in Rel.present_ids(g):
			Rel.talk(g, id)
		Clock.jump(g, 14 * 60)
		if g.service_available("tea"):
			g.serve("tea")
		Clock.jump(g, Balance.EVENING_START)
		if g.service_available("dinner"):
			g.serve("dinner")
		Wings.evening_event(g)
		if Wings.restored(g, "library"):
			Actions.run(g, "clue:clue_register")
		if Wings.restored(g, "west_wing"):
			Actions.run(g, "clue:clue_lamp_ring")
		Clock.jump(g, Balance.NIGHT_START)
		sim_hauntings(g)
		eq(g.cash >= 0, true, "real economy never goes into debt on day %d" % g.day)
		if Endgame.ready(g):
			gate_day = g.day
			break
		g.sleep()
	eq(gate_day >= 30 and gate_day <= 45, true,
		"basement gate reached on day 30–45 (actual %d; cash %d; missing %s)" % [gate_day, g.cash, Endgame.missing_clues(g)])
	if gate_day > 0:
		eq(Endgame.open(g)["ok"], true, "diligent player's basement gate opens through the real rules")
	print("economy soak: basement gate day ", gate_day, ", cash ", g.cash)
	return true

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
		Clock.jump(g, Balance.ARRIVAL_TIME)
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
		sim_tidy(g); Clock.jump(g, Balance.ARRIVAL_TIME); sim_arrivals(g); g.advance_phase(); g.advance_phase()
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


# ---------- Phase 6a follow-up: the soft haunting deadline (docs/HAUNT_DEADLINE.md) ----------

const HAUNT_CHAIN: Array[String] = ["piano", "dumbwaiter", "well", "landing"]

## A world in which every Phase 5 haunting up to `id` could be unlocked: earlier ones in the chain
## are resolved, `id` itself is unlocked and waiting. The clock is left on day 1, early morning.
func _haunt_world(g: GameState, id: String) -> void:
	g.memory_stage = "resolved"
	g.cash = 5000
	for w: String in ["ballroom", "kitchen", "courtyard", "west_wing"]:
		Wings.st(g, w)["state"] = "restored"
	Wings.buy_part(g, "ballroom", "strings")
	Wings.buy_part(g, "ballroom", "action")
	Rel.v(g, "isolde")["introduced"] = true
	for earlier: String in HAUNT_CHAIN:
		if earlier == id:
			break
		Haunting.st(g, earlier)["stage"] = "resolved"

func _haunt_night(id: String) -> GameState:
	var g := fresh()
	_haunt_world(g, id)
	Clock.jump(g, Balance.NIGHT_START)
	return g

func test_haunt_miss_keeps_progress() -> bool:
	# Eleanor: the memory is not entered; the photo, clues and cash stay and she returns at 21:00.
	var e := fresh()
	reach_night_with_photo(e)
	eq(e.haunt_tonight, true, "Eleanor waits tonight")
	var e_clues: Array = e.clues.duplicate()
	var e_cash: int = e.cash
	var r := Clock.jump(e, Balance.DAY_END)
	eq(r["day_ended"], true, "the night ends at 01:00")
	eq(e.day, 2, "day 2")
	eq(e.haunt_tonight, false, "a missed cue clears")
	eq(e.flags["photo_placed"], true, "the photograph stays where it was placed")
	eq(e.clues, e_clues, "a miss loses no clue")
	eq(e.cash, e_cash, "a miss costs nothing")
	Clock.jump(e, Balance.NIGHT_START)
	eq(e.haunt_tonight, true, "Eleanor returns at the next 21:00")
	eq(e.can_enter_memory(), true, "and the mirror still opens the memory")
	# The Porter: even a half-finished corridor walk keeps its stage.
	var p := fresh()
	_porter_ready(p)
	Porter.enter(p)
	Porter.reach_end(p)
	var p_clues: Array = p.clues.duplicate()
	Clock.jump(p, Balance.DAY_END)
	eq(p.porter_tonight, false, "the Porter's cue clears")
	eq(p.porter_stage, "walked", "his stage is kept")
	eq(p.clues, p_clues, "his clue is kept")
	Clock.jump(p, Balance.NIGHT_START)
	eq(p.porter_tonight, true, "the Porter returns at the next 21:00")
	# Every generic haunting, left half-way.
	for id: String in HAUNT_CHAIN:
		var g := _haunt_night(id)
		eq(Haunting.tonight(g, id), true, "%s stirs tonight" % id)
		Haunting.enter(g, id)
		var stage := Haunting.stage(g, id)
		var clues: Array = g.clues.duplicate()
		var relics: Array = g.relics.duplicate()
		var cash: int = g.cash
		Clock.jump(g, Balance.DAY_END)
		eq(Haunting.tonight(g, id), false, "%s: the cue clears after a miss" % id)
		eq(Haunting.stage(g, id), stage, "%s: stage kept" % id)
		eq(g.clues, clues, "%s: clues kept" % id)
		eq(g.relics, relics, "%s: relics kept" % id)
		eq(g.cash, cash, "%s: cash kept" % id)
		Clock.jump(g, Balance.NIGHT_START)
		eq(Haunting.tonight(g, id), true, "%s returns at the next 21:00" % id)
	return true

func test_haunt_resume_walked() -> bool:
	for id: String in ["piano", "dumbwaiter"]:
		var g := _haunt_night(id)
		eq(Haunting.resume_point(g, id), "open", "%s opens from the start" % id)
		Haunting.enter(g, id)
		eq(Haunting.resume_point(g, id), "open", "%s restarts while active" % id)
		Haunting.reach_end(g, id)
		eq(Haunting.stage(g, id), "walked", "%s left at walked (step back / not yet)" % id)
		eq(Haunting.resume_point(g, id), "choice", "%s offers its choice again the same night" % id)
		eq(Haunting.resume_point(g, "porter"), "", "an unrelated haunting offers nothing")
		Clock.jump(g, Balance.DAY_END)
		eq(Haunting.stage(g, id), "walked", "%s stays walked over the day" % id)
		eq(Haunting.resume_point(g, id), "", "%s offers nothing by day" % id)
		Clock.jump(g, Balance.NIGHT_START)
		eq(Haunting.resume_point(g, id), "choice", "%s offers its choice again on a later night" % id)
		for _n in 2:
			Clock.jump(g, Balance.DAY_END)
			Clock.jump(g, Balance.NIGHT_START)
		eq(Haunting.resume_point(g, id), "choice", "%s still offers it two nights on" % id)
		var choice: String = "listen" if id == "piano" else "carry"
		eq(Haunting.choose(g, id, choice)["ok"], true, "%s resolves from the resumed choice" % id)
		eq(Haunting.resume_point(g, id), "", "%s is done" % id)
		eq(Haunting.stage(g, id), "resolved", "%s resolved" % id)
		if id == "piano":
			eq(Haunting.unlocked(g, "dumbwaiter"), true, "resolving the piano unlocks the dumbwaiter")
			Clock.jump(g, Balance.DAY_END)
			Clock.jump(g, Balance.NIGHT_START)
			eq(Haunting.tonight(g, "dumbwaiter"), true, "and the dumbwaiter stirs the next night")
	# The soft-lock itself: a walked piano must never leave the endgame clues out of reach.
	var m := _haunt_night("piano")
	Haunting.enter(m, "piano"); Haunting.reach_end(m, "piano")
	eq(Haunting.unlocked(m, "dumbwaiter"), false, "the dumbwaiter waits for the piano to resolve")
	Haunting.choose(m, "piano", "listen")
	eq(Haunting.unlocked(m, "dumbwaiter"), true, "it unlocks once the piano is resolved")
	return true

func test_haunt_late_warning() -> bool:
	eq(Balance.HAUNT_WARN, 1380, "the warning is at 23:00")
	eq(Clock.format_time(Balance.HAUNT_WARN), "23:00", "1380 is 23:00")
	var ids: Array[String] = []
	for event: Array in Clock.EVENTS:
		ids.append(event[1])
	eq(ids.has("late"), true, "'late' is a timed event")
	var times: Array = Clock.EVENTS.map(func(ev: Array) -> int: return ev[0])
	var sorted_times := times.duplicate()
	sorted_times.sort()
	eq(times, sorted_times, "the event table stays time-sorted")
	# Pending: the warning speaks once, with a toast.
	var g := _haunt_night("piano")
	eq(Haunting.late_now(g), false, "no amber before 23:00")
	var before := Clock.jump(g, Balance.HAUNT_WARN - 1)
	eq(before["events"].has("late"), false, "nothing at 22:59")
	var r := Clock.jump(g, Balance.HAUNT_WARN)
	eq(r["events"], ["late"], "'late' fires at 23:00")
	eq(String(r["msg"]).contains("night is getting on"), true, "the warning names the time pressure")
	eq(String(r["msg"]).contains("ballroom piano"), true, "and the haunting that is waiting")
	eq(Haunting.late_now(g), true, "the HUD clock turns amber while pending")
	eq(Clock.jump(g, Balance.HAUNT_WARN + 10)["events"], [], "it speaks once")
	# Reload: past events never refire, before the warning it still fires exactly once.
	var early := _haunt_night("piano")
	Clock.jump(early, Balance.HAUNT_WARN - 5)
	var loaded := GameState.new()
	loaded.from_dict(SaveManager.parse(JSON.stringify(early.to_dict())))
	eq(Clock.jump(loaded, Balance.HAUNT_WARN)["events"], ["late"], "a reload before 23:00 still gets the warning once")
	var after := GameState.new()
	after.from_dict(SaveManager.parse(JSON.stringify(loaded.to_dict())))
	eq(after.fired_today.has("late"), true, "'late' is recorded in fired_today")
	eq(Clock.jump(after, Balance.HAUNT_WARN + 20)["events"], [], "a reload after 23:00 never refires it")
	eq(Haunting.late_now(after), true, "the tint survives a reload while pending")
	# Not pending: silent (the event is still recorded, so nothing refires later).
	var quiet := fresh()
	var q := Clock.jump(quiet, Balance.HAUNT_WARN)
	eq(q["events"].has("late"), true, "'late' still passes on a quiet night")
	eq(String(q["msg"]).contains("getting on"), false, "but says nothing when nothing is pending")
	eq(Haunting.late_now(quiet), false, "and the clock stays gold")
	# Resolved before 23:00: silent.
	var done := _haunt_night("piano")
	Haunting.enter(done, "piano"); Haunting.reach_end(done, "piano"); Haunting.choose(done, "piano", "listen")
	var d := Clock.jump(done, Balance.HAUNT_WARN)
	eq(String(d["msg"]).contains("getting on"), false, "silent once the haunting is resolved")
	eq(Haunting.late_now(done), false, "no amber once it is resolved")
	# Room 103 occupied: Eleanor cannot be visited tonight, so no warning for her.
	var occupied := fresh()
	reach_night_with_photo(occupied)
	occupied.rooms["room_103"]["condition"] = "occupied"
	eq(Haunting.pending_tonight(occupied), [], "an occupied Room 103 is not pending")
	eq(String(Clock.jump(occupied, Balance.HAUNT_WARN)["msg"]).contains("getting on"), false, "no warning for a haunting that cannot happen")
	# Order stays chronological on a Lantern night too.
	var lantern := fresh()
	lantern.day = 21
	lantern._start_day()
	Clock.jump(lantern, Balance.HAUNT_WARN + 5)
	var order: Array = Clock.EVENTS.map(func(ev: Array) -> String: return ev[1]).filter(func(id: String) -> bool: return lantern.fired_today.has(id))
	eq(lantern.fired_today, order, "fired_today stays time-ordered")
	eq(lantern.fired_today.back(), "late", "'late' comes last at 23:05")
	return true

func test_haunt_objective_tonight() -> bool:
	# A pending haunting outranks an open request at night.
	var g := fresh()
	_haunt_world(g, "piano")
	Clock.jump(g, Balance.ARRIVAL_TIME)
	g.assign_guest("room_101")
	eq(g.objective().contains("Tonight from 21:00"), true, "by day tonight's haunting leads")
	eq(g.objective().contains("would like"), false, "the day line outranks an ordinary request")
	Clock.jump(g, Balance.NIGHT_START - 1)
	Clock.jump(g, Balance.NIGHT_START)
	eq(g.open_requests().is_empty(), false, "the request is still open")
	var o := g.objective()
	eq(o.contains("ballroom"), true, "the night objective names the place: " + o)
	eq(o.contains("01:00"), true, "and the deadline: " + o)
	eq(o.contains("would like"), false, "above open requests")
	# Eleanor.
	var e := fresh()
	reach_night_with_photo(e)
	Clock.jump(e, Balance.GUEST_LEAVES)   # the unseated guest has gone home
	eq(e.objective().contains("Room 103") and e.objective().contains("01:00"), true, "Eleanor's objective names Room 103 and 01:00: " + e.objective())
	# Two at once: a short list of places.
	var two := _haunt_night("piano")
	two.relationships[Romance.ID] = Romance.default_state(99)
	Romance.v(two)["hint_given"] = true
	two.porter_tonight = true
	Clock.jump(two, Balance.GUEST_LEAVES)
	eq(Haunting.pending_tonight(two), ["porter", "piano"], "the Porter and the piano are both pending")
	var both := two.objective()
	eq(both.contains("linen cupboard") and both.contains("ballroom piano") and both.contains("01:00"), true, "every pending haunting appears: " + both)
	# Resolved: gone.
	Haunting.enter(two, "piano"); Haunting.reach_end(two, "piano"); Haunting.choose(two, "piano", "listen")
	Porter.enter(two); Porter.reach_end(two); Porter.choose(two, true)
	eq(two.objective().contains("01:00"), false, "no deadline line once everything is resolved")
	# After a miss the daytime objective says where and when.
	var miss := _haunt_night("piano")
	Clock.jump(miss, Balance.DAY_END)
	eq(miss.day, 2, "morning after the miss")
	eq(miss.objective().contains("Tonight from 21:00: the ballroom piano"), true, "daytime line after a miss: " + miss.objective())
	Clock.jump(miss, Balance.GUEST_LEAVES)
	eq(miss.objective().contains("01:00"), true, "and the night objective is back at 21:00: " + miss.objective())
	# Every haunting has the text the objective needs.
	for id: String in ["eleanor", "porter", "piano", "dumbwaiter", "well", "landing"]:
		var def := Haunting.def(id)
		for key: String in ["place", "objective", "missed"]:
			eq(String(def.get(key, "")) != "", true, "%s has an '%s' text" % [id, key])
		eq(String(def["objective"]).contains("01:00"), true, "%s's objective states the deadline" % id)
	return true

func test_room_103_occupied_waits() -> bool:
	var g := fresh()
	g.cash = 400
	g.inspect_clue("clue_photo")
	g.repair_room("room_103")
	g.place_photo()
	g.rooms["room_103"]["condition"] = "ready"
	Clock.jump(g, Balance.ARRIVAL_TIME)
	eq(g.assign_guest("room_103")["ok"], true, "a guest takes Room 103")
	for sid: String in g.stays:
		for entry: Dictionary in g.stays[sid].get("requests", []):
			entry["state"] = "done"   # the occupied-room line is for a quiet night
	Clock.jump(g, Balance.NIGHT_START)
	eq(g.haunt_tonight, true, "the cue is set")
	eq(g.can_enter_memory(), false, "but the room is occupied")
	eq(g.objective().contains("tomorrow night"), true, "the objective says tomorrow night: " + g.objective())
	eq(g.objective().contains("occupied"), true, "and why")
	eq(Haunting.pending_tonight(g), [], "nothing is pending tonight")
	var r := g.sleep()
	eq(r["missed"], [], "nothing is reported as missed")
	eq(g.flags["photo_placed"], true, "the photograph stays")
	for sid: String in g.pending_checkouts():
		g.checkout(sid)
	eq(g.room_vacant("room_103"), true, "the room is vacant after checkout")
	Clock.jump(g, Balance.GUEST_LEAVES)
	eq(g.haunt_tonight, true, "tomorrow night the cue is set again")
	eq(g.can_enter_memory(), true, "and Eleanor can appear")
	eq(g.objective().contains("Room 103") and g.objective().contains("01:00"), true, "the objective is the mirror again: " + g.objective())
	return true

func test_concierge_skips_103() -> bool:
	var g := fresh()
	g.stars_best = 3
	g.flags["photo_placed"] = true
	g.rooms["room_101"]["condition"] = "dirty"
	g.rooms["room_103"]["condition"] = "ready"
	g.rooms["room_105"]["condition"] = "ready"
	Staff.hire(g, "concierge")
	eq(g.haunt_ready(), true, "Eleanor is due")
	g.arrival = {"guest": "harold_pike", "status": "waiting"}
	g.phase = Balance.EVENING - 1
	g.advance_phase()
	eq(g.arrival["status"], "seated", "the guest is seated")
	eq(g.stay_in_room("room_105").get("guest", ""), "harold_pike", "in Room 105")
	eq(g.rooms["room_103"]["condition"], "ready", "Room 103 is left free for Eleanor")
	# Only 103 free: the guest waits rather than taking it.
	var h := fresh()
	h.stars_best = 3
	h.flags["photo_placed"] = true
	h.rooms["room_101"]["condition"] = "dirty"
	h.rooms["room_103"]["condition"] = "ready"
	h.rooms["room_105"]["condition"] = "dirty"
	Staff.hire(h, "concierge")
	h.arrival = {"guest": "harold_pike", "status": "waiting"}
	h.phase = Balance.EVENING - 1
	h.advance_phase()
	eq(h.arrival["status"], "waiting", "the guest waits at the desk instead")
	eq(h.rooms["room_103"]["condition"], "ready", "Room 103 stays free")
	# Without the haunting due, 103 is an ordinary room again.
	var k := fresh()
	k.stars_best = 3
	k.rooms["room_101"]["condition"] = "dirty"
	k.rooms["room_103"]["condition"] = "ready"
	k.rooms["room_105"]["condition"] = "dirty"
	Staff.hire(k, "concierge")
	eq(k.haunt_ready(), false, "no photograph, no haunting")
	k.arrival = {"guest": "harold_pike", "status": "waiting"}
	k.phase = Balance.EVENING - 1
	k.advance_phase()
	eq(k.arrival["status"], "seated", "seated when Eleanor is not due")
	eq(k.rooms["room_103"]["condition"], "occupied", "in Room 103")
	return true

func test_sleep_reports_missed() -> bool:
	var g := _haunt_night("piano")
	var r := g.sleep()
	eq(r["missed"], ["piano"], "sleep() reports the missed haunting")
	eq(Haunting.missed_note(r["missed"]).contains("ballroom"), true, "the morning toast names it: " + Haunting.missed_note(r["missed"]))
	eq(Haunting.pending_tonight(g), [], "nothing is pending in the morning")
	eq(Haunting.tonight(g, "piano"), false, "the cue clears")
	# A doze at 01:00 reports the same.
	var d := _haunt_night("well")
	var z := Clock.jump(d, Balance.DAY_END)
	eq(z["missed"], ["well"], "the 01:00 doze reports it too")
	# Two missed at once, in a stable order.
	var two := _haunt_night("piano")
	two.relationships[Romance.ID] = Romance.default_state(99)
	Romance.v(two)["hint_given"] = true
	two.porter_tonight = true
	var t2 := two.sleep()
	eq(t2["missed"], ["porter", "piano"], "both are reported")
	eq(Haunting.missed_note(t2["missed"]).contains("linen cupboard") and Haunting.missed_note(t2["missed"]).contains("ballroom piano"), true, "the note names both: " + Haunting.missed_note(t2["missed"]))
	# Eleanor.
	var e := fresh()
	reach_night_with_photo(e)
	eq(e.sleep()["missed"], ["eleanor"], "Eleanor is reported")
	# All resolved: empty list.
	var done := _haunt_night("piano")
	Haunting.enter(done, "piano"); Haunting.reach_end(done, "piano"); Haunting.choose(done, "piano", "listen")
	eq(done.sleep()["missed"], [], "an empty list when everything is resolved")
	var quiet := fresh()
	Clock.jump(quiet, Balance.NIGHT_START)
	eq(quiet.sleep()["missed"], [], "an empty list on a quiet night")
	eq(Haunting.missed_note([]), "", "no note when nothing was missed")
	# Nothing is lost.
	var kept := _haunt_night("dumbwaiter")
	Haunting.enter(kept, "dumbwaiter")
	var cash: int = kept.cash
	kept.sleep()
	eq(kept.cash, cash, "a miss costs nothing")
	eq(Haunting.stage(kept, "dumbwaiter"), "active", "its stage is kept")
	Clock.jump(kept, Balance.NIGHT_START)
	eq(Haunting.tonight(kept, "dumbwaiter"), true, "and it returns at the next 21:00")
	return true

# ======================= Phase 6c: the crossing =======================

func _reload(g: GameState) -> GameState:
	var h := GameState.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	return h

func test_migration_v4_v5() -> bool:
	for id: String in ["morning", "waiting", "midgame", "night_haunt", "long_night"]:
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_v4_%s.json" % id))
		eq(int(raw["version"]), 4, id + " is a real v4 save")
		var migrated := SaveManager.migrate(raw.duplicate(true))
		eq(GameState.validate(migrated), "", id + " migrates to v5 and validates")
		var g := GameState.new()
		eq(g.from_dict(migrated), true, id + " loads")
		eq(g.to_dict()["version"], Balance.SAVE_VERSION, id + " resaves at the current version")
		eq(g.satchel, {}, id + " starts with an empty satchel")
		eq(g.shore["bottles_read"], [], id + " has read no bottles")
		eq(String(g.arrival.get("luggage", "x")), "", id + " migrated guest has no luggage on the quay")
		eq(g.day, int(raw["day"]), id + " keeps day")
		eq(g.minute, int(raw["minute"]), id + " keeps minute")
		eq(g.cash, int(raw["cash"]), id + " keeps cash")
		eq(g.arrival["status"], raw["arrival"]["status"], id + " keeps desk state")
		eq(g.location, raw["location"], id + " keeps location")
		eq(g.fired_today.has("boat"), g.minute >= Balance.BOAT_TIME and Ferry.boat_runs(g.day), id + " records the 13:00 boat only once passed")
		var before := g.fired_today.size()
		Clock.jump(g, g.minute)
		eq(g.fired_today.size(), before, id + " does not replay events on load")
		if id == "long_night":
			eq(Ferry.boat_runs(g.day), false, "the v4 Long Night fixture has no boat")
	return true

func test_older_saves_reach_v5() -> bool:
	for f: String in ["save_v1_ledger", "save_v1_night2", "save_v2_dating", "save_v2_midquest", "save_v3_midgame", "save_v3_waiting", "save_v4_midgame"]:
		var d := SaveManager.parse(FileAccess.get_file_as_string("res://tests/fixtures/%s.json" % f))
		eq(d.is_empty(), false, f + " parses through the whole chain")
		eq(int(d.get("version", 0)), Balance.SAVE_VERSION, f + " ends at the current version")
		eq(d.has("satchel") and d.has("shore"), true, f + " gains the 6c keys")
	return true

func _arrived() -> GameState:
	var g := fresh()
	Clock.jump(g, Balance.ARRIVAL_TIME)
	return g

func test_luggage_once() -> bool:
	var g := _arrived()
	eq(g.arrival["luggage"], "quay", "the boat guest's luggage waits on the quay")
	eq(Ferry.take_luggage(g, 1)["ok"], true, "the suitcase can be lifted before check-in")
	eq(Ferry.deliver_luggage(g, "room_101")["ok"], false, "but not delivered before its owner checks in")
	eq(g.objective().contains("waiting"), true, "the waiting guest still comes first")
	var cash := g.cash
	g.assign_guest("room_101")
	eq(g.objective(), "Take the suitcase up to Room 101.", "objective points at the room")
	eq(Ferry.deliver_luggage(g, "room_103")["ok"], false, "the wrong room refuses it")
	var r := Ferry.deliver_luggage(g, "room_101")
	eq(r["ok"], true, "delivered to the right room")
	eq(g.cash, cash + Balance.LUGGAGE_TIP, "+5 once")
	eq(String(r.get("line", "")) != "", true, "a line of the guest's story")
	eq(g.carrying, "", "hands are free again")
	eq(Ferry.take_luggage(g, 1)["ok"], false, "the trolley is empty now")
	var h := _reload(g)
	eq(h.arrival["luggage"], "carried", "carried survives reload")
	eq(Ferry.take_luggage(h, 1)["ok"], false, "and cannot be carried again after reload")
	eq(Ferry.deliver_luggage(h, "room_101")["ok"], false, "and cannot be tipped twice")
	eq(h.cash, cash + Balance.LUGGAGE_TIP, "still only one tip")
	return true

func test_luggage_sent_up_no_penalty() -> bool:
	var g := _arrived()
	g.assign_guest("room_101")
	var cash := g.cash
	var rel := g.relationships.duplicate(true)
	var r := Clock.jump(g, Balance.NIGHT_START)
	eq(g.arrival["luggage"], "sent", "the harbour boy takes it up at 21:00")
	eq(String(r["msg"]).contains("harbour boy"), true, "and says so")
	eq(g.cash, cash, "no tip and no penalty")
	eq(g.relationships, rel, "no relationship change")
	eq(Ferry.take_luggage(g, 1)["ok"], false, "nothing left on the trolley")
	# Carrying it when the day ends: it has gone up, the hands are cleared, nothing lost.
	var g2 := _arrived()
	Ferry.take_luggage(g2, 1)
	var c2 := g2.cash
	g2.sleep()
	eq(g2.carrying, "", "a suitcase in hand at bedtime has gone up")
	eq(g2.cash >= c2, true, "nothing taken from the player")
	# Putting it back frees the hands.
	var g3 := _arrived()
	Ferry.take_luggage(g3, 1)
	eq(Ferry.return_luggage(g3)["ok"], true, "a suitcase can go back on the trolley")
	eq([g3.carrying, g3.arrival["luggage"]], ["", "quay"], "back on the quay")
	return true

func test_no_boat_long_night() -> bool:
	for d: int in [48, 49, 50]:
		eq(Ferry.boat_runs(d), false, "no boat on Long Night day %d" % d)
	for d: int in [1, 47, 51, 170]:
		eq(Ferry.boat_runs(d), true, "the boat runs on day %d" % d)
	var g := fresh()
	g.rooms["room_107"]["condition"] = "ready"
	g.day = 47
	g._start_day()
	eq(g.arrival2["guest"] != "", true, "a normal day with Room 107 open brings a second guest")
	g.day = 48
	g._start_day()
	eq(g.arrival2["guest"], "", "no second (boat) guest on the Long Night")
	var r := Clock.jump(g, Balance.ARRIVAL_TIME)
	eq((r["events"] as Array).has("boat"), false, "no 13:00 boat event")
	eq(g.arrival["status"], "waiting", "the stranded walk-in still reaches the desk")
	eq(g.arrival["luggage"], "", "and has no luggage on the quay")
	eq(Ferry.boat_in(g), false, "no boat at the quay")
	eq(Ferry.board_lines(g)[0].begins_with("NO SAILINGS"), true, "the board says so")
	return true

func test_tide_deterministic() -> bool:
	eq(Shore.is_low(1, 420), false, "high water at 07:00 on day 1")
	eq(Shore.is_low(1, 780), true, "low water at 13:00 on day 1")
	eq(Shore.is_low(1, 660), true, "low within two hours (11:00)")
	eq(Shore.is_low(1, 659), false, "but not 10:59")
	eq(Shore.is_low(1, 1140), false, "high again at 19:00")
	eq(Shore.is_low(1, 1500), true, "low again at 01:00")
	eq(Shore.first_high(2), 470, "each day's tide is 50 minutes later")
	eq(Shore.next_turn(1, 420), {"kind": "low", "minute": 780}, "the next turn after high water is low water")
	eq(Shore.next_turn(1, 800), {"kind": "high", "minute": 1140}, "and then high water")
	for d: int in [1, 2, 15, 48, 100]:
		for m: int in [420, 700, 900, 1300]:
			for spot: String in ["tide_a", "tide_b", "pool"]:
				eq(Shore.find_at(d, m, spot), Shore.find_at(d, m, spot), "finds are deterministic")
	var seen := {}
	for d: int in range(1, 113):
		for spot: String in ["tide_a", "tide_b"]:
			seen[Shore.find_at(d, 600, spot)] = true
	for item: String in ["sea_glass", "cockle_shell", "driftwood", "gull_feather", "amber", "gull_egg", "starfish", "lantern_scrap"]:
		eq(seen.has(item), true, "%s washes up during a year" % item)
	for d: int in range(1, 22):
		eq(Shore.find_at(d, 600, "tide_a") == "lantern_scrap" or Shore.find_at(d, 600, "tide_b") == "lantern_scrap", false, "no lantern scrap before the festival (day %d)" % d)
	eq(Shore.find_at(1, 420, "pool"), "", "the rock pools are under water at high tide")
	eq(Shore.find_at(1, 780, "pool") != "", true, "and hold a find at low tide")
	return true

func test_finds_once_per_day() -> bool:
	var g := fresh()
	eq(Shore.spots_now(g), ["tide_a", "tide_b"], "two tideline finds at high water")
	eq(Shore.take_find(g, "tide_a")["ok"], true, "take one")
	eq(Shore.take_find(g, "tide_a")["ok"], false, "only once a day")
	Clock.jump(g, 780)
	eq(Shore.take_find(g, "tide_a")["ok"], false, "even after the tide turns")
	eq(Shore.spots_now(g).has("pool"), true, "low tide uncovers the rock pools")
	var h := _reload(g)
	eq(Shore.take_find(h, "tide_a")["ok"], false, "taken finds stay taken after reload")
	eq(h.satchel, g.satchel, "the satchel survives reload")
	h.sleep()
	eq(Shore.take_find(h, "tide_a")["ok"], true, "a new day, a new find")
	var total := 0
	for k: String in h.satchel:
		total += int(h.satchel[k])
	eq(total, 2, "two finds in the satchel")
	return true

func test_satchel_cap() -> bool:
	var g := fresh()
	var item := Shore.find_at(g.day, g.minute, "tide_a")
	g.satchel[item] = Balance.SATCHEL_CAP
	eq(Shore.take_find(g, "tide_a")["ok"], false, "five of a kind is the limit")
	eq(int(g.satchel[item]), Balance.SATCHEL_CAP, "still five")
	eq(Shore.spots_now(g).has("tide_a"), true, "the find stays on the tideline")
	g.satchel[item] = Balance.SATCHEL_CAP - 1
	eq(Shore.take_find(g, "tide_a")["ok"], true, "room for one more")
	eq(g.carrying, "", "finds never use the hands")
	return true

func test_bottles_read_once() -> bool:
	var g := fresh()
	eq(Shore.bottle_today(g).is_empty(), true, "no bottle on day 1")
	g.day = 3
	eq(String(Shore.bottle_today(g).get("id", "")), "bottle_tea", "the first bottle on day 3")
	var r := Shore.read_bottle(g)
	eq([r["ok"], String(r.get("bottle", ""))], [true, "bottle_tea"], "read it")
	eq(Shore.read_bottle(g)["ok"], false, "read once")
	g.day = 20
	eq(String(Shore.bottle_today(g).get("id", "")), "bottle_lights", "a missed bottle waits on the tideline")
	Shore.read_bottle(g)
	eq(String(Shore.bottle_today(g).get("id", "")), "bottle_waiter", "then the next")
	var h := _reload(g)
	eq(h.shore["bottles_read"], ["bottle_tea", "bottle_lights"], "read bottles survive reload")
	var texts := 0
	for b: Dictionary in Content.data()["bottles"]:
		texts += 1 if String(b["text"]).length() > 20 else 0
	eq(texts, 5, "five authored bottles")
	var lights := false
	for b: Dictionary in Content.data()["bottles"]:
		lights = lights or String(b["text"]).containsn("the lights have gone out up at the hotel")
	eq(lights, true, "one says the lights have gone out up at the hotel")
	return true

func test_nell_trade() -> bool:
	var g := fresh()
	eq(Shore.nell_open(g), true, "Nell's stall opens at 07:00")
	var cash := g.cash
	eq(Shore.buy_fish(g)["ok"], true, "buy a fish")
	eq([g.carrying, g.cash], ["fish", cash - Balance.FISH_PRICE], "into the hands for 6 coins")
	eq(Shore.buy_fish(g)["ok"], false, "hands full")
	g.satchel["sea_glass"] = 2
	cash = g.cash
	eq(Shore.sell_find(g, "sea_glass")["ok"], true, "Nell buys sea glass")
	eq([g.cash, int(g.satchel["sea_glass"])], [cash + 4, 1], "for 4 coins")
	eq(Shore.sell_find(g, "starfish")["ok"], false, "only what you have")
	eq(Shore.nell_gossip(g).contains("Ned"), true, "her first line mentions Ned")
	eq(Shore.nell_gossip(g) != "", true, "then a line of gossip")
	Clock.jump(g, Balance.NELL_CLOSE)
	eq(Shore.nell_open(g), false, "closed at 15:00")
	eq(Shore.sell_find(g, "sea_glass")["ok"], false, "no trade when shut")
	# Fresh fish at dinner: +5 per guest dining.
	var k := _arrived()
	k.assign_guest("room_101")
	Wings.st(k, "kitchen")["state"] = "restored"
	k.carrying = "fish"
	Clock.jump(k, Balance.EVENING_START)
	cash = k.cash
	var r := k.serve("dinner")
	eq([r["ok"], k.cash, k.carrying], [true, cash + Balance.FISH_DINNER_BONUS, ""], "fish supper: +5 for the one guest")
	return true

func test_tip_never_affinity() -> bool:
	var g := fresh()
	g.memory_stage = "resolved"
	Rel.introduce(g, "adrian", g.day)
	g.arrival = {"guest": "adrian", "status": "none"}
	Clock.jump(g, Balance.ARRIVAL_TIME)
	eq(g.arrival["luggage"], "quay", "a candidate's luggage waits on the quay too")
	g.assign_guest("room_101")
	var before := g.relationships.duplicate(true)
	Ferry.take_luggage(g, 1)
	var cash := g.cash
	eq(Ferry.deliver_luggage(g, "room_101")["ok"], true, "carried up")
	eq(g.cash, cash + Balance.LUGGAGE_TIP, "tipped")
	eq(g.relationships, before, "the tip never touches affinity")
	return true

# ---------- sound foundation (docs/AUDIO_PLAN.md S1) ----------

const PREFS_TMP := "user://test_settings.cfg"

func test_prefs_file() -> bool:
	var keep := Prefs.data
	DirAccess.remove_absolute(PREFS_TMP)
	eq(Prefs.load_file(PREFS_TMP), false, "no settings file on the first run")
	Prefs.data["music"] = 0.35
	Prefs.data["reduce_loud"] = true
	eq(Prefs.save_file(PREFS_TMP), true, "settings file written")
	Prefs.data = Prefs.DEFAULTS.duplicate()
	eq(Prefs.load_file(PREFS_TMP), true, "settings file read back")
	eq(Prefs.volume("music"), 0.35, "music volume persists")
	eq(Prefs.on("reduce_loud"), true, "reduce sudden loud sounds persists")
	fresh()
	eq(Prefs.on("reduce_loud"), true, "New Game keeps settings")
	var f := FileAccess.open(PREFS_TMP, FileAccess.WRITE)
	f.store_string("[settings\nmusic=")
	f.close()
	eq(Prefs.load_file(PREFS_TMP), false, "a corrupt file is not trusted")
	eq(Prefs.data, Prefs.DEFAULTS, "a corrupt file falls back to the defaults")
	DirAccess.remove_absolute(PREFS_TMP)
	Prefs.data = keep
	return true

func test_prefs_repair() -> bool:
	var d := Prefs.sanitize({"master": 7, "music": -1.0, "sfx": "loud", "ui": NAN, "captions": 0, "junk": true})
	eq(d["master"], 1.0, "too loud is clamped")
	eq(d["music"], 0.0, "negative volume is clamped")
	eq(d["sfx"], 1.0, "wrong type falls back")
	eq(d["ui"], 1.0, "NaN falls back")
	eq(d["captions"], true, "captions stay on after a bad value")
	eq(d.has("junk"), false, "unknown keys are dropped")
	return true

func test_prefs_seeded_from_save() -> bool:
	var keep := Prefs.data
	Prefs.seed_from_save({"reduce_flashes": true, "captions": false, "sound": false, "clock_speed": "relaxed"})
	eq([Prefs.on("reduce_flashes"), Prefs.on("captions"), Prefs.on("sound"), Prefs.on("reduce_shake")], [true, false, false, false], "an older save seeds the settings once")
	Prefs.data = keep
	return true

func test_old_save_settings() -> bool:
	eq(Balance.SAVE_VERSION, 6, "version 6 for requests")
	var d := fresh().to_dict()
	d["settings"] = {"reduce_flashes": true, "captions": false, "clock_speed": "relaxed"}
	var g := GameState.new()
	eq(g.from_dict(JSON.parse_string(JSON.stringify(d))), true, "a save with the old settings loads")
	eq(g.settings, {"clock_speed": "relaxed"}, "only the clock speed is read from it")
	return true

func test_voices() -> bool:
	var full: Array = []
	for i in Voices.COUNT:
		full.append({"id": "story%d" % i, "class": "story", "started": i})
	eq(Voices.pick(full, "scare", "mirror_sting", 1), 0, "a scare takes the oldest story voice")
	eq(Voices.pick(full, "step", "step", 1), -1, "a footstep never cuts a story cue")
	full[3] = {"id": "step", "class": "step", "started": 99}
	full[5] = {"id": "door", "class": "feedback", "started": 1}
	eq(Voices.pick(full, "scare", "mirror_sting", 1), 3, "the least important voice goes first")
	for cls: String in Voices.PRIORITY:
		var all: Array = []
		for i in Voices.COUNT:
			all.append({"id": "x%d" % i, "class": cls, "started": i})
		eq(Voices.pick(all, "scare", "mirror_sting", 1) >= 0, true, "a scare is never dropped behind " + cls)
	var some: Array = [{"id": "gulls", "class": "ambient", "started": 1}, {"id": "door", "class": "feedback", "started": 2}, {"id": "door", "class": "feedback", "started": 1}, {}]
	eq(Voices.pick(some, "ambient", "gulls", 1), -1, "gulls already calling are not doubled")
	eq(Voices.pick(some, "feedback", "door", 2), 2, "a third door replaces the oldest")
	eq(Voices.pick(some, "feedback", "coin", 2), 3, "a free voice is used first")
	return true

func test_sound_music_states() -> bool:
	var g := fresh()
	eq(SoundRules.music_cue("lobby", g, false), "hotel_day", "a daytime hotel map takes hotel_day")
	eq(SoundRules.music_cue("hall", g, false), "hotel_day", "the hall takes hotel_day")
	eq(SoundRules.music_cue("town", g, false), "", "outdoors has no score")
	eq(SoundRules.music_cue("cafe", g, false), "", "shops have no score")
	eq(SoundRules.music_cue("corridor", g, false), "", "the corridor has no score")
	eq(SoundRules.music_cue("undercroft", g, false), "", "the undercroft has no score")
	eq(SoundRules.music_cue("lighthouse", g, false), "", "the lighthouse has no score")
	eq(SoundRules.music_cue("memory_103", g, false), "memory", "a memory takes the memory cue in the day")
	eq(SoundRules.music_cue("ballroom", g, true), "waltz", "the ballroom piano takes waltz when someone plays")
	eq(SoundRules.music_cue("ballroom", g, false), "hotel_day", "otherwise the ballroom takes the hotel bed")
	g.phase = Balance.NIGHT
	eq(SoundRules.music_cue("hall", g, false), "night_base", "at night a hotel map takes night_base")
	eq(SoundRules.music_cue("lobby", g, false), "night_base", "the lobby takes night_base, not day")
	eq(SoundRules.music_cue("owner", g, false), "night_base", "the owner's quarters takes night_base")
	eq(SoundRules.music_cue("memory_103", g, false), "memory", "a memory stays memory at night")
	eq(SoundRules.music_cue("ballroom", g, true), "waltz", "the waltz overrides the night bed")
	return true

func test_sound_unease_rules() -> bool:
	var g := _haunt_night("piano")
	eq(Haunting.pending_tonight(g).has("piano"), true, "the piano is pending tonight")
	eq(SoundRules.unease_on("ballroom", g), true, "night_unease plays in the hotel while a haunting is pending")
	eq(SoundRules.unease_on("hall", g), true, "night_unease plays in the hall")
	eq(SoundRules.unease_on("lobby", g), false, "night_unease never plays in the lobby")
	eq(SoundRules.unease_on("owner", g), false, "night_unease never plays in the owner's quarters")
	eq(SoundRules.unease_on("corridor", g), false, "the corridor has no score")
	eq(SoundRules.unease_on("undercroft", g), false, "the undercroft has no score")
	eq(SoundRules.unease_on("town", g), false, "outdoors has no score")
	eq(SoundRules.unease_on("memory_103", g), false, "a memory keeps only its own cue")
	eq(SoundRules.unease_near("ballroom", g), true, "the unease is stronger in the haunted room")
	eq(SoundRules.unease_near("hall", g), false, "and quieter elsewhere")
	eq(SoundRules.unease_on("ballroom", fresh()), false, "no unease by day")
	var quiet := _haunt_night("piano")
	for id: String in Haunting.pending_tonight(quiet):
		Haunting.st(quiet, id)["tonight"] = false
	quiet.porter_tonight = false
	quiet.haunt_tonight = false
	eq(Haunting.pending_tonight(quiet).is_empty(), true, "nothing is pending once the cues are cleared")
	eq(SoundRules.unease_on("hall", quiet), false, "nothing pending means no unease")
	var rest := _haunt_night("piano")
	rest.endgame["legacy"] = "rest"
	eq(SoundRules.unease_on("hall", rest), false, "after Let It Rest the unease never returns")
	return true

func test_sound_every_map_follows_section3() -> bool:
	var cat: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/audio.json"))
	var maps: Array = cat["maps"].keys()
	var g := fresh()
	for m: String in maps:
		if m == "default":
			continue
		var in_hotel := SoundRules.HOTEL_MAPS.has(m) and not SoundRules.NO_SCORE.has(m)
		var day := "hotel_day" if in_hotel else ("memory" if SoundRules.in_memory(m) else "")
		eq(SoundRules.music_cue(m, g, false), day, m + " daytime music")
		eq(SoundRules.music_cue(m, g, true), "waltz" if m == "ballroom" else day, m + " waltz override is the ballroom's alone")
		g.phase = Balance.NIGHT
		var night := "night_base" if in_hotel else day
		eq(SoundRules.music_cue(m, g, false), night, m + " quiet-night music")
		eq(SoundRules.unease_on(m, g), false, m + " has no unease when nothing is pending")
		var h := _haunt_night("piano")
		var want := in_hotel and not SoundRules.SAFE_NIGHT.has(m) and not SoundRules.NO_SCORE.has(m)
		eq(SoundRules.unease_on(m, h), want, m + " unease only while pending, never in lobby or owner's quarters")
		eq(SoundRules.music_cue(m, h, false), night, m + " keeps its base bed under the unease layer")
		g.phase = 0
	# The maps section 3 silences keep no music state at all, day or night.
	for none: String in ["corridor", "undercroft", "lighthouse", "town", "harbour", "seafront", "courtyard",
			"cafe", "antique", "repair"]:
		eq(SoundRules.music_cue(none, fresh(), false), "", none + " has no score")
	eq(SoundRules.music_cue("ballroom", fresh(), true), "waltz", "the ballroom waltz overrides the day bed")
	var w := fresh()
	w.phase = Balance.NIGHT
	eq(SoundRules.music_cue("ballroom", w, true), "waltz", "the ballroom waltz overrides the night bed")
	eq(SoundRules.unease_on("ballroom", w), false, "a quiet night has nothing to haunt it")
	eq(SoundRules.music_cue("memory_103", w, false), "memory", "a memory keeps only its own cue at night")
	# Weather beds exist for every rule and kind the catalog can select.
	for map: String in maps:
		if map == "default":
			continue
		var beds := SoundRules.map_beds(map, fresh(), cat)
		for bed: String in beds:
			if not cat["ambience"].has(bed):
				eq(false, true, map + " uses unknown ambience " + bed)
	return true

func test_sound_weather_beds() -> bool:
	var cat := {
		"maps": {"lobby": {"rain_indoor": -25, "clock_tick": -24}, "owner": {"rain": -18, "fire": -24}, "town": {},
			"room_103": {"rain_indoor": -20}, "room_101": {"rain_indoor": -25}},
		"weather": {
			"autumn": {"indoor": {}, "outdoor": {"rain": -22}},
			"winter": {"indoor": {"snow_wind": -28}, "outdoor": {"wind_outdoor": -22, "snow_wind": -28}},
			"spring": {"indoor": {"birds": -34}, "outdoor": {"birds": -23, "wind_outdoor": -30}},
			"summer": {"indoor": {}, "outdoor": {"gulls_loop": -24, "town_voices": -24, "wind_outdoor": -28}},
			"long_night": {"indoor": {"snow_wind": -32}, "outdoor": {"snow_wind": -32}},
		},
	}
	var g := fresh()
	var a := SoundRules.map_beds("lobby", g, cat)
	eq(a.get("clock_tick"), -24.0, "the autumn lobby keeps its clock")
	eq(a.get("rain_indoor"), -25.0, "and its autumn rain on the windows")
	eq(SoundRules.map_beds("owner", g, cat).get("fire"), -24.0, "the owner's quarters keeps the fire")
	eq(SoundRules.map_beds("town", g, cat).get("rain"), -22.0, "outdoors gets autumn rain")
	eq(SoundRules.map_beds("town", g, cat).has("town_voices"), false, "autumn has no summer voices")
	eq(SoundRules.map_beds("room_101", g, cat).get("rain_indoor"), -25.0, "guest rooms are quieter")
	g.day = 29
	var w := SoundRules.map_beds("lobby", g, cat)
	eq(w.has("rain_indoor"), false, "winter drops the rain")
	eq(w.get("snow_wind"), -28.0, "winter brings the snow hush")
	eq(SoundRules.map_beds("owner", g, cat).has("rain"), false, "muffled rain is autumn only")
	eq(SoundRules.map_beds("town", g, cat).get("wind_outdoor"), -22.0, "and wind outdoors")
	g.day = 57
	eq(SoundRules.map_beds("town", g, cat).get("birds"), -23.0, "spring brings birds")
	eq(SoundRules.map_beds("lobby", g, cat).get("birds"), -34.0, "indoor birds are faint")
	eq(SoundRules.map_beds("undercroft", g, cat).has("birds"), false, "the Undercroft hears no weather")
	eq(SoundRules.map_beds("memory_103", g, cat).has("birds"), false, "a memory hears no weather")
	eq(SoundRules.map_beds("corridor", g, cat).has("birds"), false, "the corridor hears no weather")
	g.day = 85
	var su := SoundRules.map_beds("town", g, cat)
	eq(su.get("gulls_loop"), -24.0, "summer brings gulls")
	eq(su.get("town_voices"), -24.0, "and town voices by day")
	eq(su.has("birds"), false, "and takes the birds away")
	eq(SoundRules.map_beds("undercroft", g, cat).has("gulls_loop"), false, "no summer gulls underground")
	eq(SoundRules.map_beds("lobby", g, cat).has("gulls_loop"), cat["weather"]["summer"]["indoor"].has("gulls_loop"), "indoor summer follows the weather table")
	g.phase = Balance.NIGHT
	eq(SoundRules.map_beds("town", g, cat).has("town_voices"), false, "town voices rest at night")
	g.phase = 0
	g.day = 48   # winter, the Long Night
	var ln := SoundRules.map_beds("lobby", g, cat)
	eq(ln.has("rain_indoor"), false, "the Long Night has no rain")
	eq(ln.get("snow_wind"), -32.0, "the Long Night is hushed")
	eq(SoundRules.map_beds("undercroft", g, cat).has("snow_wind"), false, "the Long Night's hush stays above ground")
	g.day = 1
	g.memory_stage = "none"
	var thin := float(SoundRules.map_beds("room_103", g, cat).get("rain_indoor"))
	g.memory_stage = "resolved"
	var full := float(SoundRules.map_beds("room_103", g, cat).get("rain_indoor"))
	eq(is_equal_approx(full - thin, 4.0), true, "Room 103's rain is thinner until Eleanor is at peace")
	return true

# ======================= Phase 6d: requests and hands =======================


## A bare stay with hand-picked requests, for testing one rule at a time.
func req_stay(g: GameState, ids: Array, guest := "margaret_soames", day := 1) -> Dictionary:
	var st := {"guest": guest, "room": "room_101", "checkin_day": day, "checkout_day": day + 1,
		"matched": true, "requests": [], "paid": false, "status": "active"}
	for id: Variant in ids:
		st["requests"].append({"id": String(id), "state": "open"})
	g.stays["req_%d" % (g.stays.size() + 1)] = st
	return st


func test_migration_v5_v6() -> bool:
	for f: String in ["save_v5_morning", "save_v5_waiting", "save_v5_open_request", "save_v5_checkout_due", "save_v5_night_haunt", "save_v5_satchel"]:
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/%s.json" % f))
		eq(int(raw["version"]), 5, f + " is a real v5 save")
		var migrated := SaveManager.migrate(raw.duplicate(true))
		eq(GameState.validate(migrated), "", f + " migrates to v6 and validates")
		eq(int(migrated["version"]), 6, f + " is version 6")
		var g := GameState.new()
		eq(g.from_dict(migrated), true, f + " loads")
		eq(int(g.to_dict()["version"]), Balance.SAVE_VERSION, f + " resaves at the current version")
		eq(g.day, int(raw["day"]), f + " keeps day")
		eq(g.cash, int(raw["cash"]), f + " keeps cash")
		eq(g.guest_stories, {}, f + " starts with no story record")
		eq(g.lost_property, [], f + " starts with an empty lost property box")
		for k: String in ["guest_stories", "lost_property", "guest_log"]:
			eq(g.to_dict().has(k), true, f + " saves " + k)
		if f == "save_v5_open_request":
			eq(g.stays["stay_1"]["requests"], [{"id": "har_candle", "state": "open"}], "v5 open request becomes an open v6 request")
			eq(g.stays["stay_1"].has("request_item"), false, "old request item is gone")
			eq(g.stays["stay_1"].has("request_done"), false, "old request flag is gone")
			eq(g.guest_log.get("harold_pike", 0), 1, "guest log filled from check-in days")
		if f == "save_v5_checkout_due":
			eq(Requests.entry(g.stays["stay_1"], "har_candle").get("state", ""), "open", "v5 leaving guest keeps the open request until checkout")
		if f == "save_v5_night_haunt":
			eq(g.fired_today.has("asks_afternoon"), true, "the 16:00 hour is marked passed")
			eq(g.fired_today.has("asks_evening"), true, "the 19:00 hour is marked passed")
			var before := g.fired_today.size()
			Clock.jump(g, g.minute)
			eq(g.fired_today.size(), before, "loading does not replay the new hours")
		if f == "save_v5_satchel":
			for item: String in raw.get("satchel", {}):
				eq(int(g.satchel.get(item, -1)), int(raw["satchel"][item]), "satchel find kept: " + item)
			eq(g.shore, raw.get("shore", {}), "shore record is kept")
	return true

func test_lost_property() -> bool:
	var g := fresh()
	eq(g.leave_in_lost_property()["ok"], false, "empty hands have nothing to leave")
	eq(g.take_from_lost_property("candle")["ok"], false, "the box starts empty")
	g.carrying = "luggage"
	eq(g.leave_in_lost_property()["ok"], false, "suitcases do not go in lost property")
	eq(g.put_back_item()["ok"], false, "and they still go back on the trolley")
	g.carrying = ""
	for item: String in ["candle", "tea", "fish", "book", "blanket"]:
		eq(g.take_item(item)["ok"], true, "pick up " + item)
		eq(g.leave_in_lost_property()["ok"], true, "leave %s in lost property" % item)
		eq(g.carrying, "", "hands are free after leaving " + item)
		eq(g.lost_property.has(item), true, "lost property holds " + item)
	eq(g.take_item("candle")["ok"], true, "pick up another candle")
	eq(g.leave_in_lost_property()["ok"], false, "lost property holds one of each item")
	eq(g.carrying, "candle", "refused deposit leaves the item in hand")
	eq(g.put_back_item()["ok"], true, "any other item can be put back")
	eq(g.carrying, "", "hands are free again")
	eq(g.lost_property.size(), 5, "the box keeps one of each item")
	eq(g.take_from_lost_property("fish")["ok"], true, "take one item back")
	eq(g.carrying, "fish", "the item is in hand")
	eq(g.lost_property.has("fish"), false, "and has left the box")
	eq(g.take_from_lost_property("tea")["ok"], false, "cannot take a second item with full hands")
	eq(g.take_from_lost_property("not_an_item")["ok"], false, "unknown items are refused")
	return true

func test_gift_only_giftable() -> bool:
	var g := fresh()
	viv_stay(g)
	g.carrying = "luggage"
	eq(Rel.give_gift(g, "vivienne")["ok"], false, "a suitcase cannot be given as a present")
	eq(g.carrying, "luggage", "the refused suitcase stays in hand")
	g.carrying = "blanket"
	eq(Rel.give_gift(g, "vivienne")["ok"], false, "items off the giftable list cannot be given")
	eq(g.carrying, "blanket", "the refused blanket stays in hand")
	g.carrying = "book"
	eq(Rel.give_gift(g, "vivienne")["ok"], true, "a giftable item can be given")
	eq(g.carrying, "", "the gift leaves the hand")
	# Satchel finds given to the candidate who likes them.
	var m := fresh()
	stay_with(m, "morgan")
	m.satchel = {"sea_glass": 1, "driftwood": 1}
	var r := Rel.give_gift(m, "morgan", "sea_glass")
	eq(r["ok"], true, "Morgan accepts sea glass from the satchel")
	eq(r.get("item", ""), "sea_glass", "the satchel gift is named")
	eq(m.satchel.has("sea_glass"), false, "the sea glass is spent")
	eq(m.satchel.get("driftwood", 0), 1, "other finds are untouched")
	# A refused gift does not use the daily allowance, and a second proper gift that day is refused.
	eq(Rel.give_gift(g, "vivienne")["ok"], false, "only one gift a day")
	g.carrying = "tea"
	eq(Rel.give_gift(g, "vivienne")["ok"], false, "a proper second gift is refused too")
	return true

func test_request_pay_once() -> bool:
	var g := fresh()
	Clock.jump(g, Balance.ARRIVAL_TIME)
	var r := g.assign_guest("room_101")
	eq(r["ok"], true, "Harold checks in")
	var stay: Dictionary = g.stays[r["stay_id"]]
	eq(stay["requests"], [{"id": "har_candle", "state": "open"}], "one request opens at check-in")
	eq(Requests.first_open(stay).get("id", ""), "har_candle", "the open request is the candle")
	eq(g.cash, 100, "no pay before delivering")
	eq(g.take_item("candle")["ok"], true, "pick up the candle")
	var d := g.deliver_item("room_101")
	eq(d["ok"], true, "candle delivered")
	eq(int(d.get("paid", 0)), 12, "a request pays 12")
	eq(g.cash, 112, "cash rises by 12")
	eq(Requests.entry(stay, "har_candle").get("state", ""), "done", "the request is done")
	eq(g.deliver_item("room_101")["ok"], false, "delivering again is refused")
	eq(g.cash, 112, "no second payment")
	var h := _reload(g)
	eq(h.cash, 112, "cash survives reload")
	eq(Requests.entry(h.stays[r["stay_id"]], "har_candle").get("state", ""), "done", "done survives reload")
	h.carrying = "candle"
	eq(h.deliver_item("room_101")["ok"], false, "a done request cannot be paid after reload")
	eq(h.cash, 112, "still no second payment")
	# The stay settles without paying the request again.
	g.advance_phase(); g.advance_phase()
	g.sleep()
	var c := g.checkout(r["stay_id"])
	eq(c["ok"], true, "checkout succeeds")
	eq(g.cash, 177, "stay 65 + request 12 on top of 100")
	eq(int(c.get("handover", 0)), 0, "no hand-over pay for a done request")
	return true

func test_checkout_hands_over() -> bool:
	# Their thing left in lost property is handed over and paid when the bill settles.
	var g := fresh()
	Clock.jump(g, Balance.ARRIVAL_TIME)
	var a := g.assign_guest("room_101")
	eq(g.take_item("candle")["ok"], true, "pick up the candle")
	eq(g.leave_in_lost_property()["ok"], true, "leave it in lost property")
	g.advance_phase(); g.advance_phase()
	g.sleep()
	var r := g.checkout(a["stay_id"])
	eq(r["ok"], true, "guest checks out")
	eq(int(r.get("handover", 0)), 12, "lost property hand-over pays the request")
	eq(g.cash, 177, "100 + 65 stay + 12 request")
	eq(g.lost_property, [], "the candle has gone with the guest")
	eq(Requests.entry(g.stays[a["stay_id"]], "har_candle").get("state", ""), "done", "the request is done")
	# Their thing carried in hand is handed over and paid too.
	var h := fresh()
	Clock.jump(h, Balance.ARRIVAL_TIME)
	var b := h.assign_guest("room_101")
	h.take_item("candle")
	h.advance_phase(); h.advance_phase()
	h.sleep()
	var r2 := h.checkout(b["stay_id"])
	eq(r2["ok"], true, "second guest checks out")
	eq(int(r2.get("handover", 0)), 12, "hand-over from your hands pays the request")
	eq(h.carrying, "", "the candle leaves your hands")
	eq(h.cash, 177, "same total from the hand")
	# Nothing of theirs to hand over: nothing paid, nothing penalised.
	var k := fresh()
	Clock.jump(k, Balance.ARRIVAL_TIME)
	var c := k.assign_guest("room_101")
	k.advance_phase(); k.advance_phase()
	k.sleep()
	var r3 := k.checkout(c["stay_id"])
	eq(r3["ok"], true, "third guest checks out empty-handed")
	eq(int(r3.get("handover", 0)), 0, "no hand-over pay")
	eq(k.cash, 165, "stay only, no penalty")
	eq(Requests.entry(k.stays[c["stay_id"]], "har_candle").get("state", ""), "missed", "ignored request is missed")
	return true


func test_request_kinds_pay_once() -> bool:
	# One of each kind pays once; a second attempt refuses and pays nothing.
	var g := fresh()
	Clock.jump(g, Balance.ARRIVAL_TIME)
	var ws := req_stay(g, ["har_wake"], "harold_pike")
	g.day = 2
	g.minute = 7 * 60 + 30
	var c := g.cash
	var r := Requests.knock(g, ws, "har_wake")
	eq(r.get("ok", false), true, "wake knock accepted in the morning")
	eq(int(r.get("paid", 0)), Requests.reward_for("har_wake"), "wake pays its reward")
	eq(Requests.knock(g, ws, "har_wake").get("ok", false), false, "a second knock is refused")
	eq(g.cash, c + Requests.reward_for("har_wake"), "wake paid exactly once")

	var p := fresh()
	Clock.jump(p, Balance.ARRIVAL_TIME)
	var ps := req_stay(p, ["mar_post"])
	eq(Requests.take_letter(p, ps, "mar_post").get("ok", false), true, "letter taken")
	eq(p.carrying, "letter", "letter is in hand")
	eq(Requests.post_letter(p).get("ok", false), true, "letter posted with boat in")
	eq(p.carrying, "", "posting empties the hand")
	eq(Requests.entry(ps, "mar_post").get("state", ""), "ready", "post waits for the guest")
	var pc := p.cash
	var pt := Requests.tell_done(p, ps, "mar_post")
	eq(pt.get("ok", false), true, "posted letter told to the guest")
	eq(int(pt.get("paid", 0)), Requests.reward_for("mar_post"), "post pays its reward")
	eq(Requests.tell_done(p, ps, "mar_post").get("ok", false), false, "post cannot be told twice")
	eq(p.cash, pc + Requests.reward_for("mar_post"), "post paid once")

	var rg := fresh()
	var rs := req_stay(rg, ["theo_afternoon"], "theo_lark")
	var opts: Array = Requests.def("theo_afternoon")["options"]
	var wrong := -1
	var right := -1
	for i: int in opts.size():
		if bool(opts[i].get("right", false)):
			right = i
		elif wrong < 0:
			wrong = i
	var wr := Requests.recommend(rg, rs, "theo_afternoon", wrong)
	eq(wr.get("ok", false), true, "wrong advice is accepted as a hint")
	eq(wr.get("right", true), false, "wrong advice says it is wrong")
	eq(Requests.entry(rs, "theo_afternoon").get("state", ""), "open", "wrong advice keeps the request open")
	eq(rg.cash, 100, "wrong advice pays nothing")
	var rc := rg.cash
	var rr := Requests.recommend(rg, rs, "theo_afternoon", right)
	eq(rr.get("ok", false), true, "right advice accepted")
	eq(rr.get("right", false), true, "right advice marked right")
	eq(int(rr.get("paid", 0)), Requests.reward_for("theo_afternoon"), "recommend pays")
	eq(Requests.recommend(rg, rs, "theo_afternoon", right).get("ok", false), false, "recommend cannot pay twice")
	eq(rg.cash, rc + Requests.reward_for("theo_afternoon"), "recommend paid once")

	var mg := fresh()
	var ms := req_stay(mg, ["ivy_bench"], "ivy_penhallow")
	mg.minute = 16 * 60
	eq(Requests.meet_now(mg, ms, "ivy_bench").get("ok", false), false, "too early to meet")
	mg.minute = 17 * 60 + 30
	eq(Requests.meet_now(mg, ms, "ivy_bench").get("ok", false), false, "meeting needs the tea")
	mg.carrying = "tea"
	var mc := mg.cash
	var mr := Requests.meet_now(mg, ms, "ivy_bench")
	eq(mr.get("ok", false), true, "meeting accepted with tea at the right hour")
	eq(int(mr.get("paid", 0)), Requests.reward_for("ivy_bench"), "meet pays")
	eq(String(mr.get("scene", "")), "ivy_3_bench", "the bench meet hands back its story scene")
	eq(mg.carrying, "", "meeting spends the tea")
	eq(Requests.meet_now(mg, ms, "ivy_bench").get("ok", false), false, "meet cannot pay twice")
	eq(mg.cash, mc + Requests.reward_for("ivy_bench"), "meet paid once")

	var sg := fresh()
	var ss := req_stay(sg, ["bas_dinner"], "basil_crump")
	sg.minute = 16 * 60
	eq(Requests.service_ran(sg, "dinner").get("ok", false), false, "dinner does not pay before its window")
	sg.minute = 18 * 60
	var sr := Requests.service_ran(sg, "dinner")
	eq(sr.get("ok", false), true, "dinner service in its window pays")
	eq(int(sr.get("paid", 0)), Requests.reward_for("bas_dinner"), "service meet pays reward")
	eq(Requests.service_ran(sg, "dinner").get("ok", false), false, "service meet pays once")
	eq(sg.cash, 100 + Requests.reward_for("bas_dinner"), "service meet paid exactly once")

	var fg := fresh()
	var fs := req_stay(fg, ["mar_thimble"], "margaret_soames")
	eq(Requests.take_lost(fg, fs, "mar_thimble").get("ok", false), true, "lost item picked up")
	eq(Requests.entry(fs, "mar_thimble").get("state", ""), "taken", "lost item marked taken")
	eq(Requests.take_lost(fg, fs, "mar_thimble").get("ok", false), false, "lost item cannot be picked up twice")
	fg.carrying = "thimble"
	var fc := fg.cash
	var fr := Requests.deliver(fg, fs, "thimble")
	eq(fr.get("ok", false), true, "found item delivered")
	eq(int(fr.get("paid", 0)), Requests.reward_for("mar_thimble"), "find pays")
	eq(Requests.deliver(fg, fs, "thimble").get("ok", false), false, "find cannot pay twice")
	eq(fg.cash, fc + Requests.reward_for("mar_thimble"), "find paid once")

	var lg := fresh()
	var ls := req_stay(lg, ["ivy_initials"], "ivy_penhallow")
	eq(Requests.look_at(lg, ls, "ivy_initials").get("ok", false), true, "look-at accepted")
	eq(Requests.entry(ls, "ivy_initials").get("state", ""), "ready", "look-at waits for telling")
	var lc := lg.cash
	var lr := Requests.tell_done(lg, ls, "ivy_initials")
	eq(lr.get("ok", false), true, "look-at told done")
	eq(int(lr.get("paid", 0)), Requests.reward_for("ivy_initials"), "look-at pays")
	eq(Requests.tell_done(lg, ls, "ivy_initials").get("ok", false), false, "look-at cannot pay twice")
	eq(lg.cash, lc + Requests.reward_for("ivy_initials"), "look-at paid once")
	return true

func test_satchel_fetch_delivery() -> bool:
	var g := fresh()
	var stay := req_stay(g, ["har_feather"], "harold_pike")
	g.satchel["gull_feather"] = 1
	var before := g.cash
	var r := Requests.deliver_from_satchel(g, stay)
	eq(r.get("ok", false), true, "satchel fetch accepted")
	eq(int(r.get("paid", 0)), Requests.reward_for("har_feather"), "satchel fetch pays its reward")
	eq(g.satchel.get("gull_feather", 0), 0, "satchel fetch consumes the feather")
	eq(g.cash, before + Requests.reward_for("har_feather"), "satchel fetch paid once")
	eq(Requests.entry(stay, "har_feather").get("state", ""), "done", "satchel fetch closes the request")
	eq(Requests.deliver_from_satchel(g, stay).get("ok", false), false, "satchel fetch cannot pay twice")
	var find := req_stay(g, ["mar_thimble"], "margaret_soames")
	g.satchel["thimble"] = 1
	var fr := Requests.deliver_from_satchel(g, find)
	eq(fr.get("ok", false), true, "satchel find accepted")
	eq(g.satchel.get("thimble", 0), 0, "satchel find consumes the thimble")
	return true


func test_request_open_cap() -> bool:
	var g := fresh()
	Clock.jump(g, Balance.ARRIVAL_TIME)
	g.arrival["status"] = "none"
	var st := {"guest": "margaret_soames", "room": "room_101", "checkin_day": 1, "checkout_day": 2,
		"matched": true, "paid": false, "status": "active", "requests": [
			{"id": "har_candle", "state": "waiting"},
			{"id": "mar_tea", "state": "waiting"},
			{"id": "osw_tea", "state": "waiting"}]}
	g.stays["cap"] = st
	Requests.refresh(g, "asks_afternoon")
	eq(Requests.entry(st, "har_candle").get("state", ""), "open", "first waiting request opens")
	eq(Requests.entry(st, "mar_tea").get("state", ""), "open", "second waiting request opens")
	eq(Requests.entry(st, "osw_tea").get("state", ""), "waiting", "third waits at the cap")
	eq(Requests.open_count(g), Balance.REQUEST_OPEN_CAP, "hotel-wide cap is respected")
	# A wake-up call is not a request and does not wait for a slot.
	st["requests"].append({"id": "har_wake", "state": "waiting"})
	Requests.refresh(g, "asks_afternoon")
	eq(Requests.entry(st, "har_wake").get("state", ""), "open", "wake-up bypasses the cap")
	eq(Requests._open_count(g), Balance.REQUEST_OPEN_CAP, "wake-up is not counted toward the cap")
	return true


func test_request_hours() -> bool:
	var g := fresh()
	Clock.jump(g, Balance.ARRIVAL_TIME)
	g.arrival["status"] = "none"
	var st := {"guest": "margaret_soames", "room": "room_101", "checkin_day": 1, "checkout_day": 2,
		"matched": true, "paid": false, "status": "active", "requests": [
			{"id": "har_candle", "state": "waiting"},
			{"id": "theo_afternoon", "state": "waiting"},
			{"id": "mar_post", "state": "waiting"},
			{"id": "har_wake", "state": "waiting"}]}
	g.stays["hours"] = st
	g.minute = Balance.NIGHT_START
	Requests.refresh(g, "asks_evening")
	eq(Requests.entry(st, "har_candle").get("state", ""), "waiting", "fetch waits overnight, not opened at 21:00")
	eq(Requests.entry(st, "theo_afternoon").get("state", ""), "dropped", "recommend window is gone at 21:00")
	eq(Requests.entry(st, "mar_post").get("state", ""), "dropped", "unasked post is dropped at 21:00")
	eq(Requests.entry(st, "har_wake").get("state", ""), "waiting", "wake-up waits for the morning")
	# Next morning: fetch and wake-up open at 07:00; the rest are gone.
	g.day = 2
	g.minute = Balance.DAY_START
	Requests.refresh(g, "asks_morning")
	eq(Requests.entry(st, "har_candle").get("state", ""), "open", "fetch opens at 07:00 next day")
	eq(Requests.entry(st, "har_wake").get("state", ""), "open", "wake-up opens at 07:00 next day")
	eq(Requests.entry(st, "theo_afternoon").get("state", ""), "dropped", "recommend stays dropped")
	eq(Requests.entry(st, "mar_post").get("state", ""), "dropped", "post stays dropped")
	# Late check-in at night may still ask.
	var h := fresh()
	Clock.jump(h, Balance.ARRIVAL_TIME)
	h.arrival["status"] = "none"
	h.day = 1
	h.minute = Balance.NIGHT_START + 20
	var hs := {"guest": "margaret_soames", "room": "room_103", "checkin_day": 1, "checkout_day": 2,
		"matched": true, "paid": false, "status": "active", "requests": [
			{"id": "har_candle", "state": "waiting"}]}
	h.stays["late"] = hs
	Requests.refresh(h, "checkin")
	eq(Requests.entry(hs, "har_candle").get("state", ""), "open", "late check-in may still open a fetch")
	return true


func test_request_unavailable() -> bool:
	# On the Long Night the boat does not run: post and boat-dependent asks stay closed.
	var g := fresh()
	g.day = 48
	eq(Calendar.festival(48), "long_night", "day 48 is the Long Night")
	g.minute = Balance.ARRIVAL_TIME
	eq(Requests._askable(g, "mar_post"), false, "post is unaskable on the Long Night")
	eq(Requests._askable(g, "osw_paper"), false, "needs_boat fetch is unaskable on the Long Night")
	eq(Requests._askable(g, "har_candle"), true, "ordinary fetch is still askable inside")
	return true


func test_wake_missed_no_penalty() -> bool:
	var g := fresh()
	var st := req_stay(g, ["har_wake"], "harold_pike")
	g.day = 2
	g.minute = Balance.WAKE_END
	var c := g.cash
	Requests.refresh(g, "asks_morning")
	eq(Requests.entry(st, "har_wake").get("state", ""), "missed", "no knock by 09:00 is missed")
	eq(g.cash, c, "a missed wake-up call costs no coins")
	return true

## The bill is settled after the knock, not at 07:00 while the guest is still asleep
## waiting for it (playtest 2026-12-31: Theo checked out at 7, wanted knocking at 9).
func test_wake_blocks_checkout() -> bool:
	var g := fresh()
	var st := req_stay(g, ["theo_wake"], "theo_lark")
	st["status"] = "pending_checkout"
	g.rooms["room_101"]["stay_id"] = "req_1"
	g.day = st["checkout_day"]
	g.minute = Balance.DAY_START
	Requests.refresh(g, "asks_morning")
	eq(Requests.entry(st, "theo_wake").get("state", ""), "open", "the wake opens at 07:00")
	var r := g.checkout("req_1")
	eq(r.get("ok", false), false, "the bill cannot be settled while the knock is still due")
	eq(String(r.get("msg", "")).contains("knock"), true, "the refusal names the knock: " + String(r.get("msg", "")))
	eq(st["paid"], false, "no money changes hands at 07:00")
	eq(Requests.entry(st, "theo_wake").get("state", ""), "open", "the wake stays open after the refused checkout")
	# Knocking first is allowed and then the desk can settle at once.
	var kr := Requests.knock(g, st, "theo_wake")
	eq(kr.get("ok", false), true, "the knock works at 07:00")
	eq(g.checkout("req_1").get("ok", false), true, "after the knock the bill settles")
	# Missing the knock: from 09:00 the wake is missed and the desk may settle.
	var h := fresh()
	var hs := req_stay(h, ["theo_wake"], "theo_lark")
	hs["status"] = "pending_checkout"
	h.rooms["room_101"]["stay_id"] = "req_1"
	h.day = hs["checkout_day"]
	h.minute = Balance.WAKE_END
	Requests.refresh(h, "asks_morning")
	eq(Requests.entry(hs, "theo_wake").get("state", ""), "missed", "the wake is missed at 09:00")
	eq(h.checkout("req_1").get("ok", false), true, "the bill settles once the wake window has closed")
	# End-of-day auto-settle is never blocked: by sleep the wake window is long closed.
	var k := fresh()
	var ks := req_stay(k, ["theo_wake"], "theo_lark")
	ks["status"] = "pending_checkout"
	k.rooms["room_101"]["stay_id"] = "req_1"
	k.day = ks["checkout_day"]
	k.minute = Balance.DAY_END
	eq(k.sleep().get("ok", false), true, "sleep closes the day")
	eq(ks["paid"], true, "sleep auto-settles the stay")
	return true

## The guest waiting for a morning knock is asleep in their room, not standing in the lobby.
func test_lobby_leaving_actor_waits_for_the_knock() -> bool:
	var g := fresh()
	var st := req_stay(g, ["theo_wake"], "theo_lark")
	st["status"] = "pending_checkout"
	g.day = st["checkout_day"]
	g.minute = Balance.DAY_START
	Requests.refresh(g, "asks_morning")
	var ids: Array = []
	for p: Dictionary in Maps.props("lobby", g):
		ids.append(p["id"])
	eq(ids.has("guest_checkout"), false, "no (leaving) actor in the lobby while the knock is still due")
	g.minute = Balance.WAKE_END
	Requests.refresh(g)
	ids.clear()
	for p: Dictionary in Maps.props("lobby", g):
		ids.append(p["id"])
	eq(ids.has("guest_checkout"), true, "the guest appears in the lobby once the wake window closes")
	return true

## The guest's authored "missed" line (data/guests.json theo_wake.missed) is shown when
## the knock goes unanswered, instead of the request flipping to missed in silence.
func test_wake_missed_line_played() -> bool:
	var g := fresh()
	var st := req_stay(g, ["theo_wake"], "theo_lark")
	g.day = 2
	g.minute = Balance.WAKE_END
	var notes := Requests.refresh(g, "asks_morning")
	eq(Requests.entry(st, "theo_wake").get("state", ""), "missed", "missed at 09:00")
	var toast := " ".join(notes)
	eq(toast.contains("Theo Lark"), true, "the missed note names the guest: " + toast)
	eq(toast.contains("I'd have slept through the end of the world"), true, "the missed note carries the guest's first line: " + toast)
	eq(toast.length() <= 110, true, "the missed note fits the HUD's one-line toast (%d chars)" % toast.length())
	eq(toast.contains("holding the boat"), false, "the toast keeps to the first sentence; the whole line is spoken in the room")
	eq(Requests.missed_wake_line(st).contains("holding the boat"), true, "the guest's missed line can be spoken in the room")
	for id: String in Requests.all_defs():
		if String(Requests.def(id).get("kind", "")) == "wake":
			var note := Requests.missed_toast("fennimore_gale", Requests.def(id))
			eq(note.length() <= 110, true, "%s missed toast fits the one-line HUD (%d chars)" % [id, note.length()])
	# Asked but never knocked: the same line at settle time.
	var h := fresh()
	var hs := req_stay(h, ["theo_wake"], "theo_lark")
	hs["status"] = "pending_checkout"
	h.rooms["room_101"]["stay_id"] = "req_1"
	h.day = hs["checkout_day"]
	h.minute = Balance.DAY_START + 10
	var r := h.checkout("req_1")
	eq(r.get("ok", true), false, "checkout still refused before nine")
	return true


func test_objective_order() -> bool:
	# Walk the priority list in section 8.
	# Wake-up call leads even a waiting guest at the desk.
	var w := fresh()
	_haunt_world(w, "piano")
	Clock.jump(w, Balance.ARRIVAL_TIME)
	req_stay(w, ["har_wake"], "harold_pike", 1)
	w.day = 2
	w.minute = 7 * 60 + 30
	eq(w.objective().contains("Knock at"), true, "wake-up call leads: " + w.objective())
	# Desk before tonight's haunting.
	var d := fresh()
	_haunt_world(d, "piano")
	Clock.jump(d, Balance.ARRIVAL_TIME)
	eq(d.objective().contains("waiting"), true, "waiting guest leads tonight's haunting")
	d.assign_guest("room_101")
	eq(d.objective().contains("Tonight from 21:00"), true, "tonight's haunting follows the desk")
	# Haunting before what's in your hands.
	d.take_item("tea")
	eq(d.objective().contains("Tonight from 21:00"), true, "tonight's haunting outranks a held item")
	# Hands before urgent/story.
	var h := fresh()
	h.memory_stage = "resolved"
	req_stay(h, ["har_candle"], "harold_pike")
	h.carrying = "tea"
	eq(h.objective().contains("candle") and h.objective().contains("tea"), true, "wrong held item is called out first")
	h.carrying = "candle"
	eq(h.objective().contains("Harold Pike"), true, "right held item names the guest")
	# An urgent request before the main story.
	var u := fresh()
	Clock.jump(u, Balance.ARRIVAL_TIME)
	u.arrival["status"] = "none"
	req_stay(u, ["theo_afternoon"], "theo_lark")
	u.minute = 15 * 60
	eq(u.objective().contains("Read the guest ledger"), true, "main story beats a non-urgent request")
	u.minute = 17 * 60 + 30
	eq(u.objective().contains("Hurry"), true, "a request under two hours leads the main story")
	# Main story before any other request.
	var m := fresh()
	Clock.jump(m, Balance.ARRIVAL_TIME)
	m.arrival["status"] = "none"
	req_stay(m, ["har_candle"], "harold_pike")
	eq(m.objective().contains("Read the guest ledger"), true, "main story beats an ordinary request")
	m.clues.append("clue_ledger")
	m.clues.append("clue_photo")
	eq(m.objective().contains("candle"), true, "ordinary request follows main story")
	# Housekeeping after requests.
	var k := fresh()
	Clock.jump(k, Balance.ARRIVAL_TIME)
	k.arrival["status"] = "none"
	k.clues.append("clue_ledger")
	k.clues.append("clue_photo")
	k.rooms["room_105"]["condition"] = "dirty"
	eq(k.objective().contains("Clean Room 105"), true, "housekeeping is reached when nothing else asks")
	req_stay(k, ["har_candle"], "harold_pike")
	eq(k.objective().contains("candle") and not k.objective().contains("Clean Room 105"), true, "a request beats housekeeping")
	return true


func test_word_unlocks() -> bool:
	var g := fresh()
	eq(Word.all_true(g).is_empty(), true, "nothing true at the start")
	eq(Word.unlocked(g, "dorothea_pembrook"), false, "Eleanor's rumour has not started")
	g.memory_stage = "resolved"
	eq(Word.unlocked(g, "dorothea_pembrook"), true, "Eleanor's memory unlocks Dorothea")
	eq(Word.line_of(g, Word.all_true(g)[0]).contains("forty years"), true, "the rumour names the letter")
	g.hauntings["porter"] = {"stage": "resolved", "choice": "stay", "tonight": false}
	for r: Dictionary in Word.all_true(g):
		if String(r.get("id", "")) == "porter":
			eq(Word.line_of(g, r).contains("still does his rounds"), true, "Porter's rumour follows the choice")
			eq((r.get("unlocks", []) as Array).has("silas_wren"), true, "Porter's rumour unlocks Silas")
			eq(Word.unlocked(g, "silas_wren"), true, "Silas can come once the Porter is free")
	g.hauntings["piano"] = {"stage": "resolved", "choice": "", "tonight": false}
	eq(Word.unlocked(g, "agnes_thrale"), true, "the piano unlocks Agnes")
	eq(Word.unlocked(g, "rosalind_kemp"), false, "the keeper is still locked")
	return true

func test_no_guest_before_rumour() -> bool:
	var g := fresh()
	g.day = 6
	g.relationships.clear()
	for id: String in ["ivy_penhallow", "theo_lark", "harold_pike"]:
		g.guest_stories[id] = {"visit": 3, "again": false, "next_visit": 0, "scene": ""}
	var before := Guests.for_day(g, 6, 1)
	eq(before != "dorothea_pembrook", true, "Dorothea does not arrive before the rumour")
	g.memory_stage = "resolved"
	var after := Guests.for_day(g, 6, 1)
	eq(after, "dorothea_pembrook", "Dorothea arrives once Eleanor's story is out")
	return true

func test_nell_tells_once() -> bool:
	var g := fresh()
	g.memory_stage = "resolved"
	g.hauntings["piano"] = {"stage": "resolved", "choice": "", "tonight": false}
	var first := Shore.nell_gossip(g)
	eq(first.contains("forty years"), true, "Nell's first rumour is Eleanor's")
	eq(Word.heard(g, "eleanor"), true, "the rumour is marked heard")
	var second := Shore.nell_gossip(g)
	eq(second.contains("piano"), false, "Nell does not tell two rumours in one day")
	eq(Word.heard(g, "piano"), false, "the second rumour waits for tomorrow")
	g.day += 1
	var third := Shore.nell_gossip(g)
	eq(third.contains("piano"), true, "the next day she tells the next true rumour")
	g.day += 1
	var fourth := Shore.nell_gossip(g)
	eq(fourth.contains("forty years"), false, "a heard rumour is never told again")
	return true

func test_guest_pool_deterministic() -> bool:
	var g := fresh()
	# Nothing changes on a lookup, and a reload gives the same answer.
	var before := JSON.stringify(g.to_dict())
	var days: Array = []
	for d in range(1, 41):
		days.append(Guests.for_day(g, d, 1))
	eq(JSON.stringify(g.to_dict()), before, "for_day does not mutate the save")
	var h := GameState.new()
	h.from_dict(SaveManager.migrate(JSON.parse_string(before)))
	var same := true
	for d in range(1, 41):
		if Guests.for_day(h, d, 1) != days[d - 1]:
			same = false
	eq(same, true, "a reload gives the same guest for every day")
	var any_empty := false
	for d in range(1, 41):
		if String(days[d - 1]) == "":
			any_empty = true
	eq(any_empty, false, "the first place is never empty")
	# No guest returns within two days.
	var cool_ok := true
	for gid: String in g.guest_log:
		g.guest_log[gid] = 10
		eq(Guests.for_day(g, 11, 1) != g.guest_log.keys()[0] or g.guest_log.size() > 1, true, "cooldown excludes a guest just departed")
		cool_ok = cool_ok and Guests.for_day(g, 12, 1) != gid if g.guest_log.size() == 1 else cool_ok
	eq(cool_ok, true, "a guest is not picked again the day after or two days after")
	# Expected tomorrow agrees with the real next-day start.
	var k := fresh()
	var expected := Guests.for_day(k, k.day + 1, 1)
	k.advance_phase(); k.advance_phase(); k.sleep()
	eq(k.arrival["guest"], expected, "Expected tomorrow is right when nothing changes overnight")
	return true


## Put a story guest at the desk with one room ready, without depending on the calendar.
func _story_checkin(g: GameState, gid: String, room := "room_101") -> Dictionary:
	g.arrival = {"guest": gid, "status": "waiting"}
	g.arrival2 = {"guest": "", "status": "none"}
	if g.rooms.has(room):
		g.rooms[room]["condition"] = "ready"
	var r := g.assign_guest(room)
	return g.stays.get(String(r.get("stay_id", "")), {})

func _checkout_story(g: GameState, stay: Dictionary) -> Dictionary:
	stay["status"] = "pending_checkout"
	return g.checkout(String(_stay_id(g, stay)))

func _stay_id(g: GameState, stay: Dictionary) -> String:
	for sid: String in g.stays:
		if g.stays[sid] == stay:
			return sid
	return ""

func test_story_beat_once() -> bool:
	var g := fresh()
	g.day = 4
	g.minute = 16 * 60
	g._start_day()
	var stay := _story_checkin(g, "ivy_penhallow")
	eq(stay.get("guest", ""), "ivy_penhallow", "Ivy checks in on her story day")
	var ids: Array = []
	for e: Dictionary in stay.get("requests", []):
		ids.append(e.get("id", ""))
	eq(ids.has("ivy_spectacles") and ids.has("ivy_blanket"), true, "Ivy's first visit asks for spectacles and a blanket")
	eq(ids.has("ivy_initials"), false, "a later story request is not asked early")
	Requests.entry(stay, "ivy_spectacles")["state"] = "done"
	var before := g.day
	var r := _checkout_story(g, stay)
	eq(r.get("ok", false), true, "Ivy checks out")
	eq(r.get("scene", ""), "ivy_1_leave", "the success goodbye scene is returned")
	var st: Dictionary = g.guest_stories["ivy_penhallow"]
	eq(int(st["visit"]), 1, "a visit counts once when the key request is done")
	eq(int(st["next_visit"]), before + 7 + 1, "the next visit follows the gap")
	eq(bool(st["again"]), false, "a completed visit is not a retry")
	var again := _checkout_story(g, stay)
	eq(again.get("ok", false), false, "the same stay cannot settle twice")
	eq(int(g.guest_stories["ivy_penhallow"]["visit"]), 1, "checking out twice does not count the beat twice")
	return true

func test_story_missed_reschedule() -> bool:
	var g := fresh()
	g.day = 4
	g.minute = 16 * 60
	g._start_day()
	var stay := _story_checkin(g, "ivy_penhallow")
	var r := _checkout_story(g, stay)
	eq(r.get("ok", false), true, "Ivy leaves without the key")
	eq(r.get("scene", ""), "ivy_1_again", "a missed visit returns the again scene")
	var st: Dictionary = g.guest_stories["ivy_penhallow"]
	eq(int(st["visit"]), 0, "a missed visit does not advance")
	eq(bool(st["again"]), true, "the next greeting is the retry greeting")
	eq(int(st["next_visit"]), g.day + 8, "she comes back a week later")
	eq(GuestStory.greeting(g, "ivy_penhallow"), String(Content.data()["stories"]["ivy_penhallow"]["visits"][0]["greeting_again"]), "retry uses greeting_again")
	# A guest who never gets a room is rescheduled three days later, never lost.
	var h := fresh()
	h.day = 4
	h.minute = 16 * 60
	h._start_day()
	h.arrival = {"guest": "ivy_penhallow", "status": "waiting"}
	h.arrival2 = {"guest": "", "status": "none"}
	h.sleep()
	var hs: Dictionary = h.guest_stories.get("ivy_penhallow", {})
	eq(int(hs.get("next_visit", 0)), 4 + 3, "an unseated story guest tries again three days later")
	eq(int(hs.get("visit", 0)), 0, "no-room retry does not count a visit")
	return true

func test_story_first_missed_waits_both_slots() -> bool:
	var g := fresh()
	g.day = 4
	g.minute = 16 * 60
	g._start_day()
	g.arrival = {"guest": "ivy_penhallow", "status": "waiting"}
	g.arrival2 = {"guest": "", "status": "none"}
	g.sleep()
	eq(int(GuestStory.st(g, "ivy_penhallow").get("visit", 0)), 0, "first missed visit does not count")
	eq(int(GuestStory.st(g, "ivy_penhallow").get("next_visit", 0)), 7, "first missed visit retries after three days")
	eq(Guests.for_day(g, 6, 1) != "ivy_penhallow", true, "slot 1 skips Ivy until her retry date")
	eq(Guests.for_day(g, 6, 2) != "ivy_penhallow", true, "slot 2 skips Ivy until her retry date")
	eq(Guests.for_day(g, 7, 2), "ivy_penhallow", "slot 2 brings Ivy back on the retry date")
	eq(Guests.for_day(g, 7, 1, "vivienne"), "ivy_penhallow", "slot 1 brings Ivy back on the retry date")
	return true

func test_story_fixed_reservation_no_retry() -> bool:
	# Harold's day-1 booking is an ordinary stay: missing it must not start his story before day 10.
	var g := fresh()
	for n: int in 4:
		g.minute = 16 * 60
		g.arrival = {"guest": Guests.for_day(g, g.day, 1), "status": "waiting"}
		g.arrival2 = {"guest": "", "status": "none"}
		g.sleep()
	eq(g.day, 5, "four unserved days end on day 5")
	eq(g.guest_stories.has("harold_pike"), false, "Harold's missed fixed booking records no story retry")
	eq(Guests._story_due(g, "harold_pike", 6), false, "Harold's story waits for day 10")
	eq(Guests._story_due(g, "harold_pike", 10), true, "Harold's story can start on day 10")
	# An existing save with the old early retry still respects first_day.
	var h := fresh()
	GuestStory.st(h, "harold_pike")["again"] = true
	GuestStory.st(h, "harold_pike")["next_visit"] = 4
	eq(Guests._story_due(h, "harold_pike", 9), false, "saved early retry waits for day 10")
	eq(Guests._story_due(h, "harold_pike", 10), true, "saved early retry starts on day 10")
	# A missed story visit still retries three days later.
	var missed_day := g.day
	g.minute = 16 * 60
	g.arrival = {"guest": "ivy_penhallow", "status": "waiting"}
	g.arrival2 = {"guest": "", "status": "none"}
	g.sleep()
	eq(int(GuestStory.st(g, "ivy_penhallow").get("next_visit", 0)), missed_day + 3, "a missed story visit retries three days later")
	eq(Guests._story_due(g, "ivy_penhallow", missed_day + 3), true, "the retry date brings the story guest back")
	return true

func test_story_priority_after_candidates() -> bool:
	var g := fresh()
	Rel.introduce(g, "vivienne", 4)
	Rel.v(g, "vivienne")["next_visit"] = 4
	var day4 := Guests.for_day(g, 4, 1)
	eq(day4, "vivienne", "a due candidate comes before the story guest")
	var second := Guests.for_day(g, 4, 2, day4)
	eq(second, "ivy_penhallow", "the story guest can take the second place that day")
	var h := fresh()
	Rel.introduce(h, "vivienne", 4)
	Rel.v(h, "vivienne")["next_visit"] = 4
	GuestStory.st(h, "theo_lark")["visit"] = 2
	GuestStory.st(h, "theo_lark")["next_visit"] = 4
	GuestStory.st(h, "ivy_penhallow")["visit"] = 3       # finished: stays out of the story step
	var s1 := Guests.for_day(h, 4, 1)
	var s2 := Guests.for_day(h, 4, 2, s1)
	eq(s1 == "vivienne", true, "the candidate is still first")
	eq(s2 == "theo_lark", true, "only one story guest is picked a day")
	return true

func test_away_pool_skips_unfinished_story() -> bool:
	# A "start" guest with an unfinished story waits for the story step, not the away pool.
	var g := fresh()
	g.guest_log = {"harold_pike": 1, "margaret_soames": 1, "oswin_tate": 1, "clara_dunn": 1}
	eq(Guests._away(g, 5, ""), "margaret_soames", "day 5 away pool skips Harold while his story is unfinished")
	eq(Guests.for_day(g, 5, 1) != "harold_pike", true, "for_day never sends an unfinished story guest as away-longest")
	# Once the story is finished he rejoins the ordinary pool.
	var visits: int = (Content.data().get("stories", {}).get("harold_pike", {}).get("visits", []) as Array).size()
	GuestStory.st(g, "harold_pike")["visit"] = visits
	eq(Guests._away(g, 5, ""), "harold_pike", "a finished story rejoins the away pool")
	return true

func test_visit_index_skips_story_stays() -> bool:
	# Story visits must not advance the ordinary request-set rotation (PHASE6D_PLAN 67).
	var g := fresh()
	g.stays["s1"] = {"guest": "harold_pike", "room": "room_101", "checkin_day": 1, "checkout_day": 2, "status": "settled"}
	eq(Requests._visit_index(g, "harold_pike"), 1, "the day-1 fixed booking is an ordinary visit")
	g.stays["s2"] = {"guest": "harold_pike", "room": "room_105", "checkin_day": 10, "checkout_day": 11, "status": "settled", "story": true}
	eq(Requests._visit_index(g, "harold_pike"), 1, "a story stay marked at checkout does not count")
	g.stays["s2"].erase("story")
	eq(Requests._visit_index(g, "harold_pike"), 1, "a legacy unmarked story stay is skipped while its story is unfinished")
	g.stays["s3"] = {"guest": "harold_pike", "room": "room_101", "checkin_day": 14, "checkout_day": 15, "status": "settled"}
	eq(Requests._visit_index(g, "harold_pike"), 1, "a later ordinary stay of an unfinished story is still a story visit")
	GuestStory.st(g, "harold_pike")["visit"] = 99    # finished story
	# Residual legacy case: an unmarked story stay counts once its story is finished;
	# saves made after this fix carry the "story" marker and stay exact.
	eq(Requests._visit_index(g, "harold_pike"), 3, "after the story ends, ordinary stays count again")
	return true

func test_story_scene_survives_sleep() -> bool:
	var g := fresh()
	g.day = 4
	g.minute = 16 * 60
	g._start_day()
	var stay := _story_checkin(g, "ivy_penhallow")
	g.sleep()                                   # day 5: checkout is now pending
	eq(stay["status"], "pending_checkout", "the stay is due out the next morning")
	var r := g.sleep()                          # settles the bill overnight
	eq(int(r.get("settled", 0)), 1, "the overnight bill settled itself")
	var st: Dictionary = g.guest_stories["ivy_penhallow"]
	eq(String(st.get("scene", "")), "ivy_1_again", "the owed goodbye scene is saved")
	eq(int(st["visit"]), 0, "the missed visit stays missed")
	var raw: Dictionary = JSON.parse_string(JSON.stringify(g.to_dict()))
	var h := GameState.new()
	eq(h.from_dict(raw), true, "the save loads again")
	eq(String(h.guest_stories["ivy_penhallow"].get("scene", "")), "ivy_1_again", "the goodbye survives a reload")
	eq(GuestStory.owed_scenes(h).has("ivy_1_again"), true, "the hotel can find the owed scene next morning")
	GuestStory.clear_owed(h)
	eq(GuestStory.owed_scenes(h).is_empty(), true, "playing the scene clears it")
	return true

func test_ivy_room_101() -> bool:
	# Visit 2 with no Room 101 set up: only tea is asked, and the visit does not advance.
	var g := fresh()
	g.day = 5
	GuestStory.st(g, "ivy_penhallow")["visit"] = 1
	var stay := _story_checkin(g, "ivy_penhallow", "room_101")
	var ids: Array = []
	for e: Dictionary in stay.get("requests", []):
		ids.append(e.get("id", ""))
	eq(ids, ["ivy_two_cups"], "without the candle lamp and seascape Ivy asks only for tea")
	Requests.entry(stay, "ivy_two_cups")["state"] = "done"
	var r := _checkout_story(g, stay)
	eq(int(g.guest_stories["ivy_penhallow"]["visit"]), 1, "the room-not-ready stay does not advance")
	eq(r.get("scene", ""), "", "the ordinary farewell is not a story scene")
	eq(bool(g.guest_stories["ivy_penhallow"]["again"]), true, "she will try again")
	# Room 101 set up: initials plus tea, and the key advances the visit.
	var h := fresh()
	h.day = 5
	GuestStory.st(h, "ivy_penhallow")["visit"] = 1
	h.rooms["room_101"]["furniture"]["lamp"] = "candle_lamp"
	h.rooms["room_101"]["furniture"]["wall"] = "seascape"
	var hs := _story_checkin(h, "ivy_penhallow", "room_101")
	var hids: Array = []
	for e: Dictionary in hs.get("requests", []):
		hids.append(e.get("id", ""))
	eq(hids.has("ivy_initials") and hids.has("ivy_two_cups"), true, "the set-up room asks for the initials and tea")
	Requests.entry(hs, "ivy_initials")["state"] = "done"
	var hr := _checkout_story(h, hs)
	eq(int(h.guest_stories["ivy_penhallow"]["visit"]), 2, "finding the initials advances Ivy to visit 3")
	eq(hr.get("scene", ""), "ivy_2_leave", "visit 2 uses its success goodbye")
	# Wrong room even with Room 101 set up: only tea, no advance.
	var k := fresh()
	k.day = 5
	GuestStory.st(k, "ivy_penhallow")["visit"] = 1
	k.rooms["room_101"]["furniture"]["lamp"] = "candle_lamp"
	k.rooms["room_101"]["furniture"]["wall"] = "seascape"
	var ks := _story_checkin(k, "ivy_penhallow", "room_103")
	var kids: Array = []
	for e: Dictionary in ks.get("requests", []):
		kids.append(e.get("id", ""))
	eq(kids, ["ivy_two_cups"], "in another room Ivy asks only for tea")
	Requests.entry(ks, "ivy_two_cups")["state"] = "done"
	var kr := _checkout_story(k, ks)
	eq(int(k.guest_stories["ivy_penhallow"]["visit"]), 1, "the wrong room does not advance the story")
	eq(kr.get("scene", ""), "", "a wrong room gets the ordinary farewell")
	return true

func test_theo_stall_hours() -> bool:
	var g := fresh()
	g.day = 1
	g.minute = 9 * 60
	g.location = {"map": "harbour", "x": 250.0, "y": 150.0}
	eq(GuestStory.afterwards_open(g, "theo_lark"), false, "Theo is not at the stall before his story ends")
	g.guest_stories["theo_lark"] = {"visit": 3, "again": false, "next_visit": 0, "scene": ""}
	eq(GuestStory.afterwards_open(g, "theo_lark"), true, "Theo is at the stall from 09:00 after his story")
	g.minute = 8 * 60 + 59
	eq(GuestStory.afterwards_open(g, "theo_lark"), false, "not before 09:00")
	g.minute = 14 * 60 + 59
	eq(GuestStory.afterwards_selling(g, "theo_lark"), false, "he does not sell before 15:00")
	g.minute = 15 * 60
	eq(GuestStory.afterwards_selling(g, "theo_lark"), true, "he sells the fish and buys finds after 15:00")
	eq(Shore.nell_open(g), false, "Nell has gone home at 15:00")
	eq(Shore.stall_trader(g), "theo", "Theo takes the stall at 15:00")
	var fish := Shore.buy_fish(g)
	eq(fish["ok"], true, "Theo sells fish after 15:00")
	eq(String(fish["msg"]).contains("Theo"), true, "the fish is wrapped by Theo")
	eq(Shore.buy_fish(g)["ok"], false, "hands full after buying from Theo")
	g.carrying = ""
	g.satchel["sea_glass"] = 1
	var sold := Shore.sell_find(g, "sea_glass")
	eq(sold["ok"], true, "Theo buys a find after 15:00")
	eq(String(sold["msg"]).contains("Theo"), true, "Theo pays for the find")
	g.minute = 17 * 60 + 59
	eq(GuestStory.afterwards_open(g, "theo_lark"), true, "still there at 17:59")
	g.minute = 18 * 60
	eq(GuestStory.afterwards_open(g, "theo_lark"), false, "gone at 18:00")
	eq(Shore.stall_trader(g), "", "the stall is shut at 18:00")
	eq(Shore.buy_fish(g)["ok"], false, "no fish after 18:00")
	g.minute = 12 * 60
	g.location = {"map": "lobby", "x": 0.0, "y": 0.0}
	eq(GuestStory.afterwards_open(g, "theo_lark"), false, "only in the harbour")
	return true

func test_guest_art_and_keepsake_furniture() -> bool:
	var forged := ["ivy_penhallow", "theo_lark", "dorothea_pembrook", "silas_wren", "agnes_thrale",
		"basil_crump", "rosalind_kemp", "fennimore_gale"]
	for id: String in forged:
		eq(Guests.has_art(id), true, id + " has a sheet and portrait")
		eq(Content.portrait_for(String(Content.guest(id).get("name", ""))) != "", true, id + " speaks with a portrait")
	for id: String in ["ivy_photograph", "ferry_timetable"]:
		eq(int(Content.furniture(id).get("cost", -1)), 0, id + " is a story keepsake, not a shop item")
		eq(ResourceLoader.exists("res://assets/art/picture_%s.png" % id), true, id + " has wall art")
	var g := fresh()
	var cash_before := g.cash
	eq(g.set_furniture("room_101", "ivy_photograph")["ok"], false, "keepsake cannot be bought or placed before it is found")
	eq(g.cash, cash_before, "refused keepsake costs nothing")
	eq(g.owned_furniture.has("ivy_photograph"), false, "refused keepsake is not owned")
	g.owned_furniture.append("ivy_photograph")
	eq(g.set_furniture("room_101", "ivy_photograph")["ok"], true, "found keepsake can be placed")
	for item: String in ["birds_book", "spectacles", "thimble", "cufflink", "page_nine", "notebook",
			"tuning_fork", "lace_glove"]:
		eq(ResourceLoader.exists("res://assets/art/find_%s.png" % item), true, item + " has a find icon")
	return true

func test_request_board_contrast() -> bool:
	for ink: Color in [Contrast.BOARD_TITLE, Contrast.BOARD_BODY, Contrast.BOARD_MUTED, Contrast.BOARD_DEADLINE]:
		eq(Contrast.ratio(ink, Contrast.BOARD_BG) >= 7.0, true, "request board text meets AAA contrast")
	return true

func test_menu_rules() -> bool:
	var opts := MenuRules.pause_options("normal", false, true)
	eq(opts.size(), 10, "pause menu has ten items")
	eq(opts[0], "Save game", "save keeps its slot")
	eq(opts[3], "Reduce flashes: off", "reduce flashes label reflects prefs")
	eq(opts[4], "Reduce screen shake: ON", "reduce shake label reflects prefs")
	eq(opts[5], "Sound and settings", "settings stays at index 5")
	eq(opts[6], "Clock speed: Normal", "clock speed label capitalized")
	eq(opts[8], "Quit to title", "quit stays before resume")
	eq(opts[9], "Resume", "resume is the last option")
	eq(MenuRules.pause_default_index(opts), 9, "pause default focus is Resume")
	eq(opts[MenuRules.pause_default_index(opts)], "Resume", "default focus lands on Resume")
	var confirm := MenuRules.quit_confirm_options()
	eq(confirm, ["Save and quit", "Cancel"] as Array[String], "quit confirmation options")
	eq(confirm[MenuRules.quit_confirm_default_index(confirm)], "Cancel", "quit confirmation defaults to Cancel")
	var fresh_labels := MenuRules.title_labels(false, false)
	eq(fresh_labels, ["New Game", "Sound and settings", "Reduce sudden loud sounds: off", "Credits", "Import Save File"] as Array[String], "title order keeps primary actions first")
	eq(fresh_labels[MenuRules.title_default_index(false)], "New Game", "fresh title focuses New Game")
	eq(MenuRules.title_import_index(false), 4, "fresh title Import is demoted below Credits and the sound toggle")
	eq(fresh_labels[MenuRules.title_import_index(false)], "Import Save File", "Import index lands on Import")
	var save_labels := MenuRules.title_labels(true, true)
	eq(save_labels[0], "Continue", "existing save puts Continue first")
	eq(save_labels[MenuRules.title_default_index(true)], "Continue", "existing save focuses Continue")
	eq(save_labels[MenuRules.title_import_index(true)], "Import Save File", "existing save Import index lands on Import")
	eq(MenuRules.loud_label(true), "Reduce sudden loud sounds: ON", "loud toggle label reflects prefs")
	return true

func cloud_payload(day: int = 2, cash: int = 100) -> String:
	var g := fresh()
	g.day = day
	g.cash = cash
	return JSON.stringify(g.to_dict())

func cloud_sync_ready(day: int = 2) -> Array:
	var cs := CloudSync.new()
	var reads: Array = []
	cs.slot_read_requested.connect(func(r: Dictionary) -> void: reads.append(r))
	cs.accept_auth({"signedIn": true, "verified": true, "uid": "alice", "email": "alice@example.test"})
	if reads.is_empty():
		return [cs, reads, {}]
	var raw := cloud_payload(day)
	cs.on_slot_read(int(reads[0]["id"]), {"ok": true, "slot": {"exists": true, "revision": 1, "payload": raw, "updatedAt": 1000, "previous": null}})
	return [cs, reads, {"payload": raw}]

func test_cloud_sync_empty_offline_and_invalid() -> bool:
	var cs := CloudSync.new()
	var reads: Array = []
	cs.slot_read_requested.connect(func(r: Dictionary) -> void: reads.append(r))
	cs.accept_auth({"signedIn": true, "verified": true, "uid": "alice", "email": "alice@example.test"})
	eq(reads.size(), 1, "verified sign-in requests slot")
	eq(cs.phase, "loading", "not empty until authenticated read answers")
	cs.on_slot_read(int(reads[0]["id"]), {"ok": true, "slot": {"exists": false, "revision": 0}})
	eq(cs.phase, "empty", "confirmed empty slot")
	cs.accept_auth({"signedIn": false})
	eq(cs.phase, "guest", "sign-out clears account state")
	eq(cs.cloud_payload, "", "no cached progress leaks across guest")

	cs = CloudSync.new()
	reads = []
	cs.slot_read_requested.connect(func(r: Dictionary) -> void: reads.append(r))
	cs.accept_auth({"signedIn": true, "verified": true, "uid": "alice", "email": "alice@example.test"})
	cs.on_slot_read(int(reads[0]["id"]), {"ok": false, "error": {"code": "unavailable", "message": "offline"}})
	eq(cs.phase, "offline", "network failure is not an empty save")
	eq(cs.start_cloud_continue().is_empty(), true, "cannot start cloud continue offline")
	cs.accept_auth({"signedIn": true, "verified": true, "uid": "alice", "email": "alice@example.test"})
	eq(reads.size(), 2, "retrying the same signed-in account rereads the slot")
	eq(cs.phase, "loading", "offline retry cannot show stale progress while loading")
	cs.on_slot_read(int(reads[1]["id"]), {"ok": true, "slot": {"exists": false, "revision": 0}})
	eq(cs.phase, "empty", "offline retry recovers once the server answers")

	cs = CloudSync.new()
	reads = []
	cs.slot_read_requested.connect(func(r: Dictionary) -> void: reads.append(r))
	cs.accept_auth({"signedIn": true, "verified": true, "uid": "bob", "email": "bob@example.test"})
	var previous := {"revision": 1, "payload": cloud_payload(3), "updatedAt": 900}
	cs.on_slot_read(int(reads[0]["id"]), {"ok": true, "slot": {"exists": true, "revision": 2, "payload": "{bad", "updatedAt": 1000, "previous": previous}})
	eq(cs.phase, "blocked", "invalid remote save blocks rather than becoming empty")
	eq(cs.start_cloud_continue().is_empty(), true, "invalid cloud progress is not loaded")
	eq(cs.recovery_payload, cloud_payload(3), "valid previous is offered for recovery")
	return true

func test_cloud_sync_coalesce_retry_and_idempotency() -> bool:
	var ready := cloud_sync_ready(2)
	var cs: CloudSync = ready[0]
	var reqs: Array = []
	cs.write_requested.connect(func(r: Dictionary) -> void: reqs.append(r))
	eq(cs.start_cloud_continue().get("day", 0), 2, "cloud progress is validated before continue")
	var a := cloud_payload(3)
	var b := cloud_payload(4)
	eq(cs.checkpoint(a, 0), true, "checkpoint queues")
	eq(cs.begin_write(1999, false), {}, "coalesces short burst")
	eq(cs.begin_write(2000, false).is_empty(), false, "flush after debounce")
	eq(reqs.size(), 1, "one request in flight")
	var first: Dictionary = reqs[0]
	eq(first["base_revision"], 1, "first write uses observed revision")
	eq(cs.begin_write(5000, true), {}, "only one request may be in flight")
	eq(cs.checkpoint(b, 2100), true, "newer checkpoint while in flight")
	cs.on_write_result(int(first["id"]), "alice", {"ok": true, "revision": 2}, 2200)
	eq(cs.revision, 2, "ack advances revision")
	eq(cs.status_key(), "pending_memory", "newer checkpoint remains unsynced")
	eq(cs.pending_base, 2, "next write rebases on ack")
	eq(cs.begin_write(2500, false).is_empty(), true, "newer checkpoint waits its own debounce")
	var second: Dictionary = cs.begin_write(4100, false)
	eq(second.is_empty(), false, "newer checkpoint sends")
	eq(second["base_revision"], 2, "rebased revision")
	cs.on_write_result(int(second["id"]), "alice", {"ok": false, "error": {"code": "unavailable"}}, 4200)
	eq(cs.pending_payload, b, "uncertain write keeps payload")
	eq(cs.pending_write_id, second["write_id"], "retry preserves write ID")
	eq(cs.begin_write(4201, false).is_empty(), true, "temporary failure backs off")
	var third: Dictionary = cs.begin_write(60000, true)
	eq(third["write_id"], second["write_id"], "retry reuses exact ID")
	eq(third["payload"], b, "retry reuses exact payload")
	cs.on_write_result(int(third["id"]), "alice", {"ok": true, "revision": 3}, 60100)
	eq(cs.pending_payload, "", "acknowledged newest clears queue")
	eq(cs.status_key(), "synced", "only ack marks synced")
	cs.on_write_result(int(third["id"]), "alice", {"ok": true, "revision": 99}, 60200)
	eq(cs.revision, 3, "late duplicate result ignored")
	return true

func test_cloud_sync_conflict_requires_choice() -> bool:
	var ready := cloud_sync_ready(2)
	var cs: CloudSync = ready[0]
	var reqs: Array = []
	cs.write_requested.connect(func(r: Dictionary) -> void: reqs.append(r))
	cs.start_cloud_continue()
	var local := cloud_payload(6)
	cs.checkpoint(local, 0)
	var req: Dictionary = cs.begin_write(2000, true)
	cs.on_write_result(int(req["id"]), "alice", {"ok": false, "error": {"code": "revision-conflict", "current": {"revision": 2, "payload": cloud_payload(5), "updatedAt": 2000}}}, 2100)
	eq(cs.phase, "conflict", "conflict pauses writes")
	eq(cs.begin_write(3000, true), {}, "no automatic overwrite during conflict")
	eq(cs.resolve_conflict_keep_device(3000), true, "explicit keep-device rebases")
	eq(cs.pending_base, 2, "base is revision shown to player")
	var retry: Dictionary = cs.begin_write(3000, true)
	eq(retry["base_revision"], 2, "next request uses chosen base")
	cs.on_write_result(int(retry["id"]), "alice", {"ok": false, "error": {"code": "revision-conflict", "current": {"revision": 3, "payload": cloud_payload(7), "updatedAt": 3000}}}, 3100)
	eq(cs.phase, "conflict", "competing update conflicts again")
	var applied: Array = []
	cs.apply_remote_requested.connect(func(raw: String) -> void: applied.append(raw))
	eq(cs.resolve_conflict_use_cloud().get("day", 0), 7, "explicit keep-cloud applies newest snapshot")
	eq(cs.pending_payload, "", "choosing cloud clears this account's pending device update")
	eq(applied.size(), 1, "apply event emitted for title/game to reload")
	eq(cs.phase, "ready", "conflict resolved")
	return true

func test_cloud_sync_generation_and_new_game_confirmation() -> bool:
	var cs := CloudSync.new()
	var reads: Array = []
	cs.slot_read_requested.connect(func(r: Dictionary) -> void: reads.append(r))
	cs.accept_auth({"signedIn": true, "verified": true, "uid": "alice", "email": "alice@example.test"})
	var alice_req: Dictionary = reads[0]
	cs.accept_auth({"signedIn": true, "verified": true, "uid": "bob", "email": "bob@example.test"})
	cs.on_slot_read(int(alice_req["id"]), {"ok": true, "slot": {"exists": true, "revision": 1, "payload": cloud_payload(9), "previous": null}})
	eq(cs.uid, "bob", "stale answer cannot switch account")
	eq(cs.phase, "loading", "stale alice answer ignored")
	cs.on_slot_read(int(reads[1]["id"]), {"ok": true, "slot": {"exists": true, "revision": 1, "payload": cloud_payload(4), "previous": null}})
	eq(cs.revision, 1, "bob slot loaded")
	eq(cs.start_new_run(false), false, "signed-in new game cannot replace cloud silently")
	eq(cs.start_new_run(true), true, "confirmed replacement allowed")
	var reqs: Array = []
	cs.write_requested.connect(func(r: Dictionary) -> void: reqs.append(r))
	cs.checkpoint(cloud_payload(1), 0)
	var req: Dictionary = cs.begin_write(2000, true)
	eq(req["base_revision"], 1, "new run replacement compares against observed revision")
	cs.accept_auth({"signedIn": false})
	cs.on_write_result(int(req["id"]), "bob", {"ok": true, "revision": 2}, 2100)
	eq(cs.revision, 0, "late write result after signout ignored")
	eq(cs.pending_payload, "", "sign-out clears active account's memory")

	var empty := CloudSync.new()
	reads = []
	empty.slot_read_requested.connect(func(r: Dictionary) -> void: reads.append(r))
	empty.accept_auth({"signedIn": true, "verified": true, "uid": "carol", "email": "carol@example.test"})
	empty.on_slot_read(int(reads[0]["id"]), {"ok": true, "slot": {"exists": false, "revision": 0}})
	eq(empty.start_new_run(false), true, "new run on confirmed empty slot needs no overwrite warning")
	return true

func test_cloud_sync_reauth_preserves_pending() -> bool:
	var ready := cloud_sync_ready(2)
	var cs: CloudSync = ready[0]
	var reqs: Array = []
	cs.write_requested.connect(func(r: Dictionary) -> void: reqs.append(r))
	cs.start_cloud_continue()
	var local := cloud_payload(3)
	cs.checkpoint(local, 0)
	var first: Dictionary = cs.begin_write(2000, true)
	cs.on_write_result(int(first["id"]), "alice", {"ok": false, "error": {"code": "not-signed-in"}}, 2100)
	eq(cs.phase, "needs_signin", "expired session pauses sync")
	eq(cs.pending_payload, local, "unsynced progress stays in memory while paused")
	var reads: Array = []
	cs.slot_read_requested.connect(func(r: Dictionary) -> void: reads.append(r))
	cs.accept_auth({"signedIn": true, "verified": true, "uid": "alice", "email": "alice@example.test"})
	eq(reads.size(), 1, "same-account reauth rereads slot")
	cs.on_slot_read(int(reads[0]["id"]), {"ok": true, "slot": {"exists": true, "revision": 1, "payload": cloud_payload(2), "previous": null}})
	eq(cs.pending_payload, local, "same-account reauth keeps pending snapshot")
	eq(cs.active_for_current_user(), true, "run stays bound to the same account")
	var retried: Dictionary = cs.begin_write(2200, true)
	eq(retried["payload"], local, "pending is uploaded after reauth")
	eq(retried["write_id"], first["write_id"], "reauth retry keeps original write ID")
	return true

func test_cloud_sync_cache_and_migration_and_recovery() -> bool:
	var ready := cloud_sync_ready(2)
	var cs: CloudSync = ready[0]
	var local := cloud_payload(8)
	cs.on_cache_read({"available": true, "record": {"revision": 1, "pending_payload": local, "pending_base": 1, "pending_write_id": "id-cached", "pending_durable": true}}, 0)
	eq(cs.pending_payload, local, "unsent account cache restored after verified slot load")
	eq(cs.pending_durable, true, "device copy labelled durable")
	eq(cs.status_key(), "pending_durable", "distinguishes device-only pending")
	eq(cs.start_cloud_continue().get("day", 8), 8, "Continue uses account's pending device snapshot")
	cs.on_cache_read({"available": false, "record": null}, 0)
	var v5 := FileAccess.get_file_as_string("res://tests/fixtures/save_v5_morning.json")
	var old := CloudSync.new()
	var reads: Array = []
	old.slot_read_requested.connect(func(r: Dictionary) -> void: reads.append(r))
	old.accept_auth({"signedIn": true, "verified": true, "uid": "dana", "email": "dana@example.test"})
	old.on_slot_read(int(reads[0]["id"]), {"ok": true, "slot": {"exists": true, "revision": 1, "payload": v5, "previous": null}})
	eq(old.start_cloud_continue().get("version", 0), Balance.SAVE_VERSION, "v5 cloud payload migrates in memory")

	var rec := CloudSync.new()
	reads = []
	rec.slot_read_requested.connect(func(r: Dictionary) -> void: reads.append(r))
	rec.accept_auth({"signedIn": true, "verified": true, "uid": "erin", "email": "erin@example.test"})
	var prev := {"revision": 1, "payload": cloud_payload(3), "updatedAt": 900}
	rec.on_slot_read(int(reads[0]["id"]), {"ok": true, "slot": {"exists": true, "revision": 2, "payload": "{bad", "updatedAt": 1000, "previous": prev}})
	eq(rec.recover_previous(1000), true, "explicit recovery starts")
	var rreq: Array = []
	rec.write_requested.connect(func(r: Dictionary) -> void: rreq.append(r))
	var write_req: Dictionary = rec.begin_write(1000, true)
	eq(write_req["base_revision"], 2, "recovery replaces current as next revision")
	eq(write_req["payload"], cloud_payload(3), "recovery uploads validated previous copy")
	rec.on_write_result(int(write_req["id"]), "erin", {"ok": true, "revision": 3}, 1100)
	eq(rec.revision, 3, "recovery advances rather than rewinding")
	eq(rec.phase, "ready", "recovery unblocks cloud continue")
	return true


func test_cloud_sync_cache_ack_status() -> bool:
	var ready := cloud_sync_ready(2)
	var cs: CloudSync = ready[0]
	var reqs: Array = []
	cs.write_requested.connect(func(r: Dictionary) -> void: reqs.append(r))
	cs.start_cloud_continue()
	var first := cloud_payload(3)
	cs.checkpoint(first, 0)
	eq(cs.pending_cache_status, "none", "new pending starts without a cache result")
	cs.mark_cache_writing()
	eq(cs.pending_cache_status, "writing", "cache dispatch is marked in progress")
	eq(cs.on_cache_ack("stale-write-id", true), false, "stale cache response is ignored")
	eq(cs.pending_durable, false, "stale response does not mark durable")
	eq(cs.on_cache_ack(cs.pending_write_id, true), true, "matching cache response applies")
	eq(cs.pending_cache_status, "durable", "cache acknowledgement marks durable")
	eq(cs.pending_durable, true, "durable flag follows cache acknowledgement")
	var second := cloud_payload(4)
	cs.checkpoint(second, 100)
	eq(cs.pending_cache_status, "none", "new snapshot clears old cache status")
	eq(cs.pending_durable, false, "new snapshot is not durable yet")
	cs.mark_cache_writing()
	eq(cs.on_cache_ack(cs.pending_write_id, false), true, "cache failure applies to current id")
	eq(cs.pending_cache_status, "failed", "cache failure is recorded")
	eq(cs.pending_durable, false, "cache failure is not durable")
	cs.mark_cache_writing()
	eq(cs.on_cache_ack(cs.pending_write_id, true), true, "retry cache success applies")
	var req: Dictionary = cs.begin_write(2100, true)
	eq(req.is_empty(), false, "cloud write can proceed")
	cs.on_write_result(int(req["id"]), "alice", {"ok": true, "revision": 2}, 2200)
	eq(cs.pending_payload, "", "cloud acknowledgement clears pending")
	eq(cs.pending_cache_status, "none", "cloud acknowledgement clears cache status")
	eq(cs.pending_durable, false, "cloud acknowledgement clears durable flag")
	return true


func test_cloud_sync_rebind_reload_and_recovery_clear() -> bool:
	var ready := cloud_sync_ready(2)
	var cs: CloudSync = ready[0]
	eq(cs.active_for_current_user(), false, "no active scene run before entry")
	eq(cs.resume_run_for_account(), true, "same-account sign-in can reattach a run")
	eq(cs.active_for_current_user(), true, "reattached run is cloud active")
	cs.reset_guest()
	eq(cs.resume_run_for_account(), false, "signed-out account cannot reattach a run")

	var blocked := CloudSync.new()
	var reads: Array = []
	blocked.slot_read_requested.connect(func(r: Dictionary) -> void: reads.append(r))
	blocked.accept_auth({"signedIn": true, "verified": true, "uid": "alice", "email": "alice@example.test"})
	var prev := {"revision": 1, "payload": cloud_payload(3), "updatedAt": 900}
	blocked.on_slot_read(int(reads[0]["id"]), {"ok": true, "slot": {"exists": true, "revision": 2, "payload": "{bad", "updatedAt": 1000, "previous": prev}})
	eq(blocked.phase, "blocked", "slot starts blocked")
	reads.clear()
	blocked.reload_account()
	eq(reads.size(), 1, "retry reload requests a fresh slot read")
	blocked.on_slot_read(int(reads[0]["id"]), {"ok": true, "slot": {"exists": true, "revision": 2, "payload": cloud_payload(4), "updatedAt": 1000, "previous": null}})
	eq(blocked.phase, "ready", "reloaded slot resolves blocked state")
	eq(blocked.recovery_payload, "", "reload clears previous blocked recovery data")

	var rec := CloudSync.new()
	reads = []
	rec.slot_read_requested.connect(func(r: Dictionary) -> void: reads.append(r))
	rec.accept_auth({"signedIn": true, "verified": true, "uid": "erin", "email": "erin@example.test"})
	rec.on_slot_read(int(reads[0]["id"]), {"ok": true, "slot": {"exists": true, "revision": 2, "payload": "{bad", "updatedAt": 1000, "previous": prev}})
	eq(rec.recover_previous(1000), true, "explicit recovery queues previous snapshot")
	var applied: Array = []
	rec.apply_remote_requested.connect(func(raw: String) -> void: applied.append(raw))
	eq(rec.start_cloud_continue().get("day", 0), 3, "player can continue the recovery snapshot")
	var req: Dictionary = rec.begin_write(1000, true)
	rec.on_write_result(int(req["id"]), "erin", {"ok": true, "revision": 3}, 1100)
	eq(applied.size(), 0, "continuing the recovery snapshot clears the deferred apply flag")

	var rec_new := CloudSync.new()
	reads = []
	rec_new.slot_read_requested.connect(func(r: Dictionary) -> void: reads.append(r))
	rec_new.accept_auth({"signedIn": true, "verified": true, "uid": "frank", "email": "frank@example.test"})
	rec_new.on_slot_read(int(reads[0]["id"]), {"ok": true, "slot": {"exists": true, "revision": 2, "payload": "{bad", "updatedAt": 1000, "previous": prev}})
	rec_new.recover_previous(1000)
	applied = []
	rec_new.apply_remote_requested.connect(func(raw: String) -> void: applied.append(raw))
	eq(rec_new.start_new_run(true), true, "confirmed new game can replace a pending recovery")
	eq(rec_new.checkpoint(cloud_payload(5), 1000), true, "new run queues its first checkpoint")
	var req2: Dictionary = rec_new.begin_write(1000, true)
	rec_new.on_write_result(int(req2["id"]), "frank", {"ok": true, "revision": 3}, 1100)
	eq(applied.size(), 0, "starting a new run clears the deferred apply flag")
	return true
