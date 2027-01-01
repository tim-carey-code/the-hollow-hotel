class_name Maps5
## Phase 5 maps: Grand Hall and its wings, courtyard, west wing, the undercroft; 6c adds the Harbour and the Shore
## (map id "seafront" is the Shore, kept so older saves and relationship steps still resolve).
## Same prop shape as Maps.props; Maps.props delegates here for these ids.

const IDS := ["hall", "ballroom", "library", "kitchen", "courtyard", "west", "room_107", "room_109", "room_111", "seafront", "undercroft", "harbour"]
const TITLES := {"hall": "Grand Hall", "ballroom": "Ballroom", "library": "Library and tea room", "kitchen": "Kitchen and dining room",
	"courtyard": "Courtyard", "west": "West wing", "room_107": "Room 107", "room_109": "Room 109", "room_111": "Room 111",
	"seafront": "The Shore", "undercroft": "The undercroft", "harbour": "The Harbour"}
const BGS := {"hall": "bg_hall", "ballroom": "bg_ballroom", "library": "bg_library", "kitchen": "bg_kitchen", "courtyard": "bg_courtyard",
	"west": "bg_west", "seafront": "bg_shore", "undercroft": "bg_undercroft", "harbour": "bg_harbour"}
const RING_X := [120.0, 160.0, 205.0, 255.0, 310.0, 370.0, 425.0, 475.0, 520.0, 560.0, 595.0]

const QUAY_CLUTTER := [
	["clutter_boat", Rect2(142, 188, 62, 14), "rowboat"],
	["clutter_pots", Rect2(262, 186, 42, 14), "lobster_pots"],
	["clutter_net", Rect2(412, 188, 60, 10), "net_rack"],
	["clutter_crates", Rect2(526, 186, 56, 18), "quay_crates"],
	["clutter_barrels", Rect2(4, 296, 36, 16), "quay_barrels"],
	["clutter_barrels2", Rect2(596, 298, 36, 16), "quay_barrels"],
	["clutter_pots2", Rect2(420, 302, 42, 14), "lobster_pots"],
	["clutter_crates2", Rect2(140, 300, 56, 16), "quay_crates"],
]

static func handles(map_id: String) -> bool:
	return map_id in IDS

static func _p(id: String, label: String, rect: Rect2, tex: String, solid := false, stand := Vector2.ZERO, kind := "prop") -> Dictionary:
	return Maps._p(id, label, rect, tex, solid, stand, kind)

static func _wing_door(s: GameState, wing: String, id: String, label: String, x: float) -> Dictionary:
	var open := Wings.restored(s, wing)
	return _p(id, label if open else label + " (sealed)", Rect2(x, 60, 34, 36), "door_normal" if open else "door_locked")

static func spawn_from(map_id: String, from_map: String) -> Vector2:
	match map_id:
		"hall":
			match from_map:
				"ballroom": return Vector2(167, 130)
				"library": return Vector2(287, 130)
				"kitchen": return Vector2(407, 130)
				"courtyard": return Vector2(527, 130)
			return Vector2(42, 130)
		"courtyard":
			return Vector2(577, 130) if from_map == "west" else Vector2(42, 130)
		"west":
			match from_map:
				"room_107": return Vector2(207, 130)
				"room_109": return Vector2(337, 130)
				"room_111": return Vector2(467, 130)
			return Vector2(42, 130)
		"undercroft":
			return Vector2(60, 130)
		"harbour":
			return Vector2(597, 130) if from_map == "seafront" else Vector2(42, 130)
		"seafront":
			# The shore has two ways off it: the harbour stairs (far left) and the lighthouse (far right).
			# Leave by the door you came in.
			return Vector2(532, 150) if from_map == "lighthouse" else Vector2(42, 130)
	return Vector2(42, 130)

static func lights(map_id: String, s: GameState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match map_id:
		"hall":
			out.append({"pos": Vector2(320, 70), "color": Color("#F4C77D"), "scale": 5.0, "day": 0.5, "night": 0.9})
		"ballroom":
			for x: float in [120.0, 320.0, 520.0]:
				out.append({"pos": Vector2(x, 60), "color": Color("#F4C77D"), "scale": 4.0, "day": 0.3, "night": 0.9 if Wings.piano_ready(s) else 0.5})
		"library", "kitchen":
			out.append({"pos": Vector2(320, 70), "color": Color("#F4C77D"), "scale": 4.5, "day": 0.5, "night": 0.8})
		"courtyard":
			out.append({"pos": Vector2(318, 140), "color": Color("#83C0BA"), "scale": 3.5, "day": 0.1, "night": 0.7})
		"west":
			out.append({"pos": Vector2(60, 90), "color": Color("#F4C77D"), "scale": 3.0, "day": 0.2, "night": 0.6})
		"room_107", "room_109", "room_111":
			out.append({"pos": Vector2(351, 100), "color": Color("#F4C77D"), "scale": 3.6, "day": 0.2, "night": 0.7})
		"seafront":
			out.append({"pos": Vector2(532, 34), "color": Color("#F4C77D"), "scale": 4.5, "day": 0.2, "night": 1.0})
			if Shore.cave_open(s):
				out.append({"pos": Vector2(600, 96), "color": Color("#83C0BA"), "scale": 2.6, "day": 0.0, "night": 0.8})
		"harbour":
			out.append({"pos": Vector2(160, 70), "color": Color("#F4C77D"), "scale": 3.0, "day": 0.1, "night": 0.7})
			out.append({"pos": Vector2(470, 50), "color": Color("#F4C77D"), "scale": 2.6, "day": 0.0, "night": 0.6 if Ferry.boat_in(s) else 0.0})
		"undercroft":
			for i in RING_X.size():
				if i < Endgame.lamps_lit(s):
					out.append({"pos": Vector2(RING_X[i], 120), "color": Color("#F4C77D"), "scale": 3.4, "day": 1.0, "night": 1.0})
			out.append({"pos": Vector2(320, 240), "color": Color("#83C0BA"), "scale": 3.0, "day": 0.35, "night": 0.35})
	return out

static func props(map_id: String, s: GameState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match map_id:
		"hall":
			out.append(_p("door_out", "Back to the lobby", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_wing_door(s, "ballroom", "door_ballroom", "Ballroom", 150))
			out.append(_wing_door(s, "library", "door_library", "Library and tea room", 270))
			out.append(_wing_door(s, "kitchen", "door_kitchen", "Kitchen and dining room", 390))
			out.append(_wing_door(s, "courtyard", "door_courtyard", "Courtyard", 510))
		"ballroom":
			out.append(_p("door_out", "Back to the Grand Hall", Rect2(24, 60, 36, 36), "door_normal"))
			var ready := Wings.piano_ready(s)
			out.append(_p("piano", "Piano" if ready else "Broken piano", Rect2(280, 96, 88, 40), "piano_restored" if ready else "piano_broken", true, Vector2(324, 162)))
			out.append(_p("piano_bench", "Piano bench", Rect2(240, 142, 28, 24), "bedside", true, Vector2(254, 188)))
			out.append(_p("chandelier", "", Rect2(290, 40, 60, 40), "chandelier"))
			out.append(_p("winch", "Chandelier winch", Rect2(560, 100, 22, 26), "lectern", true))
			out.append(_p("host_stand", "Host the evening", Rect2(110, 100, 22, 26), "lectern", true))
			if Haunting.resume_point(s, "piano") != "":
				out.append(_p("eleanor_piano", "Eleanor", Rect2(340, 150, 16, 28), "char_eleanor", false, Vector2(348, 192), "actor"))
			var slot := 0
			for cid: String in Rel.present_ids(s):
				var scheduled := Clock.where(s, cid)
				if Rel.room(s, cid) != "" and scheduled.get("map") == map_id and scheduled.get("spot") == "guest_floor":
					out.append(_p("cand_" + cid, Rel.def(cid)["name"], Rect2(190 + slot * 70, 190, 16, 26), "char_" + cid, false, Vector2(198 + slot * 70, 226), "actor"))
					slot += 1
		"library":
			out.append(_p("door_out", "Back to the Grand Hall", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("tea_urn", "Tea urn (afternoon tea)", Rect2(120, 72, 26, 24), "kettle", true))
			out.append(_p("register", "Storm-night register", Rect2(260, 100, 110, 26), "desk", true, Vector2(315, 144)))
			out.append(_p("portrait", "Honora's portrait", Rect2(450, 56, 50, 34), "picture_old_portrait", false, Vector2(475, 116)))
			out.append(_p("lib_shelf", "Library shelves", Rect2(540, 64, 44, 32), "shelf", true))
			if s.stars_best >= 3 and not Staff.hired(s, "concierge") or Staff.hired(s, "concierge"):
				out.append(_p("beatrice", "Beatrice Finch (concierge)", Rect2(200, 70, 16, 26), "char_beatrice", false, Vector2(208, 120), "actor"))
		"kitchen":
			out.append(_p("door_out", "Back to the Grand Hall", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("stove", "Stove (bake a pastry)", Rect2(110, 64, 80, 36), "stove", true, Vector2(150, 126)))
			out.append(_p("dumbwaiter", "Dumbwaiter", Rect2(300, 60, 40, 36), "dumbwaiter", false, Vector2(320, 118)))
			out.append(_p("dining", "Dinner service", Rect2(380, 100, 110, 26), "counter", true, Vector2(435, 146)))
			out.append(_p("hettie", "Hettie Moss (housekeeper)", Rect2(230, 80, 16, 26), "char_hettie", false, Vector2(238, 130), "actor"))
		"courtyard":
			out.append(_p("door_out", "Back to the Grand Hall", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("well", "The old well", Rect2(290, 110, 56, 50), "well", true, Vector2(318, 184)))
			out.append(_p("pip", "Pip", Rect2(430, 160, 16, 24), "char_pip", false, Vector2(438, 200), "actor"))
			out.append(_wing_door(s, "west_wing", "door_west", "West wing", 560))
			if Rel.is_present(s, "isolde") and (Rel.v(s, "isolde")["presence"] == "resident" or Clock.where(s, "isolde").get("map") == map_id):
				out.append(_p("cand_isolde", "Isolde Fairfax", Rect2(220, 170, 16, 28), "char_isolde", false, Vector2(228, 210), "actor"))
		"west":
			out.append(_p("door_out", "Back to the courtyard", Rect2(24, 60, 36, 36), "door_normal"))
			for pair: Array in [["room_107", 190.0], ["room_109", 320.0], ["room_111", 450.0]]:
				var rid: String = pair[0]
				var cond: String = s.room_condition(rid)
				var locked := cond == "locked"
				var lbl: String = rid.replace("_", " ").capitalize() + (" (sealed)" if locked and rid != "room_109" else "")
				out.append(_p("door_" + rid.substr(5), lbl, Rect2(pair[1], 60, 34, 36), "door_locked" if locked and rid != "room_109" else "door_normal"))
			if Haunting.resume_point(s, "landing") != "":
				out.append(_p("landing", "A stair landing that is on no plan", Rect2(560, 60, 34, 36), "door_stair"))
		"room_109":
			out.append(_p("door_out", "Back to the west wing", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("drafting_table", "Drafting table", Rect2(280, 100, 64, 28), "drafting_table", true, Vector2(312, 150)))
			if s.room_condition("room_109") != "locked":
				out.append(_p("tray", "Supply tray", Rect2(90, 70, 36, 26), "tray_stocked", false, Vector2(108, 118)))
		"harbour":
			out.append(_p("door_out", "Back to the square", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("board", "Sailings board", Rect2(100, 58, 34, 38), "harbour_board", false, Vector2(117, 118)))
			out.append(_p("stall", "Fish stall" + ("" if Shore.stall_open(s) else " (shut)"), Rect2(190, 64, 80, 32), "nell_stall", true, Vector2(230, 118)))
			if Maps._scheduled_at(s, "nell", "harbour", "stall"):
				out.append(_p("nell", "Nell Gannet (fish)", Rect2(222, 92, 16, 26), "char_nell", false, Vector2(230, 140), "actor"))
			if Maps._scheduled_at(s, "bram_cotter", "harbour", "quay"):
				out.append(_p("bram_cotter", "Bram Cotter", Rect2(120, 170, 16, 26), "char_bram_cotter", false, Vector2(128, 216), "actor"))
			if GuestStory.afterwards_open(s, "theo_lark"):
				var theo_label := "Theo Lark (fish)" if GuestStory.afterwards_selling(s, "theo_lark") else "Theo Lark"
				out.append(_p("theo", theo_label, Rect2(254, 92, 16, 26), "char_theo_lark", false, Vector2(262, 140), "actor"))
			var waiting := Ferry.waiting_on_quay(s)
			var tl := "Luggage trolley"
			if not waiting.is_empty():
				tl = "Luggage trolley (%d suitcase%s)" % [waiting.size(), "" if waiting.size() == 1 else "s"]
			out.append(_p("trolley", tl, Rect2(316, 104, 40, 24), "trolley_full" if not waiting.is_empty() else "trolley", true, Vector2(336, 150)))
			out.append(_p("mailbag", "Mailbag", Rect2(372, 108, 20, 20), "mailbag", false, Vector2(382, 150)))
			if Ferry.boat_in(s):
				out.append(_p("ferry", "The ferry", Rect2(430, 40, 140, 56), "ferry_0", false, Vector2(500, 118)))
			out.append(_p("gulls", "", Rect2(410, 96, 30, 12), "gulls"))
			# Quay clutter: solid, unlabelled. The rect is the footprint (the sprite stands up from it) and leaves
			# the columns under every interactable and the y 226-284 walking lane clear.
			for c: Array in QUAY_CLUTTER:
				out.append(_p(c[0], "", c[1], c[2], true))
			out.append(_p("door_shore", "Down to the shore", Rect2(592, 60, 34, 36), "door_stair"))
		"seafront":
			out.append(_p("door_out", "Up to the harbour", Rect2(24, 60, 36, 36), "door_stair"))
			if not Shore.is_low(s.day, s.minute):
				out.append(_p("high_water", "", Rect2(0, 270, 640, 60), "", true))   # no sprite: the high-tide background already shows the water
			out.append(_p("bench", "Ned's bench", Rect2(96, 104, 40, 20), "ned_bench", true, Vector2(116, 150)))
			if Maps._scheduled_at(s, "june_hale", "seafront", "path"):
				out.append(_p("june_hale", "June Hale", Rect2(150, 150, 16, 26), "char_june_hale", false, Vector2(158, 198), "actor"))
			out.append(_p("tripod", "Morgan's tripod (a long exposure)", Rect2(200, 120, 50, 52), "tripod", false, Vector2(225, 190)))
			var spots := Shore.spots_now(s)
			for spot: String in Shore.TIDE_SPOTS:
				if spots.has(spot):
					var x := 300.0 if spot == "tide_a" else 400.0
					out.append(_p(spot, "Something on the tideline", Rect2(x, 206, 16, 14), "tideline_find", false, Vector2(x + 8, 222)))
			if Shore.is_low(s.day, s.minute):
				out.append(_p("rockpool", "Rock pools" if spots.has(Shore.POOL_SPOT) else "Rock pools (combed)", Rect2(430, 262, 72, 28), "rock_pools", false, Vector2(466, 252)))
			if not Shore.bottle_today(s).is_empty():
				out.append(_p("bottle", "A bottle in the shingle", Rect2(350, 208, 12, 14), "bottle", false, Vector2(356, 224)))
			out.append(_p("lighthouse", "The lighthouse", Rect2(500, 20, 64, 108), "lighthouse", true, Vector2(532, 150)))
			if Haunting.unlocked(s, "keeper"):
				for pg: String in ["keeper_log_1", "keeper_log_2"]:
					if Haunting.keeper_page_available(s, pg):
						out.append(_p("keeper_page_" + pg.substr(pg.length() - 1), "A page washed up in a bottle", Rect2(530, 196, 16, 14), "tideline_find", false, Vector2(538, 216)))
			if Shore.cave_open(s):
				out.append(_p("cave", "The cave mouth", Rect2(586, 70, 40, 40), "cave_mouth", false, Vector2(606, 132)))
		"undercroft":
			out.append(_p("door_out", "Back up the stair", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("pool", "", Rect2(260, 220, 120, 40), "hollow_pool"))
			var n := Endgame.lamps_lit(s)
			for i in RING_X.size():
				var lit := i < n
				var nxt: bool = i == n and String(s.endgame["stage"]) in ["open", "ring"]
				out.append(_p("lamp_%d" % (i + 1), "Light lamp %d of 11" % (i + 1) if nxt else "", Rect2(RING_X[i] - 11, 96, 22, 32), "lamp_ring_on" if lit else "lamp_ring_off", false, Vector2(RING_X[i], 150)))
			if s.endgame["stage"] == "lit":
				out.append(_p("hollow", "The Hollow", Rect2(300, 180, 40, 30), "char_hollow", false, Vector2(320, 230), "actor"))
	return out
