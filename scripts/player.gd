class_name Player
extends CharacterBody2D

const SPEED := 90.0
var frozen := false

func _physics_process(_delta: float) -> void:
	if frozen:
		velocity = Vector2.ZERO
		return
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * SPEED
	move_and_slide()

func _notification(what: int) -> void:
	# Don't leave movement stuck when the tab loses focus.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		velocity = Vector2.ZERO
