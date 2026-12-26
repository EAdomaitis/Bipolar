class_name GlassDeath
extends Node2D
## How a second plain hit ends Kelvin: the cracks race over him, he turns to stained glass with light breaking out
## between the pieces, and he bursts. Every piece is a part of him and leaves from where it belongs. Visual only.

signal broke(at: Vector2)

const SHEETS := {
	KelvinState.FLOW: [preload("res://art/sprites/kelvin_shatter.png"), preload("res://art/sprites/kelvin_pieces.png")],
	KelvinState.ICE: [preload("res://art/sprites/kelvin_shatter_ice.png"), preload("res://art/sprites/kelvin_pieces_ice.png")],
	KelvinState.FIRE: [preload("res://art/sprites/kelvin_shatter_fire.png"), preload("res://art/sprites/kelvin_pieces_fire.png")],
}
const PIECE := 40.0
## Which piece of the sheet, and where it belongs, measured from his feet.
const PARTS := [[0, Vector2(4, -41)], [1, Vector2(-6, -46)], [11, Vector2(-9, -39)], [2, Vector2(0, -34)], [3, Vector2(4, -28)], [13, Vector2(-3, -24)],
	[6, Vector2(0, -20)], [7, Vector2(-8, -28)], [16, Vector2(10, -29)], [4, Vector2(-13, -21)], [14, Vector2(15, -28)], [8, Vector2(-15, -31)], [5, Vector2(9, -5)], [9, Vector2(-9, -5)]]
const TIMES: Array[float] = [0.0, 0.07, 0.15, 0.24]
const BREAK_AT := 0.3
const HEART := Vector2(1, -29)

var is_on := false
var _state := KelvinState.FLOW
var _feet := Vector2.ZERO
var _side := 1.0
var _age := 0.0
var _time := 0.0
var _ground := INF
var _broken := false
var _pieces := Fragments.new()
var _chips := IceShards.new()
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	add_child(_pieces)
	add_child(_chips)


func start(state: StringName, feet: Vector2, side: float, ground: float) -> void:
	_state = state
	_feet = feet
	_side = side
	_ground = ground
	_age = 0.0
	_broken = false
	is_on = true
	_rng.seed = int(absf(feet.x) * 5.0 + absf(feet.y))
	_chips.palette = CrackArt.glass(state)
	_chips.chips(feet + HEART + Vector2(side * 6.0, 0), 10, 280.0, 3.6, ground)
	queue_redraw()


func stop() -> void:
	is_on = false
	_pieces.hurry()
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if not is_on:
		return
	_age += delta
	if _age >= BREAK_AT and not _broken:
		_burst()
	queue_redraw()


func _burst() -> void:
	_broken = true
	var heart := _feet + HEART
	for part: Array in PARTS:
		var at := _feet + (part[1] as Vector2) * Vector2(_side, 1)
		var out := (at - heart).normalized()
		# Thrown apart, and back from what struck him.
		var speed := out * _rng.randf_range(130, 270) + Vector2(-_side * 70.0, -_rng.randf_range(80, 210))
		_pieces.throw(SHEETS[_state][1], Rect2(PIECE * part[0], 0, PIECE, PIECE), at, speed, _rng.randf_range(3.0, 9.0) * (1.0 if out.x > 0.0 else -1.0),
				0.56, _side, _ground, _rng.randf_range(0.85, 1.2), Color(KelvinState.COLORS[_state], 0.55))
	_chips.chips(heart, 34, 400.0, 4.6, _ground, Vector2(12, 24))
	_chips.puff(heart, 9, 170.0, 13.0)
	broke.emit(heart)


func _draw() -> void:
	if not is_on:
		return
	var heart := _feet + HEART
	var color: Color = KelvinState.COLORS[_state]
	if _broken:
		IceDeath.star(self, heart, (_age - BREAK_AT) / 0.18, color.lerp(Color.WHITE, 0.35), 1.1)
		return
	var step := 0
	while step < TIMES.size() - 1 and _age >= TIMES[step + 1]:
		step += 1
	var worn := _age / BREAK_AT
	FlowBlast.light(self, heart, 34.0 + 40.0 * worn, Color(color, 0.35 + 0.5 * worn * worn))
	# Light breaks out between the pieces, more and more of it.
	if step >= 1:
		for i in 7:
			var way := Vector2.from_angle(TAU * i / 7.0 + 0.5 + sin(i * 2.1) * 0.3)
			var far := (18.0 + 38.0 * worn) * (0.7 + 0.3 * sin(_time * 50.0 + i * 2.0))
			var wide := way.orthogonal() * (1.2 + 3.0 * worn)
			draw_colored_polygon(PackedVector2Array([heart + way * 3.0, heart + way * far + wide, heart + way * far - wide]), Color(color.lerp(Color.WHITE, 0.5), 0.34 * worn))
	var flash := maxf(1.0 - (_age - TIMES[step]) / 0.05, 0.0)
	var hot := 1.0 + flash * (2.2 if step == 0 else 1.1)
	var shiver := Vector2(sin(_time * 120.0) * 1.6, cos(_time * 90.0) * 0.6) * worn * worn
	var swell := 1.0 + 0.08 * flash
	draw_set_transform(_feet + shiver, 0.0, Vector2(_side, 1) * KelvinSprites.SCALE * swell)
	draw_texture_rect_region(SHEETS[_state][0], Rect2(-KelvinSprites.FOOT, KelvinSprites.CELL), Rect2(KelvinSprites.CELL.x * step, 0, KelvinSprites.CELL.x, KelvinSprites.CELL.y), Color(hot, hot, hot))
	draw_set_transform(Vector2.ZERO)
