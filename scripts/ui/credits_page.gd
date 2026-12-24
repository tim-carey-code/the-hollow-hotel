class_name CreditsPage
extends CanvasLayer
## Release credits and the short human-readable licence/disclosure note.
## Opened from the title: `await CreditsPage.open(parent)`.

signal closed

var _scroll: ScrollContainer

static func open(parent: Node) -> void:
	var page := CreditsPage.new()
	parent.add_child(page)
	await page.closed
	page.queue_free()

func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.ui_open += 1
	Game.debug_world["credits_page"] = true
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.055, 0.08, 0.85)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.theme = UiTheme.make()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(460, 250)
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var title := Label.new()
	title.text = "Credits"
	UiTheme.set_font(title, 16)
	title.add_theme_color_override("font_color", Color("#F4C77D"))
	v.add_child(title)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_scroll)
	var body := Label.new()
	body.text = "\n".join([
		"THE HOLLOW HOTEL",
		"",
		"Game, writing and direction: Tim",
		"Music: Tim, performed and arranged in Reaper",
		"",
		"Code, Aseprite-scripted art, generated draft art and synthesized sound were produced with AI assistance.",
		"Some sound effects use takes made with Stable Audio 3 Small-SFX (Stability AI Community License and Gemma terms) and CC0 recordings; all are listed with their sources in assets/ASSETS.md.",
		"",
		"Engine: Godot Engine (MIT licence).",
		"UI font: Godot's built-in default font.",
		"Art tool: Aseprite.",
		"",
		"Every asset is original or used under its recorded licence. Full provenance is in assets/ASSETS.md.",
		"",
		"Thank you for staying.",
	])
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 430
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(body)
	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(_close)
	v.add_child(back)
	back.grab_focus.call_deferred()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("cancel"):
		_close()
	elif event.is_action_pressed("move_up", true) or event.is_action_pressed("ui_up", true):
		_scroll.scroll_vertical -= 24
	elif event.is_action_pressed("move_down", true) or event.is_action_pressed("ui_down", true):
		_scroll.scroll_vertical += 24
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		_close()
	else:
		return
	get_viewport().set_input_as_handled()

func _close() -> void:
	set_process_input(false)
	Game.debug_world.erase("credits_page")
	await get_tree().process_frame
	Game.ui_open -= 1
	closed.emit()
