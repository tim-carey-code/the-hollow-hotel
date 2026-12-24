class_name CharacterSprite
extends AnimatedSprite2D
## 32x48 character from a 4x4 sheet (columns = walk frames, rows = down/left/right/up).
## The node's position is the character's feet (bottom-centre anchor).

const DIRS: Array[String] = ["down", "left", "right", "up"]
static var _cache: Dictionary = {}
var facing := "down"
var spirit := false
var sheet_id := ""
var _mat: ShaderMaterial
var _pulse := -1.0
var _glow: Sprite2D
var _motes: CPUParticles2D
static var _spectral: Shader
const MOTE_COUNT := 10      # plan 2.5: at most 12 drifting motes

static func frames_for(tex_name: String) -> SpriteFrames:
	if _cache.has(tex_name):
		return _cache[tex_name]
	var tex: Texture2D = load("res://assets/art/%s.png" % tex_name)
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for di in 4:
		var d := DIRS[di]
		sf.add_animation("walk_" + d)
		sf.set_animation_speed("walk_" + d, 7.0)
		sf.set_animation_loop("walk_" + d, true)
		sf.add_animation("idle_" + d)
		sf.set_animation_loop("idle_" + d, true)
		for f in 4:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(f * 32, di * 48, 32, 48)
			sf.add_frame("walk_" + d, at)
			if f == 0:
				sf.add_frame("idle_" + d, at)
	_cache[tex_name] = sf
	return sf

func setup(sheet: String, fade_in := true) -> void:
	sheet_id = sheet
	set_process(false)   # only spirits need the per-frame pulse check
	sprite_frames = frames_for(sheet)
	centered = false
	offset = Vector2(-16, -47)
	play("idle_down")
	if Content.is_spirit(sheet):
		_make_spirit(fade_in)

func face(dir: Vector2, moving: bool) -> void:
	if dir.length() > 0.1:
		facing = ("right" if dir.x > 0 else "left") if absf(dir.x) > absf(dir.y) else ("down" if dir.y > 0 else "up")
	var anim := ("walk_" if moving else "idle_") + facing
	if animation != anim:
		play(anim)

## Spirits (content.json -> spirits): spectral shader, a soft glow, drifting motes, a 1 s fade-in and a gentle bob.
func _make_spirit(fade_in: bool) -> void:
	spirit = true
	set_process(true)
	if _spectral == null:
		_spectral = load("res://assets/shaders/spectral.gdshader")
	_mat = ShaderMaterial.new()
	_mat.shader = _spectral
	material = _mat
	_apply_pulse()
	_mat.set_shader_parameter("dissolve", 0.0)
	if fade_in:
		_mat.set_shader_parameter("reveal", 0.0)
		create_tween().tween_property(_mat, "shader_parameter/reveal", 1.0, 1.0)
	else:
		_mat.set_shader_parameter("reveal", 1.0)
	var bob := create_tween().set_loops()
	bob.tween_property(self, "offset:y", -49.0, 1.2).set_trans(Tween.TRANS_SINE)
	bob.tween_property(self, "offset:y", -47.0, 1.2).set_trans(Tween.TRANS_SINE)
	_glow = Sprite2D.new()
	_glow.texture = Art.glow()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.position = Vector2(0, -24)
	_glow.scale = Vector2(0.55, 0.7)
	_glow.modulate = Color(0.35, 0.55, 0.52, 0.34)
	_glow.show_behind_parent = true
	add_child(_glow)
	_motes = CPUParticles2D.new()
	_motes.amount = MOTE_COUNT
	_motes.lifetime = 3.0
	_motes.preprocess = 3.0
	_motes.local_coords = false
	_motes.position = Vector2(0, -20)
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_motes.emission_rect_extents = Vector2(9, 16)
	_motes.direction = Vector2(0, -1)
	_motes.spread = 25.0
	_motes.gravity = Vector2.ZERO
	_motes.initial_velocity_min = 4.0
	_motes.initial_velocity_max = 9.0
	_motes.scale_amount_min = 1.0
	_motes.scale_amount_max = 1.0
	_motes.color = Color(0.85, 0.95, 0.9, 0.8)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.add_point(0.3, Color(1, 1, 1, 1))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	_motes.color_ramp = ramp
	add_child(_motes)

## E2E/debug: how far the spirit's fade-in has got (1.0 = fully visible; non-spirits are always 1.0).
func reveal_amount() -> float:
	return float(_mat.get_shader_parameter("reveal")) if _mat != null else 1.0

func _process(_delta: float) -> void:
	if spirit:
		_apply_pulse()

func _apply_pulse() -> void:
	var reduced := Prefs.on("reduce_flashes")
	var p := 0.0 if reduced else 0.08
	if p != _pulse:
		_pulse = p
		_mat.set_shader_parameter("pulse", p)
		Game.debug_world["spirit_pulse"] = p
		if _glow != null:
			_glow.modulate.a = 0.34 if p > 0.0 else 0.28
	if _motes != null:
		_motes.visible = not reduced
		_motes.emitting = not reduced
		Game.debug_world["spirit_motes"] = _motes.visible
	_mat.set_shader_parameter("shimmer", 0.0 if reduced else 0.35)

## Leaves: dissolves into motes, then frees itself. Non-spirits just free.
func dissolve_out() -> void:
	if not spirit:
		queue_free()
		return
	if not Prefs.on("reduce_flashes"):
		var burst := CPUParticles2D.new()
		burst.amount = MOTE_COUNT
		burst.one_shot = true
		burst.explosiveness = 0.9
		burst.lifetime = 1.4
		burst.position = Vector2(0, -22)
		burst.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		burst.emission_rect_extents = Vector2(9, 16)
		burst.direction = Vector2(0, -1)
		burst.spread = 40.0
		burst.gravity = Vector2.ZERO
		burst.initial_velocity_min = 8.0
		burst.initial_velocity_max = 18.0
		burst.color = Color(0.85, 0.95, 0.9, 0.9)
		add_child(burst)
		burst.emitting = true
	if _motes != null:
		_motes.emitting = false
	var tw := create_tween()
	tw.tween_property(_mat, "shader_parameter/dissolve", 1.0, 1.0)
	tw.tween_interval(0.5)
	tw.tween_callback(queue_free)
