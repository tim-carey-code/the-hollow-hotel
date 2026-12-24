extends SceneTree
## godot --headless --path . --script res://tests/make_save.gd -- <scenario> <out>
## Writes a prepared save for E2E tests using the current serializer. Historical saves
## in tests/fixtures were captured with their original serializers and shouldn't be regenerated.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		push_error("Usage: make_save.gd -- <scenario> <out>")
		quit(1)
		return
	if args[0].begins_with("v3_"):
		push_error("Use the Phase 5 serializer to reproduce the historical v3 fixtures.")
		quit(1)
		return
	var g := GameState.new()
	g.new_game()
	g.intro_seen = true
	if args[0].begins_with("v5_"):
		_make_v5(g, args[0])
		_write_save(g, args[1])
		return
	if args[0].begins_with("p6d_"):
		_make_p6d(g, args[0])
		_write_save(g, args[1])
		return
	if args[0].begins_with("p6e_"):
		_make_p6e(g, args[0])
		_write_save(g, args[1])
		return
	if args[0] in ["morning", "waiting"]:
		if args[0] == "waiting":
			Clock.jump(g, Balance.ARRIVAL_TIME)
		_write_save(g, args[1])
		return
	if args[0] == "long_night":   # winter 20, the first Long Night: Eleanor resolved, morning in the lobby
		g.memory_stage = "resolved"
		g.relics = ["silver_key"]
		g.clues = ["clue_ledger", "clue_photo", "clue_letter", "clue_floorplan"]
		g.rooms["room_103"]["condition"] = "ready"
		g.cash = 400
		g.day = 48
		g.last_settled_day = 47
		g._start_day()
		_write_save(g, args[1])
		return
	Clock.jump(g, Balance.ARRIVAL_TIME)
	g.assign_guest("room_101")
	g.take_item("candle")
	g.deliver_item("room_101")
	g.advance_phase(); g.advance_phase()
	g.sleep()
	g.checkout("stay_1")
	g.inspect_clue("clue_ledger")
	g.inspect_clue("clue_photo")
	g.repair_room("room_103")
	g.place_photo()
	match args[0]:
		"midgame":
			g.day = 18
			g.memory_stage = "resolved"
			g.relics = ["silver_key"]
			Wings.st(g, "ballroom")["state"] = "restored"
			Rel.introduce(g, "adrian", g.day)
			g.arrival = {"guest": "adrian", "status": "waiting"}
			g.rooms["room_101"]["condition"] = "ready"
			g.assign_guest("room_101")
			g.location = {"map": "ballroom", "x": 320.0, "y": 220.0}
		"ledger":
			Clock.jump(g, Balance.NIGHT_START)
			for i in 9:
				g.stays["extra_%d" % i] = {"guest": "harold_pike", "room": "room_101", "checkin_day": i + 1, "checkout_day": i + 2, "matched": true, "requests": [{"id": "har_candle", "state": "done"}], "paid": true, "status": "active"}
			g.met = ["harold_pike", "margaret_soames", "oswin_tate", "clara_dunn"]
			g.clues = ["clue_ledger", "clue_photo", "clue_letter", "clue_floorplan"]
			g.relics = ["silver_key"]
			g.location = {"map": "lobby", "x": 320.0, "y": 210.0}
		"porter":   # night, Eleanor resolved, Vivienne has mentioned the corridor
			g.memory_stage = "resolved"
			g.relics = ["silver_key"]
			g.relationships[Romance.ID] = Romance.default_state(99)
			Romance.v(g)["hint_given"] = true
			Clock.jump(g, Balance.NIGHT_START)
			g.location = {"map": "lobby", "x": 625.0, "y": 130.0}
		"viv_decline", "viv_accept", "viv_quest":   # Vivienne is staying in Room 101
			g.memory_stage = "resolved"
			g.rooms["room_101"]["condition"] = "ready"
			g.relationships[Romance.ID] = Romance.default_state(g.day)
			g.arrival = {"guest": Romance.ID, "status": "waiting"}
			g.assign_guest("room_101")
			var r := Romance.v(g)
			r["hint_given"] = true
			if args[0] == "viv_quest":
				r["affinity"] = 55
				r["quest"] = 1
				g.porter_stage = "resolved"
				g.porter_choice = "leave"
				g.cash = 500
				Clock.jump(g, Balance.ARRIVAL_TIME)
				g.location = {"map": "lobby", "x": 451.0, "y": 130.0}
			else:
				r["affinity"] = 80
				r["quest"] = 2
				r["quest_done"] = true
				if args[0] == "viv_accept":
					Clock.jump(g, Balance.EVENING_START)
				g.location = {"map": "room_101", "x": 428.0, "y": 234.0}
		"p5_rich", "p5_endgame":   # late game: rooms open, Ambrose resolved, plenty of coins, evening, Vivienne dating at 100
			g.memory_stage = "resolved"
			g.relics = ["silver_key"]
			g.porter_stage = "resolved"
			g.porter_choice = "leave"
			g.rooms["room_105"]["condition"] = "ready"
			g.rooms["room_101"]["condition"] = "ready"
			g.cash = 3000
			g.day = 22   # a quiet autumn day, the day after the Lantern Festival
			Rel.introduce(g, "vivienne", g.day)
			g.arrival = {"guest": "vivienne", "status": "waiting"}
			g.assign_guest("room_101")
			var rv := Rel.v(g, "vivienne")
			rv.merge({"affinity": 100, "quest": 3, "quest_done": true, "route": "dating", "ending": "dating", "hint_given": true, "date_day": 5, "dates": ["autumn_y1"]}, true)
			Clock.jump(g, Balance.EVENING_START)
			g.location = {"map": "lobby", "x": 400.0, "y": 130.0}
			if args[0] == "p5_endgame":
				for w: String in ["ballroom", "library", "kitchen", "courtyard", "west_wing"]:
					Wings.st(g, w)["state"] = "restored"
				g.clues.append_array(Endgame.WING_CLUES + Endgame.AMBROSE_CLUES)
				g.relics.append("lamp_key")
				g.flags["stairwell_revealed"] = true
		"p5_dating", "p5_isolde", "p5_summer", "p5_vow", "p5_vow2":   # no partner: Adrian and Morgan staying, quests done; or Isolde on her night
			g.memory_stage = "resolved"
			g.relics = ["silver_key"]
			g.porter_stage = "resolved"
			g.porter_choice = "leave"
			g.rooms["room_105"]["condition"] = "ready"
			g.rooms["room_101"]["condition"] = "ready"
			g.rooms["room_103"]["condition"] = "ready"
			g.cash = 2000
			for w: String in ["ballroom", "library", "kitchen", "courtyard"]:
				Wings.st(g, w)["state"] = "restored"
			Wings.st(g, "ballroom")["parts"] = ["strings", "action"]
			if args[0] in ["p5_dating", "p5_summer"]:
				g.day = 40 if args[0] == "p5_dating" else 94   # winter 12 (Adrian) or summer 10 (Morgan)
				g.stays.clear()
				for pair: Array in [["adrian", "room_101"], ["morgan", "room_103"]]:
					Rel.introduce(g, pair[0], g.day)
					g.arrival = {"guest": pair[0], "status": "waiting"}
					g.assign_guest(pair[1])
					Rel.v(g, pair[0]).merge({"affinity": 80, "quest": 2, "quest_done": true, "steps": Rel.quest_steps(pair[0]).map(func(x: Dictionary) -> String: return x["id"])}, true)
				Clock.jump(g, Balance.EVENING_START)
				g.location = {"map": "lobby", "x": 400.0, "y": 130.0}
			elif args[0] in ["p5_vow", "p5_vow2"]:
				g.day = 62   # spring 6, and (62 + 1) % 3 == 0: Isolde's night
				g.stays.clear()
				Rel.introduce(g, "isolde", 1)
				Rel.v(g, "isolde").merge({"affinity": 100, "quest": 2, "quest_done": true, "route": "dating", "ending": "dating", "date_day": 1, "steps": ["sketch", "winch", "well", "ring", "landing"]}, true)
				if args[0] == "p5_vow2":
					Rel.v(g, "isolde").merge({"commit": "engaged", "commit_kind": "vow", "commit_day": 61, "ceremony_day": 62, "dates": ["spring_y1"]}, true)
				Clock.jump(g, Balance.NIGHT_START)
				g.location = {"map": "courtyard", "x": 300.0, "y": 130.0}
			else:
				g.day = 2
				Rel.introduce(g, "isolde", 1)
				Rel.v(g, "isolde").merge({"affinity": 60, "quest": 2, "quest_done": true, "steps": ["sketch", "winch", "well", "ring", "landing"]}, true)
				Clock.jump(g, Balance.NIGHT_START)
				g.location = {"map": "courtyard", "x": 300.0, "y": 130.0}
		_:
			Clock.jump(g, Balance.NIGHT_START)
			g.location = {"map": "room_103", "x": 485.0, "y": 118.0}

	_write_save(g, args[1])

## Save v5 fixtures captured from the 6c/6d branch point, before the 6d save version bump.
func _make_v5(g: GameState, scenario: String) -> void:
	match scenario:
		"v5_morning":
			pass
		"v5_waiting":
			Clock.jump(g, Balance.ARRIVAL_TIME)
		"v5_open_request":
			Clock.jump(g, Balance.ARRIVAL_TIME)
			g.assign_guest("room_101")
		"v5_checkout_due":
			Clock.jump(g, Balance.ARRIVAL_TIME)
			g.assign_guest("room_101")
			g.sleep()
		"v5_night_haunt":
			g.flags["photo_taken"] = true
			g.flags["photo_placed"] = true
			g.rooms["room_103"]["condition"] = "ready"
			Clock.jump(g, Balance.NIGHT_START)
		"v5_satchel":
			g.satchel = {"sea_glass": 3, "cockle_shell": 2, "driftwood": 1}
			g.shore = {"day": g.day, "taken": ["tide_a"], "bottles_read": []}
			g.flags["seen_harbour"] = true
			g.flags["seen_seafront"] = true
			g.flags["nell_met"] = true
		_:
			push_error("Unknown v5 scenario: " + scenario)
			quit(1)

func _p6d_stay(g: GameState, guest: String, room: String, visit_index: int = -1) -> Dictionary:
	if visit_index >= 0:
		g.guest_stories[guest] = {"visit": visit_index, "again": false, "next_visit": 0, "scene": ""}
	g.rooms[room]["condition"] = "ready"
	g.arrival = {"guest": guest, "status": "waiting"}
	var res := g.assign_guest(room)
	return g.stays[String(res.get("stay_id", ""))]

func _p6d_open(stay: Dictionary, ids: Array) -> void:
	stay["requests"] = []
	for id: String in ids:
		stay["requests"].append({"id": id, "state": "open"})

func _make_p6d(g: GameState, scenario: String) -> void:
	g.memory_stage = "resolved"
	g.relics = ["silver_key"]
	g.flags["seen_seafront"] = true
	g.flags["seen_harbour"] = true
	g.flags["seen_hall"] = true
	match scenario:
		"p6d_ivy_visit1":
			g.day = 5
			g.last_settled_day = 5
			g.minute = 18 * 60 + 55
			var stay := _p6d_stay(g, "ivy_penhallow", "room_101", 0)
			_p6d_open(stay, ["ivy_spectacles", "ivy_blanket"])
			g.location = {"map": "lobby", "x": 320.0, "y": 210.0}
		"p6d_harbour_goodbye":
			g.day = 5
			g.last_settled_day = 5
			g.minute = 18 * 60 + 55
			g.flags["seen_harbour"] = false
			g.guest_stories["ivy_penhallow"] = {"visit": 1, "again": false, "next_visit": 14, "scene": "ivy_1_leave"}
			g.location = {"map": "harbour", "x": 230.0, "y": 200.0}
		"p6d_ivy_checkout":
			g.day = 5
			g.last_settled_day = 5
			g.minute = 16 * 60
			var stay := _p6d_stay(g, "ivy_penhallow", "room_101", 0)
			_p6d_open(stay, ["ivy_spectacles", "ivy_blanket"])
			for e: Dictionary in stay["requests"]:
				e["state"] = "done"
			g.day = 6
			g.last_settled_day = 5
			g._start_day()
			g.minute = 8 * 60
			g.arrival = {"guest": "", "status": "none"}
			g.arrival2 = {"guest": "", "status": "none"}
			g.location = {"map": "lobby", "x": 400.0, "y": 210.0}
		"p6d_letter":
			g.day = 2
			g.last_settled_day = 1
			g._start_day()
			g.minute = 12 * 60 + 55
			g.stays.clear()
			var stay := _p6d_stay(g, "margaret_soames", "room_101", 0)
			_p6d_open(stay, ["mar_post"])
			g.location = {"map": "room_101", "x": 300.0, "y": 230.0}
		"p6d_advice":
			g.day = 5
			g.last_settled_day = 5
			g.minute = 15 * 60
			var stay := _p6d_stay(g, "theo_lark", "room_101", 1)
			_p6d_open(stay, ["theo_afternoon"])
			g.location = {"map": "room_101", "x": 300.0, "y": 230.0}
		"p6d_wake":
			g.day = 5
			g.last_settled_day = 5
			g.minute = 7 * 60 + 30
			var stay := _p6d_stay(g, "harold_pike", "room_101", 1)
			_p6d_open(stay, ["har_wake"])
			g.location = {"map": "room_101", "x": 300.0, "y": 230.0}
		"p6d_bench":
			g.day = 5
			g.last_settled_day = 5
			g.minute = 17 * 60 + 5
			var stay := _p6d_stay(g, "ivy_penhallow", "room_101", 2)
			_p6d_open(stay, ["ivy_bench"])
			g.carrying = "tea"
			g.location = {"map": "seafront", "x": 100.0, "y": 160.0}
		"p6d_lost":
			g.day = 2
			g.last_settled_day = 2
			g.minute = 10 * 60
			g.carrying = "gull_feather"
			g.location = {"map": "lobby", "x": 300.0, "y": 210.0}
		"p6d_dorothea":
			g.day = 6
			g.last_settled_day = 5
			g.memory_stage = "resolved"
			g.relationships.clear()
			for gid: String in ["ivy_penhallow", "theo_lark", "harold_pike"]:
				g.guest_stories[gid] = {"visit": 3, "again": false, "next_visit": 0, "scene": ""}
			g._start_day()
			g.relationships.clear()
			g.arrival = {"guest": Guests.for_day(g, 6, 1), "status": "waiting"}
			g.arrival2 = {"guest": "", "status": "none"}
			g.rooms["room_101"]["condition"] = "ready"
			g.minute = 13 * 60 + 5
			g.location = {"map": "lobby", "x": 430.0, "y": 210.0}
		_:
			push_error("Unknown p6d scenario: " + scenario)
			quit(1)

func _p6e_base(g: GameState) -> void:
	g.day = 9
	g.last_settled_day = 9
	g.minute = 21 * 60 + 5
	g.memory_stage = "resolved"
	g.relics = ["silver_key"]
	g.flags["seen_seafront"] = true
	g.flags["seen_harbour"] = true
	g.flags["seen_hall"] = true
	g.stays.clear()
	g.arrival = {"guest": "", "status": "none"}
	g.arrival2 = {"guest": "", "status": "none"}

func _make_p6e(g: GameState, scenario: String) -> void:
	_p6e_base(g)
	for room: String in ["room_101", "room_103", "room_105", "room_107", "room_109", "room_111"]:
		g.rooms[room]["condition"] = "ready"
	Wings.st(g, "west_wing")["state"] = "restored"
	match scenario:
		"p6e_keeper":
			g.minute = 14 * 60
			g.clues.append("keeper_plaque")
			g.flags["keeper_mechanism"] = true
			g.flags["keeper_lens"] = true
			g.hauntings["keeper"] = {"stage": "none", "choice": "", "tonight": true}
			g.location = {"map": "harbour", "x": 230.0, "y": 200.0}
		"p6e_dog":
			for clue: String in ["dog_lead", "dog_book", "dog_letters"]:
				g.clues.append(clue)
			g.flags["dog_letters_paid"] = true
			Haunting.place_memory_object(g, "dog", "bed_foot")
			Haunting.on_night(g)
			g.location = {"map": "room_107", "x": 300.0, "y": 230.0}
		"p6e_conjuror":
			for clue: String in ["trick_ledger", "trick_teacup", "trick_piano", "trick_poster"]:
				g.clues.append(clue)
			g.flags["conjuror_trunk"] = true
			Haunting.place_memory_object(g, "conjuror", "dressing_table")
			Haunting.on_night(g)
			g.location = {"map": "room_111", "x": 300.0, "y": 230.0}
		_:
			push_error("Unknown p6e scenario: " + scenario)
			quit(1)

func _write_save(g: GameState, path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("Cannot write prepared save: " + path)
		quit(1)
		return
	var ok := f.store_string(JSON.stringify(g.to_dict()))
	f.close()
	quit(0 if ok else 1)
