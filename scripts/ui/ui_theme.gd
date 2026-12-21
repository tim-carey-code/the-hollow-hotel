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

## The 24x24 dark-wood frame (art_src/ui/frame.aseprite), 9-sliced: 8 px corners, 8 px interior.
static func frame_box() -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = Art.tex("ui_frame")
	sb.set_texture_margin_all(8.0)
	sb.set_content_margin_all(10.0)
	sb.draw_center = true
	return sb

## The speaker name plate (art_src/ui/nameplate.aseprite), 32x14: 6 px sides, 5 px top and bottom.
static func nameplate_box() -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = Art.tex("ui_nameplate")
	sb.texture_margin_left = 6.0
	sb.texture_margin_right = 6.0
	sb.texture_margin_top = 5.0
	sb.texture_margin_bottom = 5.0
	sb.content_margin_left = 7.0
	sb.content_margin_right = 7.0
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 1.0
	return sb
