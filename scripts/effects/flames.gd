class_name Flames
extends Node2D
## Soft, restless fire. Each lick jumps between shapes, whips about and burns away from its edges,
## so nothing has a hard outline. Anything that burns uses this.

const SHEET := preload("res://art/sprites/flame_puffs.png")
const SHADER := preload("res://scripts/effects/flames.gdshader")
const CELL := 64.0
const SHAPES := 8
const MAX := 420

var _licks: Array[Dictionary] = []
var _time := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 31
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var look := ShaderMaterial.new()
	look.shader = SHADER
	material = look


## Burns violet instead, for Flow State's energy.
func make_violet() -> void:
	material.set_shader_parameter("ember", Vector3(0.20, 0.02, 0.42))
	material.set_shader_parameter("low", Vector3(0.55, 0.12, 1.0))
	material.set_shader_parameter("high", Vector3(0.93, 0.50, 1.0))
	material.set_shader_parameter("core", Vector3(1.0, 0.94, 1.0))


func add(at: Vector2, velocity: Vector2, life: float, size: float, rise := 190.0) -> void:
	if _licks.size() < MAX:
		_licks.append({"at": at, "velocity": velocity, "life": life, "size": size, "rise": rise, "age": 0.0,
				"seed": _rng.randf() * 100.0, "flip": -1.0 if _rng.randi() % 2 else 1.0})


func burst(at: Vector2, count: int, speed: float, size: float) -> void:
	for i in count:
		var out := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf())
		add(at + out * size * 0.4, out * speed, _rng.randf_range(0.22, 0.6), size * _rng.randf_range(0.5, 1.2))


func clear() -> void:
	_licks.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if _licks.is_empty():
		return
	_time += delta
	for lick in _licks:
		lick.age += delta
		var s: float = lick.seed
		var jerk := Vector2(sin(_time * 31.0 + s * 9.0) + sin(_time * 17.0 + s * 5.0), 0.6 * cos(_time * 27.0 + s * 7.0))
		lick.velocity += jerk * 900.0 * delta
		lick.velocity *= exp(-3.2 * delta)
		lick.velocity.y -= lick.rise * delta
		lick.at += lick.velocity * delta
	_licks = _licks.filter(func(l: Dictionary) -> bool: return l.age < l.life)
	queue_redraw()


func _draw() -> void:
	for lick in _licks:
		var part: float = lick.age / lick.life
		var way: Vector2 = lick.velocity
		# It leans into its motion and stretches with speed.
		var tilt := clampf(way.x * 0.006, -1.3, 1.3) + sin(_time * 24.0 + lick.seed) * 0.22
		var size: float = lick.size * (0.75 + 0.45 * sin(minf(part * 2.2, 1.0) * PI * 0.5))
		var tall := 1.0 + minf(way.length() * 0.0025, 0.7)
		draw_set_transform(lick.at, tilt, Vector2(lick.flip, tall) * size / CELL)
		var shape := int(lick.seed + lick.age * 16.0) % SHAPES
		draw_texture_rect_region(SHEET, Rect2(-CELL * 0.5, -CELL * 0.62, CELL, CELL), Rect2(shape * CELL, 0, CELL, CELL), Color(part, 0, 0))
	draw_set_transform(Vector2.ZERO)
