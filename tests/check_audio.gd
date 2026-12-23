extends SceneTree
## Every sound the game asks for exists, is routed to a bus, and has a caption or a stated reason not to.

const BUSES := ["Music", "Ambience", "SFX", "UI"]
var bad := 0

func fail(why: String) -> void:
	bad += 1
	push_error("audio: " + why)

func has_file(name: String) -> void:
	if not ResourceLoader.exists("res://assets/audio/%s.ogg" % name):
		fail("missing file " + name)

func _initialize() -> void:
	await process_frame
	var a: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/audio.json"))
	var sounds: Dictionary = a["sounds"]
	for id: String in sounds:
		var d: Dictionary = sounds[id]
		if (d.get("files", []) as Array).is_empty():
			fail(id + " has no files")
		for f: String in d.get("files", []):
			has_file(f)
		if not d.get("bus", "") in BUSES:
			fail("%s has bus '%s'" % [id, d.get("bus", "")])
		if not Voices.PRIORITY.has(d.get("class", "")):
			fail("%s has class '%s'" % [id, d.get("class", "")])
		if String(d.get("caption", "")) == "" and String(d.get("nocaption", "")) == "":
			fail(id + " has neither a caption nor a reason")
		if d.get("class", "") in ["scare", "story"] and String(d.get("caption", "")) == "":
			fail(id + " tells the story, so it needs a caption")
		if d.get("class", "") == "scare" and not bool(d.get("startle", false)):
			fail(id + " is a scare that 'reduce sudden loud sounds' would miss")
	for m: String in a["music"]:
		var md: Dictionary = a["music"][m]
		if md.has("pending"):
			if String(md.get("pending", "")) == "":
				fail("music %s is pending without saying why" % m)
		else:
			has_file(md["file"])
	for need: String in ["hotel_day", "night_base", "night_unease", "memory", "waltz", "waltz_complete"]:
		if not a["music"].has(need):
			fail("section 3 music state missing: " + need)
	for b: String in a["ambience"]:
		has_file(a["ambience"][b]["file"])
	for map: String in a["maps"]:
		for bed: String in a["maps"][map]:
			if not a["ambience"].has(bed):
				fail("map %s uses unknown ambience %s" % [map, bed])
	for rule: String in a.get("weather", {}):
		for kind: String in a["weather"][rule]:
			for bed: String in a["weather"][rule][kind]:
				if not a["ambience"].has(bed):
					fail("weather %s/%s uses unknown ambience %s" % [rule, kind, bed])
	# Hauntings that announce themselves need a captioned sound.
	for id: String in Content.data()["hauntings"]:
		var h: Dictionary = Content.data()["hauntings"][id]
		if String(h.get("night_cue", "")) != "" and String(sounds.get(h.get("cue_sound", ""), {}).get("caption", "")) == "":
			fail("haunting %s has a night cue but no captioned cue_sound" % id)
	# Literal ids in the scripts, and nothing playing outside the catalogue.
	var quoted := RegEx.create_from_string("\"([a-z_0-9]+)\"")
	var used := {}
	for path in scripts("res://scripts"):
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.contains("Audio.sfx(") or line.contains("Audio.cue("):
				for m in quoted.search_all(line):
					used[m.get_string(1)] = true
			if line.contains("AudioStreamPlayer.new()") and not path.ends_with("autoload/audio.gd"):
				fail(path + " makes its own player")
			for m in RegEx.create_from_string("Audio\\.(?:sfx|cue)\\(\"([a-z_0-9]+)\"").search_all(line):
				if not sounds.has(m.get_string(1)):
					fail("%s plays unknown sound %s" % [path, m.get_string(1)])
			for m in RegEx.create_from_string("Audio\\.play_music\\(\"([a-z_0-9]+)\"").search_all(line):
				if not a["music"].has(m.get_string(1)):
					fail("%s plays unknown music %s" % [path, m.get_string(1)])
			for m in RegEx.create_from_string("Audio\\.stinger\\(\"([a-z_0-9]+)\"").search_all(line):
				if not a["music"].has(m.get_string(1)):
					fail("%s rings unknown music %s" % [path, m.get_string(1)])
			for m in quoted.search_all(line):
				if sounds.has(m.get_string(1)):
					used[m.get_string(1)] = true   # ids chosen by rules (_step_sound, _door_sound) are still real uses
	for h: Dictionary in Content.data()["hauntings"].values():
		used[h.get("cue_sound", "")] = true
	for d in DirAccess.get_files_at("res://data"):
		if not d.begins_with("dialogue_") or not d.ends_with(".json"):
			continue
		var nodes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/" + d))
		for id: String in nodes:
			var n: Dictionary = nodes[id]
			if n.has("sound"):
				var snd := String(n["sound"])
				if not sounds.has(snd):
					fail("%s/%s plays unknown sound %s" % [d, id, snd])
				used[snd] = true
			if n.has("stinger"):
				var stg := String(n["stinger"])
				if not a["music"].has(stg):
					fail("%s/%s rings unknown music %s" % [d, id, stg])
	for d in DirAccess.get_files_at("res://data"):
		if not d.begins_with("dialogue_") or not d.ends_with(".json"):
			continue
		var nodes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/" + d))
		for id: String in nodes:
			var n: Dictionary = nodes[id]
			if n.has("sound"):
				var snd := String(n["sound"])
				if not sounds.has(snd):
					fail("%s/%s plays unknown sound %s" % [d, id, snd])
				used[snd] = true
			if n.has("stinger"):
				var stg := String(n["stinger"])
				if not a["music"].has(stg):
					fail("%s/%s rings unknown music %s" % [d, id, stg])
	for id: String in sounds:
		if not used.has(id):
			fail(id + " is never played")
	# A finished effect releases its decoded sample back to the browser; the pool keeps a fixed
	# number of voices, not every sound ever played.
	var audio: Node = get_root().get_node_or_null("Audio")
	if audio == null or audio._pool.is_empty():
		fail("Audio autoload is not ready for the memory check")
	else:
		var test_id := String(sounds.keys()[0])
		var test_file := String(sounds[test_id]["files"][0])
		var stream: AudioStream = audio._load(test_file)
		if stream == null:
			fail("could not load " + test_file + " for the memory check")
		else:
			audio._uses[test_file] = 1
			audio._voices[0] = {"id": test_id, "class": sounds[test_id]["class"], "started": 0, "file": test_file}
			audio._pool[0].stream = stream
			audio._release_voice(0)
			if audio._cache.has(test_file) or audio._pool[0].stream != null or audio._uses.has(test_file):
				fail("a finished effect kept its decoded sample")
	print("audio check: %d sounds, %d problems" % [sounds.size(), bad])
	quit(1 if bad > 0 else 0)

func scripts(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(scripts(dir.path_join(d)))
	return out
