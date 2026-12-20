class_name DialogueBox
extends CanvasLayer
## One reusable box for dialogue, choices, menus and the ledger. `await ask(...)` returns
## the chosen option index. All options are focusable buttons: keyboard (W/S/arrows + E/Space/Enter),
## mouse and touch all work.

signal _done(index: int)

var _panel: PanelContainer
var _speaker: Label
var _text: Label
var _opts: VBoxContainer
var _buttons: Array[Button] = []
var _active := false

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.theme = UiTheme.make()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 16
	_panel.offset_right = -16
	_panel.offset_bottom = -12
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_panel.add_child(v)
	_speaker = Label.new()
	_speaker.add_theme_color_override("font_color", Color("#F4C77D"))
	v.add_child(_speaker)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(580, 0)
	v.add_child(_text)
	_opts = VBoxContainer.new()
	_opts.add_theme_constant_override("separation", 2)
	v.add_child(_opts)
	_panel.visible = false

func ask(speaker: String, text: String, options: Array = ["Continue"]) -> int:
	if _active:
		return -1
	_active = true
	Game.ui_open += 1
	_speaker.text = speaker
	_speaker.visible = speaker != ""
	_text.text = text
	_text.visible = text != ""
	for b in _buttons:
		b.queue_free()
	_buttons.clear()
	for i in options.size():
		var b := Button.new()
		b.text = str(options[i])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_pick.bind(i))
		b.focus_entered.connect(_publish.bind(i))
		_opts.add_child(b)
		_buttons.append(b)
	_panel.visible = true
	_buttons[0].grab_focus.call_deferred()
	Game.debug_world["dialog"] = {"speaker": speaker, "text": text, "options": options, "focus": 0}
	var idx: int = await _done
	return idx

func _publish(i: int) -> void:
	if Game.debug_world.has("dialog"):
		Game.debug_world["dialog"]["focus"] = i

func _pick(i: int) -> void:
	if not _active:
		return
	_active = false
	Audio.sfx("click", "", -10.0)
	_panel.visible = false
	Game.debug_world.erase("dialog")
	# Release the UI lock a frame later so the same key press cannot also trigger the world.
	await get_tree().process_frame
	Game.ui_open -= 1
	_done.emit(i)

func _focus_index() -> int:
	for i in _buttons.size():
		if _buttons[i].has_focus():
			return i
	return 0

func _input(event: InputEvent) -> void:
	if not _active or _buttons.is_empty():
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_pick(_focus_index())
	elif event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
		get_viewport().set_input_as_handled()
		_buttons[(_focus_index() + 1) % _buttons.size()].grab_focus()
	elif event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
		get_viewport().set_input_as_handled()
		_buttons[(_focus_index() - 1 + _buttons.size()) % _buttons.size()].grab_focus()
	elif event.is_action_pressed("cancel") and _buttons.size() > 0:
		get_viewport().set_input_as_handled()
		_pick(_buttons.size() - 1)  # last option is always the "back" choice by convention
