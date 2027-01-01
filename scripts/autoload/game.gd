extends Node
## Autoload "Game": owns the GameState, saving, input actions and the E2E debug feed.

var state := GameState.new()
var ui_open := 0
var save_count := 0          # successful save writes (E2E can assert a flow did not save)
var start_mode := "new"      # new | continue
var run_cloud_uid := ""     # Set at scene entry; a session change never turns it into a guest run.
var debug_world: Dictionary = {}
var e2e := false
var window_focused := true
var page_visible := true
var clock_focus_revision := 0
var _timer := 0.0

signal toast(text: String)
signal request_paid(guest: String, amount: int)
signal e2e_say(speaker: String, text: String)   # E2E only: 'say:Speaker|text' opens a dialogue
signal e2e_spawn(tex: String, x: float, y: float)   # E2E only: 'spawn:char_x,x,y' puts a character in the room

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	e2e = Platform.e2e_enabled()
	Platform.watch_visibility(_on_visibility_changed)
	_ensure_actions()
	state.message.connect(func(t: String) -> void: toast.emit(t))
	state.request_paid.connect(func(g: String, a: int) -> void: request_paid.emit(g, a))
	state.new_game()
	if not Prefs.load_file():
		# First run since settings moved out of the save: keep what an existing save already chose.
		var old: Dictionary = SaveManager.read().get("settings", {})
		if not old.is_empty():
			Prefs.seed_from_save(old)
			Prefs.save_file()

func _exit_tree() -> void:
	Platform.stop_watching_visibility()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		window_focused = what == NOTIFICATION_APPLICATION_FOCUS_IN
		clock_focus_revision += 1
		if window_focused and is_node_ready():
			CloudSaves.refresh_status()

func _on_visibility_changed(visible: bool) -> void:
	page_visible = visible
	if is_node_ready():   # the first call comes before Audio exists; Audio reads page_visible itself
		Audio.set_hidden(not visible)
		if visible:
			CloudSaves.refresh_status()
	clock_focus_revision += 1

func _input(event: InputEvent) -> void:
	# Prompt glyphs follow the last device used (Steam Deck: pad vs keyboard labels).
	Glyphs.note_device(event)

func _ensure_actions() -> void:
	# "ledger" and "requests" are defined in project.godot [input] so they ship with
	# gamepad bindings too (the Steam Deck build). Only the E2E-only action is
	# registered here; --script test runs never load autoloads.
	if e2e and not InputMap.has_action("advance"):
		InputMap.add_action("advance")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_TAB
		InputMap.action_add_event("advance", ev)

func busy() -> bool:
	return ui_open > 0

func new_game() -> void:
	run_cloud_uid = CloudSaves.model.run_uid if start_mode == "cloud_new" else ""
	state.new_game()

func load_game() -> bool:
	run_cloud_uid = ""
	if start_mode == "cloud_continue":
		run_cloud_uid = CloudSaves.model.run_uid
		var cloud_prepared := CloudSaves.take_prepared_load()
		return not cloud_prepared.is_empty() and state.from_dict(cloud_prepared)
	var d := SaveManager.read()
	if d.is_empty():
		return false
	return state.from_dict(d)

var importing_save := false
var _e2e_block_saves := false   # E2E-only: exercise save-failure feedback without touching real storage

func validate_import(text: String) -> Dictionary:
	## Parse, migrate and validate without touching either guest or cloud saves.
	return SaveManager.parse(text)

func import_text(text: String) -> bool:
	## Guest/device import only. Signed-in cloud imports use CloudSaves.import_into_cloud.
	var d := SaveManager.parse(text)
	if d.is_empty():
		return false
	var imported := GameState.new()
	if not imported.from_dict(d) or _e2e_block_saves or not SaveManager.write(imported.to_dict()):
		return false
	importing_save = true
	var loaded := state.from_dict(d)
	importing_save = false
	if loaded:
		save_count += 1
	return loaded

func save(manual: bool = false) -> bool:
	if _e2e_block_saves:
		return false
	if run_cloud_uid != "":
		if not CloudSaves.active_for_current_user() or CloudSaves.model.uid != run_cloud_uid:
			return false
		var payload := JSON.stringify(state.to_dict())
		return CloudSaves.checkpoint_for_game(payload, manual)
	if SaveManager.write(state.to_dict()):
		save_count += 1
		return true
	return false

func _process(delta: float) -> void:
	if not e2e:
		return
	# E2E-only command channel (needs ?e2e=1 in the URL): lets tests start from a prepared save.
	var cmd := str(JavaScriptBridge.eval("(()=>{const c=window.__hh_cmd;window.__hh_cmd=null;return c||''})()", true))
	if cmd.begins_with("load:") and import_text(cmd.substr(5)):
		start_mode = "continue"
		get_tree().change_scene_to_file("res://scenes/Hotel.tscn")
	elif cmd.begins_with("say:"):
		var parts := cmd.substr(4).split("|", true, 1)
		e2e_say.emit(parts[0], parts[1] if parts.size() > 1 else "")
	elif cmd.begins_with("flashes:"):   # E2E only: 'flashes:1' turns "Reduce flashes" on
		Prefs.data["reduce_flashes"] = cmd.substr(8) == "1"
	elif cmd.begins_with("sfx:"):   # E2E only: 'sfx:a,b' plays catalogue sounds in one frame
		for id in cmd.substr(4).split(","):
			Audio.sfx(id)
	elif cmd.begins_with("spawn:"):
		var a := cmd.substr(6).split(",")
		if a.size() == 3:
			e2e_spawn.emit(a[0], float(a[1]), float(a[2]))
	elif cmd.begins_with("block_saves:"):
		_e2e_block_saves = cmd.substr(12) == "1"
	_timer += delta
	if _timer < 0.1:
		return
	_timer = 0.0
	var d := state.to_dict()
	d["phase"] = state.phase  # Derived in v4; keep it in the test feed, not the save file.
	d["fps"] = Engine.get_frames_per_second()
	d["ui_open"] = ui_open
	d["objective"] = state.objective()
	d["caption"] = str(debug_world.get("caption", ""))
	d["tide"] = Shore.state(state.day, state.minute)   # derived (6c); never saved
	d["boat_in"] = Ferry.boat_in(state)
	d["requests"] = Requests.board_rows(state)
	d["board_open"] = bool(debug_world.get("board_open", false))
	d["text_size"] = UiTheme.font_size(11)
	d["lost_property"] = state.lost_property.duplicate()
	d["save_count"] = save_count
	d["saves_blocked"] = _e2e_block_saves
	d["cloud"] = CloudSaves.debug_state() if CloudSaves.enabled else {"enabled": false}
	debug_world["prefs"] = Prefs.data
	debug_world["music"] = Audio.music_name()
	debug_world["unease"] = Audio.unease_active()
	debug_world["beds"] = Audio.bed_targets()
	d["world"] = debug_world
	Platform.publish_debug(d)
