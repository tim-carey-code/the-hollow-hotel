class_name GuestStory
## The three recurring guests' stories (6d section 6). State lives in GameState.guest_stories.

static func def(id: String) -> Dictionary:
	return Content.data().get("stories", {}).get(id, {})

static func st(s: GameState, id: String) -> Dictionary:
	if not s.guest_stories.has(id):
		s.guest_stories[id] = {"visit": 0, "again": false, "next_visit": 0, "scene": ""}
	return s.guest_stories[id]

static func finished(s: GameState, id: String) -> bool:
	var d := def(id)
	return not d.is_empty() and int(s.guest_stories.get(id, {}).get("visit", 0)) >= (d.get("visits", []) as Array).size()

static func active(s: GameState, id: String) -> bool:
	return not def(id).is_empty() and not finished(s, id)

## A fixed reservation (Harold on day 1) is an ordinary stay, even while his story is unfinished.
static func story_stay(s: GameState, id: String, day: int) -> bool:
	return active(s, id) and String(Content.data().get("reservations", {}).get(str(day), "")) != id

static func visit_index(s: GameState, id: String) -> int:
	return int(s.guest_stories.get(id, {}).get("visit", 0))

static func visit(s: GameState, id: String) -> Dictionary:
	var visits: Array = def(id).get("visits", [])
	var i := visit_index(s, id)
	return visits[i] if i >= 0 and i < visits.size() else {}

## True when the room required by a visit has the furniture it asks for.
static func room_ready(s: GameState, v: Dictionary) -> bool:
	var want: Dictionary = v.get("room", {})
	if want.is_empty():
		return true
	var rid := String(want.get("id", ""))
	if rid == "" or not s.rooms.has(rid) or s.rooms[rid].get("condition", "locked") == "locked":
		return false
	var furn: Dictionary = s.rooms[rid].get("furniture", {})
	for slot: String in want:
		if slot == "id":
			continue
		if String(furn.get(slot, "")) != String(want[slot]):
			return false
	return true

## True when the stay itself is in the required room and that room is set up.
static func stay_room_ok(s: GameState, stay: Dictionary, v: Dictionary) -> bool:
	var want: Dictionary = v.get("room", {})
	if want.is_empty():
		return true
	return String(stay.get("room", "")) == String(want.get("id", "")) and room_ready(s, v)

## The request ids a story visit asks for, given the room a stay has (or "" before choosing one).
static func requests_for(s: GameState, id: String, room_id: String = "") -> Array[String]:
	var v := visit(s, id)
	if v.is_empty():
		return []
	if v.has("room"):
		var ok := room_ready(s, v)
		if room_id != "":
			ok = ok and room_id == String((v.get("room", {}) as Dictionary).get("id", ""))
		if not ok:
			var alt: Array[String] = []
			for rid: Variant in v.get("not_ready_requests", v.get("requests", [])):
				if rid is String:
					alt.append(rid)
			return alt
	var out: Array[String] = []
	for rid: Variant in v.get("requests", []):
		if rid is String:
			out.append(rid)
	return out

## The greeting to show at the desk: a story visit's own line, or the guest's normal rotation.
static func greeting(s: GameState, id: String) -> String:
	var d := def(id)
	if not d.is_empty() and story_stay(s, id, s.day):
		var v := visit(s, id)
		var again := bool(s.guest_stories.get(id, {}).get("again", false))
		if again and v.has("greeting_again"):
			return String(v["greeting_again"])
		if not again and v.has("greeting"):
			return String(v["greeting"])
		if v.has("greeting_again") and v.has("greeting"):
			return String(v["greeting_again"] if again else v["greeting"])
	return ordinary_greeting(s, id)

static func ordinary_greeting(s: GameState, id: String) -> String:
	var g := Content.guest(id)
	var lines: Array = g.get("greetings", [])
	if lines.is_empty():
		return String(g.get("greeting", ""))
	var n := 0
	for sid: String in s.stays:
		if s.stays[sid].get("guest", "") == id:
			n += 1
	var idx := 0
	if n > 0 and lines.size() > 1:
		idx = 1 + (n - 1) % (lines.size() - 1)
	return String(lines[idx])

static func is_story_guest(id: String) -> bool:
	return not def(id).is_empty()

## A story guest who never got a room. No penalty; three days later.
static func on_missed(s: GameState, id: String) -> void:
	if not story_stay(s, id, s.day):
		return
	var state := st(s, id)
	state["again"] = true
	state["next_visit"] = s.day + 3

## Settle the story side of a checkout. Returns the goodbye scene owed, if any.
static func on_checkout(s: GameState, stay: Dictionary) -> Dictionary:
	var id := String(stay.get("guest", ""))
	var d := def(id)
	if d.is_empty() or not story_stay(s, id, int(stay.get("checkin_day", s.day))):
		return {"scene": "", "keepsake": ""}
	var state := st(s, id)
	var v := visit(s, id)
	stay["story"] = true      # ordinary rotation must not count this stay (Requests._visit_index)
	var key := String(v.get("key", ""))
	var key_done := false
	for e: Dictionary in stay.get("requests", []):
		if e.get("id", "") == key and e.get("state", "") == "done":
			key_done = true
			break
	var room_ok := stay_room_ok(s, stay, v)
	var success := key_done and room_ok
	var scene := ""
	if success:
		state["visit"] = int(state.get("visit", 0)) + 1
		state["again"] = false
		state["next_visit"] = s.day + int(v.get("gap", 7)) + 1
		scene = String(v.get("leave", ""))
	else:
		state["again"] = true
		state["next_visit"] = s.day + 8
		if room_ok:
			scene = String(v.get("again", ""))
		# A wrong or unprepared room gets the guest's ordinary farewell, not a story scene.
	state["scene"] = scene
	var keepsake := ""
	if success and finished(s, id):
		keepsake = _grant_keepsake(s, d)
	return {"scene": scene, "keepsake": keepsake}

static func _grant_keepsake(s: GameState, d: Dictionary) -> String:
	var k: Dictionary = d.get("keepsake", {})
	if k.is_empty():
		return ""
	var got := ""
	var f := String(k.get("furniture", ""))
	if f != "":
		if not s.owned_furniture.has(f):
			s.owned_furniture.append(f)
		got = f
	var item := String(k.get("item", ""))
	if item != "":
		if not s.lost_property.has(item):
			s.lost_property.append(item)
		got = item
	return got

## Scenes owed from checkouts, in story order. The hotel plays them before anything else.
static func owed_scenes(s: GameState) -> Array[String]:
	var out: Array[String] = []
	for id: String in Content.data().get("stories", {}):
		var sc := String(s.guest_stories.get(id, {}).get("scene", ""))
		if sc != "":
			out.append(sc)
	return out

static func clear_owed(s: GameState) -> void:
	for id: String in Content.data().get("stories", {}):
		if s.guest_stories.has(id):
			s.guest_stories[id]["scene"] = ""

## Theo's stall: open from the story's `from` to `to`; he sells and buys after 15:00.
static func afterwards(s: GameState, id: String) -> Dictionary:
	var d := def(id)
	return d.get("afterwards", {}) if not d.is_empty() and finished(s, id) else {}

static func afterwards_open(s: GameState, id: String) -> bool:
	var a := afterwards(s, id)
	if a.is_empty():
		return false
	if s.location.get("map", "") != String(a.get("map", "")):
		return false
	if Calendar.festival(s.day) == "long_night":
		return false
	var m := s.minute
	return m >= Clock._parse_time(String(a.get("from", "09:00"))) and m < Clock._parse_time(String(a.get("to", "18:00")))

static func afterwards_selling(s: GameState, id: String) -> bool:
	return afterwards_open(s, id) and s.minute >= 15 * 60

## Next talk line for an afterwards guest; cycles through the authored lines.
static func afterwards_talk(s: GameState, id: String) -> String:
	var a := afterwards(s, id)
	var lines: Array = a.get("talk", [])
	if lines.is_empty():
		return ""
	var key := "after_talk_" + id
	var n := int(s.flags.get(key, 0))
	s.flags[key] = n + 1
	return String(lines[n % lines.size()])
