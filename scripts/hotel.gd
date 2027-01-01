extends Node2D
## World orchestration: builds the current map from Maps + GameState, handles interaction flows.

const REACH := 30.0

var player: Player
var world: Node2D
var bg: Sprite2D
var actors: Node2D
var lights_root: Node2D
var hint: Label
var cam: Camera2D
var fade: ColorRect
var flash_rect: ColorRect
var hud: Hud
var box: DialogueBox
var tint: CanvasModulate
var map_id := "lobby"
var _last_waltz_day := -1
var _audio_map := ""
var props: Array[Dictionary] = []
var nearest: Dictionary = {}
var flow := false
var _gen: Array[Node] = []
var _fireplace: Sprite2D
var _flicker := 0.0
var _anim_t := 0.0
var _anim_sprites: Array[Dictionary] = []
var _last_cash := -1
var _last_carry := ""
var _last_clues := -1
var _last_repairs := 0
var _other_step := 0.0
var _other_heard := false
var _clock_elapsed := 0.0
var _clock_sample_usec := 0
var _clock_was_running := false
var _clock_focus_revision := -1
var _stepping_clock := false
var _map_entry := false
var _fade_tween: Tween
# Porter's Corridor walk (intensity-4 sequence). Pure presentation: rules live in Porter.
var _sil: CharacterSprite
var _actors_map := ""            # map the current actor nodes were built for
var _actors_shown: Dictionary = {}   # actor textures already on that map (so rebuilds skip the spirit fade-in)
var _sil_pos := Vector2.ZERO
var _lamp_out: Array[bool] = []
var _cor_started := false
var _cor_warned := false
var _cor_reveal := false
var f5: Flows5
var f6: Flows6
var fd: FlowDesk
var fm: FlowMemory
var _ferry: Sprite2D
var _ferry_t := 0.0
var captions: Captions
var _last_tide := ""

func _ready() -> void:
	Game.debug_world["scene"] = "hotel"
	f5 = Flows5.new(self)
	f6 = Flows6.new(self)
	fd = FlowDesk.new(self)
	fm = FlowMemory.new(self)
	box = DialogueBox.new()
	add_child(box)
	hud = Hud.new()
	add_child(hud)
	tint = CanvasModulate.new()
	add_child(tint)
	bg = Sprite2D.new()
	bg.centered = false
	bg.z_index = -10
	add_child(bg)
	world = Node2D.new()
	add_child(world)
	actors = Node2D.new()
	actors.y_sort_enabled = true
	add_child(actors)
	var light_layer := CanvasLayer.new()
	light_layer.layer = 5
	add_child(light_layer)
	lights_root = Node2D.new()
	light_layer.add_child(lights_root)
	hint = Label.new()
	UiTheme.set_font(hint, 9)
	hint.add_theme_color_override("font_outline_color", Color("#171820"))
	hint.add_theme_constant_override("outline_size", 4)
	hint.z_index = 50
	add_child(hint)
	player = Player.new()
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(14, 10)
	cs.shape = rs
	player.add_child(cs)
	# The shadow goes in first: the body draws nothing, so show_behind_parent cannot sort it, tree order does.
	player.add_child(Art.make_shadow(22.0))
	var spr := CharacterSprite.new()
	spr.setup("char_player")
	player.add_child(spr)
	player.sprite = spr
	player.stepped.connect(func() -> void: Audio.sfx(_step_sound()))
	actors.add_child(player)
	cam = Camera2D.new()
	cam.position = Vector2(320, 180)
	add_child(cam)
	var fx := CanvasLayer.new()
	fx.layer = 30
	add_child(fx)
	fade = ColorRect.new()
	fade.color = Color("#0E0F14")
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(fade)
	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(flash_rect)
	if Game.e2e:
		Game.e2e_spawn.connect(func(tex: String, x: float, y: float) -> void:
			var spawned := CharacterSprite.new()
			spawned.setup(tex)
			if not spawned.spirit:
				spawned.add_child(Art.make_shadow(22.0))
			spawned.position = Vector2(x, y)
			actors.add_child(spawned)
			_gen.append(spawned))
		Game.e2e_say.connect(func(who: String, text: String) -> void:
			if not flow and not Game.busy():
				_run(func() -> void: await box.ask(who, text, ["Continue"])))
	hud.ledger_pressed.connect(func() -> void: _run(_open_ledger))
	hud.menu_pressed.connect(func() -> void: _run(_menu, false))
	hud.requests_pressed.connect(func() -> void: hud.toggle_board())
	Game.request_paid.connect(_on_request_paid)
	captions = Captions.new()
	add_child(captions)
	if Game.start_mode in ["continue", "cloud_continue"]:
		if not Game.load_game() and Game.start_mode == "cloud_continue":
			get_tree().change_scene_to_file.call_deferred("res://scenes/Title.tscn")
			return
	else:
		Game.new_game()
	var loc: Dictionary = Game.state.location
	var m: String = loc.get("map", "lobby")
	if not (Maps.TITLES.has(m) or Maps5.handles(m)) or (m.begins_with("memory_") and not _memory_map_valid(m)) or m == "corridor":
		m = {"memory_103": "room_103", "memory_lighthouse": "lighthouse", "memory_107": "room_107", "memory_111": "room_111"}.get(m, "lobby")
		loc = {"x": Maps.spawn_from(m, "").x, "y": Maps.spawn_from(m, "").y}
	_build_map(m, Vector2(float(loc.get("x", 320.0)), float(loc.get("y", 210.0))))
	Game.state.changed.connect(_on_state_changed)   # only after the initial load, or it would overwrite the saved position
	if not Game.state.intro_seen:
		Game.state.intro_seen = true
		flow = true
		await _play("intro_1")
		flow = false
		_save()
	if not Game.state.guest_stories.is_empty():
		flow = true
		await _play_owed_scenes()
		flow = false

func _save(manual: bool = false) -> bool:
	Game.state.location = {"map": map_id, "x": snappedf(player.position.x, 0.1), "y": snappedf(player.position.y, 0.1)}
	return Game.save(manual)

func _save_toast(ok: bool) -> void:
	if not ok:
		Game.toast.emit("Could not save the game.")
	elif CloudSaves.active_for_current_user():
		Game.toast.emit("Saving to cloud…" if not CloudSaves.model.in_flight else "Cloud save already in progress.")
	else:
		Game.toast.emit("Game saved.")

func _on_state_changed() -> void:
	# A clock step may run several events (and sleep). Refresh once with the final
	# state, without overwriting the doze-off wakeup position with the old map.
	if _stepping_clock or Game.importing_save:
		return
	_refresh_state()
	_save()   # persist at every meaningful state transition, not only when a flow ends

func _refresh_state() -> void:
	var s := Game.state
	if _last_cash >= 0 and s.cash > _last_cash:
		Audio.sfx("coin")
	if s.carrying != _last_carry and s.carrying != "":
		Audio.sfx("pickup")
	var repairs := Wings.guest_rooms_open(s) + s.wings.values().filter(func(w: Dictionary) -> bool: return w.get("state", "") == "restored").size()
	if _last_clues >= 0 and s.clues.size() > _last_clues:
		Audio.sfx("clue_noted")
	if _last_clues >= 0 and repairs > _last_repairs:
		Audio.sfx("repair_done")
	_last_clues = s.clues.size()
	_last_repairs = repairs
	_last_cash = s.cash
	_last_carry = s.carrying
	_rebuild_props()
	_apply_tint()

# ---------- map ----------

func _build_map(id: String, pos: Vector2) -> void:
	_leave_corridor_state()
	map_id = id
	player.position = pos
	_rebuild_props()
	_apply_tint()
	_save()
	fade.color.a = 1.0
	_fade_to(0.0)
	if id == "corridor":
		_enter_corridor_state()
	elif Maps5.handles(id) and id != "undercroft":
		_map_entry = true
		await get_tree().process_frame   # let the calling interaction finish before the first-visit scene starts
		while flow:
			await get_tree().process_frame   # a startup goodbye scene plays before the map introduction
		await f5.on_enter(id)
		await f6.on_enter(id)
		_map_entry = false
		_save()
	elif id.begins_with("room_") and Game.state.carrying == "luggage":
		_map_entry = true
		await get_tree().process_frame
		await f6.on_enter(id)
		_map_entry = false
		_save()

func _fade_to(alpha: float) -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(fade, "color:a", alpha, 0.25)
	await _fade_tween.finished

func _rebuild_props() -> void:
	nearest = {}
	for c in world.get_children():
		c.queue_free()
	for n in _gen:
		if is_instance_valid(n):
			n.queue_free()
	_gen.clear()
	_fireplace = null
	_ferry = null
	_anim_sprites.clear()
	_last_tide = Shore.state(Game.state.day, Game.state.minute)
	bg.texture = Art.tex(Maps.bg_for(map_id, Game.state))
	var sb := StaticBody2D.new()
	world.add_child(sb)
	for r in Maps.SOLIDS:
		_solid(sb, r)
	props = Maps.props(map_id, Game.state)
	props.append_array(Requests.props(Game.state, map_id))
	var shown := {}
	for p in props:
		var r: Rect2 = p["rect"]
		var node: Node2D
		if p["tex"] == "":   # an invisible blocker, e.g. deep water at high tide
			if p["solid"]:
				_solid(sb, r)
			continue
		if p["kind"] == "actor":
			var cs := CharacterSprite.new()
			# A rebuild (every state change) must not replay a spirit's fade-in: only spirits new to this map fade in.
			cs.setup(p["tex"], not (_actors_map == map_id and _actors_shown.has(p["tex"])))
			shown[p["tex"]] = true
			cs.position = Vector2(r.get_center().x, r.end.y)
			node = cs
			if not cs.spirit:
				cs.add_child(Art.make_shadow(22.0))
		else:
			var t := Art.tex(p["tex"])
			var sp := Sprite2D.new()
			sp.texture = t
			sp.centered = false
			sp.offset = Vector2(-t.get_width() / 2.0, -t.get_height())
			sp.position = Vector2(r.get_center().x, r.end.y)
			if String(p["tex"]).begins_with("fireplace"):
				_fireplace = sp
			elif String(p["tex"]).begins_with("ferry"):
				_ferry = sp
			elif String(p["tex"]).ends_with("_0"):
				var base := String(p["tex"]).trim_suffix("_0")
				var frames := {"rain_window": 3, "dust_motes": 4, "lighthouse_beam": 8}
				if frames.has(base):
					_anim_sprites.append({"sp": sp, "base": base, "n": int(frames[base]), "rate": 0.28 if base == "rain_window" else (0.55 if base == "dust_motes" else 0.22)})
			node = sp
			if p["solid"] and r.size.x >= 12.0:
				sp.add_child(Art.make_shadow(minf(float(t.get_width()), r.size.x) * 0.9, 0.2))
		actors.add_child(node)
		_gen.append(node)
		if p["solid"]:
			_solid(sb, r)
	_actors_map = map_id
	_actors_shown = shown
	_rebuild_lights()

func _solid(sb: StaticBody2D, r: Rect2) -> void:
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = r.size
	cs.shape = rs
	cs.position = r.get_center()
	sb.add_child(cs)

func _rebuild_lights() -> void:
	## Additive glow sprites on their own layer (unaffected by the night tint). Far cheaper than
	## Light2D passes, which matter on weak GPUs and in the software-rendered E2E browser.
	for c in lights_root.get_children():
		c.queue_free()
	var k: float = [0.0, 0.0, 0.5, 1.0][Game.state.phase]
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var li := -1
	for l in Maps.lights(map_id, Game.state):
		li += 1
		if map_id == "corridor" and li < _lamp_out.size() and _lamp_out[li]:
			continue
		var sp := Sprite2D.new()
		sp.texture = Art.glow()
		sp.material = mat
		sp.position = l["pos"]
		sp.scale = Vector2.ONE * float(l["scale"])
		var e: float = lerpf(l["day"], l["night"], k) * 0.55
		var c: Color = l["color"]
		sp.modulate = Color(c.r * e, c.g * e, c.b * e, 1.0)
		lights_root.add_child(sp)

func _apply_tint() -> void:
	if map_id.begins_with("memory_"):
		tint.color = Color(0.45, 0.75, 0.72)
	elif map_id == "corridor":
		tint.color = Color(0.42, 0.45, 0.6) if not _cor_reveal else Color(0.7, 0.62, 0.55)
	elif map_id in ["town"]:
		tint.color = [Color(1, 0.97, 0.9), Color(1, 1, 1), Color(0.78, 0.64, 0.66), Color(0.34, 0.4, 0.6)][Game.state.phase]
	else:
		tint.color = [Color(1, 0.97, 0.9), Color(1, 1, 1), Color(0.78, 0.64, 0.66), Color(0.34, 0.4, 0.6)][Game.state.phase]
	if map_id in ["town", "courtyard", "seafront", "harbour"]:
		tint.color = tint.color * Calendar.tint(Game.state.day)   # seasonal wash outdoors only
	_rebuild_lights()
	_apply_audio()

func _step_sound() -> String:
	## One sound per floor (docs/AUDIO_PLAN.md section 5: doors, footsteps and places).
	if map_id == "seafront":
		return "step_shingle"
	if map_id == "undercroft":
		return "step_wet_stone"
	if map_id in ["kitchen", "town", "courtyard", "harbour", "lighthouse"]:
		return "step_stone"
	return "step"

func _apply_audio() -> void:
	Audio.enter_game()
	if map_id == "corridor" and Game.state.porter_stage == "active" and not _cor_reveal:
		Audio.play_music("", map_id)
		Audio.silence_ambience("rain_silent")
		_audio_map = map_id
		return
	var st := Game.state
	var cue := SoundRules.music_cue(map_id, st, _waltz_playing())
	if cue == "waltz" and _last_waltz_day != st.day:
		Audio.sfx("piano_detuned")
		_last_waltz_day = st.day
	Audio.play_music(cue, map_id, cue in ["memory", "waltz"])
	Audio.ambience_for(map_id)
	if map_id in SoundRules.OUTDOOR and Calendar.season(st.day) == "summer":
		Audio.gull_cue(map_id)
	# One signature cue on arriving in a place, not again on every state change.
	if map_id != _audio_map:
		_audio_map = map_id
		if map_id == "west" and Haunting.pending_tonight(st).has("landing"):
			Audio.cue("steps_below")
		if map_id == "kitchen" and Haunting.pending_tonight(st).has("dumbwaiter"):
			Audio.cue("dumbwaiter_bell")
		if map_id == "hall" and SoundRules.unease_on("hall", st):
			Audio.cue("steps_other")
		if map_id == "memory_lighthouse":
			Audio.cue("lighthouse_turn")
		if map_id == "memory_111":
			Audio.cue("applause_faint")

func _waltz_playing() -> bool:
	## Only when someone is at the piano, or the piano haunting has begun.
	var s := Game.state
	if Haunting.stage(s, "piano") in ["active", "walked"]:
		return true
	return Wings.piano_ready(s) and s.phase >= Balance.EVENING and Rel.is_present(s, "adrian")

func _memory_map_valid(m: String) -> bool:
	var s := Game.state
	match m:
		"memory_103": return s.memory_stage == "active"
		"memory_lighthouse": return Haunting.stage(s, "keeper") in ["active", "walked"]
		"memory_107": return Haunting.stage(s, "dog") in ["active", "walked"]
		"memory_111": return Haunting.stage(s, "conjuror") in ["active", "walked"]
	return false

func _go(target: String) -> void:
	var from := map_id
	# No door sound outdoors, into a memory, or on top of a story sound.
	var outdoors := ["town", "harbour", "seafront", "courtyard"]
	if not (target in outdoors and from in outdoors) and not target.begins_with("memory_") and not from.begins_with("memory_") and not Audio.story_just_played():
		Audio.sfx(_door_sound(target))
	_build_map(target, Maps.spawn_from(target, from))

func _door_sound(target: String) -> String:
	if target == "undercroft":
		return "door_cellar"
	if target in ["cafe", "antique", "repair"]:
		return "door_shop_bell"
	if target == "lobby":
		return "door_front"
	return "door"

# ---------- effects (honor accessibility settings) ----------

func _flash() -> void:
	var tw := create_tween()
	if Prefs.on("reduce_flashes"):
		tw.tween_property(flash_rect, "color:a", 0.18, 0.6)   # slow dim instead of a flash
		tw.tween_property(flash_rect, "color:a", 0.0, 0.9)
	else:
		tw.tween_property(flash_rect, "color:a", 0.85, 0.05)
		tw.tween_property(flash_rect, "color:a", 0.0, 0.35)

func _shake(amount: float, dur: float) -> void:
	if Prefs.on("reduce_shake"):
		return
	var tw := create_tween()
	for i in int(dur / 0.04):
		tw.tween_property(cam, "offset", Vector2(randf_range(-amount, amount), randf_range(-amount, amount)), 0.04)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.04)

# ---------- per-frame ----------

func _distance_to_rect(pt: Vector2, r: Rect2) -> float:
	var cx := clampf(pt.x, r.position.x, r.end.x)
	var cy := clampf(pt.y, r.position.y, r.end.y)
	return pt.distance_to(Vector2(cx, cy))

func _physics_process(_delta: float) -> void:
	player.frozen = _controls_locked()
	nearest = {}
	var best := INF
	_corridor_tick(_delta)
	for p in props:
		if p["label"] == "":
			continue   # decoration only
		# Props within reach compete by closeness to their intended standing spot, so two
		# neighbouring props (bed / bedside table) never steal each other's prompt.
		if _distance_to_rect(player.position, p["rect"]) > REACH:
			continue
		var d := player.position.distance_to(p["stand"])
		if d < best:
			best = d
			nearest = p
	var showing := not nearest.is_empty() and not _controls_locked() and not f5.walking
	var title := Maps.title(map_id)
	if map_id in ["harbour", "seafront"]:
		title += " | Tide: " + Shore.hud_label(Game.state.day, Game.state.minute)
	hud.update_view(title, "" if not showing else "[%s] %s" % [Glyphs.label(&"interact"), String(nearest["label"])])
	hint.visible = showing
	if showing:
		hint.text = String(nearest["label"])
		var rr: Rect2 = nearest["rect"]
		hint.position = Vector2(rr.get_center().x - hint.size.x / 2.0, rr.position.y - 14)
	var plist: Array = []
	for p in props:
		plist.append({"id": p["id"], "label": p["label"], "stand": [p["stand"].x, p["stand"].y]})
	var spirits: Array = []
	for n in actors.get_children():
		if n is CharacterSprite and n.spirit and not n.is_queued_for_deletion():
			spirits.append({"tex": n.sheet_id, "reveal": n.reveal_amount()})
	var cor := {}
	if map_id == "corridor":
		cor = {"sil": [_sil_pos.x, _sil_pos.y] if _sil != null else [], "out": _lamp_out.count(true), "reveal": _cor_reveal}
	var cloud_page: Variant = Game.debug_world.get("cloud_page", null)
	Game.debug_world = {"scene": "hotel", "cor": cor, "map": map_id, "player": [player.position.x, player.position.y], "props": plist,
		"lane": Maps.LANE_Y, "flow": flow, "dialog": Game.debug_world.get("dialog", {}), "toast": Game.debug_world.get("toast", ""),
		"caption": Game.debug_world.get("caption", ""), "captions": Game.debug_world.get("captions", []), "sound_page": Game.debug_world.get("sound_page", ""), "sound_page_rect": Game.debug_world.get("sound_page_rect", []), "clock_late": Game.debug_world.get("clock_late", false),
		"spirit_pulse": Game.debug_world.get("spirit_pulse", -1.0), "spirits": spirits,
		"spirit_motes": Game.debug_world.get("spirit_motes", false),
		"board_open": Game.debug_world.get("board_open", false), "board_focus": hud.board.has_focus(),
		"requests_label": hud.requests_label(), "hud_layout": hud.layout_debug(), "captions_rect": captions.rect_debug(),
		"ui_size": [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y]}
	if cloud_page != null:
		Game.debug_world["cloud_page"] = cloud_page
	if Game.debug_world["dialog"].is_empty():
		Game.debug_world.erase("dialog")

func _process(delta: float) -> void:
	_flicker += delta
	_anim_t += delta
	var reduced := Prefs.on("reduce_flashes")
	if _fireplace != null and _flicker > 0.22:
		_flicker = 0.0
		_fireplace.texture = Art.tex("fireplace_%d" % (0 if reduced else (randi() % 4)))
	for a: Dictionary in _anim_sprites:
		var sp: Sprite2D = a.get("sp")
		if is_instance_valid(sp):
			if String(a["base"]) == "dust_motes" and reduced:
				sp.visible = false
				continue
			sp.texture = Art.tex("%s_%d" % [a["base"], int(_anim_t / float(a["rate"])) % int(a["n"])])
	if _ferry != null:
		_ferry_t += delta
		_ferry.texture = Art.tex("ferry_%d" % (int(_ferry_t / 0.5) % 2))
	_tick_clock()

func _controls_locked() -> bool:
	return Game.busy() or flow or _map_entry or fade.color.a > 0.0

func _tick_clock() -> void:
	var now := Time.get_ticks_usec()
	var delta := float(now - _clock_sample_usec) / 1_000_000.0
	_clock_sample_usec = now
	var blocked := _controls_locked() or f5.walking or map_id.begins_with("memory_") or map_id in ["corridor", "undercroft"]
	var running := Clock.can_tick(blocked, Game.window_focused, Game.page_visible)
	Audio.set_clock_running(running)
	var resumed := not _clock_was_running or _clock_focus_revision != Game.clock_focus_revision
	_clock_was_running = running
	_clock_focus_revision = Game.clock_focus_revision
	if not running or resumed:
		return  # The first frame after a pause can include time from before we resumed.
	var s := Game.state
	var seconds := Balance.RELAXED_SECONDS_PER_GAME_MINUTE if s.settings.get("clock_speed", "normal") == "relaxed" else Balance.SECONDS_PER_GAME_MINUTE
	_clock_elapsed += delta
	var minutes := int(_clock_elapsed / seconds)
	if minutes == 0:
		return
	_clock_elapsed -= minutes * seconds
	if s.minute + minutes >= Balance.DAY_END:
		_doze_off(minutes)
	else:
		var r := _step_clock(minutes)
		var events: Array = r["events"]
		if _has_clock_cue(events):
			_run(_play_clock_cue.bind(events))

func _step_clock(minutes: int, advance := false) -> Dictionary:
	var phase_before := Game.state.phase
	_stepping_clock = true
	var r := Game.state.advance_phase() if advance else Clock.tick(Game.state, minutes)
	_stepping_clock = false
	if Game.state.phase != phase_before:
		_apply_audio()
	var tide_turned := map_id == "seafront" and Shore.state(Game.state.day, Game.state.minute) != _last_tide
	if r.get("events", []).has("boat") and map_id in ["harbour", "seafront", "town"]:
		Audio.sfx("ferry_horn", 0.0 if map_id == "harbour" else -6.0)
	if map_id in ["harbour", "seafront"] and Shore.state(Game.state.day, Game.state.minute) != _last_tide:
		if Shore.state(Game.state.day, Game.state.minute) == "high":
			Audio.sfx("harbour_bell_high")
		else:
			Audio.sfx("harbour_bell")
		if map_id == "harbour":
			_last_tide = Shore.state(Game.state.day, Game.state.minute)   # the Shore rebuilds and resets it itself
	var fired: Array = r.get("events", [])
	if fired.has("arrivals") and Game.state.arrival["status"] == "waiting":
		Audio.sfx("guest_arrives")
	if fired.has("guest_leaves") and Game.state.arrival["status"] == "left":
		Audio.sfx("guest_leaves")
	if not r.get("day_ended", false) and (Game.state.phase != phase_before or not r.get("events", []).is_empty() or tide_turned):
		_refresh_state()
		_save()
	return r

func _doze_off(minutes: int) -> void:
	flow = true
	_clock_elapsed = 0.0
	if Game.state.minute + minutes >= Balance.DAY_END:
		Audio.sfx("clock_one")
	await _fade_to(1.0)
	var r := _step_clock(minutes)
	if r.get("day_ended", false):
		var loc := Game.state.location
		_last_cash = Game.state.cash
		_last_carry = Game.state.carrying
		_build_map(loc["map"], Vector2(loc["x"], loc["y"]))
		await _fade_tween.finished
		Game.toast.emit("You wake in your own bed. Someone put a blanket over you.")
		await _morning_epilogue()
		Game.toast.emit(Haunting.missed_note(r.get("missed", [])))
		_save()
	else:
		await _fade_to(0.0)
	flow = false

func _unhandled_input(event: InputEvent) -> void:
	if _controls_locked() or f5.walking:
		return
	if event.is_action_pressed("interact") and not nearest.is_empty():
		get_viewport().set_input_as_handled()
		flow = true
		await _interact(nearest)
		flow = false
		_save()
	elif Game.e2e and event.is_action_pressed("advance"):
		get_viewport().set_input_as_handled()
		_run(_advance)
	elif event.is_action_pressed("ledger"):
		_run(_open_ledger)
	elif event.is_action_pressed("requests"):
		hud.toggle_board()
	elif event.is_action_pressed("cancel"):
		if hud.board_open:
			hud.close_board()
		else:
			_run(_menu, false)

func _run(f: Callable, save_after := true) -> void:
	## Menu flows pass save_after=false: closing the pause menu without choosing
	## anything must not rewrite the save file.
	if _controls_locked() or f5.walking:
		return
	flow = true
	await f.call()
	flow = false
	if save_after:
		_save()

# ---------- helpers ----------

func _say(text: String, speaker := "") -> void:
	await box.ask(speaker, text)

func _on_request_paid(_guest: String, amount: int) -> void:
	Audio.sfx("thank_you")
	if not is_inside_tree():
		return
	var start := player.position + Vector2(0, -34)
	var lbl := Label.new()
	lbl.text = "+%d" % amount
	lbl.position = start
	UiTheme.set_font(lbl, 10)
	lbl.add_theme_color_override("font_color", Color("#F4C77D"))
	lbl.add_theme_color_override("font_outline_color", Color("#171820"))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.z_index = 60
	actors.add_child(lbl)
	var tw := create_tween()
	tw.tween_property(lbl, "position", start + Vector2(0, -24), 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.95).set_delay(0.35)
	tw.chain().tween_callback(lbl.queue_free)
	if Prefs.on("reduce_flashes"):
		return
	for i in 5:
		var mote := Polygon2D.new()
		mote.polygon = PackedVector2Array([Vector2(0, -2), Vector2(2, 0), Vector2(0, 2), Vector2(-2, 0)])
		mote.color = Color("#F4C77D")
		var off := Vector2(float((i * 17) % 22) - 11.0, float((i * 7) % 12) - 6.0)
		mote.position = player.position + off
		mote.z_index = 59
		actors.add_child(mote)
		var mt := create_tween()
		mt.tween_property(mote, "position", mote.position + Vector2(off.x * 0.8, -18.0 - float(i) * 2.0), 1.1 + float(i) * 0.08)
		mt.parallel().tween_property(mote, "modulate:a", 0.0, 0.75).set_delay(0.4)
		mt.chain().tween_callback(mote.queue_free)

func _scene(id: String) -> void:
	Audio.scene_start()
	await _play(id)
	Audio.scene_end()

func _play(id: String) -> void:
	var node_id := id
	while node_id != "":
		var n := Content.dialogue(node_id)
		if n.is_empty():
			return
		if n.has("sound"):
			Audio.sfx(String(n["sound"]))
		if n.has("stinger"):
			Audio.stinger(String(n["stinger"]))
		var choices: Array = n.get("choices", [])
		if choices.is_empty():
			await box.ask(n["speaker"], n["text"])
			await _action(n.get("action", ""))
			node_id = n.get("next", "")
		else:
			var labels: Array = choices.map(func(c: Dictionary) -> String: return c["text"])
			var i: int = await box.ask(n["speaker"], n["text"], labels)
			var c: Dictionary = choices[i]
			await _action(c.get("action", ""))
			node_id = c.get("next", "")

func _action(a: String) -> void:
	if a.contains(":"):
		if Actions.run(Game.state, a) and a.begins_with("rel:quest_finish:"):
			Audio.sfx("story_done")
		return
	match a:
		"begin_memory":
			if Game.state.begin_memory()["ok"]:
				Audio.sfx("memory_enter")
				_go("memory_103")
		"resolve":
			Audio.sfx("memory_exit")
			Game.state.resolve_memory(true)
		"viv_quest_start": Romance.quest_start(Game.state)
		"viv_quest_finish": Romance.quest_finish(Game.state)
		"viv_accept": Romance.answer_invitation(Game.state, true)
		"viv_decline": Romance.answer_invitation(Game.state, false)
		"viv_date": Romance.hold_date(Game.state)
		"viv_friend_end": Romance.do_friend_ending(Game.state)
		"porter_stay": Porter.choose(Game.state, true)
		"porter_leave": Porter.choose(Game.state, false)

func _advance() -> void:
	_clock_elapsed = 0.0
	var r := _step_clock(0, true)
	await _play_clock_cue(r.get("events", []))

func _has_clock_cue(events: Array) -> bool:
	var s := Game.state
	if events.has("night") and (s.haunt_tonight or not Haunting.pending_tonight(s).is_empty()):
		return true
	if events.has("late") and not Haunting.pending_tonight(s).is_empty():
		return true
	return events.has("evening") and map_id == "hall"

func _play_clock_cue(events: Array) -> void:
	var s := Game.state
	if events.has("evening") and map_id == "hall":
		await f5.festival()
	if events.has("night") and s.haunt_tonight:
		Audio.sfx("reception_bell")
		_shake(2.0, 0.3)
		await _scene("haunt_bell")
	elif events.has("night") and s.porter_tonight:
		Audio.sfx("cupboard_latch")
		Game.toast.emit("A thin line of light shows under the linen cupboard door.")
	if events.has("night"):
		# Every other haunting's cue also gets a sound and a caption (the toast comes from its night_cue).
		for id: String in Haunting.pending_tonight(s):
			if not id in Haunting.SPECIAL:
				Audio.cue(String(Haunting.def(id)["cue_sound"]))
	if events.has("late") and not Haunting.pending_tonight(s).is_empty():
		Audio.sfx("clock_half_strike")

func _rest(title: String) -> void:
	var minute := Game.state.minute
	var targets: Array[int] = []
	var opts: Array = []
	if minute < Balance.EVENING_START:
		targets.append(Balance.EVENING_START)
		opts.append("Rest until evening (17:00)")
	if minute < Balance.NIGHT_START:
		targets.append(Balance.NIGHT_START)
		opts.append("Rest until night (21:00)")
	if targets.is_empty():
		await _say("It’s already night. Your bed is ready when you are.", title)
		return
	opts.append("Never mind")
	var i: int = await box.ask(title, "Sit for a while?", opts)
	if i < 0 or i >= targets.size():
		return
	await _fade_to(1.0)
	_clock_elapsed = 0.0
	var r := _step_clock(targets[i] - minute)
	await _fade_to(0.0)
	await _play_clock_cue(r["events"])

func _open_ledger() -> void:
	Audio.sfx("ledger_open")
	Audio.cue("page_turn", 0.25)
	await box.ask("Guest ledger", "\n".join(Game.state.ledger_lines()) + Requests.ledger_text(Game.state), ["Close"])

func _menu() -> void:
	while true:
		if not is_inside_tree():
			return
		var st := Game.state.settings
		var opts: Array[String] = MenuRules.pause_options(String(st.get("clock_speed", "normal")),
			Prefs.on("reduce_flashes"), Prefs.on("reduce_shake"), CloudSaves.enabled)
		var i: int = await box.ask("Paused", "", opts, MenuRules.pause_default_index(opts))
		if i < 0 or i >= opts.size():
			return
		match opts[i]:
			"Save game":
				_save_toast(_save(true))
				return
			"Export save file":
				var saved := _save(true)
				if saved or Game.run_cloud_uid != "":
					Platform.export_text("hollow-hotel-save.json", JSON.stringify(Game.state.to_dict(), "  "))
					Game.toast.emit("Save exported.")
				else:
					Game.toast.emit("Could not save the game.")
				return
			"Import save file":
				Platform.request_import(_on_import_text, _on_import_cancel)
				return
			"Reduce flashes: ON", "Reduce flashes: off":
				Prefs.data["reduce_flashes"] = not Prefs.on("reduce_flashes")
				Prefs.save_file()
			"Reduce screen shake: ON", "Reduce screen shake: off":
				Prefs.data["reduce_shake"] = not Prefs.on("reduce_shake")
				Prefs.save_file()
			"Sound and settings":
				await SoundPage.open(self)
			"Cloud Saves":
				if not CloudSaves.active_for_current_user():
					_save()
				await CloudSavesPanel.open(self)
				if not is_inside_tree():
					return
			"Clock speed: Normal", "Clock speed: Relaxed":
				st["clock_speed"] = "normal" if st.get("clock_speed", "normal") == "relaxed" else "relaxed"
				_clock_elapsed = 0.0
				# Persist the setting change itself; an unchanged Resume must not write.
				if not _save():
					Game.toast.emit("Could not save the clock speed.")
			"Look in your satchel":
				await f6.satchel()
			"Quit to title":
				if Game.run_cloud_uid != "" and (CloudSaves.model.uid != Game.run_cloud_uid or not CloudSaves.active_for_current_user()):
					var choice: int = await box.ask("Cloud account changed", "This run can no longer sync. Export a JSON backup before leaving if you want to keep this copy.", ["Return to title", "Stay here"], 1)
					if choice == 0:
						get_tree().change_scene_to_file("res://scenes/Title.tscn")
						return
					continue
				var confirm_opts: Array[String] = MenuRules.quit_confirm_options()
				var c: int = await box.ask("Quit to title", "Your game will be saved before returning to the title screen.",
					confirm_opts, MenuRules.quit_confirm_default_index(confirm_opts))
				if c == 0:
					var ok := _save(true)
					if ok and CloudSaves.active_for_current_user() and CloudSaves.has_unsynced():
						CloudSaves.flush(true)
						if not await CloudSaves.wait_for_save_safety(2000):
							var warn_opts := ["Quit without syncing", "Stay here"]
							var w: int = await box.ask("Not synced yet", "This progress is not yet stored on this device or in the cloud. If you leave now it may be lost.", warn_opts, 1)
							ok = w == 0
					if ok:
						get_tree().change_scene_to_file("res://scenes/Title.tscn")
						return
					Game.toast.emit("Could not save the game. Staying put.")
			"Resume":
				return

func _on_import_text(text: String) -> void:
	var parsed := Game.validate_import(text)
	if parsed.is_empty():
		Game.toast.emit("That file is not a valid Hollow Hotel save.")
		return
	if CloudSaves.enabled and CloudSaves.is_signed_in():
		if not CloudSaves.is_cloud_scope() or not CloudSaves.lock_ok:
			Game.toast.emit(CloudSaves.status_text())
			return
		var target := CloudSaves.replacement_target()
		var cloud_day := CloudSaves.cloud_day()
		var desc := "Imported save: Day %d." % int(parsed.get("day", 1))
		if CloudSaves.model.revision > 0:
			desc += " This replaces your cloud save (Day %d)." % cloud_day
		else:
			desc += " Upload it to your cloud save?"
		var opts := ["Replace cloud save" if CloudSaves.model.revision > 0 else "Upload imported save", "Cancel"]
		var choice: int = await box.ask("Use imported save?", desc, opts, 1)
		if choice != 0:
			return
		if target != CloudSaves.replacement_target():
			Game.toast.emit("The save changed while you were choosing. Try again.")
			return
		var uploaded := CloudSaves.import_into_cloud(text, true)
		if uploaded.is_empty():
			Game.toast.emit("The save could not be imported. Your cloud save was not changed.")
			return
		Game.start_mode = "cloud_continue"
		get_tree().reload_current_scene.call_deferred()
		return
	if Game.import_text(text):
		Game.start_mode = "continue"
		get_tree().reload_current_scene.call_deferred()
	else:
		Game.toast.emit("Could not write the imported save. Your progress was not changed.")

func _on_import_cancel() -> void:
	Game.toast.emit("Save import cancelled.")

# ---------- interactions ----------

func _interact(p: Dictionary) -> void:
	var s := Game.state
	if String(p["id"]).begins_with("req_"):
		await _request_prop(p)
		return
	if String(p["id"]).begins_with("patron_"):
		await f6.patron_talk(String(p["id"]))
		return
	var looked := Requests.look_prop(s, map_id, String(p["id"]))
	if bool(looked.get("handled", false)):
		await _say(String(looked.get("look_text", looked.get("msg", ""))))
		_refresh_state()
		return
	match String(p["id"]):
		"door_owner": _go("owner")
		"door_town": _go("town")
		"door_hotel": _go("lobby")
		"door_cafe": await _enter_shop("cafe")
		"door_antique": await _enter_shop("antique")
		"door_repair": await _enter_shop("repair")
		"door_105": await _door_105()
		"cupboard": await _cupboard()
		"door_cellar": await _door_cellar()
		"barista": await _shop_talk("cafe", "Tilly Penn", "cafe_talk")
		"lucien": await _lucien()
		"rowan": await _rowan()
		"sketch": await _sketch()
		"lucien_poster": await fm.conjuror_poster()
		"panel": await _panel()
		"ambrose": await _ambrose()
		"door_101": _go("room_101")
		"door_103": await fm.door_103()
		"door_stair": await f5.stair_door()
		"door_hall": _go("hall")
		"door_ballroom": await f5.wing_door("ballroom", "ballroom")
		"door_library": await f5.wing_door("library", "library")
		"door_kitchen": await f5.wing_door("kitchen", "kitchen")
		"door_courtyard": await f5.wing_door("courtyard", "courtyard")
		"door_west": await f5.wing_door("west_wing", "west")
		"door_seafront", "door_harbour": _go("harbour")
		"door_shore": _go("seafront")
		"board": await f6.board()
		"ferry": await f6.ferry()
		"mailbag": await f6.mailbag()
		"trolley": await f6.trolley()
		"nell": await f6.nell()
		"theo": await f6.theo()
		"stall": await f6.stall()
		"market_stall": await f6.market_sell()
		"market_stall_deal": await f6.market_deal()
		"market_stall_hotel": await f6.market_stall()
		"market_vendor_a": await f6.market_vendor("Maud Teller")
		"market_vendor_b": await f6.market_vendor("Otis Fen")
		"hettie": await _hettie()
		"mira_todd": await f6.villager_talk("mira_todd")
		"bram_cotter": await f6.villager_talk("bram_cotter")
		"june_hale": await f6.villager_talk("june_hale")
		"tide_a", "tide_b": await f6.take_find(String(p["id"]))
		"rockpool": await f6.take_find(Shore.POOL_SPOT)
		"bottle": await f6.bottle()
		"bench": await f6.bench()
		"lighthouse": await f6.lighthouse()
		"keeper_page_1": await fm.keeper_page(1)
		"keeper_page_2": await fm.keeper_page(2)
		"cave": await f6.cave()
		"door_107": await fm.door_west("room_107")
		"door_109": await f5.west_room("room_109")
		"door_111": await fm.door_west("room_111")
		"piano": await f5.piano()
		"piano_bench":
			if await fm.conjuror_piano():
				return
			await f5.bench()
		"host_stand": await f5.host_evening()
		"winch": await f5.winch()
		"register": await f5.register()
		"portrait": await f5.portrait()
		"tea_urn":
			if await fm.conjuror_teacup():
				return
			await fd.tea_urn()
		"lib_shelf":
			if Haunting.unlocked(s, "dog") and not s.clues.has("dog_book"):
				if await fm.dog_book():
					return
			if Requests.wants_fetch(s, "library_book") or s.carrying == "library_book":
				await fd.item_source("library_book", "Shelves of damp-spined books. One slim volume has a paper slip in it.")
			else:
				await _say("Shelves of damp-spined books. A few have been put back in the wrong order, on purpose.")
		"beatrice": await f5.staff_talk("concierge", "beatrice_intro")
		"hettie": await f5.staff_talk("housekeeper", "hettie_intro")
		"stove": await f5.stove()
		"dumbwaiter": await f5.dumbwaiter()
		"dining": await fd.dinner()
		"well": await f5.well()
		"pip": await f5.pip(0)
		"landing": await f5.landing()
		"drafting_table": await f5.drafting()
		"tripod": await f5.tripod()
		"hollow": await f5.hollow()
		"lamp_1", "lamp_2", "lamp_3", "lamp_4", "lamp_5", "lamp_6", "lamp_7", "lamp_8", "lamp_9", "lamp_10", "lamp_11":
			await f5.lamp(int(String(p["id"]).substr(5)))
		"cand_adrian", "cand_morgan", "cand_isolde", "cand_vivienne": await f5.candidate(String(p["id"]).substr(5))
		"eleanor_piano": await f5.piano()
		"guest_waiting2": await fd.check_in(2)
		"door_out":
			if map_id in ["room_107", "room_109", "room_111"]:
				_go("west")
			elif map_id in ["ballroom", "library", "kitchen", "courtyard"]:
				_go("hall")
			elif map_id == "hall":
				_go("lobby")
			elif map_id == "west":
				_go("courtyard")
			elif map_id == "seafront":
				_go("harbour")
			elif map_id == "harbour":
				_go("town")
			elif map_id == "undercroft":
				_go("lobby")
			elif map_id == "memory_103":
				fm.retreat()
			elif map_id.begins_with("memory_"):
				fm.retreat_memory(map_id)
			elif map_id == "lighthouse":
				_go("seafront")
			elif map_id in ["cafe", "antique", "repair"]:
				_go("town")
			else:
				_go("lobby")
		"desk": await fd.desk()
		"request_board": await fd.request_board()
		"ledger":
			if await fm.conjuror_ledger():
				return
			if s.inspect_clue("clue_ledger")["first"]:
				await _say("Among the old entries, one name repeats every evening in a careful hand: Eleanor Hale, Room 103. Every night, for years. The room is always recorded as empty.")
			await _open_ledger()
		"owner_ledger": await _open_ledger()
		"wallpaper": await fm.wallpaper()
		"shelf": await fd.item_source("candle", "A shelf of beeswax candles, slightly dusty.")
		"kettle": await fd.item_source("tea", "A battered kettle, still faintly warm. It should not be.")
		"guest_waiting": await fd.check_in()
		"guest_checkout": await fd.check_out()
		"guest_room": await fd.room_guest()
		"bed": await _bed()
		"tray": await _tray()
		"lamp": await _furniture_menu("lamp")
		"picture": await _furniture_menu("wall")
		"bedside": await fm.bedside()
		"mirror": await fm.mirror()
		"owner_bed": await _sleep()
		"rest_chair", "rest_bench": await _rest(p["label"])
		"fireplace": await _say("A small fire, always lit by the time you come back. You have stopped asking who lights it.")
		"memory_letter": await fm.letter()
		"memory_photo": await fm.photo()
		"eleanor": await fm.eleanor()
		"lead_hook": await fm.dog_hook()
		"bed_foot":
			if map_id == "room_107":
				await fm.dog_foot()
			else:
				await _bed()
		"stage_trunk": await fm.conjuror_trunk()
		"dressing_table":
			if map_id == "room_111":
				await fm.conjuror_dressing_table()
		"lamp_desk": await fm.lamp_desk()
		"gallery_window": await _say("The storm gallery: a ring of salt-streaked glass above the sea. The whole hotel lies below it, every window a small square of light.")
		"ned": await fm.keeper_ned()
		"bramble": await fm.bramble()
		"memory_quay": await fm.memory_quay()
		"lazenby": await fm.conjuror_lazenby()
		"silk", "lantern", "dove_cage":
			if map_id == "memory_111":
				await fm.conjuror_piece(String(p["id"]))
	_apply_tint()

func _request_prop(p: Dictionary) -> void:
	var s := Game.state
	var pid := String(p["id"])
	if pid == "req_tide":
		var tr := Requests.interact_tide(s)
		if tr.get("ok", false):
			Audio.sfx("pickup")
			await _say(String(tr["msg"]))
		else:
			await _say(String(tr["msg"]))
		_refresh_state()
		return
	var rid := pid
	for prefix: String in ["req_find_", "req_look_", "req_meet_"]:
		if pid.begins_with(prefix):
			rid = pid.substr(prefix.length())
			break
	var found_stay := ""
	for sid: String in s.stays:
		if not Requests.entry(s.stays[sid], rid).is_empty():
			found_stay = sid
			break
	if found_stay == "":
		return
	var stay: Dictionary = s.stays[found_stay]
	var r := Requests.interact(s, stay, rid)
	if not r.get("ok", false):
		if String(r.get("msg", "")) != "":
			await _say(String(r["msg"]))
		return
	if String(r.get("item", "")) != "":
		s.carrying = String(r["item"])
		Audio.sfx("pickup")
		await _say(String(r.get("msg", "")))
	elif r.has("look_text"):
		await _say(String(r["look_text"]))
	else:
		var notes := Requests.refresh(s)
		if not notes.is_empty():
			for n: String in notes:
				Game.toast.emit(n)
		if int(r.get("paid", 0)) > 0:
			Game.toast.emit(String(r.get("msg", "")))
		var guest := Content.guest(stay["guest"])
		var scene := String(r.get("scene", ""))
		if scene != "":
			await _play(scene)
		else:
			await _say("\"%s\"" % String(r.get("thanks", "Thank you.")), guest["name"])
	_refresh_state()

func _bed() -> void:
	var s := Game.state
	if s.room_condition(map_id) == "dirty":
		var i: int = await box.ask("Bed", "The room needs cleaning.", ["Clean the room", "Change the bed", "Never mind"])
		if i == 0:
			s.clean_room(map_id)
		elif i == 1:
			await _furniture_menu("bed")
	else:
		await _furniture_menu("bed")

func _tray() -> void:
	var s := Game.state
	if s.room_condition(map_id) == "needs_prep":
		var i: int = await box.ask("Supply tray", "Towels, soap and fresh linens are needed.", ["Restock the room", "Not yet"])
		if i == 0:
			s.restock_room(map_id)
	else:
		await _say("The tray is stocked." if s.room_condition(map_id) != "dirty" else "Clean the room first.")

func _furniture_menu(slot: String) -> void:
	var s := Game.state
	var ids: Array = []
	var opts: Array = []
	for id: String in Content.data()["furniture"]:
		var f: Dictionary = Content.data()["furniture"][id]
		if f["slot"] != slot:
			continue
		if (f.get("shop", false) or f.get("keepsake", false)) and not s.owned_furniture.has(id):
			continue   # sold at the antique shop or earned from a haunting
		ids.append(id)
		var mark := "" if s.owned_furniture.has(id) else " (%d coins)" % f["cost"]
		var cur := " [placed]" if s.rooms[map_id]["furniture"][slot] == id else ""
		var tr: String = (" - " + str(f["trait"])) if f["trait"] != "" else ""
		opts.append(f["name"] + tr + mark + cur)
	opts.append("Never mind")
	var i: int = await box.ask("Decor", "Guests like rooms that match their taste.", opts)
	if i < ids.size():
		s.set_furniture(map_id, ids[i])

func _sleep() -> void:
	var s := Game.state
	var i: int = await box.ask("Your bed", "End the day and sleep until morning?" + (" Guests who are leaving will be settled." if not s.pending_checkouts().is_empty() else ""), ["Sleep", "Not yet"])
	if i != 0:
		return
	var r := s.sleep()
	if not r["ok"]:
		return
	_clock_elapsed = 0.0
	_save()
	await _morning_epilogue()
	Game.toast.emit(Haunting.missed_note(r.get("missed", [])))

func _morning_epilogue() -> void:
	var s := Game.state
	await _play_owed_scenes()
	if s.day >= 4 and not s.epilogue_shown:
		s.epilogue_shown = true
		await _play("epilogue")

## One path for checkout farewells: play every owed scene in story order and
## clear and save each guest's entry as soon as its dialogue finishes.
func _play_owed_scenes() -> void:
	var s := Game.state
	for id: String in Content.data().get("stories", {}):
		var st: Dictionary = s.guest_stories.get(id, {})
		if st.is_empty():
			continue
		var scene := String(st.get("scene", ""))
		if scene == "":
			continue
		await _play(scene)
		if s.guest_stories.has(id):
			s.guest_stories[id]["scene"] = ""
		_save()

# ---------- Phase 4: town, Vivienne, the corridor ----------

func _enter_shop(shop: String) -> void:
	if Clock.shop_open(Game.state):
		_go(shop)
	else:
		await _say("Closed. Opens at 09:00.", Maps.title(shop))

func _door_105() -> void:
	var s := Game.state
	if s.room_condition("room_105") == "locked":
		await _say("The door to Room 105 is sealed with old plaster and paint. Rowan at the repair shop in town could open it up (%d coins)." % Balance.ROOM_105_REPAIR)
		return
	_go("room_105")

func _hettie() -> void:
	await _say("Hettie Moss has the window open and the bed half made. \"Morning! Give me till ten and this room will be fit for a duke.\"", "Hettie Moss")

func _shop_talk(shop: String, who: String, node: String) -> void:
	await _play(Townsfolk.shop_talk_node(Game.state, node))
	await _shop(shop, who)

func _shop(shop: String, who: String) -> void:
	var s := Game.state
	var stock: Dictionary = Content.data()["shop"][shop]
	while true:
		var ids: Array = []
		var opts: Array = []
		for item: String in stock:
			var is_f: bool = Content.data()["furniture"].has(item)
			if is_f and s.owned_furniture.has(item):
				continue
			ids.append(item)
			var nm: String = Content.furniture(item)["name"] if is_f else String(Content.data()["items"][item])
			opts.append("Buy %s (%d coins)" % [nm.to_lower(), int(stock[item])])
		opts.append("Leave")
		var i: int = await box.ask(who, "Coins: %d." % s.cash, opts)
		if i >= ids.size():
			return
		var r := s.shop_buy(shop, ids[i])
		Game.toast.emit(r["msg"])
		if r["ok"] and not Content.data()["furniture"].has(ids[i]):
			return

func _lucien() -> void:
	var s := Game.state
	if not bool(s.flags.get("lucien_met", false)):
		s.flags["lucien_met"] = true
		await _play("lucien_intro")
	else:
		await _play(Townsfolk.shop_talk_node(s, "lucien_talk"))
	var opts: Array = ["Browse his stock"]
	var buys: Array[String] = []
	if Haunting.unlocked(s, "keeper") and not bool(s.flags.get("keeper_lens", false)):
		opts.append("Buy the lighthouse lens (40 coins)")
		buys.append("keeper_lens")
	if Haunting.unlocked(s, "dog") and not bool(s.flags.get("dog_letters_paid", false)):
		opts.append("Buy the bundle of letters (15 coins)")
		buys.append("dog_letters")
	if s.relics.has("silver_key"):
		opts.append("Show him the silver key")
	opts.append("Leave")
	var i: int = await box.ask("Lucien Blackwood", "\"Anything catch your eye?\"", opts)
	if i > 0 and i <= buys.size():
		var r := Haunting.buy_memory_part(s, buys[i - 1], "lucien")
		if r["ok"]:
			_refresh_state()
			Audio.sfx("coin")
			await _say("Lucien wraps it carefully. 'It has waited a long time to go back to the point.'" + ("\n\n" + String(r["msg"]) if String(r.get("msg", "")) != "" else ""), "Lucien Blackwood")
		else:
			await _say(String(r.get("msg", "Not now.")), "Lucien Blackwood")
	elif opts[i] == "Browse his stock":
		await _shop("antique", "Lucien Blackwood")
	elif opts[i].begins_with("Show"):
		await _play("lucien_key")

func _rowan() -> void:
	var s := Game.state
	await _play(Townsfolk.shop_talk_node(s, "rowan_talk"))
	var opts: Array = []
	var rooms: Array = []
	for rid: String in ["room_103", "room_105", "room_111"]:
		if s.room_condition(rid) == "locked" and s.repair_cost(rid) > 0:
			rooms.append(rid)
			opts.append("Repair %s (%d coins)" % [rid.replace("_", " ").capitalize(), s.repair_cost(rid)])
	var mech := Haunting.unlocked(s, "keeper") and not bool(s.flags.get("keeper_mechanism", false))
	if mech:
		opts.append("Fit the lighthouse mechanism (120 coins)")
	if opts.is_empty():
		await _say("Nothing left for me to fix. Come back when the hotel breaks something new.", "Rowan")
		return
	opts.append("Not now")
	var i: int = await box.ask("Rowan", "Coins: %d." % s.cash, opts)
	if i < rooms.size():
		var r := s.repair_room(rooms[i])
		Game.toast.emit(r["msg"])
	elif mech and i == rooms.size():
		var lr := Haunting.buy_memory_part(s, "keeper_mechanism", "rowan")
		if lr["ok"]:
			_refresh_state()
			Audio.sfx("repair_done")
			await _say("Rowan wipes his hands. 'It will turn again. It only needed someone to ask it to.'", "Rowan")
		else:
			await _say(String(lr.get("msg", "")), "Rowan")

func _sketch() -> void:
	var s := Game.state
	if Romance.record_clue(s, "sketch"):
		await _play("lucien_sketch")
		Game.toast.emit("Sketch noted: a stair landing with no door.")
	else:
		await _say("A drawing of a stair landing with no door. You have seen it before. You are not sure where.")

func _panel() -> void:
	var s := Game.state
	if Romance.record_clue(s, "panel"):
		await _say("A wall panel, loose at one corner. Behind it, a narrow gap and a faint draught, and beyond it, in the dark, the outline of a door that is not on any floor plan. It is the third room from Vivienne's pages.")
		Game.toast.emit("Panel noted: a wall that opens onto nothing.")
	else:
		await _say("The loose panel. Whatever is behind it is waiting politely.")

func _vivienne() -> void:
	await f5.candidate("vivienne")

func _cupboard() -> void:
	var s := Game.state
	if Porter.tonight(s):
		if Porter.enter(s)["ok"]:
			Audio.sfx("cupboard_wrong")
			_go("corridor")
			if s.porter_stage == "active":
				await _play("porter_open")
			return
	if Porter.unlocked(s):
		await _say("The linen cupboard. A thin line of light shows under the door, but only after dark.")
	else:
		if Requests.wants_fetch(s, "blanket"):
			var i: int = await box.ask("Linen cupboard", "Stacked with sheets and a folded wool blanket on top.", ["Take a blanket", "Leave it"])
			if i == 0:
				var r := s.take_item("blanket")
				Game.toast.emit(String(r.get("msg", "")))
		else:
			await _say("A linen cupboard, stacked with sheets. The door sticks. Behind it is a wall, as walls go.")

func _door_cellar() -> void:
	if Game.state.porter_stage == "resolved":
		await _say("The cellar door, sealed. Ambrose's round is finished. Whatever lies below can wait for another chapter.")
	else:
		await _play("porter_cellar_locked")

func _ambrose() -> void:
	var s := Game.state
	if s.porter_stage == "walked":
		await _play("porter_choice")
		_after_choice()
	elif Porter.on_duty(s):
		await _say("\"%s\"" % Porter.night_hint(s), "Ambrose Quill")

func _enter_corridor_state() -> void:
	var s := Game.state
	_lamp_out.clear()
	_cor_reveal = s.porter_stage != "active"
	for i in Maps.CORRIDOR_LAMPS.size():
		_lamp_out.append(false)
	_cor_started = false
	_cor_warned = false
	_other_heard = false
	if s.porter_stage == "active":
		_sil = CharacterSprite.new()
		_sil.setup("char_ambrose")
		_sil_pos = Vector2(Maps.CELLAR_X - 50.0, 170.0)
		_sil.position = _sil_pos
		_sil.face(Vector2.LEFT, false)
		actors.add_child(_sil)
	_apply_tint()

func _leave_corridor_state() -> void:
	_lamp_out.clear()
	if _sil != null and is_instance_valid(_sil):
		_sil.queue_free()
	_sil = null
	_cor_reveal = false

func _corridor_tick(delta: float) -> void:
	var s := Game.state
	if map_id != "corridor" or _sil == null or s.porter_stage != "active" or flow or Game.busy():
		return
	var moving := player.velocity.length() > 1.0
	# Lamps ahead of the player go out one by one.
	var changed := false
	for i in _lamp_out.size():
		if not _lamp_out[i] and player.position.x > Maps.CORRIDOR_LAMPS[i] - 100.0:
			_lamp_out[i] = true
			changed = true
	if changed:
		_rebuild_lights()
		Audio.sfx("lamp_out", 0.0, not _cor_started)   # every lamp pops; the first is captioned
		if not _cor_started:
			_cor_started = true
			_flash()
			_shake(2.0, 0.4)
	# The silhouette only gains ground while the player stands still. Fear pushes you forward.
	if not moving:
		var to := player.position - _sil_pos
		_sil_pos += to.normalized() * minf(to.length(), 26.0 * delta)
		_sil.position = _sil_pos
		_sil.face(to, false)
		_other_step -= delta
		if _other_step <= 0.0:
			Audio.sfx("steps_other", 0.0, not _other_heard)   # captioned once
			_other_heard = true
			_other_step = 1.6
	else:
		_other_step = 0.0
	var dist := _sil_pos.distance_to(player.position)
	if not _cor_warned and dist < 220.0 and not moving:
		_cor_warned = true
		Audio.sfx("corridor_shift")
	if dist < 80.0:
		_cor_reveal_flow()

func _cor_reveal_flow() -> void:
	flow = true
	player.frozen = true
	_cor_reveal = true
	for i in _lamp_out.size():
		_lamp_out[i] = false
	_sil.position = Vector2(Maps.CELLAR_X - 60.0, 190.0)
	_apply_tint()
	Audio.scene_start()
	Audio.ambience_for("corridor")
	await _play("porter_reveal")
	Porter.reach_end(Game.state)
	_rebuild_props()   # Ambrose becomes a proper character at the cellar door
	if is_instance_valid(_sil):
		_sil.queue_free()
		_sil = null
	await _play("porter_choice")
	_after_choice()
	Audio.scene_end()
	flow = false

func _after_choice() -> void:
	## After Ambrose's choice the player returns to a warm, lit lobby.
	if Game.state.porter_stage == "resolved":
		Game.toast.emit("Ambrose Quill's story is complete.")
		_go("lobby")
