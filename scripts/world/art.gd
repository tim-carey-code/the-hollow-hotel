class_name Art
static var _cache: Dictionary = {}

static func tex(name: String) -> Texture2D:
	if not _cache.has(name):
		_cache[name] = load("res://assets/art/%s.png" % name)
	return _cache[name]

static var _glow: GradientTexture2D
static func glow() -> GradientTexture2D:
	if _glow == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_glow = GradientTexture2D.new()
		_glow.gradient = g
		_glow.width = 128
		_glow.height = 128
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
	return _glow

## One shared hard-edged ellipse (32x10, white); alpha is applied at runtime (art rule: translucency is not baked).
static var _shadow: ImageTexture
static func shadow() -> ImageTexture:
	if _shadow == null:
		var img := Image.create(32, 10, false, Image.FORMAT_RGBA8)
		for y in 10:
			for x in 32:
				var nx := (x + 0.5 - 16.0) / 16.0
				var ny := (y + 0.5 - 5.0) / 5.0
				if nx * nx + ny * ny <= 1.0:
					img.set_pixel(x, y, Color(1, 1, 1, 1))
		_shadow = ImageTexture.create_from_image(img)
	return _shadow

## A drop shadow sprite centred on the node's origin (its feet / base), drawn behind its parent.
static func make_shadow(width: float, alpha := 0.32) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = shadow()
	sp.scale = Vector2(width / 32.0, maxf(width / 32.0, 0.5))
	sp.modulate = Color(0.06, 0.05, 0.09, alpha)
	sp.show_behind_parent = true
	sp.position = Vector2(0, -1)
	sp.name = "Shadow"
	return sp
