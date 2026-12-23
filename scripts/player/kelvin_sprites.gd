class_name KelvinSprites
extends PlaceholderKelvin
## Kelvin drawn with the approved run and idle art. Trails and dust are unchanged.
## Jump, dash and wall poses borrow run frames until their own art (K4-K6) is made.

const CELL := Vector2(128, 112)
const FOOT := Vector2(64, 104)
const MIDDLE := Vector2(0, -22)
const SCALE := 0.5
const IDLE_FPS := 4.0
const CHANGE_TIME := 0.34
const FLIP_TIME := 0.46
const ICE_BLOCK := preload("res://art/sprites/ice_wall.png")
const RUN := preload("res://art/sprites/kelvin_run.png")
const IDLE := preload("res://art/sprites/kelvin_idle.png")
const REBOUND := preload("res://art/sprites/kelvin_rebound.png")
## The same three sheets in each state's colors.
const SHEETS := {
	KelvinState.FLOW: {RUN: RUN, IDLE: IDLE, REBOUND: REBOUND},
	KelvinState.ICE: {
		RUN: preload("res://art/sprites/kelvin_run_ice.png"),
		IDLE: preload("res://art/sprites/kelvin_idle_ice.png"),
		REBOUND: preload("res://art/sprites/kelvin_rebound_ice.png")},
	KelvinState.FIRE: {
		RUN: preload("res://art/sprites/kelvin_run_fire.png"),
		IDLE: preload("res://art/sprites/kelvin_idle_fire.png"),
		REBOUND: preload("res://art/sprites/kelvin_rebound_fire.png")},
}

var state := KelvinState.FLOW
var effect: StateEffect
var _old_state := KelvinState.FLOW
var _change := 1.0
## Set by the room when he dies: gone in a burst, or stuck in a block of ice.
var is_gone := false
var is_frozen := false
## A somersault after an upward rebound: waits for the top, then runs from 0 to 1.
var _flip_ready := false
var _flip := 1.0


func setup(target: Player) -> void:
	super(target)
	effect = StateEffect.new()
	effect.setup(player)
	add_child(effect)
	player.rebounded.connect(func(direction: Vector2) -> void:
		_flip_ready = direction.y < -0.5
		_flip = 1.0)
	var stop := func(_ignored: Variant = null) -> void: _stop_flip()
	player.rebound_started.connect(stop)
	player.landed.connect(stop)
	player.dashed.connect(stop)
	player.wall_jumped.connect(stop)
	player.respawned.connect(stop)
	player.respawned.connect(func() -> void:
		is_gone = false
		is_frozen = false)


## Changes his look: the new colors sweep up from his boots to his hair.
func change_state(new_state: StringName) -> void:
	if new_state == state:
		return
	_old_state = state
	state = new_state
	_change = 0.0
	trail_color = KelvinState.COLORS[state]
	effect.burst(state)


## Too hot, and he bursts. Too cold, and he is stuck in ice.
func die(step: int) -> void:
	is_gone = step >= KelvinState.OVERHEATED
	is_frozen = not is_gone
	effect.burst(state, 3.2 if is_gone else 1.8)
	if is_gone:
		effect.state = KelvinState.FLOW # No more flames once he is gone.


func _draw() -> void:
	if is_gone:
		return
	super()
	if is_frozen:
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect(ICE_BLOCK, Rect2(player.global_position - Vector2(18, 50), Vector2(36, 54)), false, Color(1, 1, 1, 0.8))


func is_flipping() -> bool:
	return _flip < 1.0


func _stop_flip() -> void:
	_flip_ready = false
	_flip = 1.0


func _process(delta: float) -> void:
	super(delta)
	if player == null:
		return
	_change = move_toward(_change, 1.0, delta / CHANGE_TIME)
	if player.is_on_floor() or player.is_wall_sliding:
		_stop_flip()
	elif _flip_ready and player.velocity.y >= 0.0 and not player.is_aiming_rebound:
		_flip_ready = false
		_flip = 0.0
	_flip = move_toward(_flip, 1.0, delta / FLIP_TIME)


## Holds the launch pose while a rebound is still rising or moving fast.
func _pose() -> StringName:
	if player.is_aiming_rebound or is_flipping():
		return &"coil"
	if player.is_launched():
		return &"launch"
	return super()


## Which sheet and frame to show for a pose.
static func frame_for(pose: StringName, phase: float, time: float) -> Array:
	match pose:
		&"idle":
			return [IDLE, int(time * IDLE_FPS) % 4]
		&"run":
			return [RUN, int(phase / TAU * 8.0) % 8]
		&"coil":
			return [REBOUND, 0]
		&"launch":
			return [REBOUND, 1]
		&"wall":
			return [RUN, 2]
		&"fall":
			return [RUN, 7]
	return [RUN, 3]


func _draw_scarf() -> void:
	pass # The scarf is part of the art.


func _draw_figure(at: Vector2, side: int, phase: float, pose: StringName, squash: Vector2, tint: Color) -> void:
	var lean := {&"dash": 0.3, &"wall": -0.12, &"fall": -0.06}.get(pose, 0.0) as float
	var picked := frame_for(pose, phase, _time)
	var is_ghost := tint.a > 0.0
	draw_set_transform(at, lean * side, Vector2(squash.x * side, squash.y) * SCALE)
	if is_flipping() and not is_ghost:
		# Turn forward around his middle, quickest at the start.
		var turn := TAU * (1.0 - pow(1.0 - _flip, 1.6)) * side
		var size := Vector2(side, 1) * SCALE
		var spin := Transform2D(turn, size, 0.0, at + MIDDLE)
		draw_set_transform_matrix(spin * Transform2D(0.0, -MIDDLE / SCALE))
	if is_ghost or _change >= 1.0:
		_draw_rows(picked, state, 0.0, CELL.y, tint if is_ghost else Color.WHITE)
		return
	var line := floorf(lerpf(FOOT.y, 0.0, _change))
	_draw_rows(picked, _old_state, 0.0, line, Color.WHITE)
	_draw_rows(picked, state, line, CELL.y, Color(1.35, 1.35, 1.35))
	_draw_rows(picked, state, line, minf(line + 9.0, CELL.y), Color(6, 6, 6))


## Draws part of a frame: only the rows of pixels between `top` and `bottom`.
func _draw_rows(picked: Array, look: StringName, top: float, bottom: float, tint: Color) -> void:
	if bottom <= top:
		return
	draw_texture_rect_region(SHEETS[look][picked[0]], Rect2(-FOOT + Vector2(0, top), Vector2(CELL.x, bottom - top)),
			Rect2(CELL.x * picked[1], top, CELL.x, bottom - top), tint)
