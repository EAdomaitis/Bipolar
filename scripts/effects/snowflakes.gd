class_name Snowflakes
extends Node2D
## Tumbling snowflakes in twelve designs. Anything cold uses this.

const SHEET := preload("res://art/sprites/snowflakes.png")
const CELL := 48.0
const DESIGNS := 12
const MAX := 260

var _flakes: Array[Dictionary] = []
var _blooms: Array[Dictionary] = []
var _time := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 17
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


## `drag` slows it down, so a burst hangs in the air before it drifts away.
func add(at: Vector2, velocity: Vector2, life: float, size: float, drag := 3.4, weight := 46.0) -> void:
	if _flakes.size() < MAX:
		_flakes.append({"at": at, "velocity": velocity, "life": life, "size": size, "drag": drag, "weight": weight, "age": 0.0,
				"turn": _rng.randf() * TAU, "spin": _rng.randf_range(-4.0, 4.0), "design": _rng.randi() % DESIGNS})


func burst(at: Vector2, count: int, speed: float, size: float) -> void:
	for i in count:
		var out := Vector2.from_angle(TAU * i / count + _rng.randf_range(-0.2, 0.2))
		add(at + out * 6.0, out * speed * _rng.randf_range(0.3, 1.0), _rng.randf_range(0.5, 1.1), size * _rng.randf_range(0.6, 1.3))


## One big flake that opens up behind whatever froze.
func bloom(at: Vector2, size: float) -> void:
	_blooms.append({"at": at, "size": size, "age": 0.0, "design": _rng.randi() % DESIGNS, "turn": _rng.randf_range(-0.3, 0.3)})


func clear() -> void:
	_flakes.clear()
	_blooms.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if _flakes.is_empty() and _blooms.is_empty():
		return
	_time += delta
	for flake in _flakes:
		flake.age += delta
		flake.turn += flake.spin * delta
		flake.velocity *= exp(-flake.drag * delta)
		flake.velocity.y += flake.weight * delta
		flake.at += (flake.velocity + Vector2(sin(_time * 3.0 + flake.turn) * 10.0, 0)) * delta
	_flakes = _flakes.filter(func(f: Dictionary) -> bool: return f.age < f.life)
	for flake in _blooms:
		flake.age += delta * 1.7
	_blooms = _blooms.filter(func(f: Dictionary) -> bool: return f.age < 1.0)
	queue_redraw()


func _draw() -> void:
	for flake in _blooms:
		var grown := 1.0 - pow(1.0 - flake.age, 3.0)
		_flake(flake.at, flake.turn + grown * 0.7, flake.size * grown, flake.design, (1.0 - flake.age) * 0.85)
	for flake in _flakes:
		var part: float = flake.age / flake.life
		_flake(flake.at, flake.turn, flake.size * minf(flake.age * 9.0, 1.0), flake.design, 1.0 - part * part)
	draw_set_transform(Vector2.ZERO)


func _flake(at: Vector2, turn: float, size: float, design: int, fade: float) -> void:
	var from := Rect2(design * CELL, 0, CELL, CELL)
	draw_set_transform(at, turn, Vector2.ONE * size / CELL)
	draw_texture_rect_region(SHEET, Rect2(-CELL * 0.62, -CELL * 0.62, CELL * 1.24, CELL * 1.24), from, Color(0.30, 0.66, 1.0, fade * 0.35))
	draw_texture_rect_region(SHEET, Rect2(-CELL * 0.5, -CELL * 0.5, CELL, CELL), from, Color(0.90, 0.98, 1.0, fade))
