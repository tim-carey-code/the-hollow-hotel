extends SceneTree
## Interior doors and prompts must share a walkable component, including when furniture is solid.

const STEP := 2
const BODY := Vector2(7, 5)
const REACH := 30.0
const INTERIORS := ["lobby", "owner", "room_101", "room_103", "room_105", "room_107", "room_109", "room_111", "memory_103", "corridor", "hall", "ballroom", "library", "kitchen", "west", "undercroft", "cafe", "antique", "repair"]
const SOURCES := ["", "lobby", "owner", "room_101", "room_103", "room_105", "room_107", "room_109", "room_111", "corridor", "hall", "ballroom", "library", "kitchen", "courtyard", "west", "undercroft", "town"]

func _initialize() -> void:
	var bad := 0
	for restored: bool in [false, true]:
		var state := GameState.new()
		state.new_game()
		state.minute = 1260 if restored else 600
		state.phase = Clock.phase_at(state.minute)
		if restored:
			state.flags["stairwell_revealed"] = true
			for wing: String in ["ballroom", "library", "kitchen", "courtyard", "west_wing"]:
				Wings.st(state, wing)["state"] = "restored"
			for room: String in state.rooms:
				state.rooms[room]["condition"] = "ready"
		for map: String in INTERIORS:
			bad += _check(map, state)
	# Market Day: the square's stalls and vendors must leave every door and prompt reachable.
	var market := GameState.new()
	market.new_game()
	market.day = 5
	market.minute = 600
	bad += _check("town", market, ["cafe", "antique", "repair", "harbour", "seafront"])
	market.day = 6   # an ordinary morning: tables, patrons and Mira without the market
	bad += _check("town", market, ["cafe", "antique", "repair", "harbour", "seafront"])
	# Morning exterior: the villagers at the harbour and on the shore (07:00-13:00) must be reachable
	# with every other prompt and both entrance threads.
	var morning := GameState.new()
	morning.new_game()
	morning.minute = 480
	bad += _check("harbour", morning, ["town", "seafront"])
	bad += _check("seafront", morning, ["harbour", "lighthouse"])
	# Hettie tidying a room in the morning (07:00-10:00) must be reachable with the room's prompts.
	var tidy := GameState.new()
	tidy.new_game()
	tidy.rooms["room_103"]["condition"] = "dirty"
	tidy.rooms["room_105"]["condition"] = "dirty"
	Staff.st(tidy, "housekeeper")["hired"] = true
	tidy.day = 2
	tidy._start_day()
	tidy.minute = 480
	bad += _check("room_103", tidy)
	bad += _check("room_105", tidy)
	print("interior reachability: %s" % ("OK" if bad == 0 else "%d problems" % bad))
	quit(int(bad > 0))

func _check(map: String, state: GameState, extra_sources: Array = []) -> int:
	var props := Maps.props(map, state)
	props.append_array(Requests.props(state, map))
	var solids := Maps.SOLIDS.duplicate()
	for p: Dictionary in props:
		if p["solid"]:
			solids.append(p["rect"])
	var blocked := {}
	for r: Rect2 in solids:
		var b := r.grow_individual(BODY.x, BODY.y, BODY.x, BODY.y)
		for y: int in range(maxi(0, ceili(b.position.y / STEP)), mini(181, ceili(b.end.y / STEP))):
			for x: int in range(maxi(0, ceili(b.position.x / STEP)), mini(321, ceili(b.end.x / STEP))):
				blocked[Vector2i(x, y)] = true
	var start := _cell(Maps.spawn_from(map, ""))
	if blocked.has(start):
		push_error("%s: default spawn blocked" % map)
		return 1
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next := at + dir
			if next.x >= 0 and next.x <= 320 and next.y >= 0 and next.y <= 180 and not blocked.has(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	var bad := 0
	for source: String in SOURCES + extra_sources:
		if not seen.has(_cell(Maps.spawn_from(map, source))):
			push_error("%s: entrance from %s disconnected" % [map, source])
			bad += 1
	var targets: Array[Dictionary] = props.filter(func(p: Dictionary) -> bool: return p["label"] != "" and p["kind"] != "decor")
	for p: Dictionary in targets:
		if not _wins_somewhere(p, targets, seen):
			push_error("%s: prompt for %s unreachable" % [map, p["id"]])
			bad += 1
	return bad

func _cell(pos: Vector2) -> Vector2i:
	return Vector2i((pos / STEP).round())

func _gap(pos: Vector2, rect: Rect2) -> float:
	return pos.distance_to(pos.clamp(rect.position, rect.end))

func _wins_somewhere(target: Dictionary, targets: Array[Dictionary], seen: Dictionary) -> bool:
	var rect: Rect2 = target["rect"]
	var bounds := rect.grow(REACH)
	for y: int in range(floori(bounds.position.y / STEP), ceili(bounds.end.y / STEP) + 1):
		for x: int in range(floori(bounds.position.x / STEP), ceili(bounds.end.x / STEP) + 1):
			var c := Vector2i(x, y)
			if not seen.has(c):
				continue
			var pos := Vector2(c) * STEP
			if _gap(pos, rect) > REACH:
				continue
			var best := INF
			var winner: Dictionary = {}
			for p: Dictionary in targets:
				var d := pos.distance_to(p["stand"])
				if d < best and _gap(pos, p["rect"]) <= REACH:
					best = d
					winner = p
			if is_same(winner, target):
				return true
	return false
