class_name RequestBoard
extends PanelContainer
## The HUD request board: a quiet, non-focusable panel on the right. The clock keeps
## running while it is open; R or the Requests button toggles it.

const WIDTH := 220.0
const MAX_ROWS := 5

var _list: VBoxContainer

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -WIDTH - 8.0
	offset_right = -8.0
	offset_top = 56.0
	offset_bottom = 56.0
	custom_minimum_size = Vector2(WIDTH, 0.0)
	grow_vertical = Control.GROW_DIRECTION_END
	add_theme_stylebox_override("panel", UiTheme.frame_box())
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_list)
	visible = false

func refresh(s: GameState) -> void:
	for c in _list.get_children():
		c.queue_free()
	var head := Label.new()
	head.text = "REQUESTS"
	head.add_theme_font_size_override("font_size", 8)
	head.add_theme_color_override("font_color", Color("#F4C77D"))
	_list.add_child(head)
	var rows := Requests.board_rows(s)
	if rows.is_empty():
		var empty := Label.new()
		empty.text = "Nothing on the board. Guests ask when they check in, at 16:00 and at 19:00."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.custom_minimum_size.x = 196.0
		empty.add_theme_font_size_override("font_size", 8)
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_list.add_child(empty)
		return
	for i in mini(rows.size(), MAX_ROWS):
		_list.add_child(_row(rows[i]))
		if i < mini(rows.size(), MAX_ROWS) - 1:
			var rule := ColorRect.new()
			rule.color = Color(0.42, 0.32, 0.24, 0.55)
			rule.custom_minimum_size = Vector2(0, 1)
			rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_list.add_child(rule)
	if rows.size() > MAX_ROWS:
		var more := Label.new()
		more.text = "+%d more in the ledger" % (rows.size() - MAX_ROWS)
		more.add_theme_font_size_override("font_size", 8)
		more.add_theme_color_override("font_color", Color("#83C0BA"))
		_list.add_child(more)

func _line(text: String, color: String, size: int = 8) -> Label:
	var l := Label.new()
	l.text = text
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(color))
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
	text.add_child(_line("%s · %s" % [r["guest"], r["room"]], "#F4C77D"))
	text.add_child(_line(String(r["what"]), "#E6D6B6"))
	text.add_child(_line(String(r["where"]), "#A9B8B4"))
	text.add_child(_line(String(r["deadline"]), "#83C0BA"))
	return row
