class_name IceDeath
extends Node2D
## How Kelvin freezes to death: frost climbs him as he reaches out, crystals burst up, a block of ice slams shut around
## him, light runs over it, it cracks from his chest, and it bursts into chunks with pieces of him inside.
## Frozen in the air, the block drops and lands. Visual only. It has to fit in MovementRoom.DEATH_TIME.

signal broke(at: Vector2)

const SHEET := preload("res://art/sprites/kelvin_ice_death.png")
const CHUNKS := preload("res://art/sprites/ice_chunks.png")
const CELL := Vector2(160, 144)
const FOOT := Vector2(80, 136)
const CHUNK := 56.0
## Where the middle of each chunk is as the block bursts, measured from his feet in the picture's pixels.
## tools/build_breaks.py prints these. The first are the big ones.
const SPOTS: Array[Vector2] = [Vector2(-11, -93), Vector2(-27, -35), Vector2(24, -50), Vector2(26, -83), Vector2(-30, -68), Vector2(3, -27),
	Vector2(20, -105), Vector2(47, -68), Vector2(-19, -15), Vector2(-38, -89), Vector2(-47, -45), Vector2(42, -33), Vector2(30, -111), Vector2(38, -72), Vector2(-38, -49), Vector2(31, -27)]
const BIG := 6
## When each picture starts: frost, crystals, closing in, shut, gleam, shut, cracked, breaking up, and what is left.
const TIMES: Array[float] = [0.0, 0.07, 0.13, 0.19, 0.29, 0.37, 0.41, 0.51, 0.62]
const FRAMES: Array[int] = [0, 1, 2, 3, 4, 3, 5, 6, 7]
const SHUT_AT := 0.19
const CRACK_AT := 0.41
const BREAK_AT := 0.62
const HEART := Vector2(0, -29)
const STUMP_LIFE := 0.7

var is_on := false
var _feet := Vector2.ZERO
var _side := 1.0
var _age := 0.0
var _time := 0.0
var _ground := INF
var _falling := 0.0
var _step := -1
var _left := 0.0
var _thud := 0.0
var _rng := RandomNumberGenerator.new()
var _ice := IceShards.new()
var _snow := Snowflakes.new()
var _chunks := Fragments.new()


func _init() -> void:
	add_child(_chunks)
	add_child(_ice)
	add_child(_snow)


## `ground` is how high the floor under him is, or INF.
func start(feet: Vector2, side: float, ground: float) -> void:
	_feet = feet
	_side = side
	_ground = ground
	_falling = 0.0
	_age = 0.0
	_step = -1
	_left = 0.0
	_thud = 0.0
	is_on = true
	_rng.seed = int(absf(feet.x) * 7.0 + absf(feet.y))
	_snow.burst(feet + HEART, 10, 150.0, 8.0)
	queue_redraw()


## He is back. What is still there melts.
func stop() -> void:
	is_on = false
	_chunks.hurry()
	_left = minf(_left, 0.3)
	queue_redraw()


func _on_floor() -> bool:
	return _feet.y >= _ground - 3.0


func _process(delta: float) -> void:
	_time += delta
	_thud = move_toward(_thud, 0.0, delta * 6.0)
	if _left > 0.0:
		_left -= delta
		queue_redraw()
	if not is_on:
		return
	_age += delta
	if _step < TIMES.size() - 1 and _age >= TIMES[_step + 1]:
		_step += 1
		_start_step()
	if _age < SHUT_AT:
		if _rng.randf() < delta * 60.0:
			_snow.add(_feet + Vector2(_rng.randf_range(-18, 18), _rng.randf_range(-50, 0)), Vector2(_rng.randf_range(-40, 40), -30), 0.6, _rng.randf_range(5, 9))
	elif _age < BREAK_AT and not _on_floor():
		_falling += 900.0 * delta
		_feet.y = minf(_feet.y + _falling * delta, _ground)
		if _on_floor():
			_thud = 1.0
			_ice.puff(_feet, 8, 130.0, 10.0)
			_ice.chips(_feet, 8, 200.0, 3.6, _ground, Vector2(16, 2))
	if _age > CRACK_AT and _age < BREAK_AT and _rng.randf() < delta * 26.0:
		_ice.chips(_feet + HEART + Vector2(_rng.randf_range(-18, 18), _rng.randf_range(-24, 24)), 1, 90.0, 3.2, _ground)
	queue_redraw()


func _start_step() -> void:
	match _step:
		1, 2:
			_ice.chips(_feet + Vector2(0, -8.0 * _step), 5, 230.0, 3.0, _ground, Vector2(18, 4))
			_ice.puff(_feet + Vector2(0, -3), 4, 90.0, 9.0)
		3:
			_thud = 1.0
			_ice.chips(_feet + HEART, 12, 260.0, 3.8, _ground, Vector2(20, 26))
			_ice.puff(_feet + HEART, 9, 150.0, 12.0)
			_snow.bloom(_feet + HEART, 52.0)
		8:
			_burst()


func _burst() -> void:
	var heart := _feet + HEART
	for i in SPOTS.size():
		var at := _feet + SPOTS[i] * Vector2(_side, 1) * KelvinSprites.SCALE
		var out := (at - heart).normalized()
		var speed := _rng.randf_range(120, 230) if i < BIG else _rng.randf_range(200, 380)
		_chunks.throw(CHUNKS, Rect2(CHUNK * i, 0, CHUNK, CHUNK), at, out * speed + Vector2(0, -_rng.randf_range(90, 200)),
				_rng.randf_range(2.5, 7.0) * (1.0 if out.x > 0.0 else -1.0), KelvinSprites.SCALE * (1.12 if i < BIG else 1.4), _side, _ground, _rng.randf_range(0.85, 1.25), Color(0.5, 0.85, 1.0, 0.5))
	_ice.chips(heart, 24, 360.0, 5.0, _ground, Vector2(14, 24))
	_ice.puff(heart, 12, 180.0, 16.0)
	_snow.burst(heart, 14, 300.0, 10.0)
	_left = STUMP_LIFE
	broke.emit(heart)


func _draw() -> void:
	if _left > 0.0 and _on_floor():
		_picture(7, Color(1, 1, 1, minf(_left / 0.3, 1.0)), Vector2(1, 0.4 + 0.6 * minf(_left / 0.3, 1.0)))
	if not is_on:
		return
	var heart := _feet + HEART
	if _age >= BREAK_AT:
		star(self, heart, (_age - BREAK_AT) / 0.16, Color(0.75, 0.93, 1.0), 1.0)
		return
	var near_break := clampf((_age - CRACK_AT) / (BREAK_AT - CRACK_AT), 0.0, 1.0)
	FlowBlast.light(self, heart, 50.0 + 26.0 * _thud + 20.0 * near_break, Color(0.45, 0.82, 1.0, minf(_age / SHUT_AT, 1.0) * 0.3 + _thud * 0.4 + near_break * 0.35))
	# He slams shut a little too wide and settles, and shivers just before he goes.
	var grown := Vector2(1.0 + 0.13 * _thud, 1.0 - 0.07 * _thud)
	var flash := maxf(1.0 - (_age - TIMES[maxi(_step, 0)]) / 0.05, 0.0) * (0.9 if _step in [0, 3, 6, 7] else 0.35)
	var hot := 1.0 + flash * 1.6
	_picture(FRAMES[maxi(_step, 0)], Color(hot, hot, hot), grown)
	if near_break > 0.0:
		FlowBlast.light(self, heart, 10.0 + 26.0 * near_break, Color(0.9, 0.98, 1.0, 0.75 * near_break * near_break))


func _picture(frame: int, tint: Color, grown: Vector2) -> void:
	var worn := clampf((_age - CRACK_AT) / (BREAK_AT - CRACK_AT), 0.0, 1.0) if frame != 7 else 0.0
	var shiver := Vector2(sin(_time * 110.0) * 1.8, cos(_time * 83.0) * 0.5) * worn * worn
	draw_set_transform(_feet + shiver, 0.0, Vector2(_side, 1) * grown * KelvinSprites.SCALE)
	draw_texture_rect_region(SHEET, Rect2(-FOOT, CELL), Rect2(CELL.x * frame, 0, CELL.x, CELL.y), tint)
	draw_set_transform(Vector2.ZERO)


## A star of light where something burst, gone at once. `part` runs from 0 to 1.
static func star(canvas: CanvasItem, at: Vector2, part: float, color: Color, size: float) -> void:
	if part < 0.0 or part >= 1.0:
		return
	var left := 1.0 - part
	FlowBlast.light(canvas, at, (54.0 + 30.0 * part) * size, Color(color, 0.85 * left))
	for i in 12:
		var way := Vector2.from_angle(TAU * i / 12.0 + 0.2)
		var wide := way.orthogonal() * (4.5 if i % 3 == 0 else 2.4) * left * size
		var far := (64.0 if i % 3 == 0 else 34.0 if i % 3 == 1 else 46.0) * (0.55 + 0.6 * part) * size
		if wide.length() > 0.25:
			canvas.draw_colored_polygon(PackedVector2Array([at + wide, at + way * far, at - wide]), Color(1, 1, 1, left))
