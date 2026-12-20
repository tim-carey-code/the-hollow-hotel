extends SceneTree
## godot --headless --path . --script res://tests/make_fixtures_v2.gd
## Captures version-2 saves (Phase 4 build) as migration fixtures. Run ONLY on the v2 schema.

func _save(g: GameState, name: String) -> void:
	var f := FileAccess.open("res://tests/fixtures/%s.json" % name, FileAccess.WRITE)
	f.store_string(JSON.stringify(g.to_dict(), "  "))
	f.close()

func _base() -> GameState:
	var g := GameState.new()
	g.new_game()
	g.intro_seen = true
	g.memory_stage = "resolved"
	g.day = 9
	g.cash = 300
	g.relics = ["silver_key"]
	g.clues = ["clue_ledger", "clue_photo", "clue_letter", "clue_floorplan"]
	g.rooms["room_105"]["condition"] = "ready"
	var r := Romance.v(g)
	r["hint_given"] = true
	r["next_visit"] = 12
	r["visits"] = 2
	return g

func _initialize() -> void:
	var g := _base()
	var r := Romance.v(g)
	r.merge({"affinity": 90, "quest": 2, "quest_done": true, "route": "dating", "ending": "dating", "talks": 14, "date_day": 7}, true)
	g.flags["vq_sketch"] = true; g.flags["vq_panel"] = true
	g.porter_stage = "resolved"; g.porter_choice = "stay"; g.flags["porter_on_duty"] = true
	g.clues.append_array(["clue_porter", "clue_cellar_orders", "clue_lamps_ritual"])
	_save(g, "save_v2_dating")
	var f := _base()
	Romance.v(f).merge({"affinity": 80, "quest": 2, "quest_done": true, "route": "friend", "declined": true, "ending": "friend"}, true)
	f.flags["vq_sketch"] = true; f.flags["vq_panel"] = true
	f.porter_stage = "resolved"; f.porter_choice = "leave"; f.relics.append("lamp_key")
	_save(f, "save_v2_friend")
	var d := _base()
	Romance.v(d).merge({"affinity": 78, "quest": 2, "quest_done": true, "route": "friend", "declined": true}, true)
	_save(d, "save_v2_declined")
	var m := _base()
	Romance.v(m).merge({"affinity": 55, "quest": 1}, true)
	m.flags["vq_sketch"] = true
	_save(m, "save_v2_midquest")
	var p := _base()
	p.porter_stage = "walked"; p.porter_tonight = true; p.phase = 3
	_save(p, "save_v2_porter_walked")
	quit(0)
