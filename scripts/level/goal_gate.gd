class_name GoalGate
extends Node2D
## The end of a level: a turning ring, half ice and half fire. Its origin is on the ground.

const CENTER := Vector2(0, -34)
const RADIUS := 26.0

var is_reached := false:
	set(value):
		if value and not is_reached:
			_pop = 1.0
			_snow.burst(CENTER, 16, 220.0, 16.0)
			_fire.burst(CENTER, 24, 280.0, 28.0)
		is_reached = value
## Shut while a boss still stands.
var is_open := true
var _time := 0.0
var _pop := 0.0
var _fire := Flames.new()
var _snow := Snowflakes.new()
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_child(_fire)
	add_child(_snow)


func _process(delta: float) -> void:
	_time += delta
	_pop = move_toward(_pop, 0.0, delta * 1.6)
	if _rng.randf() < delta * 16.0:
		var angle := _rng.randf_range(-1.3, 1.3)
		_fire.add(CENTER + Vector2.from_angle(angle) * RADIUS, Vector2(10, -10), 0.4, _rng.randf_range(9.0, 16.0))
	if _rng.randf() < delta * 5.0:
		var angle := PI + _rng.randf_range(-1.3, 1.3)
		_snow.add(CENTER + Vector2.from_angle(angle) * RADIUS, Vector2(-14, 0), 0.9, _rng.randf_range(6.0, 11.0))
	queue_redraw()


func _draw() -> void:
	if not is_open:
		draw_arc(CENTER, RADIUS, 0, TAU, 48, Color(0.55, 0.5, 0.7, 0.5), 3.0)
		draw_line(CENTER + Vector2(-9, -9), CENTER + Vector2(9, 9), Color(0.8, 0.75, 0.95, 0.6), 2.0)
		draw_line(CENTER + Vector2(9, -9), CENTER + Vector2(-9, 9), Color(0.8, 0.75, 0.95, 0.6), 2.0)
		return
	var ice: Color = KelvinState.COLORS[KelvinState.ICE]
	var fire: Color = KelvinState.COLORS[KelvinState.FIRE]
	var flow: Color = KelvinState.COLORS[KelvinState.FLOW]
	var size := RADIUS + _pop * 14.0
	for i in 5:
		draw_circle(CENTER, size - i * 5.0, Color(flow, 0.07 + _pop * 0.12))
	draw_arc(CENTER, size, PI * 0.5, PI * 1.5, 32, ice, 4.0)
	draw_arc(CENTER, size, -PI * 0.5, PI * 0.5, 32, fire, 4.0)
	draw_arc(CENTER, size - 1.0, 0, TAU, 48, Color(1, 1, 1, 0.55), 1.0)
	for i in 3:
		var turn := _time * 1.6 + TAU * i / 3.0
		draw_arc(CENTER, size - 7.0, turn, turn + 1.1, 12, Color(KelvinState.BRIGHT[KelvinState.FLOW], 0.7), 1.5)
	for spike in 4:
		var way := Vector2.from_angle(TAU * spike / 4.0 + PI * 0.25)
		draw_line(CENTER + way * (size - 3.0), CENTER + way * (size + 6.0), Color.WHITE, 2.0)
