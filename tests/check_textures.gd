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
