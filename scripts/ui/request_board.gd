class_name RequestBoard
extends PanelContainer
## The HUD request board: a panel on the right. The clock keeps running while it is
## open; R or the Requests button toggles it, and keyboard focus can sit on it so
## Escape closes it and its focus ring is visible.

const MAX_ROWS := 5

var _list: VBoxContainer
var _ring: Control

class FocusRing extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#F4C77D"), false, 2.0)

static func board_width() -> float:
	return 260.0 if Prefs.on("large_text") else 220.0

func _apply_layout(width: float) -> void:
	offset_left = -width - 8.0
	offset_right = -8.0
	custom_minimum_size.x = width

func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	var width := board_width()
	_apply_layout(width)
	offset_top = 56.0
	offset_bottom = 56.0
	grow_vertical = Control.GROW_DIRECTION_END
	add_theme_stylebox_override("panel", UiTheme.frame_box())
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_list)
	_ring = FocusRing.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.visible = false
	add_child(_ring)
	focus_entered.connect(func() -> void:
		_ring.visible = true
		Game.debug_world["board_focus"] = true)
	focus_exited.connect(func() -> void:
		_ring.visible = false
		Game.debug_world["board_focus"] = false)
	visible = false

func refresh(s: GameState) -> void:
	var width := board_width()
	_apply_layout(width)
	for c in _list.get_children():
		c.queue_free()
	var head := Label.new()
	head.text = "REQUESTS"
	UiTheme.set_font(head, 8)
	head.add_theme_color_override("font_color", Contrast.BOARD_TITLE)
	_list.add_child(head)
	var rows := Requests.board_rows(s)
	if rows.is_empty():
		var empty := Label.new()
		empty.text = "Nothing on the board. Guests ask when they check in, at 16:00 and at 19:00."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.custom_minimum_size.x = width - 24.0
		UiTheme.set_font(empty, 8)
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_list.add_child(empty)
		return
	var cap := 3 if Prefs.on("large_text") else MAX_ROWS
	for i in mini(rows.size(), cap):
		_list.add_child(_row(rows[i]))
		if i < mini(rows.size(), cap) - 1:
			var rule := ColorRect.new()
			rule.color = Color(0.42, 0.32, 0.24, 0.55)
			rule.custom_minimum_size = Vector2(0, 1)
			rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_list.add_child(rule)
	if rows.size() > cap:
		var more := Label.new()
		more.text = "+%d more in the ledger" % (rows.size() - cap)
		UiTheme.set_font(more, 8)
		more.add_theme_color_override("font_color", Contrast.BOARD_DEADLINE)
		_list.add_child(more)

## Reapply the panel size and offsets after the Larger text setting changes.
func refresh_layout() -> void:
	var width := board_width()
	_apply_layout(width)
	if _list != null and is_instance_valid(_list):
		refresh(Game.state)

func _line(text: String, color: Color, size: int = 8) -> Label:
	var l := Label.new()
	l.text = text
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.set_font(l, size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _row(r: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(32, 32)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pic.stretch_mode = TextureRect.STRETCH_KEEP
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pname := Content.portrait_for(String(r["guest"]))
	if pname != "":
		var atlas := AtlasTexture.new()
		atlas.atlas = Art.tex(pname)
		atlas.region = Rect2(16, 16, 32, 32)
		pic.texture = atlas
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	row.add_child(text)
	text.add_child(_line("%s · %s" % [r["guest"], r["room"]], Contrast.BOARD_TITLE))
	text.add_child(_line(String(r["what"]), Contrast.BOARD_BODY))
	text.add_child(_line(String(r["where"]), Contrast.BOARD_MUTED))
	text.add_child(_line(String(r["deadline"]), Contrast.BOARD_DEADLINE))
	return row
