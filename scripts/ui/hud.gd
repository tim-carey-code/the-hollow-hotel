class_name Hud
extends CanvasLayer

signal advance_pressed
signal ledger_pressed
signal menu_pressed

var _top: Label
var _bottom: Label
var _prompt: Label
var _toast: Label
var _toast_time := 0.0
var _cap: Label
var _cap_time := 0.0

func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.theme = UiTheme.make()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_top = Label.new()
	_top.position = Vector2(8, 4)
	root.add_child(_top)
	var bar := HBoxContainer.new()
	bar.position = Vector2(400, 4)
	bar.add_theme_constant_override("separation", 4)
	root.add_child(bar)
	for pair: Array in [["Advance (Tab)", advance_pressed], ["Ledger (J)", ledger_pressed], ["Menu (Esc)", menu_pressed]]:
		var b := Button.new()
		b.text = pair[0]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void: (pair[1] as Signal).emit())
		bar.add_child(b)
	_bottom = Label.new()
	_bottom.position = Vector2(8, 338)
	_bottom.size = Vector2(624, 18)
	root.add_child(_bottom)
	_prompt = Label.new()
	_prompt.position = Vector2(8, 320)
	_prompt.add_theme_color_override("font_color", Color("#F4C77D"))
	root.add_child(_prompt)
	_toast = Label.new()
	_toast.position = Vector2(8, 34)
	_toast.size = Vector2(624, 20)
	_toast.add_theme_color_override("font_color", Color("#83C0BA"))
	root.add_child(_toast)
	_cap = Label.new()
	_cap.position = Vector2(8, 58)
	_cap.size = Vector2(624, 20)
	_cap.add_theme_color_override("font_color", Color("#E6D6B6"))
	root.add_child(_cap)
	Game.toast.connect(show_toast)

func show_toast(text: String) -> void:
	if text == "":
		return
	_toast.text = text
	_toast_time = 5.0
	Game.debug_world["toast"] = text

func show_caption(text: String) -> void:
	_cap.text = text
	_cap_time = 4.0

func update_view(map_title: String, prompt: String) -> void:
	var s := Game.state
	var carry := "" if s.carrying == "" else "   Carrying: %s" % Content.data()["items"][s.carrying]
	_top.text = "Day %d  %s %s   Coins: %d%s   [%s]" % [s.day, s.phase_name(), s.clock(), s.cash, carry, map_title]
	_bottom.text = "Next: " + s.objective()
	_prompt.text = prompt

func _process(delta: float) -> void:
	if _cap_time > 0.0:
		_cap_time -= delta
		if _cap_time <= 0.0:
			_cap.text = ""
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			_toast.text = ""
