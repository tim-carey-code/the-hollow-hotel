class_name Contrast
## Scene-free WCAG contrast helpers and the request-board palette, so the
## affordability of the board's text can be tested without loading UI scenes.

const BOARD_TITLE := Color("#F4C77D")
const BOARD_BODY := Color("#E6D6B6")
const BOARD_MUTED := Color("#A9B8B4")
const BOARD_DEADLINE := Color("#83C0BA")
const BOARD_BG := Color("#171820")

static func ratio(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)

static func _luminance(c: Color) -> float:
	return 0.2126 * _linear(c.r) + 0.7152 * _linear(c.g) + 0.0722 * _linear(c.b)

static func _linear(v: float) -> float:
	return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
