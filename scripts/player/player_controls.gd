class_name PlayerControls
extends RefCounted
## What the player is asking for this physics step. Tests replace this with a script.

var move := 0.0
var down := false
var jump_pressed := false
var jump_held := false
var dash_pressed := false
var dash_held := false


func poll() -> void:
	move = signf(Input.get_axis("move_left", "move_right"))
	down = Input.is_action_pressed("move_down")
	jump_pressed = Input.is_action_just_pressed("jump")
	jump_held = Input.is_action_pressed("jump")
	dash_pressed = Input.is_action_just_pressed("dash")
	dash_held = Input.is_action_pressed("dash")
