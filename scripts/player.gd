class_name Player
extends CharacterBody2D

signal stepped

const SPEED := 90.0
var frozen := false
var sprite: CharacterSprite
var _step_t := 0.0

func _physics_process(delta: float) -> void:
	var dir := Vector2.ZERO
	if not frozen:
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * SPEED
	move_and_slide()
	var moving := dir.length() > 0.1
	if sprite:
		sprite.face(dir, moving)
	if moving:
		_step_t += delta
		if _step_t > 0.36:
			_step_t = 0.0
			stepped.emit()
	else:
		_step_t = 0.2

func _notification(what: int) -> void:
	# Don't leave movement stuck when the tab loses focus.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		velocity = Vector2.ZERO
