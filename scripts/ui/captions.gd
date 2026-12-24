class_name Captions
extends CanvasLayer
## Up to three sound captions at once, each with its own timer, above every flash and fade.

const MAX := 3
const WIDTH := 320.0
var _box: VBoxContainer
var _lines: Array[Dictionary] = []   # {"text", "left", "node"}

func _ready() -> void:
	layer = 40   # flashes and fades are on 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.theme = UiTheme.make()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_box = VBoxContainer.new()
	_box.position = Vector2(8, 56)
	_box.custom_minimum_size.x = WIDTH
	_box.add_theme_constant_override("separation", 2)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_box)
	Audio.caption.connect(show_caption)

static func seconds_for(text: String) -> float:
	return clampf(1.5 + 0.07 * text.length(), 3.0, 8.0)

func show_caption(text: String) -> void:
	for l in _lines:
		if l["text"] == text:   # a repeat refreshes its line
			l["left"] = seconds_for(text)
			return
	while _lines.size() >= MAX:
		_drop(0)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.094, 0.125, 0.88)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	panel.add_theme_stylebox_override("panel", sb)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = WIDTH - 12.0
	label.add_theme_font_size_override("font_size", 16 if Prefs.on("large_captions") else 11)
	panel.add_child(label)
	_box.add_child(panel)
	_lines.append({"text": text, "left": seconds_for(text), "node": panel})
	Game.debug_world["caption"] = text
	_publish()

func _drop(i: int) -> void:
	(_lines[i]["node"] as Node).queue_free()
	_lines.remove_at(i)

func _publish() -> void:
	Game.debug_world["captions"] = _lines.map(func(l: Dictionary) -> String: return l["text"])
	if _lines.is_empty():
		Game.debug_world["caption"] = ""

func rect_debug() -> Array:
	var r := _box.get_global_rect()
	return [r.position.x, r.position.y, r.size.x, r.size.y]

func _process(delta: float) -> void:
	var changed := false
	for i in range(_lines.size() - 1, -1, -1):
		_lines[i]["left"] -= delta
		if _lines[i]["left"] <= 0.0:
			_drop(i)
			changed = true
	if changed:
		_publish()
