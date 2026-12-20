class_name UiTheme
## Shared cozy-gothic UI theme from the plan palette.

static func make() -> Theme:
	var t := Theme.new()
	t.default_font_size = 11
	t.set_color("font_color", "Label", Color("#E6D6B6"))
	t.set_color("font_outline_color", "Label", Color("#171820"))
	t.set_constant("outline_size", "Label", 3)
	for btn_state: String in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": Color("#394452"), "hover": Color("#624052"), "pressed": Color("#793943"), "focus": Color("#624052")}[btn_state]
		sb.border_color = Color("#F4C77D") if btn_state == "focus" else Color("#171820")
		sb.set_border_width_all(2 if btn_state == "focus" else 1)
		sb.set_content_margin_all(4)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		t.set_stylebox(btn_state, "Button", sb)
	t.set_color("font_color", "Button", Color("#E6D6B6"))
	t.set_color("font_focus_color", "Button", Color("#F4C77D"))
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.09, 0.094, 0.125, 0.94)
	panel.border_color = Color("#70513D")
	panel.set_border_width_all(2)
	panel.set_content_margin_all(8)
	t.set_stylebox("panel", "PanelContainer", panel)
	return t
