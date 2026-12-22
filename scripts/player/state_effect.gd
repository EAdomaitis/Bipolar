class_name StateEffect
extends Node2D
## Sparks around Kelvin: a steady aura in each state, and a burst when he changes. Visual only.
## Ice throws spinning shards and frost, Fire throws rising flames, Flow throws violet streaks.

const MAX_BITS := 260
const AURA_PER_SECOND := {KelvinState.FLOW: 0.0, KelvinState.ICE: 26.0, KelvinState.FIRE: 60.0}
const RING_TIME := 0.45

var state := KelvinState.FLOW
var _player: Player
var _bits: Array[Dictionary] = []
var _ring := 0.0
var _owed := 0.0
var _rng := RandomNumberGenerator.new()


func setup(player: Player) -> void:
	_player = player
	_rng.seed = 11


## The burst when Kelvin changes. `power` above 1 is for something bigger, like overheating.
func burst(new_state: StringName, power := 1.0) -> void:
	state = new_state
	_ring = RING_TIME
	for i in int(34 * power):
		var out := Vector2.from_angle(TAU * i / (34.0 * power) + _rng.randf_range(-0.1, 0.1))
		_add(_player.chest() + out * 8.0, out * _rng.randf_range(70.0, 210.0) * power, _rng.randf_range(0.35, 0.7), _rng.randf_range(2.0, 4.5))


func _add(at: Vector2, velocity: Vector2, life: float, size: float) -> void:
	if _bits.size() < MAX_BITS:
		_bits.append({"at": at, "velocity": velocity, "life": life, "age": 0.0, "size": size,
				"state": state, "turn": _rng.randf() * TAU, "spin": _rng.randf_range(-7.0, 7.0)})


func _process(delta: float) -> void:
	if _player == null:
		return
	_ring = move_toward(_ring, 0.0, delta)
	_owed += AURA_PER_SECOND[state] * delta * (1.0 + _player.velocity.length() * 0.003)
	while _owed >= 1.0:
		_owed -= 1.0
		var spot := _player.global_position + Vector2(_rng.randf_range(-10.0, 8.0) * _player.facing, _rng.randf_range(-44.0, -2.0))
		_add(spot, _player.velocity * 0.12 + Vector2(_rng.randf_range(-14.0, 14.0), _rng.randf_range(-20.0, 6.0)),
				_rng.randf_range(0.25, 0.6), _rng.randf_range(1.2, 3.4))
	for bit in _bits:
		bit.age += delta
		bit.turn += bit.spin * delta
		bit.velocity *= exp(-2.6 * delta)
		match bit.state:
			KelvinState.FIRE:
				bit.velocity.y -= 170.0 * delta
			KelvinState.ICE:
				bit.velocity.y += 90.0 * delta
		bit.at += bit.velocity * delta
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	queue_redraw()


func _draw() -> void:
	for bit in _bits:
		var part: float = bit.age / bit.life
		var fade := 1.0 - part * part
		var color: Color = KelvinState.COLORS[bit.state]
		var bright: Color = KelvinState.BRIGHT[bit.state]
		match bit.state:
			KelvinState.FIRE:
				# Pixel flames: yellow at the core, cooling to red as they shrink.
				var size: float = bit.size * (1.35 - part)
				draw_rect(Rect2(bit.at - Vector2(size, size) * 0.9, Vector2(size, size) * 1.8), Color(Color("e2401a"), fade * 0.5))
				draw_rect(Rect2(bit.at - Vector2(size, size) * 0.5, Vector2(size, size)), Color(bright.lerp(color, minf(part * 1.6, 1.0)), fade))
			KelvinState.ICE:
				var long: Vector2 = Vector2.from_angle(bit.turn) * bit.size * 1.5
				var side: Vector2 = long.orthogonal() * 0.4
				draw_colored_polygon(PackedVector2Array([bit.at + long, bit.at + side, bit.at - long, bit.at - side]), Color(bright.lerp(color, part), fade))
			_:
				draw_line(bit.at, bit.at - bit.velocity * 0.05, Color(color.lerp(bright, 1.0 - part), fade), bit.size * 0.5)
	if _ring > 0.0 and _player != null:
		var grown := 1.0 - _ring / RING_TIME
		draw_arc(_player.chest(), 10.0 + 46.0 * sqrt(grown), 0.0, TAU, 48, Color(KelvinState.BRIGHT[state], (1.0 - grown) * 0.9), 3.0 * (1.0 - grown) + 0.5)
