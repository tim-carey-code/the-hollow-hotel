extends SceneTree
## Every prop of every map in every relevant state must reference an existing texture.
func _initialize() -> void:
	var bad := 0
	var g := GameState.new()
	g.new_game()
	g.arrival = {"guest": "harold_pike", "status": "waiting"}
	g.stays = {"s1": {"guest": "harold_pike", "room": "room_101", "status": "pending_checkout", "matched": true}}
	g.flags["photo_placed"] = true
	g.flags["stairwell_revealed"] = true
	g.rooms["room_101"]["condition"] = "occupied"
	g.rooms["room_101"]["stay_id"] = "s1"
	g.rooms["room_103"]["condition"] = "occupied"
	g.rooms["room_103"]["stay_id"] = "s1"
	for item_id: String in Content.data()["furniture"]:
		var slot: String = Content.data()["furniture"][item_id]["slot"]
		g.rooms["room_101"]["furniture"][slot] = item_id
		for m: String in Maps.TITLES:
			for p in Maps.props(m, g):
				var path := "res://assets/art/%s.png" % p["tex"]
				if not ResourceLoader.exists(path):
					bad += 1
					push_error("missing texture: " + path)
	for m: String in Maps.TITLES:
		if not ResourceLoader.exists("res://assets/art/%s.png" % Maps.bg_name(m)):
			bad += 1
	# 6c: the Harbour and the Shore at several hours and both tides, plus finds icons.
	var g6 := GameState.new()
	g6.new_game()
	g6.arrival["luggage"] = "quay"
	for day: int in [1, 2, 9, 48]:
		for minute: int in [480, 600, 790, 1000, 1300, 1400]:
			g6.day = day
			g6.minute = minute
			g6.phase = Clock.phase_at(minute)
			for m: String in ["harbour", "seafront"]:
				for p in Maps.props(m, g6):
					if p["tex"] == "" and p["solid"] and p["label"] == "":
						continue   # an invisible blocker (deep water at high tide)
					if not ResourceLoader.exists("res://assets/art/%s.png" % p["tex"]):
						bad += 1
						push_error("missing texture: %s (%s)" % [p["tex"], m])
					# A labelled prop must be reachable from its own standing spot (hotel.gd REACH = 30).
					var r: Rect2 = p["rect"]
					var st: Vector2 = p["stand"]
					if p["label"] != "" and st.distance_to(Vector2(clampf(st.x, r.position.x, r.end.x), clampf(st.y, r.position.y, r.end.y))) > 30.0:
						bad += 1
						push_error("unreachable prop: %s (%s)" % [p["id"], m])
				var bgn := Maps.bg_for(m, g6)
				if not ResourceLoader.exists("res://assets/art/%s.png" % bgn):
					bad += 1
					push_error("missing background: " + bgn)
	for m: String in Maps5.IDS:
		if not ResourceLoader.exists("res://assets/art/%s.png" % Maps.bg_name(m)):
			bad += 1
			push_error("missing background: " + Maps.bg_name(m))
	# Market Day and the morning town: the square's stalls, tables, patrons and villagers need textures too.
	var gm := GameState.new()
	gm.new_game()
	gm.minute = 600
	gm.phase = Clock.phase_at(gm.minute)
	for day: int in [5, 6]:
		gm.day = day
		for m: String in ["town", "cafe"]:
			for p in Maps.props(m, gm):
				if not ResourceLoader.exists("res://assets/art/%s.png" % p["tex"]):
					bad += 1
					push_error("missing morning texture: %s (%s on %s)" % [p["tex"], p["id"], m])
	for item: String in Content.data().get("finds", {}):
		var icon := String(Content.data()["finds"][item].get("icon", "find_" + item))
		if not ResourceLoader.exists("res://assets/art/%s.png" % icon):
			bad += 1
			push_error("missing find icon: " + icon)
	# Every character sheet and every named speaker's portrait must exist.
	for m: String in Maps.TITLES:
		for p in Maps.props(m, g):
			if p["kind"] == "actor" and not ResourceLoader.exists("res://assets/art/%s.png" % p["tex"]):
				bad += 1
	for tex: String in Content.data().get("spirits", []):
		if not ResourceLoader.exists("res://assets/art/%s.png" % tex):
			bad += 1
			push_error("missing spirit sheet: " + tex)
	for speaker: String in Content.data().get("portraits", {}):
		var id: String = Content.data()["portraits"][speaker]
		if not ResourceLoader.exists("res://assets/art/portrait_%s.png" % id):
			bad += 1
			push_error("missing portrait for %s: portrait_%s" % [speaker, id])
	print("texture check: %d missing" % bad)
	quit(1 if bad > 0 else 0)
