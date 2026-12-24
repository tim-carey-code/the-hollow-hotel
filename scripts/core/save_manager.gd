class_name SaveManager
## Versioned JSON saves: atomic write, previous-save fallback, portable import/export.

const DIR := "user://saves"
const CURRENT := "user://saves/slot1.json"
const PREV := "user://saves/slot1.prev.json"
const TMP := "user://saves/slot1.tmp"

static func _ensure_dir() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)

static func migrate(d: Dictionary) -> Dictionary:
	## Upgrade step by step to Balance.SAVE_VERSION. Never drop player progress.
	d = d.duplicate(true)
	var v := int(d.get("version", 1))
	if v < 2:
		# v1 -> v2 (Phase 4): Room 105, Vivienne's relationship, Porter haunting state.
		var rooms: Dictionary = d.get("rooms", {})
		if not rooms.has("room_105"):
			rooms["room_105"] = {"condition": "locked", "stay_id": "", "furniture": {"bed": "plain_bed", "lamp": "oil_lamp", "wall": "blank_wall"}}
		d["rooms"] = rooms
		var rel: Dictionary = d.get("relationships", {})
		if not rel.has("vivienne"):
			rel["vivienne"] = Romance.default_state(maxi(Balance.FIRST_VISIT_DAY, int(d.get("day", 1)) + 1))
		d["relationships"] = rel
		d["porter_stage"] = d.get("porter_stage", "none")
		d["porter_choice"] = d.get("porter_choice", "")
		d["porter_tonight"] = d.get("porter_tonight", false)
		v = 2
	if v < 3:
		# v2 -> v3 (Phase 5): generic hauntings, relationship steps, wings, partner, staff.
		var h: Dictionary = d.get("hauntings", {})
		if not h.has("porter"):
			h["porter"] = {"stage": d.get("porter_stage", "none"), "choice": d.get("porter_choice", ""), "tonight": d.get("porter_tonight", false)}
		d["hauntings"] = h
		for k: String in ["porter_stage", "porter_choice", "porter_tonight"]:
			d.erase(k)
		var rel2: Dictionary = d.get("relationships", {})
		var flags2: Dictionary = d.get("flags", {})
		if rel2.has("vivienne"):
			var vr: Dictionary = rel2["vivienne"]
			var steps: Array = vr.get("steps", [])
			for step: String in ["sketch", "panel"]:
				if flags2.get("vq_" + step, false) and not steps.has(step):
					steps.append(step)
			vr["steps"] = steps
			vr["introduced"] = true
			for k: String in ["dates", "commit", "commit_kind", "commit_day", "ceremony_day", "presence", "future_day"]:
				if not vr.has(k):
					vr[k] = Rel.default_state("vivienne")[k]
		d["relationships"] = rel2
		var rooms3: Dictionary = d.get("rooms", {})
		for extra: String in ["room_107", "room_109", "room_111"]:
			if not rooms3.has(extra):
				rooms3[extra] = {"condition": "locked", "stay_id": "", "furniture": {"bed": "plain_bed", "lamp": "oil_lamp", "wall": "blank_wall"}}
		d["rooms"] = rooms3
		d["arrival2"] = d.get("arrival2", {"guest": "", "status": "none"})
		d["partner"] = d.get("partner", "")
		d["wings"] = d.get("wings", {})
		d["staff"] = d.get("staff", {})
		d["festivals_seen"] = d.get("festivals_seen", [])
		d["endgame"] = d.get("endgame", {"stage": "none", "legacy": ""})
		d["stars_best"] = d.get("stars_best", 1)
		v = 3
	if v < 4:
		# v3 -> v4: inherit the old display time; don't replay events as part of loading.
		var old_phase := clampi(int(d.get("phase", 0)), 0, Balance.NIGHT)
		var minute: int = [480, 720, 1020, 1260][old_phase]
		d["minute"] = minute
		d["fired_today"] = Clock.events_through(int(d.get("day", 1)), minute)
		d.erase("phase")
		var settings: Dictionary = d.get("settings", {})
		settings["clock_speed"] = "normal"
		d["settings"] = settings
		v = 4
	if v < 5:
		# v4 -> v5 (6c): satchel, shore record, luggage per arrival. Migrated guests carried their own bags.
		d["satchel"] = d.get("satchel", {})
		var shore: Dictionary = {"day": 0, "taken": [], "bottles_read": []}
		shore.merge(d.get("shore", {}), true)
		d["shore"] = shore
		for k: String in ["arrival", "arrival2"]:
			var a: Dictionary = d.get(k, {"guest": "", "status": "none"})
			a["luggage"] = a.get("luggage", "")
			d[k] = a
		# The 13:00 boat is a new timed event; a save already past it must not replay it.
		var fired: Array = d.get("fired_today", [])
		if int(d.get("minute", 0)) >= Balance.BOAT_TIME and Ferry.boat_runs(int(d.get("day", 1))) and not fired.has("boat"):
			fired.append("boat")
		d["fired_today"] = fired
		v = 5
	if v < 6:
		# v5 -> v6 (6d): requests on each stay, story records, arrival log, lost property.
		var stays6: Dictionary = d.get("stays", {})
		for sid: String in stays6:
			var st: Dictionary = stays6[sid]
			var preq: Variant = st.get("requests", [])
			if preq is Array and not (preq as Array).is_empty():
				continue
			var reqs: Array = []
			var rid := _request_id_for(st.get("guest", ""), st.get("request_item", ""))
			if rid != "":
				var state := "missed"
				if bool(st.get("request_done", false)):
					state = "done"
				elif st.get("status", "") in ["active", "pending_checkout"]:
					state = "open"
				reqs.append({"id": rid, "state": state})
			st["requests"] = reqs
			st.erase("request_item")
			st.erase("request_done")
		d["stays"] = stays6
		var stories: Dictionary = d.get("guest_stories", {})
		d["guest_stories"] = stories
		d["lost_property"] = d.get("lost_property", [])
		var log: Dictionary = d.get("guest_log", {})
		for sid: String in stays6:
			var st2: Dictionary = stays6[sid]
			var gid: String = st2.get("guest", "")
			if gid == "":
				continue
			var cd := int(st2.get("checkin_day", 0))
			if not log.has(gid) or cd > int(log[gid]):
				log[gid] = cd
		d["guest_log"] = log
		var fired6: Array = d.get("fired_today", [])
		var minute6 := int(d.get("minute", 0))
		if minute6 >= Balance.REQUESTS_AFTERNOON and not fired6.has("asks_afternoon"):
			fired6.append("asks_afternoon")
		if minute6 >= Balance.REQUESTS_EVENING and not fired6.has("asks_evening"):
			fired6.append("asks_evening")
		d["fired_today"] = fired6
		v = 6
	d["version"] = v
	return d

## The request a v5 stay carried: its guest's first request matching the old item.
static func _request_id_for(guest: String, item: String) -> String:
	var first := Requests.first_id_for_guest(guest)
	if first != "" and Requests.def(first).get("item", "") == item:
		return first
	for rid: String in Requests.all_defs():
		var d: Dictionary = Requests.all_defs()[rid]
		if d.get("guest", "") == guest and d.get("kind", "") == "fetch" and d.get("item", "") == item:
			return rid
	return ""

static func write(state: Dictionary) -> bool:
	_ensure_dir()
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	if f == null:
		return false
	var stored := f.store_string(JSON.stringify(state))
	f.close()
	if not stored:
		return false
	if not _read_file(CURRENT).is_empty():
		if DirAccess.copy_absolute(CURRENT, PREV) != OK:
			return false
	return DirAccess.rename_absolute(TMP, CURRENT) == OK

static func parse(text: String) -> Dictionary:
	var j := JSON.new()
	if j.parse(text) != OK:
		return {}
	var parsed: Variant = j.data
	if GameState.validate(parsed) != "":
		return {}
	var upgraded := migrate(parsed)
	return upgraded if GameState.validate(upgraded) == "" else {}

static func _read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	return parse(FileAccess.get_file_as_string(path))

static func read() -> Dictionary:
	## Current save, falling back to the previous one when it is missing or corrupt.
	var d := _read_file(CURRENT)
	if d.is_empty():
		d = _read_file(PREV)
	return d

static func has_save() -> bool:
	return not read().is_empty()

static func delete_all() -> void:
	for p: String in [CURRENT, PREV, TMP]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
