extends Node2D
## Phase 0 graybox: lobby + corridor + Room 101 behind an interactive door.

const ROOMS := {
	"lobby": Rect2(0, 0, 640, 200),
	"room_101": Rect2(0, 0, 320, 200),
}

var player: Player
var door_open := false
var in_room := false
var prompt: Label
var door: Area2D
var walls: StaticBody2D

func _ready() -> void:
	_build_lobby()
	player = Player.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14, 10)
	shape.shape = rect
	player.add_child(shape)
	player.add_child(_box(Vector2(16, 24), Color("#F4C77D"), Vector2(-8, -20)))
	player.position = Vector2(320, 150)
	add_child(player)
	var cam := Camera2D.new()
	cam.position = Vector2(320, 180)
	add_child(cam)
	var ui := CanvasLayer.new()
	prompt = Label.new()
	prompt.position = Vector2(8, 8)
	prompt.text = "WASD move, E interact"
	ui.add_child(prompt)
	add_child(ui)

func _box(size: Vector2, color: Color, pos: Vector2) -> ColorRect:
	var r := ColorRect.new()
	r.size = size
	r.color = color
	r.position = pos
	return r

func _wall(rect: Rect2) -> void:
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = rect.size
	s.shape = r
	s.position = rect.position + rect.size / 2
	walls.add_child(s)

func _build_lobby() -> void:
	add_child(_box(Vector2(640, 360), Color("#171820"), Vector2.ZERO))
	add_child(_box(Vector2(640, 200), Color("#70513D"), Vector2(0, 80)))   # lobby floor
	add_child(_box(Vector2(640, 80), Color("#624052"), Vector2.ZERO))      # wall
	add_child(_box(Vector2(120, 24), Color("#793943"), Vector2(260, 100))) # reception desk
	walls = StaticBody2D.new()
	add_child(walls)
	_wall(Rect2(0, 60, 640, 40))
	_wall(Rect2(-10, 60, 10, 220))
	_wall(Rect2(640, 60, 10, 220))
	_wall(Rect2(0, 280, 640, 10))
	_wall(Rect2(260, 100, 120, 24))
	# Door to Room 101 on the east side of the lobby wall
	door = Area2D.new()
	var ds := CollisionShape2D.new()
	var dr := RectangleShape2D.new()
	dr.size = Vector2(40, 40)
	ds.shape = dr
	door.add_child(ds)
	door.position = Vector2(520, 110)
	add_child(door)
	add_child(_box(Vector2(32, 48), Color("#394452"), Vector2(504, 76)))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and door.overlaps_body(player):
		in_room = not in_room
		prompt.text = "Room 101" if in_room else "Lobby"
		player.position = Vector2(320, 150) if not in_room else Vector2(320, 150)
