extends Node2D
## World orchestration: builds the current map from Maps + GameState, handles interaction flows.

const REACH := 30.0
const LETTER := "Dear Thomas, the storm has closed the road, and they say the hotel will close with it. I will play the ballroom piano tonight whatever happens. If you come, ask for me at the desk. Yours, Eleanor."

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
var props: Array[Dictionary] = []
var nearest: Dictionary = {}
var flow := false
var _gen: Array[Node] = []
var _fireplace: Sprite2D
var _flicker := 0.0
var _last_cash := -1
var _last_carry := ""

func _ready() -> void:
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
	hint.add_theme_font_size_override("font_size", 9)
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
	var spr := CharacterSprite.new()
	spr.setup("char_player_sheet")
	player.add_child(spr)
	player.sprite = spr
	player.stepped.connect(func() -> void: Audio.sfx("step", "", -14.0))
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
	hud.advance_pressed.connect(func() -> void: _run(_advance))
	hud.ledger_pressed.connect(func() -> void: _run(_open_ledger))
	hud.menu_pressed.connect(func() -> void: _run(_menu))
	Audio.caption.connect(hud.show_caption)
	if Game.start_mode == "continue":
		Game.load_game()
	else:
		Game.new_game()
	Audio.set_enabled(bool(Game.state.settings.get("sound", true)))
	var loc: Dictionary = Game.state.location
	var m: String = loc.get("map", "lobby")
	if not Maps.TITLES.has(m) or (m == "memory_103" and Game.state.memory_stage != "active"):
		m = "lobby" if m != "memory_103" else "room_103"
		loc = {"x": Maps.spawn_from(m, "").x, "y": Maps.spawn_from(m, "").y}
	_build_map(m, Vector2(float(loc.get("x", 320.0)), float(loc.get("y", 210.0))))
	Game.state.changed.connect(_on_state_changed)   # only after the initial load, or it would overwrite the saved position
	if not Game.state.intro_seen:
		Game.state.intro_seen = true
		flow = true
		await _play("intro_1")
		flow = false
		_save()

func _save() -> void:
	Game.state.location = {"map": map_id, "x": snappedf(player.position.x, 0.1), "y": snappedf(player.position.y, 0.1)}
	Game.save()

func _on_state_changed() -> void:
	var s := Game.state
	if _last_cash >= 0 and s.cash > _last_cash:
		Audio.sfx("coin")
	if s.carrying != _last_carry and s.carrying != "":
		Audio.sfx("pickup")
	_last_cash = s.cash
	_last_carry = s.carrying
	_rebuild_props()
	_apply_tint()
	_save()   # persist at every meaningful state transition, not only when a flow ends

# ---------- map ----------

func _build_map(id: String, pos: Vector2) -> void:
	map_id = id
	player.position = pos
	_rebuild_props()
	_apply_tint()
	_save()
	fade.color.a = 1.0
	create_tween().tween_property(fade, "color:a", 0.0, 0.25)

func _rebuild_props() -> void:
	for c in world.get_children():
		c.queue_free()
	for n in _gen:
		if is_instance_valid(n):
			n.queue_free()
	_gen.clear()
	_fireplace = null
	bg.texture = Art.tex(Maps.bg_name(map_id))
	var sb := StaticBody2D.new()
	world.add_child(sb)
	for r in Maps.SOLIDS:
		_solid(sb, r)
	props = Maps.props(map_id, Game.state)
	for p in props:
		var r: Rect2 = p["rect"]
		var node: Node2D
		if p["kind"] == "actor":
			var cs := CharacterSprite.new()
			cs.setup(p["tex"])
			cs.position = Vector2(r.get_center().x, r.end.y)
			if p["tex"] == "char_eleanor":
				cs.modulate = Color(1, 1, 1, 0.8)
				var tw := cs.create_tween().set_loops()
				tw.tween_property(cs, "offset:y", -49.0, 1.2)
				tw.tween_property(cs, "offset:y", -47.0, 1.2)
			node = cs
		else:
			var t := Art.tex(p["tex"])
			var sp := Sprite2D.new()
			sp.texture = t
			sp.centered = false
			sp.offset = Vector2(-t.get_width() / 2.0, -t.get_height())
			sp.position = Vector2(r.get_center().x, r.end.y)
			if String(p["tex"]).begins_with("fireplace"):
				_fireplace = sp
			node = sp
		actors.add_child(node)
		_gen.append(node)
		if p["solid"]:
			_solid(sb, r)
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
	for l in Maps.lights(map_id, Game.state):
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
	if map_id == "memory_103":
		tint.color = Color(0.45, 0.75, 0.72)
	else:
		tint.color = [Color(1, 0.97, 0.9), Color(1, 1, 1), Color(0.78, 0.64, 0.66), Color(0.34, 0.4, 0.6)][Game.state.phase]
	_rebuild_lights()
	_apply_audio()

func _apply_audio() -> void:
	if map_id == "memory_103":
		Audio.play_music("memory")
	elif Game.state.phase == Balance.NIGHT:
		Audio.play_music("night")
	else:
		Audio.play_music("day")
	Audio.ambience(-24.0 if map_id == "owner" else -17.0, map_id == "owner")

func _go(target: String) -> void:
	var from := map_id
	Audio.sfx("door")
	_build_map(target, Maps.spawn_from(target, from))

# ---------- effects (honor accessibility settings) ----------

func _flash() -> void:
	var tw := create_tween()
	if bool(Game.state.settings.get("reduce_flashes", false)):
		tw.tween_property(flash_rect, "color:a", 0.18, 0.6)   # slow dim instead of a flash
		tw.tween_property(flash_rect, "color:a", 0.0, 0.9)
	else:
		tw.tween_property(flash_rect, "color:a", 0.85, 0.05)
		tw.tween_property(flash_rect, "color:a", 0.0, 0.35)

func _shake(amount: float, dur: float) -> void:
	if bool(Game.state.settings.get("reduce_shake", false)):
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
	player.frozen = Game.busy() or flow
	nearest = {}
	var best := INF
	for p in props:
		# Props within reach compete by closeness to their intended standing spot, so two
		# neighbouring props (bed / bedside table) never steal each other's prompt.
		if _distance_to_rect(player.position, p["rect"]) > REACH:
			continue
		var d := player.position.distance_to(p["stand"])
		if d < best:
			best = d
			nearest = p
	var showing := not nearest.is_empty() and not Game.busy() and not flow
	hud.update_view(Maps.TITLES[map_id], "" if not showing else "[E] " + String(nearest["label"]))
	hint.visible = showing
	if showing:
		hint.text = String(nearest["label"])
		var rr: Rect2 = nearest["rect"]
		hint.position = Vector2(rr.get_center().x - hint.size.x / 2.0, rr.position.y - 14)
	var plist: Array = []
	for p in props:
		plist.append({"id": p["id"], "label": p["label"], "stand": [p["stand"].x, p["stand"].y]})
	Game.debug_world = {"map": map_id, "player": [player.position.x, player.position.y], "props": plist,
		"lane": Maps.LANE_Y, "flow": flow, "dialog": Game.debug_world.get("dialog", {}), "toast": Game.debug_world.get("toast", "")}
	if Game.debug_world["dialog"].is_empty():
		Game.debug_world.erase("dialog")

func _process(delta: float) -> void:
	_flicker += delta
	if _fireplace != null and _flicker > 0.22:
		_flicker = 0.0
		_fireplace.texture = Art.tex("fireplace_%d" % (randi() % 2))

func _unhandled_input(event: InputEvent) -> void:
	if Game.busy() or flow:
		return
	if event.is_action_pressed("interact") and not nearest.is_empty():
		get_viewport().set_input_as_handled()
		flow = true
		await _interact(nearest)
		flow = false
		_save()
	elif event.is_action_pressed("advance"):
		_run(_advance)
	elif event.is_action_pressed("ledger"):
		_run(_open_ledger)
	elif event.is_action_pressed("cancel"):
		_run(_menu)

func _run(f: Callable) -> void:
	flow = true
	await f.call()
	flow = false
	_save()

# ---------- helpers ----------

func _say(text: String, speaker := "") -> void:
	await box.ask(speaker, text)

func _play(id: String) -> void:
	var node_id := id
	while node_id != "":
		var n := Content.dialogue(node_id)
		if n.is_empty():
			return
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
	match a:
		"begin_memory":
			if Game.state.begin_memory()["ok"]:
				_go("memory_103")
		"resolve":
			Game.state.resolve_memory(true)

func _advance() -> void:
	var r := Game.state.advance_phase()
	if r["ok"] and r.get("night", false) and r.get("haunt", false):
		Audio.sfx("bell", "[The reception bell rings, once]", -2.0)
		_shake(2.0, 0.3)
		await _play("haunt_bell")

func _open_ledger() -> void:
	await box.ask("Guest ledger", "\n".join(Game.state.ledger_lines()), ["Close"])

func _menu() -> void:
	while true:
		var st := Game.state.settings
		var i: int = await box.ask("Paused", "", ["Save game", "Export save file", "Import save file",
			"Reduce flashes: " + ("ON" if st["reduce_flashes"] else "off"),
			"Reduce screen shake: " + ("ON" if st["reduce_shake"] else "off"),
			"Sound captions: " + ("ON" if st["captions"] else "off"),
			"Sound: " + ("ON" if st.get("sound", true) else "off"),
			"Quit to title", "Resume"])
		match i:
			0:
				_save()
				Game.toast.emit("Game saved.")
				return
			1:
				_save()
				Platform.export_text("hollow-hotel-save.json", JSON.stringify(Game.state.to_dict(), "  "))
				Game.toast.emit("Save exported.")
				return
			2:
				Platform.request_import(_on_import_text)
				return
			3: st["reduce_flashes"] = not st["reduce_flashes"]
			4: st["reduce_shake"] = not st["reduce_shake"]
			5: st["captions"] = not st["captions"]
			6:
				st["sound"] = not bool(st.get("sound", true))
				Audio.set_enabled(st["sound"])
			7:
				_save()
				get_tree().change_scene_to_file("res://scenes/Title.tscn")
				return
			_: return

func _on_import_text(text: String) -> void:
	if Game.import_text(text):
		get_tree().reload_current_scene.call_deferred()
		Game.start_mode = "continue"
	else:
		Game.toast.emit("That file is not a valid Hollow Hotel save.")

# ---------- interactions ----------

func _interact(p: Dictionary) -> void:
	var s := Game.state
	match String(p["id"]):
		"door_owner": _go("owner")
		"door_101": _go("room_101")
		"door_103": await _door_103()
		"door_stair":
			await _say("The sealed stairwell. The silver key turns, but the lock inside is older than the key. Whatever lies below will wait for a later chapter." if s.relics.has("silver_key") else "A sealed door. Cold air seeps from underneath.")
		"door_out":
			if map_id == "memory_103":
				s.leave_memory()
				_go("room_103")
			elif map_id == "owner":
				_go("lobby")
			else:
				_go("lobby")
		"desk": await _desk()
		"ledger":
			if s.inspect_clue("clue_ledger")["first"]:
				await _say("Among the old entries, one name repeats every evening in a careful hand: Eleanor Hale, Room 103. Every night, for years. The room is always recorded as empty.")
			await _open_ledger()
		"owner_ledger": await _open_ledger()
		"wallpaper": await _wallpaper()
		"shelf": await _item_source("candle", "A shelf of beeswax candles, slightly dusty.")
		"kettle": await _item_source("tea", "A battered kettle, still faintly warm. It should not be.")
		"guest_waiting": await _check_in()
		"guest_checkout": await _check_out()
		"guest_room": await _room_guest()
		"bed": await _bed()
		"tray": await _tray()
		"lamp": await _furniture_menu("lamp")
		"picture": await _furniture_menu("wall")
		"bedside": await _bedside()
		"mirror": await _mirror()
		"owner_bed": await _sleep()
		"fireplace": await _say("A small fire, always lit by the time you come back. You have stopped asking who lights it.")
		"memory_letter":
			s.inspect_clue("clue_letter")
			await _say(LETTER, "The letter")
		"memory_photo": await _say("The same photograph, only new. Eleanor is laughing at someone out of frame.")
		"eleanor": await _eleanor()
	_apply_tint()

func _door_103() -> void:
	var s := Game.state
	if s.room_condition("room_103") == "locked":
		var i: int = await box.ask("Room 103", "The door is warped and the lock has rusted solid. The room needs real repairs.", ["Repair it (%d coins)" % Balance.ROOM_103_REPAIR, "Not yet"])
		if i == 0:
			s.repair_room("room_103")
		return
	if s.can_enter_memory() and int(s.flags.get("door_beat_day", 0)) != s.day:
		s.flags["door_beat_day"] = s.day
		Audio.sfx("creak", "[A door creaks open by itself]", -3.0)
		_shake(1.5, 0.4)
		await _play("haunt_door")
	_go("room_103")

func _desk() -> void:
	var s := Game.state
	var opts: Array = []
	if s.errand_available():
		opts.append("Run a small errand for the town (+%d coins)" % Balance.ERRAND_REWARD)
	opts.append("Open the guest ledger")
	opts.append("Never mind")
	var i: int = await box.ask("Reception desk", "A brass bell, a rack of keys and a ledger bound in cracked leather." + ("" if s.errand_available() else " No more errands today."), opts)
	var choice: String = opts[i]
	if choice.begins_with("Run"):
		s.do_errand()
	elif choice.begins_with("Open"):
		await _open_ledger()

func _wallpaper() -> void:
	var s := Game.state
	if s.inspect_clue("clue_photo")["first"]:
		await _say("A strip of wallpaper has peeled away. Behind it, wedged in the plaster, is a photograph: a woman at a piano in a grand ballroom. On the back, in faded ink: Eleanor, Room 103.")
		Game.toast.emit("Photograph found. Bring it to Room 103 once it is repaired.")
	else:
		await _say("Peeling wallpaper, and the empty hollow where the photograph used to be.")

func _item_source(item: String, flavor: String) -> void:
	var s := Game.state
	var name: String = Content.data()["items"][item]
	if s.carrying == "":
		var i: int = await box.ask("", flavor, ["Take " + name, "Leave it"])
		if i == 0:
			s.take_item(item)
	elif s.carrying == item:
		var i2: int = await box.ask("", "You are carrying " + name + ".", ["Put it back", "Keep it"])
		if i2 == 0:
			s.put_back_item()
	else:
		await _say("Your hands are full. (Put your item back at its shelf, or deliver it.)")

func _check_in() -> void:
	var s := Game.state
	var g := Content.guest(s.arrival["guest"])
	var text := "\"%s\"\nRequest: %s\nPrefers a %s room." % [g["greeting"], g["request"]["text"], g["pref"]]
	var ready := s.ready_rooms()
	if ready.is_empty():
		await _say(text + "\n(No room is ready. Clean and restock one first.)", g["name"])
		return
	var opts: Array = []
	for r: String in ready:
		var tr: String = ", ".join(s.room_traits(r))
		opts.append("Show to %s%s" % [r.replace("_", " ").capitalize(), (" (" + tr + ")") if tr != "" else ""])
	opts.append("Not yet")
	var i: int = await box.ask(g["name"], text, opts)
	if i < ready.size():
		s.assign_guest(ready[i])

func _check_out() -> void:
	var s := Game.state
	var pend := s.pending_checkouts()
	if pend.is_empty():
		return
	var sid: String = pend[0]
	var g := Content.guest(s.stays[sid]["guest"])
	var net := s.stay_net(sid)
	var i: int = await box.ask(g["name"], "\"Thank you for the stay.\"\nBill settled: +%d coins." % net, ["Settle the bill", "Not yet"])
	if i == 0:
		s.checkout(sid)

func _room_guest() -> void:
	var s := Game.state
	var st := s.stay_in_room(map_id)
	if st.is_empty():
		return
	var g := Content.guest(st["guest"])
	if s.carrying == st["request_item"] and not st["request_done"]:
		s.deliver_item(map_id)
		await _say("\"Just what I wanted. Thank you.\"", g["name"])
	elif st["request_done"]:
		await _say("\"This room is perfect.\"", g["name"])
	else:
		await _say("\"%s\" (Find it in the lobby.)" % g["request"]["text"], g["name"])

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
		ids.append(id)
		var mark := "" if s.owned_furniture.has(id) else " (%d coins)" % f["cost"]
		var cur := " [placed]" if s.rooms[map_id]["furniture"][slot] == id else ""
		var tr: String = (" - " + str(f["trait"])) if f["trait"] != "" else ""
		opts.append(f["name"] + tr + mark + cur)
	opts.append("Never mind")
	var i: int = await box.ask("Decor", "Guests like rooms that match their taste.", opts)
	if i < ids.size():
		s.set_furniture(map_id, ids[i])

func _bedside() -> void:
	var s := Game.state
	if map_id == "room_103" and bool(s.flags.get("photo_taken", false)) and not bool(s.flags.get("photo_placed", false)):
		var i: int = await box.ask("Bedside table", "Set Eleanor's photograph here?", ["Place the photograph", "Not yet"])
		if i == 0:
			s.place_photo()
	elif map_id == "room_103" and bool(s.flags.get("photo_placed", false)):
		await _say("Eleanor at the piano. The photograph seems warmer than the room around it.")
	else:
		await _say("A bedside table with a faint ring where a glass once stood.")

func _mirror() -> void:
	var s := Game.state
	if s.can_enter_memory():
		Audio.sfx("sting", "[A low, wrong chord. The air goes cold]", -3.0)
		_flash()
		_shake(3.0, 0.5)
		await _play("haunt_mirror")
	else:
		await _say("Your own reflection, tired but pleased. Nothing else.")

func _eleanor() -> void:
	var s := Game.state
	if not s.clues.has("clue_letter"):
		if not bool(s.flags.get("eleanor_met", false)):
			s.flags["eleanor_met"] = true
			await _play("eleanor_1")
		else:
			await _play("eleanor_need_letter")
		return
	await _play("eleanor_decide")
	if s.memory_stage == "resolved":
		await _play("eleanor_gone")
		_go("room_103")

func _sleep() -> void:
	var s := Game.state
	var i: int = await box.ask("Your bed", "End the day and sleep until morning?" + (" Guests who are leaving will be settled." if not s.pending_checkouts().is_empty() else ""), ["Sleep", "Not yet"])
	if i != 0:
		return
	var r := s.sleep()
	if not r["ok"]:
		return
	_save()
	if s.day >= 4 and not s.epilogue_shown:
		s.epilogue_shown = true
		await _play("epilogue")
