extends Control

var _buttons: Array[Button] = []
var _loud: Button
var _message: Label

func _ready() -> void:
	Audio.enter_title()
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
	var has_save := SaveManager.has_save()
	var labels := MenuRules.title_labels(has_save, Prefs.on("reduce_loud"))
	var primary := ["Continue", "New Game", "Sound and settings"]
	for label: String in labels:
		var cb: Callable
		if label == "Continue":
			cb = func() -> void: _start("continue")
		elif label == "New Game":
			cb = func() -> void: _start("new")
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
	_publish_later()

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

func _start(mode: String) -> void:
	Game.start_mode = mode
	get_tree().change_scene_to_file("res://scenes/Hotel.tscn")

func _import_pressed() -> void:
	_show_message("Choose a Hollow Hotel save file.")
	Platform.request_import(_on_import, _on_import_cancel)

func _on_import(text: String) -> void:
	if Game.import_text(text):
		_start("continue")
	else:
		_show_message("That file is not a valid Hollow Hotel save.")

func _on_import_cancel() -> void:
	_show_message("Save import cancelled.")

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not Game.busy():
		var f := get_viewport().gui_get_focus_owner()
		if f is Button:
			(f as Button).pressed.emit()
