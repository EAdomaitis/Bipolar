class_name PathPreview
extends Node2D
## Shows what the sliders mean: predicted jump and dash, plus the last real jump.

const JUMP := Color(0.73, 0.58, 1.0, 0.75)
const DASH := Color(0.37, 0.84, 0.91, 0.8)
const REAL := Color(1.0, 0.82, 0.5, 0.75)

var player: Player
var show_prediction := true
var _real_path := PackedVector2Array()
var _in_air := false


func setup(target: Player) -> void:
	player = target
	player.respawned.connect(func() -> void:
		_real_path.clear()
		_in_air = false)


func _physics_process(_delta: float) -> void:
	if player == null:
		return
	if not player.is_on_floor():
		if not _in_air:
			_real_path = PackedVector2Array([player.takeoff_position])
		if _real_path.size() < 600:
			_real_path.append(player.global_position)
	elif _in_air:
		_real_path.append(player.global_position)
	_in_air = not player.is_on_floor()
	queue_redraw()


func _draw() -> void:
	if player == null or not show_prediction:
		return
	if _real_path.size() > 1:
		draw_polyline(_real_path, REAL, 1.0)
	var origin := player.takeoff_position
	var tuning := player.tuning
	var speed := maxf(absf(player.velocity.x), tuning.run_speed)
	if player.is_dashing or not player.is_on_floor():
		speed = tuning.run_speed
	var arc := tuning.jump_arc(speed * player.facing)
	for i in range(1, arc.size()):
		if i % 4 < 2:
			draw_line(origin + arc[i - 1], origin + arc[i], JUMP, 1.5)
	draw_circle(origin + arc[arc.size() - 1], 2.0, JUMP)
	var dash_end := origin + Vector2(tuning.dash_distance() * player.facing, -5)
	draw_line(origin + Vector2(0, -5), dash_end, DASH, 1.5)
	draw_circle(dash_end, 2.0, DASH)
