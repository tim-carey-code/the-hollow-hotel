class_name DialogueBox
extends CanvasLayer
## One reusable box for dialogue, choices, menus and the ledger. `await ask(...)` returns
## the chosen option index. All options are focusable buttons: keyboard (W/S/arrows + E/Space/Enter),
## gamepad (stick/D-pad + A/B) and mouse/touch all work.

signal _done(index: int)

var _panel: PanelContainer
var _speaker: Label
var _plate: PanelContainer
var _portrait: TextureRect
var _portrait_tex := ""
const PORTRAIT_MIN_HEIGHT := 400   # window pixels; below this the portrait hides (844x390 phones)
var _text: Label
var _scroll: ScrollContainer
var _hint: Label
var _speaker_base := ""
const MAX_TEXT_H := 210.0
var _opts: VBoxContainer
var _buttons: Array[Button] = []
var _published_focus := 0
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
	_panel.add_theme_stylebox_override("panel", UiTheme.frame_box())
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 16
	_panel.offset_right = -16
	_panel.offset_bottom = -12
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_panel.add_child(row)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(64, 64)
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.visible = false
	row.add_child(_portrait)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	_plate = PanelContainer.new()
	_plate.add_theme_stylebox_override("panel", UiTheme.nameplate_box())
	_plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(_plate)
	_speaker = Label.new()
	_speaker.add_theme_color_override("font_color", Color("#F4C77D"))
	_plate.add_child(_speaker)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(500, 0)
	v.add_child(_scroll)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(490, 0)
	_scroll.add_child(_text)
	_hint = Label.new()
	_hint.add_theme_color_override("font_color", Color("#E6D6B6"))
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.visible = false
	v.add_child(_hint)
	_opts = VBoxContainer.new()
	_opts.add_theme_constant_override("separation", 2)
	v.add_child(_opts)
	_panel.visible = false
	_panel.resized.connect(_publish_panel_rect)
	get_window().size_changed.connect(_refresh_portrait)

func ask(speaker: String, text: String, options: Array = ["Continue"], default_focus: int = 0) -> int:
	if _active:
		return -1
	_active = true
	Game.ui_open += 1
	_speaker_base = speaker
	_speaker.text = speaker
	_plate.visible = speaker != ""
	_portrait_tex = Content.portrait_for(speaker)
	_refresh_portrait()
	_text.text = text
	_scroll.visible = text != ""
	_scroll.custom_minimum_size.y = 0.0
	_scroll.scroll_vertical = 0
	_hint.visible = false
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
	var focus := 0
	if not options.is_empty():
		focus = clampi(default_focus, 0, options.size() - 1)
		_published_focus = focus
		_buttons[focus].grab_focus.call_deferred()
	Game.debug_world["dialog"] = {"speaker": speaker, "text": text, "options": options, "focus": focus,
		"portrait": _portrait.visible, "portrait_tex": _portrait_tex,
		"scrollable": false, "scroll_hint": false}
	_fit_text()
	var idx: int = await _done
	return idx


func _refresh_portrait() -> void:
	## Portrait slot: a named speaker with a drawn 64x64 bust, and only on windows tall enough for it.
	var tall := DisplayServer.window_get_size().y >= PORTRAIT_MIN_HEIGHT
	_portrait.visible = _portrait_tex != "" and tall
	if _portrait_tex != "":
		_portrait.texture = Art.tex(_portrait_tex)
	_scroll.custom_minimum_size.x = 500.0 if _portrait.visible else 572.0
	_text.custom_minimum_size.x = 490.0 if _portrait.visible else 562.0
	if Game.debug_world.has("dialog"):
		Game.debug_world["dialog"]["portrait"] = _portrait.visible

func _fit_text() -> void:
	## Long text (the ledger) scrolls inside a capped area instead of growing off the screen.
	await get_tree().process_frame
	if not _active:
		return
	var h := _text.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = minf(h, MAX_TEXT_H)
	var scrollable := h > MAX_TEXT_H
	_speaker.text = _speaker_base
	_hint.text = "(%s to scroll)" % Glyphs.label(&"scroll")
	_hint.visible = scrollable
	if Game.debug_world.has("dialog"):
		Game.debug_world["dialog"]["scrollable"] = scrollable
		Game.debug_world["dialog"]["scroll_hint"] = _hint.visible
	# Containers sort children deferred; wait for the panel to take its settled size
	# before publishing the rect the audit checks.
	await get_tree().process_frame
	await get_tree().process_frame
	if not _active:
		return
	_publish_panel_rect()

func _publish_panel_rect() -> void:
	if not _active or not Game.debug_world.has("dialog"):
		return
	var pr := _panel.get_global_rect()
	Game.debug_world["dialog"]["panel_rect"] = [pr.position.x, pr.position.y, pr.size.x, pr.size.y]

func _scrollable() -> bool:
	return _scroll.visible and _scroll.get_v_scroll_bar().max_value > _scroll.get_v_scroll_bar().page + 1.0

func _publish(i: int) -> void:
	_published_focus = i
	if Game.debug_world.has("dialog"):
		Game.debug_world["dialog"]["focus"] = i

func _pick(i: int) -> void:
	if not _active:
		return
	_active = false
	Audio.sfx("click")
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
	# Focus lost (e.g. to a HUD control while a menu is open): fall back to the last
	# published option rather than option 0, which would silently pick the first entry.
	if _buttons.is_empty():
		return 0
	return clampi(_published_focus, 0, _buttons.size() - 1)

func _input(event: InputEvent) -> void:
	if not _active or _buttons.is_empty():
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_pick(_focus_index())
	elif _buttons.size() == 1 and _scrollable() and (event.is_action_pressed("move_down") or event.is_action_pressed("ui_down") or event.is_action_pressed("move_up") or event.is_action_pressed("ui_up")):
		get_viewport().set_input_as_handled()
		var dir := 1 if (event.is_action_pressed("move_down") or event.is_action_pressed("ui_down")) else -1
		_scroll.scroll_vertical += dir * 48
	elif event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
		get_viewport().set_input_as_handled()
		_buttons[(_focus_index() + 1) % _buttons.size()].grab_focus()
	elif event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
		get_viewport().set_input_as_handled()
		_buttons[(_focus_index() - 1 + _buttons.size()) % _buttons.size()].grab_focus()
	elif event.is_action_pressed("cancel") and _buttons.size() > 0:
		get_viewport().set_input_as_handled()
		_pick(_buttons.size() - 1)  # last option is always the "back" choice by convention
