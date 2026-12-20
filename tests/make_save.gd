extends SceneTree
## godot --headless --path . --script res://tests/make_save.gd -- <scenario> <out>
## Writes a prepared save for E2E tests. Scenarios: night2 (haunting ready, player at the Room 103 mirror).

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var g := GameState.new()
	g.new_game()
	g.intro_seen = true
	g.advance_phase()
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
	g.advance_phase(); g.advance_phase(); g.advance_phase()
	if args[0] == "ledger":
		for i in 9:
			g.stays["extra_%d" % i] = {"guest": "harold_pike", "room": "room_101", "checkin_day": i + 1, "checkout_day": i + 2, "matched": true, "request_item": "candle", "request_done": false, "paid": true, "status": "active"}
		g.met = ["harold_pike", "margaret_soames", "oswin_tate", "clara_dunn"]
		g.clues = ["clue_ledger", "clue_photo", "clue_letter", "clue_floorplan"]
		g.relics = ["silver_key"]
		g.location = {"map": "lobby", "x": 320.0, "y": 210.0}
	else:
		g.location = {"map": "room_103", "x": 485.0, "y": 118.0}

	var f := FileAccess.open(args[1], FileAccess.WRITE)
	f.store_string(JSON.stringify(g.to_dict()))
	f.close()
	quit(0)
