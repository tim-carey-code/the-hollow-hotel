class_name Maps
## Graybox hotel maps. props(map_id, state) returns the interactables/actors for the
## current state; Phase 3 swaps the coloured rectangles for sprites.

const FLOOR_TOP := 96.0
const SOLIDS: Array[Rect2] = [Rect2(0, 0, 640, 96), Rect2(-20, 0, 20, 360), Rect2(640, 0, 20, 360), Rect2(0, 330, 640, 30)]
const LANE_Y := 250.0

const TITLES := {"lobby": "Lobby", "room_101": "Room 101", "room_103": "Room 103", "owner": "Owner's quarters", "memory_103": "Room 103, long ago"}

static func _p(id: String, label: String, rect: Rect2, tex: String, solid := false, stand := Vector2.ZERO, kind := "prop") -> Dictionary:
	var st := stand if stand != Vector2.ZERO else Vector2(rect.get_center().x, rect.end.y + 22)
	return {"id": id, "label": label, "rect": rect, "tex": tex, "solid": solid, "stand": st, "kind": kind}

static func bg_name(map_id: String) -> String:
	return {"lobby": "bg_lobby", "owner": "bg_owner"}.get(map_id, "bg_room")

## Light sources for a map: [{pos, color, scale, energy(day), energy(night)}]
static func lights(map_id: String, s: GameState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match map_id:
		"lobby":
			out.append({"pos": Vector2(300, 112), "color": Color("#F4C77D"), "scale": 4.0, "day": 0.35, "night": 1.0})
			out.append({"pos": Vector2(320, 36), "color": Color("#83A0C8"), "scale": 3.0, "day": 0.1, "night": 0.55})
			out.append({"pos": Vector2(530, 110), "color": Color("#F4C77D"), "scale": 3.0, "day": 0.15, "night": 0.6})
		"owner":
			out.append({"pos": Vector2(455, 84), "color": Color("#F4A860"), "scale": 5.0, "day": 0.7, "night": 1.1})
		"room_101", "room_103":
			var lamp: String = s.rooms[map_id]["furniture"]["lamp"]
			var e := 0.5 if lamp == "oil_lamp" else 0.8
			out.append({"pos": Vector2(351, 100), "color": Color("#F4C77D"), "scale": 3.6, "day": 0.2 * e, "night": e + 0.3})
			out.append({"pos": Vector2(575, 36), "color": Color("#83A0C8"), "scale": 3.0, "day": 0.1, "night": 0.5})
		"memory_103":
			out.append({"pos": Vector2(438, 170), "color": Color("#83C0BA"), "scale": 5.0, "day": 1.0, "night": 1.0})
			out.append({"pos": Vector2(314, 110), "color": Color("#E6D6B6"), "scale": 2.4, "day": 0.6, "night": 0.6})
	return out

static func spawn_from(map_id: String, from_map: String) -> Vector2:
	if map_id == "lobby":
		match from_map:
			"owner": return Vector2(42, 130)
			"room_101": return Vector2(487, 130)
			"room_103": return Vector2(537, 130)
		return Vector2(320, 210)
	return Vector2(42, 130)

static func props(map_id: String, s: GameState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match map_id:
		"lobby":
			out.append(_p("door_owner", "Owner's quarters", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("shelf", "Candle shelf", Rect2(86, 64, 44, 32), "shelf", true))
			out.append(_p("kettle", "Tea kettle", Rect2(150, 72, 26, 24), "kettle", true))
			out.append(_p("wallpaper", "Damaged wallpaper", Rect2(200, 56, 50, 40), "wallpaper_photo" if not s.clues.has("clue_photo") else "wallpaper_empty"))
			out.append(_p("desk", "Reception desk", Rect2(270, 100, 110, 26), "desk", true, Vector2(325, 144)))
			out.append(_p("ledger", "Guest ledger", Rect2(410, 100, 22, 26), "lectern", true))
			out.append(_p("door_101", "Room 101", Rect2(470, 60, 34, 36), "door_normal"))
			var locked: bool = s.room_condition("room_103") == "locked"
			out.append(_p("door_103", "Room 103 (locked)" if locked else "Room 103", Rect2(520, 60, 34, 36), "door_locked" if locked else "door_normal"))
			if bool(s.flags.get("stairwell_revealed", false)):
				out.append(_p("door_stair", "Sealed stairwell", Rect2(576, 60, 34, 36), "door_stair"))
			if s.arrival["status"] == "waiting":
				out.append(_p("guest_waiting", Content.guest(s.arrival["guest"])["name"], Rect2(430, 180, 16, 26), "char_" + String(s.arrival["guest"]), false, Vector2(438, 214), "actor"))
			var pend := s.pending_checkouts()
			if not pend.is_empty():
				out.append(_p("guest_checkout", Content.guest(s.stays[pend[0]]["guest"])["name"] + " (leaving)", Rect2(480, 180, 16, 26), "char_" + String(s.stays[pend[0]]["guest"]), false, Vector2(488, 214), "actor"))
		"owner":
			out.append(_p("door_out", "Back to lobby", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("owner_bed", "Your bed", Rect2(240, 100, 100, 60), "bed_owner", true, Vector2(290, 184)))
			out.append(_p("fireplace", "Fireplace", Rect2(420, 56, 70, 40), "fireplace_0", true))
			out.append(_p("owner_ledger", "Guest ledger", Rect2(120, 100, 22, 26), "lectern", true))
		"room_101", "room_103":
			var id := map_id
			var occupied: bool = s.room_condition(id) == "occupied"
			out.append(_p("door_out", "Back to lobby", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("tray", "Supply tray", Rect2(90, 70, 36, 26), "tray_empty" if s.room_condition(id) in ["dirty", "needs_prep"] else "tray_stocked", false, Vector2(108, 118)))
			var f: Dictionary = s.rooms[id]["furniture"]
			out.append(_p("bed", "Bed", Rect2(200, 100, 90, 60), "bed_" + String(f["bed"]).replace("_bed", ""), true, Vector2(245, 182)))
			out.append(_p("bedside", "Bedside table", Rect2(300, 96, 28, 24), "bedside_photo" if bool(s.flags.get("photo_placed", false)) and id == "room_103" else "bedside", true, Vector2(314, 142)))
			out.append(_p("lamp", Content.furniture(f["lamp"])["name"], Rect2(340, 80, 22, 32), "lamp_" + String(f["lamp"]), false, Vector2(351, 134)))
			out.append(_p("picture", Content.furniture(f["wall"])["name"], Rect2(400, 60, 50, 34), "picture_" + String(f["wall"]), false, Vector2(425, 116)))
			if id == "room_103":
				out.append(_p("mirror", "Mirror", Rect2(470, 56, 30, 40), "mirror", false, Vector2(485, 118)))
			if occupied:
				out.append(_p("guest_room", Content.guest(s.stay_in_room(id)["guest"])["name"], Rect2(420, 200, 16, 26), "char_" + String(s.stay_in_room(id)["guest"]), false, Vector2(428, 234), "actor"))
		"memory_103":
			out.append(_p("door_out", "Step back (retreat)", Rect2(24, 60, 36, 36), "door_normal"))
			out.append(_p("bed", "Old bed", Rect2(200, 100, 90, 60), "bed_old", true, Vector2(245, 182)))
			out.append(_p("memory_letter", "Letter on the desk", Rect2(300, 96, 28, 24), "letter_desk", true, Vector2(314, 142)))
			out.append(_p("memory_photo", "Ballroom photograph", Rect2(400, 60, 50, 34), "picture_seascape", false, Vector2(425, 116)))
			out.append(_p("eleanor", "Eleanor", Rect2(430, 170, 16, 28), "char_eleanor", false, Vector2(438, 210), "actor"))
	return out
