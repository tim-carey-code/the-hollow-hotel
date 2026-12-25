class_name Hud
extends CanvasLayer

signal ledger_pressed
signal menu_pressed
signal requests_pressed

var _top: Label
var _clock: Label
var _clock_icon: TextureRect
var _clock_icons: Array[Texture2D] = []
var _bottom: Label
var _prompt: Label
var _toast: Label
var _toast_time := 0.0
var _requests: Button
var _ledger_btn: Button
var _menu_btn: Button
var _carry: Label
var _label_device := Glyphs.KEYBOARD   # relabel the shortcut buttons when the input device changes
var board: RequestBoard
var board_open := false

func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.theme = UiTheme.make()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 8
	bar.offset_right = -8
	bar.offset_top = 4
	bar.add_theme_constant_override("separation", 6)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar)
	_clock_icons = [Art.tex("clock_sun"), Art.tex("clock_sun"), Art.tex("clock_lamp"), Art.tex("clock_moon")]
	_clock_icon = TextureRect.new()
	_clock_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_clock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(_clock_icon)
	_clock = Label.new()
	_clock.custom_minimum_size.x = 95
	_clock.add_theme_color_override("font_color", Color("#F4C77D"))
	bar.add_child(_clock)
	_top = Label.new()
	_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bar.add_child(_top)
	_requests = Button.new()
	_requests.text = "Requests 0 (%s)" % Glyphs.label(&"requests")
	_requests.focus_mode = Control.FOCUS_NONE
	_requests.pressed.connect(func() -> void: requests_pressed.emit())
	bar.add_child(_requests)
	_ledger_btn = Button.new()
	_ledger_btn.text = "Ledger (%s)" % Glyphs.label(&"ledger")
	_ledger_btn.focus_mode = Control.FOCUS_NONE
	_ledger_btn.pressed.connect(func() -> void: ledger_pressed.emit())
	bar.add_child(_ledger_btn)
	_menu_btn = Button.new()
	_menu_btn.text = "Menu (%s)" % Glyphs.label(&"cancel")
	_menu_btn.focus_mode = Control.FOCUS_NONE
	_menu_btn.pressed.connect(func() -> void: menu_pressed.emit())
	bar.add_child(_menu_btn)
	_bottom = Label.new()
	_bottom.position = Vector2(8, 338)
	_bottom.size = Vector2(624, 18)
	root.add_child(_bottom)
	_prompt = Label.new()
	_prompt.position = Vector2(8, 320)
	_prompt.size = Vector2(440, 18)
	_prompt.clip_text = true
	_prompt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_prompt.add_theme_color_override("font_color", Color("#F4C77D"))
	root.add_child(_prompt)
	_toast = Label.new()
	_toast.position = Vector2(8, 34)
	_toast.size = Vector2(624, 20)
	_toast.add_theme_color_override("font_color", Color("#83C0BA"))
	root.add_child(_toast)
	_carry = Label.new()
	_carry.position = Vector2(456, 322)
	_carry.size = Vector2(176, 16)
	_carry.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_carry.add_theme_color_override("font_color", Color("#E6D6B6"))
	_carry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_carry)
	board = RequestBoard.new()
	root.add_child(board)
	Game.toast.connect(show_toast)

func show_toast(text: String) -> void:
	if text == "":
		return
	_toast.text = text
	_toast_time = 5.0
	Game.debug_world["toast"] = text

func update_view(map_title: String, prompt: String) -> void:
	var s := Game.state
	_carry.text = "" if s.carrying == "" else "Carrying: %s" % Content.item_name(s.carrying)
	_clock_icon.texture = _clock_icons[s.phase]
	_clock.text = "%s %s" % [s.clock(), s.phase_name()]
	var late := Haunting.late_now(s)
	_clock.add_theme_color_override("font_color", Color("#E8963C") if late else Color("#F4C77D"))
	Game.debug_world["clock_late"] = late
	_top.text = "Day %d   Coins: %d   [%s]" % [s.day, s.cash, map_title]
	_bottom.text = "Next: " + s.objective()
	_prompt.text = prompt
	_requests.text = "Requests %d (%s)" % [Requests.open_count(s), Glyphs.label(&"requests")]
	board.visible = board_open and not Game.busy()
	if not board.visible and board.has_focus():
		board.release_focus()
	Game.debug_world["board_open"] = board.visible
	if board.visible:
		board.refresh(s)

func toggle_board() -> void:
	if Game.busy():
		return
	board_open = not board_open
	board.visible = board_open and not Game.busy()
	if board_open:
		Audio.sfx("board_pin")
		board.grab_focus()
	elif board.has_focus():
		board.release_focus()

func close_board() -> void:
	board_open = false
	board.visible = false
	if board.has_focus():
		board.release_focus()

func requests_label() -> String:
	return _requests.text

func layout_debug() -> Dictionary:
	var p := _prompt.get_global_rect()
	var c := _carry.get_global_rect()
	var b := board.get_global_rect()
	var r := _requests.get_global_rect()
	return {"prompt": [p.position.x, p.position.y, p.size.x, p.size.y],
		"carry": [c.position.x, c.position.y, c.size.x, c.size.y],
		"board": [b.position.x, b.position.y, b.size.x, b.size.y],
		"requests": [r.position.x, r.position.y, r.size.x, r.size.y]}

func _process(delta: float) -> void:
	if _label_device != Glyphs.last_device:
		# The player switched keyboard <-> gamepad: swap the shortcut labels live.
		_label_device = Glyphs.last_device
		_ledger_btn.text = "Ledger (%s)" % Glyphs.label(&"ledger")
		_menu_btn.text = "Menu (%s)" % Glyphs.label(&"cancel")
		_requests.text = "Requests %d (%s)" % [Requests.open_count(Game.state), Glyphs.label(&"requests")]
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			_toast.text = ""
