class_name SoundPage
extends CanvasLayer
## "Sound and settings", opened from the title and the pause menu: `await SoundPage.open(parent)`.
## Up/Down (or W/S) moves, Left/Right (or A/D) changes a volume, E/Enter/Space toggles, Esc closes.

signal closed

const SLIDERS := [["master", "Master volume"], ["music", "Music"], ["ambience", "Ambience"], ["sfx", "Effects"], ["ui", "Interface"]]
const TOGGLES := [["sound", "Sound"], ["reduce_loud", "Reduce sudden loud sounds"], ["captions", "Sound captions"],
	["large_captions", "Larger captions"], ["large_text", "Larger text"], ["mute_hidden", "Mute when the tab is hidden"]]

var _rows: Array[Control] = []
var _ids: Array[String] = []
var _panel: PanelContainer

static func open(parent: Node) -> void:
	var page := SoundPage.new()
	parent.add_child(page)
	await page.closed
	page.queue_free()

func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.ui_open += 1
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.055, 0.08, 0.8)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.theme = UiTheme.make()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	center.add_child(_panel)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 380
	v.add_theme_constant_override("separation", 2)
	_panel.add_child(v)
	var title := Label.new()
	title.text = "Sound and settings"
	title.add_theme_color_override("font_color", Color("#F4C77D"))
	v.add_child(title)
	for pair: Array in SLIDERS:
		_add_slider(v, pair[0], pair[1])
	for pair: Array in TOGGLES:
		_add_toggle(v, pair[0], pair[1])
	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(_close)
	v.add_child(back)
	_register(back, "back")
	_rows[0].grab_focus.call_deferred()

func _register(c: Control, id: String) -> void:
	_rows.append(c)
	_ids.append(id)
	c.focus_entered.connect(_publish)

func _add_slider(v: Node, key: String, text: String) -> void:
	var row := HBoxContainer.new()
	v.add_child(row)
	var name_label := Label.new()
	name_label.text = text
	name_label.custom_minimum_size.x = 110
	row.add_child(name_label)
	var slider := HSlider.new()
	slider.max_value = 100
	slider.step = 5
	slider.value = roundf(Prefs.volume(key) * 100.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var pct := Label.new()
	pct.custom_minimum_size.x = 40
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct.text = "%d%%" % int(slider.value)
	row.add_child(pct)
	slider.value_changed.connect(func(x: float) -> void:
		pct.text = "%d%%" % int(x)
		_store(key, x / 100.0)
		if key != "music" and key != "ambience":
			Audio.sfx("click" if key != "sfx" else "coin"))
	slider.focus_entered.connect(func() -> void: name_label.add_theme_color_override("font_color", Color("#F4C77D")))
	slider.focus_exited.connect(func() -> void: name_label.remove_theme_color_override("font_color"))
	_register(slider, key)

func _add_toggle(v: Node, key: String, text: String) -> void:
	var b := Button.new()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var label := func() -> void: b.text = "%s: %s" % [text, "ON" if Prefs.on(key) else "off"]
	label.call()
	b.pressed.connect(func() -> void:
		_store(key, not Prefs.on(key))
		label.call())
	v.add_child(b)
	_register(b, key)

func _store(key: String, value: Variant) -> void:
	Prefs.data[key] = value
	Prefs.save_file()
	if key == "large_text":
		UiTheme.refresh_all(get_tree().root)
	Audio.apply_prefs()
	_publish()

func _publish() -> void:
	Game.debug_world["sound_page"] = _ids[_focus()]
	var r := _panel.get_global_rect()
	Game.debug_world["sound_page_rect"] = [r.position.x, r.position.y, r.size.x, r.size.y]

func _focus() -> int:
	for i in _rows.size():
		if _rows[i].has_focus():
			return i
	return 0

func _close() -> void:
	set_process_input(false)
	Game.debug_world.erase("sound_page")
	# As in DialogueBox: hold the UI lock one more frame so this key press can't also reach the world.
	await get_tree().process_frame
	Game.ui_open -= 1
	closed.emit()

func _input(event: InputEvent) -> void:
	var move := 0
	if event.is_action_pressed("move_down", true) or event.is_action_pressed("ui_down", true):
		move = 1
	elif event.is_action_pressed("move_up", true) or event.is_action_pressed("ui_up", true):
		move = -1
	var row := _rows[_focus()]
	if move != 0:
		_rows[posmod(_focus() + move, _rows.size())].grab_focus()
	elif event.is_action_pressed("cancel"):
		_close()
	elif event.is_action_pressed("move_left", true) or event.is_action_pressed("ui_left", true):
		if row is HSlider:
			(row as HSlider).value -= 5
	elif event.is_action_pressed("move_right", true) or event.is_action_pressed("ui_right", true):
		if row is HSlider:
			(row as HSlider).value += 5
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		if row is Button:
			(row as Button).pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()
