extends SceneTree
## Every authored spot in data/guests.json can be walked to and wins its prompt, in every wing state, tide and phase.
## Run: godot --headless --script tests/check_spots.gd   (exit 1 on failure)

const STEP := 2.0                      # flood-fill grid, px
const BODY := Vector2(7, 5)            # half of the player's collision box (hotel.gd)
const REACH := 30.0                    # hotel.gd REACH
## Spots that belong to a rule rather than one request: [map, feet, is a person]
const EXTRA := {"wanted beach find": ["seafront", Vector2(478, 220), false], "Theo at the stall": ["harbour", Vector2(262, 118), true]}
const TIMES := [[1, 480], [8, 480], [8, 1050], [8, 1300], [15, 1050], [22, 1300]]   # day, minute

var _cache := {}

func _init() -> void:
	var spots := EXTRA.duplicate()
	var requests: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/guests.json"))["requests"]
	for id: String in requests:
		var r: Dictionary = requests[id]
		if r.has("pos"):
			spots[id] = [r["map"], Vector2(r["pos"][0], r["pos"][1]), r["kind"] == "meet"]
	var bad := 0
	for id: String in spots:
		for wings: bool in [false, true]:
			for t: Array in TIMES:
				if not _usable(spots[id], _state(t[0], t[1], wings), "%s %s %s" % [spots[id][0], t, wings]):
					bad += 1
					push_error("%s can't be used at %s on day %d, %s, wings restored: %s" % [id, spots[id][0], t[0], Clock.format_time(t[1]), wings])
	print("spots: %d checked, %s" % [spots.size(), "all reachable" if bad == 0 else "%d problems" % bad])
	quit(1 if bad > 0 else 0)

func _state(day: int, minute: int, wings: bool) -> GameState:
	var g := GameState.new()
	g.new_game()
	g.day = day
	g.minute = minute
	if wings:
		for w: String in ["ballroom", "library", "kitchen", "courtyard", "west_wing"]:
			Wings.st(g, w)["state"] = "restored"
		for r: String in ["room_103", "room_105", "room_107", "room_111"]:
			g.rooms[r]["condition"] = "ready"
	return g

func _usable(spot: Array, g: GameState, key: String) -> bool:
	if not _cache.has(key):
		var props := Maps.props(spot[0], g)
		_cache[key] = [props, _walkable(spot[0], props)]
	var feet: Vector2 = spot[1]
	var tall := 26.0 if spot[2] else 16.0
	var rect := Rect2(feet - Vector2(8, tall), Vector2(16, tall))
	var stand := feet + Vector2(0, 8 if spot[2] else 2)
	for at: Vector2 in _cache[key][1]:
		if _gap(at, rect) <= REACH and not _beaten(at, at.distance_to(stand), _cache[key][0]):
			return true
	return false

func _beaten(at: Vector2, mine: float, props: Array) -> bool:
	for p: Dictionary in props:
		if p["label"] != "" and _gap(at, p["rect"]) <= REACH and at.distance_to(p["stand"]) <= mine:
			return true
	return false

func _gap(at: Vector2, r: Rect2) -> float:
	return at.distance_to(at.clamp(r.position, r.end))

func _walkable(map: String, props: Array) -> Array[Vector2]:
	var solids: Array = Maps.SOLIDS.duplicate()
	for p: Dictionary in props:
		if p["solid"]:
			solids.append(p["rect"])
	var start := Vector2i((Maps.spawn_from(map, "") / STEP).round())
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	var out: Array[Vector2] = []
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		out.append(Vector2(c) * STEP)
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var n := c + d
			if not seen.has(n) and not solids.any(func(r: Rect2) -> bool: return r.grow_individual(BODY.x, BODY.y, BODY.x, BODY.y).has_point(Vector2(n) * STEP)):
				seen[n] = true
				queue.append(n)
	return out
