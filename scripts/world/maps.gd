class_name Maps
## Graybox hotel maps. props(map_id, state) returns the interactables/actors for the
## current state; Phase 3 swaps the coloured rectangles for sprites.

const FLOOR_TOP := 96.0
const SOLIDS: Array[Rect2] = [Rect2(0, 0, 640, 96), Rect2(-20, 0, 20, 360), Rect2(640, 0, 20, 360), Rect2(0, 330, 640, 30)]
const LANE_Y := 250.0

const TITLES := {"lobby": "Lobby", "room_101": "Room 101", "room_103": "Room 103", "owner": "Owner's quarters", "memory_103": "Room 103, long ago"}

static func _p(id: String, label: String, rect: Rect2, color: String, solid := false, stand := Vector2.ZERO, kind := "prop") -> Dictionary:
	var st := stand if stand != Vector2.ZERO else Vector2(rect.get_center().x, rect.end.y + 22)
	return {"id": id, "label": label, "rect": rect, "color": Color(color), "solid": solid, "stand": st, "kind": kind}

static func wall_color(map_id: String) -> Color:
	return {"lobby": Color("#624052"), "owner": Color("#4a3a4a"), "memory_103": Color("#394452")}.get(map_id, Color("#5a4350"))

static func floor_color(map_id: String) -> Color:
	return {"lobby": Color("#70513D"), "owner": Color("#5e4535"), "memory_103": Color("#2c3a46")}.get(map_id, Color("#6a4c3a"))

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
			out.append(_p("door_owner", "Owner's quarters", Rect2(24, 60, 36, 36), "#394452"))
			out.append(_p("shelf", "Candle shelf", Rect2(86, 64, 44, 32), "#F4C77D", true))
			out.append(_p("kettle", "Tea kettle", Rect2(150, 72, 26, 24), "#83A0A8", true))
			out.append(_p("wallpaper", "Damaged wallpaper", Rect2(200, 56, 50, 40), "#7a5a68" if not s.clues.has("clue_photo") else "#4e3844"))
			out.append(_p("desk", "Reception desk", Rect2(270, 100, 110, 26), "#793943", true, Vector2(325, 144)))
			out.append(_p("ledger", "Guest ledger", Rect2(410, 100, 22, 26), "#E6D6B6", true))
			out.append(_p("door_101", "Room 101", Rect2(470, 60, 34, 36), "#394452"))
			var locked: bool = s.room_condition("room_103") == "locked"
			out.append(_p("door_103", "Room 103 (locked)" if locked else "Room 103", Rect2(520, 60, 34, 36), "#2a2d36" if locked else "#394452"))
			if bool(s.flags.get("stairwell_revealed", false)):
				out.append(_p("door_stair", "Sealed stairwell", Rect2(576, 60, 34, 36), "#83C0BA"))
			if s.arrival["status"] == "waiting":
				out.append(_p("guest_waiting", Content.guest(s.arrival["guest"])["name"], Rect2(430, 180, 16, 26), "#c9b0a8", false, Vector2(438, 214), "actor"))
			var pend := s.pending_checkouts()
			if not pend.is_empty():
				out.append(_p("guest_checkout", Content.guest(s.stays[pend[0]]["guest"])["name"] + " (leaving)", Rect2(480, 180, 16, 26), "#b0c0c9", false, Vector2(488, 214), "actor"))
		"owner":
			out.append(_p("door_out", "Back to lobby", Rect2(24, 60, 36, 36), "#394452"))
			out.append(_p("owner_bed", "Your bed", Rect2(240, 100, 100, 60), "#624052", true, Vector2(290, 184)))
			out.append(_p("fireplace", "Fireplace", Rect2(420, 56, 70, 40), "#171820", true))
			out.append(_p("owner_ledger", "Guest ledger", Rect2(120, 100, 22, 26), "#E6D6B6", true))
		"room_101", "room_103":
			var id := map_id
			var occupied: bool = s.room_condition(id) == "occupied"
			out.append(_p("door_out", "Back to lobby", Rect2(24, 60, 36, 36), "#394452"))
			out.append(_p("tray", "Supply tray", Rect2(90, 70, 36, 26), "#8a8f96", false, Vector2(108, 118)))
			var f: Dictionary = s.rooms[id]["furniture"]
			out.append(_p("bed", "Bed", Rect2(200, 100, 90, 60), "#793943", true, Vector2(245, 182)))
			out.append(_p("bedside", "Bedside table", Rect2(300, 96, 28, 24), "#70513D", true, Vector2(314, 142)))
			out.append(_p("lamp", Content.furniture(f["lamp"])["name"], Rect2(340, 80, 22, 32), "#F4C77D", false, Vector2(351, 134)))
			out.append(_p("picture", Content.furniture(f["wall"])["name"], Rect2(400, 60, 50, 34), "#394452", false, Vector2(425, 116)))
			if id == "room_103":
				out.append(_p("mirror", "Mirror", Rect2(470, 56, 30, 40), "#83A0A8", false, Vector2(485, 118)))
				if bool(s.flags.get("photo_placed", false)):
					out.append(_p("photo", "Eleanor's photograph", Rect2(308, 90, 12, 10), "#E6D6B6", false, Vector2(314, 142)))
			if occupied:
				out.append(_p("guest_room", Content.guest(s.stay_in_room(id)["guest"])["name"], Rect2(420, 200, 16, 26), "#c9b0a8", false, Vector2(428, 234), "actor"))
		"memory_103":
			out.append(_p("door_out", "Step back (retreat)", Rect2(24, 60, 36, 36), "#394452"))
			out.append(_p("bed", "Old bed", Rect2(200, 100, 90, 60), "#4e5a6a", true, Vector2(245, 182)))
			out.append(_p("memory_letter", "Letter on the desk", Rect2(300, 96, 28, 24), "#E6D6B6", true, Vector2(314, 142)))
			out.append(_p("memory_photo", "Ballroom photograph", Rect2(400, 60, 50, 34), "#83C0BA", false, Vector2(425, 116)))
			out.append(_p("eleanor", "Eleanor", Rect2(430, 170, 16, 28), "#83C0BA", false, Vector2(438, 210), "actor"))
	return out
