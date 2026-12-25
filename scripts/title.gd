extends Control

var _buttons: Array[Button] = []
var _loud: Button
var _message: Label
var _cloud_sig := ""

func _ready() -> void:
	Audio.enter_title()
	Game.debug_world["scene"] = "title"
	theme = UiTheme.make()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("#171820")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# Two columns split around the vertical centre (y=180 in the 640x360 design space):
	# the primary actions end at y=175 and the rest start at y=185, so no button ever
	# sits on the viewport centre, whether or not Continue is present.
	var sep := 4 if Prefs.on("large_text") else 6
	var top := VBoxContainer.new()
	top.anchor_left = 0.5
	top.anchor_right = 0.5
	top.anchor_top = 0.0
	top.anchor_bottom = 0.5
	top.offset_left = -160
	top.offset_right = 160
	top.offset_top = 0
	top.offset_bottom = -5
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.grow_vertical = Control.GROW_DIRECTION_BEGIN
	top.alignment = BoxContainer.ALIGNMENT_END
	top.add_theme_constant_override("separation", sep)
	add_child(top)
	var v := VBoxContainer.new()
	v.anchor_left = 0.5
	v.anchor_right = 0.5
	v.anchor_top = 0.5
	v.anchor_bottom = 1.0
	v.offset_left = -160
	v.offset_right = 160
	v.offset_top = 5
	v.offset_bottom = 0
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_END
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	v.add_theme_constant_override("separation", sep)
	add_child(v)
	var t := Label.new()
	t.text = "THE HOLLOW HOTEL"
	UiTheme.set_font(t, 26)
	t.add_theme_color_override("font_color", Color("#F4C77D"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(t)
	var sub := Label.new()
	sub.text = "Every room has a story. Some of them never checked out."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(sub)
	var use_cloud_menu := CloudSaves.enabled and CloudSaves.is_signed_in()
	var has_save := CloudSaves.can_continue() if use_cloud_menu else SaveManager.has_save()
	var labels := MenuRules.title_labels(has_save, Prefs.on("reduce_loud"), CloudSaves.enabled)
	var primary := ["Continue", "New Game", "Sound and settings"]
	for label: String in labels:
		var cb: Callable
		if label == "Continue":
			cb = func() -> void: _start("continue")
		elif label == "New Game":
			cb = _new_pressed
		elif label == "Cloud Saves":
			cb = _cloud_page
		elif label == "Sound and settings":
			cb = _sound_page
		elif label == "Credits":
			cb = _credits_page
		elif label.begins_with("Reduce sudden loud sounds"):
			cb = func() -> void:
				Prefs.data["reduce_loud"] = not Prefs.on("reduce_loud")
				Prefs.save_file()
				_refresh_loud()
		else:
			cb = _import_pressed
		var box := top if label in primary else v
		if label.begins_with("Reduce sudden loud sounds"):
			# The warning sits immediately above the sound toggle.
			var warn := Label.new()
			warn.text = "This game has sudden sounds."
			warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(warn)
		if label == "Import Save File":
			# A rare action: smaller, narrower and kept away from the visual centre.
			var gap := Control.new()
			gap.custom_minimum_size.y = 8
			box.add_child(gap)
		var b := _btn(box, label, cb)
		if label == "Import Save File":
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			b.custom_minimum_size.x = 190
			UiTheme.set_font(b, 9)
			b.add_theme_color_override("font_color", Color("#A9B8B4"))
		b.focus_entered.connect(_publish_title)
		if label.begins_with("Reduce sudden loud sounds"):
			_loud = b
		_buttons.append(b)
	_message = Label.new()
	_message.text = ""
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.custom_minimum_size = Vector2(320, 16)
	_message.add_theme_color_override("font_color", Color("#83C0BA"))
	v.add_child(_message)
	_refresh_loud()
	if not _buttons.is_empty():
		_buttons[MenuRules.title_default_index(has_save)].grab_focus.call_deferred()
	get_window().size_changed.connect(_publish_later)
	_cloud_sig = _cloud_signature()
	if CloudSaves.enabled:
		CloudSaves.changed.connect(_on_cloud_changed)
	_publish_later()

func _cloud_signature() -> String:
	return "%s|%s|%s" % [CloudSaves.status_key(), CloudSaves.can_continue(), CloudSaves.is_signed_in()]

func _on_cloud_changed() -> void:
	# Cloud status often resolves after the title's first frame. Rebuild the menu
	# when Continue availability changes, unless the Cloud Saves panel owns focus.
	if not is_inside_tree() or Game.busy():
		return
	var sig := _cloud_signature()
	if sig == _cloud_sig:
		return
	_cloud_sig = sig
	get_tree().reload_current_scene.call_deferred()

func _refresh_loud() -> void:
	_loud.text = MenuRules.loud_label(Prefs.on("reduce_loud"))
	_publish_title()

func _show_message(text: String) -> void:
	_message.text = text
	_publish_title()

func _publish_later() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_publish_title()

func _publish_title() -> void:
	var labels: Array[String] = []
	var rects: Array = []
	for b in _buttons:
		labels.append(b.text)
		var r := b.get_global_rect()
		rects.append([r.position.x, r.position.y, r.size.x, r.size.y])
	var focus := -1
	var focused := get_viewport().gui_get_focus_owner()
	for i in _buttons.size():
		if _buttons[i] == focused:
			focus = i
			break
	Game.debug_world["title"] = {"options": labels, "focus": focus, "rects": rects,
		"message": _message.text,
		"cloud_state": CloudSaves.status_key() if CloudSaves.enabled else "disabled",
		"cloud_signed_in": CloudSaves.is_signed_in() if CloudSaves.enabled else false,
		"ui_size": [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y]}

func _sound_page() -> void:
	var back := get_viewport().gui_get_focus_owner()
	await SoundPage.open(self)
	_refresh_loud()
	if back != null:
		back.grab_focus()

func _credits_page() -> void:
	var back := get_viewport().gui_get_focus_owner()
	await CreditsPage.open(self)
	if back != null:
		back.grab_focus()

func _btn(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _cloud_page() -> void:
	await CloudSavesPanel.open(self)
	if is_inside_tree():
		get_tree().reload_current_scene()

func _confirm(title: String, text: String, ok_text: String) -> bool:
	var previous := get_viewport().gui_get_focus_owner()
	var box := DialogueBox.new()
	add_child(box)
	var choice: int = await box.ask(title, text, [ok_text, "Cancel"], 1)
	box.queue_free()
	if previous != null and is_instance_valid(previous) and previous.is_inside_tree():
		previous.grab_focus.call_deferred()
	return choice == 0

func _new_pressed() -> void:
	if CloudSaves.enabled and CloudSaves.is_signed_in():
		if not CloudSaves.is_cloud_scope():
			_show_message(CloudSaves.status_text())
			return
		if CloudSaves.lock_denied or not CloudSaves.lock_ok:
			_show_message(CloudSaves.status_text() if CloudSaves.lock_denied else "Still checking your cloud save. Try again in a moment.")
			return
		if CloudSaves.needs_new_game_confirmation():
			var target := CloudSaves.replacement_target()
			var cloud_day := CloudSaves.cloud_day()
			var ok := await _confirm("Replace cloud save?", "Your cloud save is on Day %d. Starting a new game will replace it after your next save." % cloud_day, "Replace cloud save")
			if not ok:
				return
			if target != CloudSaves.replacement_target():
				_show_message("The save changed while you were choosing. Try again.")
				return
		if not CloudSaves.start_new_game():
			_show_message("Cloud save is not ready. Open Cloud Saves for details.")
			return
	Game.start_mode = "cloud_new" if CloudSaves.enabled and CloudSaves.is_signed_in() else "new"
	get_tree().change_scene_to_file("res://scenes/Hotel.tscn")

func _start(mode: String) -> void:
	if mode == "continue" and CloudSaves.enabled and CloudSaves.is_signed_in():
		var res := CloudSaves.prepare_continue()
		if not bool(res.get("ok", false)):
			_show_message(str(res.get("msg", "Could not open the cloud save.")))
			return
	Game.start_mode = "cloud_continue" if mode == "continue" and CloudSaves.enabled and CloudSaves.is_signed_in() else mode
	get_tree().change_scene_to_file("res://scenes/Hotel.tscn")

func _import_pressed() -> void:
	_show_message("Choose a Hollow Hotel save file.")
	Platform.request_import(_on_import, _on_import_cancel)

func _on_import(text: String) -> void:
	var parsed := Game.validate_import(text)
	if parsed.is_empty():
		_show_message("That file is not a valid Hollow Hotel save.")
		return
	if CloudSaves.enabled and CloudSaves.is_signed_in():
		if not CloudSaves.is_cloud_scope() or not CloudSaves.lock_ok:
			_show_message(CloudSaves.status_text())
			return
		var target := CloudSaves.replacement_target()
		var cloud_day := CloudSaves.cloud_day()
		var description := "Imported save: Day %d." % int(parsed.get("day", 1))
		if CloudSaves.model.revision > 0:
			description += " This replaces your cloud save (Day %d)." % cloud_day
		else:
			description += " Upload it to your cloud save?"
		var ok := await _confirm("Use imported save?", description, "Replace cloud save" if CloudSaves.model.revision > 0 else "Upload imported save")
		if not ok:
			return
		if target != CloudSaves.replacement_target():
			_show_message("The save changed while you were choosing. Try again.")
			return
		var uploaded := CloudSaves.import_into_cloud(text, true)
		if uploaded.is_empty():
			_show_message("The save could not be imported. Your cloud save was not changed.")
			return
		Game.start_mode = "cloud_continue"
		get_tree().change_scene_to_file("res://scenes/Hotel.tscn")
		return
	if Game.import_text(text):
		_start("continue")
	else:
		_show_message("Could not write the imported save. Your progress was not changed.")

func _on_import_cancel() -> void:
	_show_message("Save import cancelled.")

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not Game.busy():
		var f := get_viewport().gui_get_focus_owner()
		if f is Button:
			(f as Button).pressed.emit()
