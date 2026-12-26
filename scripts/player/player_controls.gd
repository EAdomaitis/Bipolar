class_name PlayerControls
extends RefCounted
## What the player is asking for this physics step. Tests replace this with a script.

var move := 0.0
var down := false
var up := false
var jump_pressed := false
var jump_held := false
var dash_pressed := false
var dash_held := false
var rebound_pressed := false
var rebound_held := false
var attack_pressed := false
var attack_held := false
## Keeps firing small shots for as long as it is held, instead of tapping.
var turbo_held := false


## True when anything at all is being asked for.
func is_any() -> bool:
	return move != 0.0 or jump_held or dash_held or rebound_held or attack_held or turbo_held


func poll() -> void:
	move = signf(Input.get_axis("move_left", "move_right"))
	down = Input.is_action_pressed("move_down")
	up = Input.is_action_pressed("aim_up")
	jump_pressed = Input.is_action_just_pressed("jump")
	jump_held = Input.is_action_pressed("jump")
	dash_pressed = Input.is_action_just_pressed("dash")
	dash_held = Input.is_action_pressed("dash")
	rebound_pressed = Input.is_action_just_pressed("rebound")
	rebound_held = Input.is_action_pressed("rebound")
	attack_pressed = Input.is_action_just_pressed("attack")
	attack_held = Input.is_action_pressed("attack")
	turbo_held = Input.is_action_pressed("turbo")
