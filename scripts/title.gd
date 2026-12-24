extends Control

var _loud: Button

func _ready() -> void:
	theme = UiTheme.make()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("#171820")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(320, 0)
	v.add_theme_constant_override("separation", 6)
	center.add_child(v)
	var t := Label.new()
	t.text = "THE HOLLOW HOTEL"
	UiTheme.set_font(t, 26)
	t.add_theme_color_override("font_color", Color("#F4C77D"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sub := Label.new()
	sub.text = "Every room has a story. Some of them never checked out."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var first: Button = null
	if SaveManager.has_save():
		first = _btn(v, "Continue", func() -> void: _start("continue"))
	var nb := _btn(v, "New Game", func() -> void: _start("new"))
	if first == null:
		first = nb
	_btn(v, "Import Save File", func() -> void: Platform.request_import(_on_import))
	_btn(v, "Sound and settings", _sound_page)
	_btn(v, "Credits", _credits_page)
	var warn := Label.new()
	warn.text = "This game has sudden sounds."
	warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(warn)
	_loud = _btn(v, "", func() -> void:
		Prefs.data["reduce_loud"] = not Prefs.on("reduce_loud")
		Prefs.save_file()
		_refresh_loud())
	_refresh_loud()
	first.grab_focus.call_deferred()

func _refresh_loud() -> void:
	_loud.text = "Reduce sudden loud sounds: " + ("ON" if Prefs.on("reduce_loud") else "off")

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

func _on_import(text: String) -> void:
	if Game.import_text(text):
		_start("continue")

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not Game.busy():
		var f := get_viewport().gui_get_focus_owner()
		if f is Button:
			(f as Button).pressed.emit()
