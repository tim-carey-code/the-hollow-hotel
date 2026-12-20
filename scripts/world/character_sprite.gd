class_name CharacterSprite
extends AnimatedSprite2D
## 32x48 character from a 4x4 sheet (columns = walk frames, rows = down/left/right/up).
## The node's position is the character's feet (bottom-centre anchor).

const DIRS: Array[String] = ["down", "left", "right", "up"]
static var _cache: Dictionary = {}
var facing := "down"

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

func setup(tex_name: String) -> void:
	sprite_frames = frames_for(tex_name)
	centered = false
	offset = Vector2(-16, -47)
	play("idle_down")

func face(dir: Vector2, moving: bool) -> void:
	if dir.length() > 0.1:
		facing = ("right" if dir.x > 0 else "left") if absf(dir.x) > absf(dir.y) else ("down" if dir.y > 0 else "up")
	var anim := ("walk_" if moving else "idle_") + facing
	if animation != anim:
		play(anim)
