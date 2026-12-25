extends SceneTree
## Native (non-headless) check: real display, real GPU renderer and real audio driver.
## Run through tests/run_native.sh, or automatically from tests/run_all.sh when a display and audio server exist.
## Exit code 1 on any failure. Screenshots are written to build/native/ for inspection.

const STING_DB := -6.6          # true peak of assets/audio/sting.ogg, as in tests/e2e/audio.mjs
const WORST_STACK := ["mirror_sting", "lamp_out", "ferry_horn", "harbour_bell", "reception_bell", "door_opens_itself", "door", "coin"]
const MONITOR_RATE := 48000     # the null sink's format in tests/run_native.sh (float32le, 2 ch)

var passed := 0
var failed := 0
var game: Node
var audio_node: Node
var shot_dir := ""
var catalog: Dictionary = {}
var _cap: AudioEffectCapture
var _sink := ""                 # PulseAudio/PipeWire null sink named by HH_NATIVE_SINK, if any
var _device := false            # measure at the device monitor rather than the Master bus tap

func _initialize() -> void:
	game = root.get_node("Game")
	audio_node = root.get_node("Audio")
	shot_dir = ProjectSettings.globalize_path("res://build/native")
	DirAccess.make_dir_recursive_absolute(shot_dir)
	catalog = JSON.parse_string(FileAccess.get_file_as_string("res://data/audio.json"))
	await process_frame
	await _check_environment()
	await _check_title()
	var started := await _check_new_game()
	if started:
		await _check_maps()
		await _check_fps_and_walk()
		await _check_gamepad()
	await _check_audio()
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("  ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)

func _until(cond: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await process_frame
	return cond.call()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _tap(code: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await process_frame
		await process_frame

func _shot(name: String) -> Image:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(shot_dir.path_join(name + ".png"))
	return img

func _picture_stats(img: Image) -> Dictionary:
	var colours := {}
	var total := 0.0
	var n := 0
	var step := maxi(4, img.get_width() / 160)
	for y in range(0, img.get_height(), step):
		for x in range(0, img.get_width(), step):
			var c := img.get_pixel(x, y)
			colours[c.to_rgba32()] = true
			total += 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
			n += 1
	return {"colours": colours.size(), "mean": total / maxf(1.0, float(n))}

# ---------- environment ----------

func _check_environment() -> void:
	print("-- environment")
	var display := DisplayServer.get_name()
	var driver := RenderingServer.get_current_rendering_driver_name()
	var adapter := RenderingServer.get_video_adapter_name()
	var audio_driver := AudioServer.get_driver_name()
	print("  display=%s renderer=%s adapter=%s audio=%s (%.0f Hz, %.0f ms latency)" % [
		display, driver, adapter, audio_driver, AudioServer.get_mix_rate(), AudioServer.get_output_latency() * 1000.0])
	check(display != "headless", "real display server (%s)" % display)
	check(driver == "opengl3", "GL Compatibility renderer active (%s)" % driver)
	check(adapter != "", "GPU adapter reported (%s)" % adapter)
	check(audio_driver != "Dummy", "real audio driver (%s)" % audio_driver)

# ---------- title and new game ----------

func _check_title() -> void:
	print("-- title screen")
	change_scene_to_file("res://scenes/Title.tscn")
	await _frames(3)
	await create_timer(0.3).timeout
	var img := await _shot("title")
	var s := _picture_stats(img)
	check(img.get_width() >= 640 and img.get_height() >= 360, "title renders at %dx%d" % [img.get_width(), img.get_height()])
	check(int(s["colours"]) >= 16, "title has drawn pixels (%d sampled colours)" % s["colours"])
	check(float(s["mean"]) > 0.03, "title is not blank (mean luminance %.2f)" % s["mean"])
	var f: Control = root.gui_get_focus_owner()
	check(f is Button, "title has a focused button (%s)" % (f.get("text") if f else "none"))

func _check_new_game() -> bool:
	print("-- new game via keyboard")
	await _tap(KEY_ENTER)
	var entered := await _until(func() -> bool: return current_scene != null and current_scene.name == "Hotel", 4.0)
	check(entered, "Enter on the title starts the Hotel scene")
	if not entered:
		return false
	var presses := 0
	for i in 20:
		if not bool(game.call("busy")) and not bool(current_scene.get("flow")):
			break
		await _tap(KEY_E)
		presses += 1
		await create_timer(0.12).timeout
	var free := not bool(game.call("busy")) and not bool(current_scene.get("flow"))
	check(free, "intro dialogue dismissed after %d interact presses" % presses)
	if not free:
		return false
	await create_timer(0.3).timeout
	await _frames(2)
	var map := str(game.get("debug_world").get("map", ""))
	check(map == "lobby", "new game begins in the lobby (%s)" % map)
	var img := await _shot("hotel_lobby")
	var s := _picture_stats(img)
	check(int(s["colours"]) >= 100, "lobby renders the full scene (%d sampled colours, mean luminance %.2f)" % [s["colours"], s["mean"]])
	return true

# ---------- every map ----------

func _check_maps() -> void:
	print("-- every map renders")
	var ids: Array[String] = []
	for id: String in Maps.TITLES:
		ids.append(id)
	for id: String in Maps5.IDS:
		ids.append(id)
	var bad: Array[String] = []
	var fewest := 100000
	for id: String in ids:
		current_scene.call("_go", id)
		# _build_map fades in from full black over 0.25 s; wait for it before clearing
		# dialogs and capturing, or maps without intro text are sampled mid-fade.
		var faded := await _until(func() -> bool:
			var f: ColorRect = current_scene.get("fade") as ColorRect
			return f == null or f.color.a <= 0.001, 1.0)
		if not faded:
			bad.append("%s (fade did not settle)" % id)
			continue
		await _frames(2)
		# A first-visit scene can open on entering a map: clear it so the map itself is captured.
		for i in 16:
			if not bool(game.call("busy")):
				break
			await _tap(KEY_E)
			await create_timer(0.08).timeout
		await _frames(3)
		var img := await _shot("map_" + id)
		var s := _picture_stats(img)
		fewest = mini(fewest, int(s["colours"]))
		if int(s["colours"]) < 20 or float(s["mean"]) < 0.02:
			bad.append("%s (%d colours, mean %.2f)" % [id, s["colours"], s["mean"]])
	var ok := bad.is_empty()
	check(ok, "%d/%d maps render distinct pixels (fewest %d sampled colours)%s" % [
		ids.size() - bad.size(), ids.size(), fewest, "" if ok else ": " + ", ".join(bad)])

# ---------- frame rate and input movement ----------

func _check_fps_and_walk() -> void:
	print("-- real-GPU frame rate and walking")
	current_scene.call("_go", "lobby")
	await _frames(3)
	await create_timer(0.3).timeout
	for i in 12:
		if not bool(game.call("busy")):
			break
		await _tap(KEY_E)
		await create_timer(0.08).timeout
	await create_timer(0.2).timeout
	var start: Array = game.get("debug_world").get("player", [0.0, 0.0])
	var p0 := Vector2(float(start[0]), float(start[1]))
	Input.action_press("move_right")
	var t0 := Time.get_ticks_usec()
	var frames := 0
	var p_mid := p0
	var sampled := false
	while Time.get_ticks_usec() - t0 < 2_000_000:
		await process_frame
		frames += 1
		if not sampled and Time.get_ticks_usec() - t0 >= 500_000:
			sampled = true
			var mid: Array = game.get("debug_world").get("player", [0.0, 0.0])
			p_mid = Vector2(float(mid[0]), float(mid[1]))
	Input.action_release("move_right")
	var elapsed := float(Time.get_ticks_usec() - t0) / 1_000_000.0
	var fps := float(frames) / elapsed
	check(p_mid.distance_to(p0) >= 4.0, "holding move_right moves the player %.1f px" % p_mid.distance_to(p0))
	check(fps >= 20.0, "real GPU renders %.1f fps (%.2f ms/frame, %d frames in %.2f s)" % [fps, 1000.0 / fps, frames, elapsed])
	await create_timer(0.3).timeout

# ---------- gamepad (Steam Deck bindings) ----------

func _pad_motion(axis: int, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	Input.parse_input_event(ev)

func _pad_button(index: int) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.button_index = index
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await process_frame
		await process_frame

func _check_gamepad() -> void:
	print("-- gamepad (Steam Deck bindings)")
	var hud: CanvasLayer = current_scene.get("hud")
	# Left stick through the real input path: InputEventJoypadMotion -> InputMap -> get_vector.
	var start: Array = game.get("debug_world").get("player", [0.0, 0.0])
	var p0 := Vector2(float(start[0]), float(start[1]))
	_pad_motion(0, 1.0)
	var t0 := Time.get_ticks_usec()
	var p_mid := p0
	var sampled := false
	while Time.get_ticks_usec() - t0 < 800_000:
		await process_frame
		if not sampled and Time.get_ticks_usec() - t0 >= 400_000:
			sampled = true
			var mid: Array = game.get("debug_world").get("player", [0.0, 0.0])
			p_mid = Vector2(float(mid[0]), float(mid[1]))
	_pad_motion(0, 0.0)
	check(p_mid.distance_to(p0) >= 4.0, "left stick right moves the player %.1f px" % p_mid.distance_to(p0))
	# Pad input flips the prompt glyphs and relabels the HUD without a restart.
	check(Glyphs.using_pad(), "a pad event switches prompt glyphs to gamepad")
	var relabeled := await _until(func() -> bool: return str(hud.call("requests_label")).ends_with("(L1)"), 2.0)
	check(relabeled, "requests label shows the pad binding (%s)" % str(hud.call("requests_label")))
	# L1 opens the request board, B closes it — a full pad-only loop through _unhandled_input.
	_pad_button(9)   # JOY_BUTTON_LEFT_SHOULDER -> requests
	await _frames(3)
	check(bool(game.get("debug_world").get("board_open", false)), "L1 opens the request board")
	_pad_button(1)   # JOY_BUTTON_B -> cancel
	await _frames(3)
	check(not bool(game.get("debug_world").get("board_open", true)), "B closes the request board")
	# A key event returns the labels to keyboard.
	await _tap(KEY_F1)
	var back := await _until(func() -> bool: return str(hud.call("requests_label")).ends_with("(R)"), 2.0)
	check(back, "a key event returns labels to keyboard (%s)" % str(hud.call("requests_label")))

# ---------- audio ----------

func _device_capture() -> bool:
	## True when run_native.sh routed audio to a null sink and parec can record its monitor.
	## That measures what reaches the audio device, after Master mute and bus volumes.
	_sink = OS.get_environment("HH_NATIVE_SINK")
	if _sink == "":
		return false
	var out: Array = []
	return OS.execute("bash", ["-c", "command -v parec"], out) == 0

func _shell_quote(s: String) -> String:
	return "'" + s.replace("'", "'\\''") + "'"

func _device_peak(secs: float, actions: Callable) -> Dictionary:
	var path := shot_dir.path_join("_capture.raw")
	DirAccess.remove_absolute(path)
	var cmd := "exec parec --device=%s --raw --format=float32le --rate=%d --channels=2 --latency-msec=20 --process-time-msec=20 > %s" % [
		_shell_quote(_sink + ".monitor"), MONITOR_RATE, _shell_quote(path)]
	var pid := OS.create_process("bash", ["-c", cmd])
	if pid <= 0:
		# Never call OS.kill with a failed pid (-1 would signal every process we can reach).
		push_error("could not start the parec audio capture")
		return {"peak": 0.0, "db": -INF, "error": "could not start parec capture process"}
	await create_timer(0.35).timeout   # let the monitor stream start before the sound
	actions.call()
	await create_timer(secs).timeout
	OS.kill(pid)
	await create_timer(0.15).timeout
	if not FileAccess.file_exists(path):
		push_error("audio capture file was not created: %s" % path)
		return {"peak": 0.0, "db": -INF, "error": "capture file was not created"}
	var data := FileAccess.get_file_as_bytes(path)
	DirAccess.remove_absolute(path)
	if data.is_empty():
		push_error("audio capture file is empty")
		return {"peak": 0.0, "db": -INF, "error": "capture file is empty"}
	var peak := 0.0
	var i := 0
	while i + 4 <= data.size():
		peak = maxf(peak, absf(data.decode_float(i)))
		i += 4
	return {"peak": peak, "db": (20.0 * log(peak) / log(10.0)) if peak > 0.0 else -INF}

func _peak_ok(peak: Dictionary, what: String) -> bool:
	if peak.has("error"):
		check(false, "%s failed: %s" % [what, peak["error"]])
		return false
	return true

func _bus_peak(secs: float, actions: Callable) -> Dictionary:
	## Fallback when there is no monitor to record: an AudioEffectCapture on Master.
	## Note it taps before Master volume and mute, so it cannot verify silence.
	await create_timer(0.1).timeout
	_cap.clear_buffer()
	actions.call()
	var t0 := Time.get_ticks_usec()
	var peak := 0.0
	while Time.get_ticks_usec() - t0 < int(secs * 1e6):
		await process_frame
		var buf := _cap.get_buffer(_cap.get_frames_available())
		for v in buf:
			peak = maxf(peak, maxf(absf(v.x), absf(v.y)))
	return {"peak": peak, "db": (20.0 * log(peak) / log(10.0)) if peak > 0.0 else -INF}

func _peak(secs: float, actions: Callable) -> Dictionary:
	if _device:
		return await _device_peak(secs, actions)
	return await _bus_peak(secs, actions)

func _check_audio() -> void:
	print("-- real audio output")
	var master := AudioServer.get_bus_index("Master")
	_device = _device_capture()
	if _device:
		print("  measuring at: device monitor (%s.monitor, %d Hz float32le)" % [_sink, MONITOR_RATE])
	else:
		print("  measuring at: Master bus AudioEffectCapture (pre-mute fallback; no HH_NATIVE_SINK)")
		_cap = AudioEffectCapture.new()
		_cap.buffer_length = 2.0
		AudioServer.add_bus_effect(master, _cap)
	for bus: String in ["Music", "Ambience", "SFX", "UI"]:
		check(AudioServer.get_bus_index(bus) >= 0, "bus %s exists" % bus)

	# Every catalogue file decodes in the engine (headless only checks that the file exists).
	var files := {}
	for id: String in catalog["sounds"]:
		for f: String in catalog["sounds"][id].get("files", []):
			files[f] = true
	for music: String in catalog["music"]:
		var md: Dictionary = catalog["music"][music]
		if md.has("file"):
			files[str(md["file"])] = true
	for bed: String in catalog["ambience"]:
		files[str(catalog["ambience"][bed]["file"])] = true
	var broken: Array[String] = []
	for f: String in files:
		var path := "res://assets/audio/%s.ogg" % f
		var stream: AudioStream = load(path) if ResourceLoader.exists(path) else null
		if stream == null or stream.get_length() <= 0.0:
			broken.append(f)
	check(broken.is_empty(), "%d catalogue files decode (%s)" % [files.size(), "all" if broken.is_empty() else ", ".join(broken)])

	# Music and ambience off so only the sounds under test reach the speakers.
	Prefs.data["music"] = 0.0
	Prefs.data["ambience"] = 0.0
	audio_node.call("apply_prefs")
	await create_timer(1.2).timeout
	var quiet: Dictionary = await _peak(0.6, func() -> void: pass)
	if not _peak_ok(quiet, "silence check"):
		return
	check(float(quiet["db"]) < -70.0, "silent with music and ambience off (%.1f dBFS)" % quiet["db"])

	var full: Dictionary = await _peak(2.0, func() -> void: audio_node.call("sfx", "mirror_sting"))
	if not _peak_ok(full, "mirror_sting measure"):
		return
	var expect := STING_DB + float(catalog["sounds"]["mirror_sting"]["db"])
	check(absf(float(full["db"]) - expect) <= 2.5, "mirror_sting measures %.1f dBFS (file %.1f plus %.0f dB = %.1f, within 2.5 dB)" % [
		full["db"], STING_DB, float(catalog["sounds"]["mirror_sting"]["db"]), expect])

	Prefs.data["reduce_loud"] = true
	await create_timer(1.2).timeout
	var soft: Dictionary = await _peak(2.0, func() -> void: audio_node.call("sfx", "mirror_sting"))
	if not _peak_ok(soft, "softened sting measure"):
		return
	Prefs.data["reduce_loud"] = false
	var softened := float(full["db"]) - float(soft["db"])
	check(softened > 3.5 and softened < 8.5, "reduce sudden loud sounds lowers the scare by %.1f dB (about 6 expected)" % softened)

	await create_timer(1.2).timeout
	var worst: Dictionary = await _peak(3.0, func() -> void:
		for id: String in WORST_STACK:
			audio_node.call("sfx", id))
	if not _peak_ok(worst, "worst-case stack measure"):
		return
	check(float(worst["db"]) <= -1.0, "worst-case %d-sound stack peaks at %.1f dBFS (under -1 required)" % [WORST_STACK.size(), worst["db"]])

	Prefs.data["sound"] = false
	audio_node.call("apply_prefs")
	await create_timer(0.3).timeout
	if _device:
		var muted: Dictionary = await _peak(0.8, func() -> void: audio_node.call("sfx", "mirror_sting"))
		if not _peak_ok(muted, "muted measure"):
			return
		check(float(muted["db"]) < -70.0, "Sound off reaches the device as silence (%.1f dBFS)" % muted["db"])
	else:
		check(AudioServer.is_bus_mute(master), "Sound off mutes the Master bus")

	Prefs.data["sound"] = true
	Prefs.data["music"] = 1.0
	Prefs.data["ambience"] = 1.0
	audio_node.call("apply_prefs")
	await create_timer(1.2).timeout
	var playing: Dictionary = await _peak(1.5, func() -> void: pass)
	if not _peak_ok(playing, "unmuted mix measure"):
		return
	check(float(playing["db"]) > -60.0, "the game's own mix makes sound after unmuting (%.1f dBFS)" % playing["db"])
