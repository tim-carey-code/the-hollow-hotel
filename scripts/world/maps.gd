class_name Maps
## Graybox hotel maps. props(map_id, state) returns the interactables/actors for the
## current state; Phase 3 swaps the coloured rectangles for sprites.

const FLOOR_TOP := 96.0
const SOLIDS: Array[Rect2] = [Rect2(0, 0, 640, 96), Rect2(-20, 0, 20, 360), Rect2(640, 0, 20, 360), Rect2(0, 330, 640, 30)]
const LANE_Y := 250.0

const TITLES := {"lobby": "Lobby", "room_101": "Room 101", "room_103": "Room 103", "room_105": "Room 105", "owner": "Owner's quarters",
	"memory_103": "Room 103, long ago", "town": "Town square", "cafe": "Cafe", "antique": "Antique shop", "repair": "Repair shop", "corridor": "The corridor",
	"lighthouse": "The lighthouse", "memory_lighthouse": "The lamp room, long ago", "memory_107": "Room 107, long ago", "memory_111": "Room 111, long ago"}

static func title(id: String) -> String:
	return Maps5.TITLES.get(id, TITLES.get(id, id))
const CORRIDOR_LAMPS := [150.0, 240.0, 330.0, 420.0, 510.0]
const CELLAR_X := 600.0
## Morning-life tables (Townsfolk): solid, placed clear of the doors and the walking lane.
const CAFE_TABLE_RECTS := {"cafe_table_a": Rect2(90, 150, 44, 24), "cafe_table_b": Rect2(500, 150, 44, 24), "cafe_table_c": Rect2(180, 196, 44, 24)}
const TOWN_TABLE_RECTS := {"town_table_a": Rect2(260, 196, 36, 22), "town_table_b": Rect2(596, 196, 36, 22)}

static func table_rect(table_id: String) -> Rect2:
	return CAFE_TABLE_RECTS.get(table_id, TOWN_TABLE_RECTS.get(table_id, Rect2()))

## A seated patron at a table: the actor box perches on the table's far side and the
## player's standing spot is beside the table (left of it, clear of its solid rect).
static func _patron_prop(patron: Dictionary) -> Dictionary:
	var tr := table_rect(String(patron["table"]))
	var pid := String(patron["id"])
	return _p("patron_" + pid, Townsfolk.patron_label(pid), Rect2(tr.position.x + 8, tr.position.y - 24, 16, 26),
		Townsfolk.patron_tex(pid), false, Vector2(tr.position.x - 10, tr.position.y + 12), "actor")

static func _p(id: String, label: String, rect: Rect2, tex: String, solid := false, stand := Vector2.ZERO, kind := "prop") -> Dictionary:
	var st := stand if stand != Vector2.ZERO else Vector2(rect.get_center().x, rect.end.y + 22)
	return {"id": id, "label": label, "rect": rect, "tex": tex, "solid": solid, "stand": st, "kind": kind}

static func _scheduled_at(s: GameState, npc_id: String, map_id: String, spot: String) -> bool:
	var place := Clock.where(s, npc_id)
	return place.get("map", "") == map_id and place.get("spot", "") == spot

## The Shore swaps to its low-water background while the tide is out.
static func bg_for(map_id: String, s: GameState) -> String:
	if map_id == "seafront" and Shore.is_low(s.day, s.minute):
		return "bg_shore_low"
	return bg_name(map_id)

static func bg_name(map_id: String) -> String:
	if Maps5.BGS.has(map_id):
		return Maps5.BGS[map_id]
	if map_id in ["room_101", "room_103", "room_105", "room_107", "room_109", "room_111", "memory_103", "memory_107", "memory_111"]:
		return "bg_" + map_id
	return {"lobby": "bg_lobby", "owner": "bg_owner", "town": "bg_town", "cafe": "bg_cafe", "antique": "bg_antique", "repair": "bg_repair", "corridor": "bg_corridor", "lighthouse": "bg_lighthouse", "memory_lighthouse": "bg_memory_lighthouse"}.get(map_id, "bg_room")

## Light sources for a map: [{pos, color, scale, energy(day), energy(night)}]
static func lights(map_id: String, s: GameState) -> Array[Dictionary]:
	if Maps5.handles(map_id):
		return Maps5.lights(map_id, s)
	var out: Array[Dictionary] = []
	match map_id:
		"lobby":
			out.append({"pos": Vector2(300, 112), "color": Color("#F4C77D"), "scale": 4.0, "day": 0.35, "night": 1.0})
			out.append({"pos": Vector2(320, 36), "color": Color("#83A0C8"), "scale": 3.0, "day": 0.1, "night": 0.55})
			out.append({"pos": Vector2(530, 110), "color": Color("#F4C77D"), "scale": 3.0, "day": 0.15, "night": 0.6})
		"owner":
			out.append({"pos": Vector2(455, 84), "color": Color("#F4A860"), "scale": 5.0, "day": 0.7, "night": 1.1})
		"town":
			out.append({"pos": Vector2(133, 140), "color": Color("#F4C77D"), "scale": 4.0, "day": 0.2, "night": 1.0})
			out.append({"pos": Vector2(320, 40), "color": Color("#F4C77D"), "scale": 4.5, "day": 0.2, "night": 0.7})
			out.append({"pos": Vector2(520, 40), "color": Color("#F4C77D"), "scale": 4.0, "day": 0.2, "night": 0.7})
		"cafe", "antique", "repair":
			out.append({"pos": Vector2(320, 60), "color": Color("#F4C77D"), "scale": 4.5, "day": 0.6, "night": 0.8})
		"corridor":
			for lx: float in CORRIDOR_LAMPS:
				out.append({"pos": Vector2(lx, 66), "color": Color("#F4C77D"), "scale": 3.2, "day": 1.0, "night": 1.0})
		"room_101", "room_103", "room_105", "room_107", "room_111":
			var lamp: String = s.rooms[map_id]["furniture"]["lamp"]
			var e := 0.5 if lamp == "oil_lamp" else 0.8
			out.append({"pos": Vector2(351, 100), "color": Color("#F4C77D"), "scale": 3.6, "day": 0.2 * e, "night": e + 0.3})
			out.append({"pos": Vector2(575, 36), "color": Color("#83A0C8"), "scale": 3.0, "day": 0.1, "night": 0.5})
		"memory_103":
			out.append({"pos": Vector2(438, 170), "color": Color("#83C0BA"), "scale": 5.0, "day": 1.0, "night": 1.0})
			out.append({"pos": Vector2(314, 110), "color": Color("#E6D6B6"), "scale": 2.4, "day": 0.6, "night": 0.6})
		"lighthouse":
			out.append({"pos": Vector2(420, 80), "color": Color("#F4C77D"), "scale": 5.0, "day": 0.8, "night": 1.2})
			out.append({"pos": Vector2(520, 70), "color": Color("#83C0BA"), "scale": 3.0, "day": 0.3, "night": 0.8})
		"memory_lighthouse", "memory_107", "memory_111":
			out.append({"pos": Vector2(438, 120), "color": Color("#83C0BA"), "scale": 5.0, "day": 1.0, "night": 1.0})
			out.append({"pos": Vector2(300, 110), "color": Color("#E6D6B6"), "scale": 2.4, "day": 0.6, "night": 0.6})
	return out

static func spawn_from(map_id: String, from_map: String) -> Vector2:
	if Maps5.handles(map_id) and not (map_id in ["room_107", "room_109", "room_111"]):
		return Maps5.spawn_from(map_id, from_map)
	if map_id in ["room_107", "room_109", "room_111"]:
		return Vector2(42, 130)
	if map_id == "town":
		match from_map:
			"cafe": return Vector2(77, 130)
			"antique": return Vector2(317, 130)
			"repair": return Vector2(457, 130)
			"seafront", "harbour": return Vector2(197, 130)
		return Vector2(577, 130)
	if map_id == "corridor":
		return Vector2(70, 130)
	if map_id == "lobby":
		match from_map:
			"town": return Vector2(451, 130)
			"room_105": return Vector2(231, 130)
			"corridor": return Vector2(625, 130)
			"owner": return Vector2(42, 130)
			"room_101": return Vector2(487, 130)
			"room_103": return Vector2(537, 130)
			"hall": return Vector2(383, 132)
			"undercroft": return Vector2(593, 130)
		return Vector2(320, 210)
	return Vector2(42, 130)

static func props(map_id: String, s: GameState) -> Array[Dictionary]:
	if Maps5.handles(map_id) and not (map_id in ["room_107", "room_111"]):
		return Maps5.props(map_id, s)
	var out: Array[Dictionary] = []
	match map_id:
		"lobby":
			out.append(_p("door_owner", "Owner's quarters", Rect2(24, 60, 36, 36), "door_normal"))
			# Stand 6 px left of the rect centre: the bench's left edge (x 99) otherwise grazes the
			# walk-up column (14x10 player body + a few px of movement overshoot snag on its corner).
			out.append(_p("shelf", "Candle shelf", Rect2(68, 64, 44, 32), "shelf", true, Vector2(84, 118)))
			out.append(_p("kettle", "Tea kettle", Rect2(120, 72, 26, 24), "kettle", true))
			out.append(_p("rest_bench", "Lobby bench", Rect2(99, 158, 68, 24), "rest_bench", true))
			var locked105: bool = s.room_condition("room_105") == "locked"
			out.append(_p("door_105", "Room 105 (locked)" if locked105 else "Room 105", Rect2(214, 60, 34, 36), "door_locked" if locked105 else "door_normal"))
			out.append(_p("wallpaper", "Damaged wallpaper", Rect2(154, 56, 50, 40), "wallpaper_photo" if not s.clues.has("clue_photo") else "wallpaper_empty"))
			out.append(_p("desk", "Reception desk", Rect2(252, 100, 110, 26), "desk", true, Vector2(307, 144)))
			# Leave the hall doorway clear; the desk used to block the board's entire reach circle.
			out.append(_p("request_board", "Request board", Rect2(237, 54, 44, 36), "board_notes", false, Vector2(245, 114)))
			out.append(_p("ledger", "Guest ledger", Rect2(410, 100, 22, 26), "lectern", true))
			out.append(_p("door_town", "Out to the town", Rect2(434, 60, 34, 36), "door_normal"))
			out.append(_p("door_hall", "Grand Hall", Rect2(366, 60, 34, 36), "door_arch"))
			out.append(_p("door_101", "Room 101", Rect2(470, 60, 34, 36), "door_normal"))
			out.append(_p("cupboard", "Linen cupboard", Rect2(612, 60, 26, 36), "door_cupboard", false, Vector2(625, 118)))
			var locked: bool = s.room_condition("room_103") == "locked"
			out.append(_p("door_103", "Room 103 (locked)" if locked else "Room 103", Rect2(520, 60, 34, 36), "door_locked" if locked else "door_normal"))
			if bool(s.flags.get("stairwell_revealed", false)) or Endgame.opened(s):
				out.append(_p("door_stair", "Sealed stairwell", Rect2(576, 60, 34, 36), "door_stair"))
			if Porter.on_duty(s) and _scheduled_at(s, "ambrose", map_id, "porter"):
				out.append(_p("ambrose", "Ambrose Quill (night porter)", Rect2(570, 160, 16, 28), "char_ambrose", false, Vector2(578, 200), "actor"))
			if s.arrival["status"] == "waiting":
				out.append(_p("guest_waiting", Content.guest(s.arrival["guest"])["name"], Rect2(430, 180, 16, 26), "char_" + String(s.arrival["guest"]), false, Vector2(438, 214), "actor"))
			if s.arrival2["status"] == "waiting":
				out.append(_p("guest_waiting2", Content.guest(s.arrival2["guest"])["name"], Rect2(380, 190, 16, 26), "char_" + String(s.arrival2["guest"]), false, Vector2(388, 224), "actor"))
			for sid: String in s.pending_checkouts():
				if Requests.wake_pending(s, s.stays[sid]):
					continue   # still asleep waiting for the morning knock
				out.append(_p("guest_checkout", Content.guest(s.stays[sid]["guest"])["name"] + " (leaving)", Rect2(480, 180, 16, 26), "char_" + String(s.stays[sid]["guest"]), false, Vector2(488, 214), "actor"))
				break
		"owner":
			out.append(_p("door_out", "Back to lobby", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("owner_bed", "Your bed", Rect2(240, 100, 100, 60), "bed_owner", true, Vector2(290, 184)))
			out.append(_p("fireplace", "Fireplace", Rect2(420, 56, 70, 40), "fireplace_0", true))
			out.append(_p("rest_chair", "Owner's armchair", Rect2(419, 142, 44, 26), "rest_chair", true))
			out.append(_p("owner_ledger", "Guest ledger", Rect2(120, 100, 22, 26), "lectern", true))
		"town":
			var shop_status := "" if Clock.shop_open(s) else " (closed)"
			out.append(_p("door_cafe", "Cafe" + shop_status, Rect2(60, 60, 34, 36), "door_normal"))
			out.append(_p("door_antique", "Antique shop" + shop_status, Rect2(300, 60, 34, 36), "door_normal"))
			out.append(_p("door_repair", "Repair shop" + shop_status, Rect2(440, 60, 34, 36), "door_normal"))
			out.append(_p("door_harbour", "The Harbour", Rect2(180, 60, 34, 36), "harbour_sign"))
			out.append(_p("door_hotel", "Back to the Hollow Hotel", Rect2(560, 60, 34, 36), "door_normal"))
			out.append(_p("lamp_post", "", Rect2(120, 118, 26, 10), "lamp_post", true))
			for tid: String in Townsfolk.SQUARE_TABLES:
				out.append(_p(tid, "A square table", TOWN_TABLE_RECTS[tid], "town_table", true))
			for pt: Dictionary in Townsfolk.patrons(s):
				if String(pt["map"]) == map_id:
					out.append(_patron_prop(pt))
			if _scheduled_at(s, "mira_todd", map_id, "square"):
				out.append(_p("mira_todd", "Mira Todd", Rect2(150, 196, 16, 26), "char_mira_todd", false, Vector2(158, 244), "actor"))
			if Market.is_open(s):
				# Market Day: stalls and vendors stand in the gaps between the shop doors 09:00 to close.
				out.append(_p("market_stall_deal", "Market stall — today's deal", Rect2(116, 146, 48, 30), "market_stall_deal", true))
				out.append(_p("market_stall", "Market stall — buys finds", Rect2(360, 146, 48, 30), "market_stall", true))
				out.append(_p("market_stall_hotel", "The Hollow's stall", Rect2(494, 146, 48, 30), "market_stall_hotel", true))
				out.append(_p("market_vendor_a", "Maud Teller (market)", Rect2(240, 150, 16, 26), "char_vendor_maud", false, Vector2(248, 198), "actor"))
				out.append(_p("market_vendor_b", "Otis Fen (market)", Rect2(424, 150, 16, 26), "char_vendor_otis", false, Vector2(432, 198), "actor"))
		"cafe":
			out.append(_p("door_out", "Back to the square", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("counter", "", Rect2(250, 100, 110, 26), "counter", true))
			if _scheduled_at(s, "barista", map_id, "counter"):
				out.append(_p("barista", "Tilly Penn (barista)", Rect2(297, 94, 16, 26), "char_barista", false, Vector2(305, 140), "actor"))
			for tid: String in Townsfolk.CAFE_TABLES:
				out.append(_p(tid, "A cafe table", CAFE_TABLE_RECTS[tid], "cafe_table", true))
			for pt: Dictionary in Townsfolk.patrons(s):
				if String(pt["map"]) == map_id:
					out.append(_patron_prop(pt))
		"antique":
			out.append(_p("door_out", "Back to the square", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("counter", "", Rect2(250, 100, 110, 26), "counter", true))
			if _scheduled_at(s, "lucien", map_id, "counter"):
				out.append(_p("lucien", "Lucien Blackwood", Rect2(297, 94, 16, 26), "char_lucien", false, Vector2(305, 140), "actor"))
			out.append(_p("sketch", "Framed sketch", Rect2(440, 60, 36, 30), "sketch", false, Vector2(458, 116)))
			out.append(_p("display", "", Rect2(80, 64, 44, 32), "shelf", true))
			out.append(_p("lucien_poster", "A yellowed playbill", Rect2(520, 60, 40, 34), "lucien_poster", false, Vector2(540, 118)))
		"repair":
			out.append(_p("door_out", "Back to the square", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("workbench", "", Rect2(220, 100, 90, 26), "workbench", true))
			if _scheduled_at(s, "rowan", map_id, "workbench"):
				out.append(_p("rowan", "Rowan (repairs)", Rect2(362, 100, 16, 26), "char_rowan", false, Vector2(370, 150), "actor"))
		"corridor":
			out.append(_p("door_out", "Back to the lobby (retreat)", Rect2(24, 60, 36, 36), "door_normal"))
			for lx: float in CORRIDOR_LAMPS:
				out.append(_p("sconce", "", Rect2(lx - 11, 52, 22, 32), "lamp_oil_lamp", false))
			out.append(_p("door_cellar", "Cellar door", Rect2(CELLAR_X - 17, 60, 34, 36), "door_stair"))
			if s.porter_stage == "walked":
				out.append(_p("ambrose", "Ambrose Quill", Rect2(CELLAR_X - 70, 164, 16, 28), "char_ambrose", false, Vector2(CELLAR_X - 62, 204), "actor"))
		"room_101", "room_103", "room_105", "room_107", "room_111":
			var id := map_id
			var occupied: bool = s.room_condition(id) == "occupied"
			out.append(_p("door_out", "Back to lobby", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("tray", "Supply tray", Rect2(90, 70, 36, 26), "tray_empty" if s.room_condition(id) in ["dirty", "needs_prep"] else "tray_stocked", false, Vector2(108, 118)))
			var f: Dictionary = s.rooms[id]["furniture"]
			out.append(_p("bed", "Bed", Rect2(200, 100, 90, 60), "bed_" + String(f["bed"]).replace("_bed", ""), true, Vector2(245, 182)))
			out.append(_p("bedside", "Bedside table", Rect2(300, 96, 28, 24), "bedside_photo" if bool(s.flags.get("photo_placed", false)) and id == "room_103" else "bedside", true, Vector2(314, 142)))
			out.append(_p("lamp", Content.furniture(f["lamp"])["name"], Rect2(340, 80, 22, 32), "lamp_" + String(f["lamp"]), false, Vector2(351, 134)))
			out.append(_p("picture", Content.furniture(f["wall"])["name"], Rect2(400, 60, 50, 34), "picture_" + String(f["wall"]), false, Vector2(425, 116)))
			if id == "room_105" and s.room_condition(id) != "locked":
				out.append(_p("panel", "Wall panel", Rect2(520, 58, 50, 40), "wallpaper_hole", false, Vector2(545, 118)))
			if id == "room_103":
				out.append(_p("mirror", "Mirror", Rect2(470, 56, 30, 40), "mirror", false, Vector2(485, 118)))
			if id == "room_107" and Haunting.unlocked(s, "dog"):
				out.append(_p("lead_hook", "A hook on the wall", Rect2(520, 100, 24, 24), "lead_hook", false, Vector2(532, 146)))
				if not bool(s.flags.get("memory_object_dog", false)):
					out.append(_p("bed_foot", "Foot of the bed", Rect2(243, 154, 18, 8), "bedside", false, Vector2(252, 190)))
			if id == "room_111" and Haunting.unlocked(s, "conjuror"):
				out.append(_p("stage_trunk", "The conjuror's trunk", Rect2(430, 150, 44, 26), "stage_trunk", true, Vector2(452, 204)))
				if not bool(s.flags.get("memory_object_conjuror", false)):
					out.append(_p("dressing_table", "Dressing table", Rect2(520, 100, 44, 26), "dressing_table", true, Vector2(542, 154)))
			if Calendar.season(s.day) == "autumn":
				out.append(_p("rain_window", "", Rect2(544, 10, 64, 52), "rain_window_0"))
			out.append(_p("dust_motes", "", Rect2(300, 62, 32, 32), "dust_motes_0"))
			if Staff.tidying(s, id):
				out.append(_p("hettie", "Hettie Moss (housekeeping)", Rect2(420, 200, 16, 26), "char_hettie", false, Vector2(428, 234), "actor"))
			if occupied:
				out.append(_p("guest_room", Content.guest(s.stay_in_room(id)["guest"])["name"], Rect2(420, 200, 16, 26), "char_" + String(s.stay_in_room(id)["guest"]), false, Vector2(428, 234), "actor"))
		"memory_103":
			out.append(_p("door_out", "Step back (retreat)", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("bed", "Old bed", Rect2(200, 100, 90, 60), "bed_old", true, Vector2(245, 182)))
			out.append(_p("memory_letter", "Letter on the desk", Rect2(300, 96, 28, 24), "letter_desk", true, Vector2(314, 142)))
			out.append(_p("memory_photo", "Ballroom photograph", Rect2(400, 60, 50, 34), "picture_seascape", false, Vector2(425, 116)))
			out.append(_p("eleanor", "Eleanor", Rect2(430, 170, 16, 28), "char_eleanor", false, Vector2(438, 210), "actor"))
		"lighthouse":
			out.append(_p("door_out", "Back to the shore", Rect2(24, 60, 36, 36), "door_stair"))
			out.append(_p("lamp_desk", "The keeper's log desk", Rect2(330, 94, 64, 34), "lamp_desk", true, Vector2(362, 150)))
			out.append(_p("gallery_window", "", Rect2(454, 46, 110, 80), "gallery_window"))
			out.append(_p("dust_motes", "", Rect2(430, 90, 32, 32), "dust_motes_0"))
		"memory_lighthouse":
			out.append(_p("door_out", "Step back (retreat)", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("gallery_window", "The storm gallery", Rect2(454, 46, 110, 80), "gallery_window", false, Vector2(509, 142)))
			out.append(_p("storm_boat", "", Rect2(478, 84, 72, 34), "storm_boat"))
			out.append(_p("ned", "Ned Reed, keeper", Rect2(330, 150, 16, 28), "char_ned", false, Vector2(338, 192), "actor"))
			out.append(_p("lighthouse_beam", "", Rect2(0, 0, 640, 220), "lighthouse_beam_0"))
		"memory_107":
			out.append(_p("door_out", "Step back (retreat)", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("bed", "Old bed", Rect2(200, 100, 90, 60), "bed_old", true, Vector2(245, 182)))
			out.append(_p("memory_quay", "The quay", Rect2(500, 44, 90, 70), "memory_quay", false, Vector2(545, 130)))
			out.append(_p("bramble", "Bramble", Rect2(330, 170, 24, 18), "char_bramble", false, Vector2(342, 204), "actor"))
		"memory_111":
			out.append(_p("door_out", "Step back (retreat)", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("silk", "A length of silk", Rect2(170, 88, 40, 32), "silk", false, Vector2(190, 136)))
			out.append(_p("lantern", "A stage lantern", Rect2(270, 84, 32, 36), "lantern", false, Vector2(286, 138)))
			out.append(_p("dove_cage", "A dove cage", Rect2(370, 82, 44, 38), "dove_cage", false, Vector2(392, 138)))
			out.append(_p("lazenby", "Lazenby", Rect2(480, 152, 16, 28), "char_lazenby", false, Vector2(488, 196), "actor"))
	return out
