class_name CombatEffects
extends Node2D
## Draws blasts, the charge glow, frost, flames, warnings and frozen enemies. Visual only.

const MAX_BITS := 520
const SPRAY_PER_SECOND := 260.0
const ICE_BLOCK := preload("res://art/sprites/ice_wall.png")
const WARN := Color("fff3d6")

var _field: CombatField
var _player: Player
var _thermal: ThermalField
var _bits: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _owed := 0.0
var _muzzle := 0.0
var _time := 0.0
var _rng := RandomNumberGenerator.new()


func setup(field: CombatField, thermal: ThermalField) -> void:
	_field = field
	_player = field.player
	_thermal = thermal
	_rng.seed = 21
	_player.attack.blasted.connect(func(is_charged: bool) -> void:
		_muzzle = 1.0
		_burst(_field.hand(), KelvinState.FLOW, 16 if is_charged else 5, 150.0))
	_player.was_hurt.connect(func(element: StringName) -> void:
		_thermal.shake = maxf(_thermal.shake, 0.6)
		_ring(_player.chest(), element, 34.0)
		_burst(_player.chest(), element, 22, 210.0))
	field.hit.connect(func(at: Vector2, element: StringName) -> void: _burst(at, element, 7, 130.0))
	field.killed.connect(func(at: Vector2, element: StringName, was_frozen: bool) -> void:
		_thermal.shake = maxf(_thermal.shake, 0.22)
		_ring(at, KelvinState.ICE if was_frozen else element, 38.0)
		_burst(at, KelvinState.ICE if was_frozen else element, 26, 220.0))
	field.froze.connect(func(enemy: Enemy) -> void: _burst(enemy.target.position, KelvinState.ICE, 16, 110.0))
	field.thawed.connect(func(enemy: Enemy) -> void: _burst(enemy.target.position, KelvinState.ICE, 12, 90.0))
	field.shot_ended.connect(func(shot: CombatField.Shot) -> void: _burst(shot.position, KelvinState.FLOW, 14 if shot.is_charged else 6, 120.0))


func _ring(at: Vector2, element: StringName, size: float) -> void:
	_rings.append({"at": at, "color": KelvinState.BRIGHT[element], "size": size, "age": 0.0})


func _burst(at: Vector2, element: StringName, count: int, speed: float) -> void:
	for i in count:
		_add(at, Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.3, 1.0) * speed, element, _rng.randf_range(0.2, 0.5), _rng.randf_range(1.5, 3.5), false)


func _add(at: Vector2, velocity: Vector2, element: StringName, life: float, size: float, is_spray: bool) -> void:
	if _bits.size() < MAX_BITS:
		_bits.append({"at": at, "velocity": velocity, "element": element, "life": life, "size": size,
				"age": 0.0, "is_spray": is_spray, "turn": _rng.randf() * TAU})


func _process(delta: float) -> void:
	if _player == null:
		return
	var step := delta * (ReboundField.AIM_SPEED if _player.is_aiming_rebound else 1.0)
	_time += step
	_muzzle = move_toward(_muzzle, 0.0, step * 9.0)
	if _field.spray != Vector2.ZERO:
		_spray(step)
	for ring in _rings:
		ring.age += step * 3.4
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r.age < 1.0)
	for bit in _bits:
		bit.age += step
		bit.turn += step * 6.0
		if not bit.is_spray:
			bit.velocity *= exp(-3.5 * step)
		elif bit.element == KelvinState.FIRE:
			bit.velocity.y -= 150.0 * step
		bit.at += bit.velocity * step
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	queue_redraw()


func _spray(step: float) -> void:
	var element := _player.temperature.state()
	var from := _field.hand()
	var length := maxf(_field.spray.length() - CombatField.HAND, 4.0)
	_owed += SPRAY_PER_SECOND * step
	while _owed >= 1.0:
		_owed -= 1.0
		var speed := _rng.randf_range(330.0, 480.0)
		var way := _field.spray.normalized().rotated(_rng.randf_range(-0.24, 0.24))
		# Each bit lives just long enough to reach the end of the spray.
		_add(from + way * _rng.randf_range(0.0, 8.0), way * speed + Vector2(_player.velocity.x * 0.5, 0.0), element, length / speed * _rng.randf_range(0.7, 1.1), _rng.randf_range(4.0, 8.5), true)


func _draw() -> void:
	if _player == null:
		return
	for enemy in _field.enemies:
		_draw_enemy(enemy)
	for bit in _bits:
		_draw_bit(bit)
	for ring in _rings:
		draw_arc(ring.at, 6.0 + ring.size * sqrt(ring.age), 0.0, TAU, 40, Color(ring.color, 1.0 - ring.age), 3.0 * (1.0 - ring.age) + 0.5)
	for shot in _field.shots:
		_draw_shot(shot)
	if not _player.is_out:
		_draw_hand()


func _draw_enemy(enemy: Enemy) -> void:
	if enemy.is_gone:
		return
	var at := enemy.target.position
	if enemy.target.is_frozen:
		# It rattles just before it breaks free.
		var rattle := sin(_time * 80.0) * 1.2 if enemy.frozen_left < 0.8 else 0.0
		var box := Rect2(at - CombatField.BLOCK_SIZE * 0.5 + Vector2(rattle, 0), CombatField.BLOCK_SIZE)
		draw_rect(box, Color(0.55, 0.85, 1.0, 0.45))
		draw_texture_rect_region(ICE_BLOCK, box, Rect2(Vector2(0, 20), CombatField.BLOCK_SIZE * 1.6), Color(1, 1, 1, 0.55))
		draw_rect(box, Color("143058"), false, 1.0)
		draw_rect(Rect2(box.position, Vector2(box.size.x, 2)), Color.WHITE)
		return
	if enemy.flash > 0.0:
		draw_circle(at, 15.0, Color(1, 1, 1, enemy.flash * 0.6))
	if enemy.warning > 0.0:
		# A closing ring and a mark above its head: about to swoop.
		draw_arc(at, lerpf(36.0, 15.0, enemy.warning), 0.0, TAU, 36, Color(WARN, 0.35 + enemy.warning * 0.6), 2.0)
		draw_rect(Rect2(at + Vector2(-1.5, -34), Vector2(3, 9)), WARN)
		draw_rect(Rect2(at + Vector2(-1.5, -23), Vector2(3, 3)), WARN)


func _draw_shot(shot: CombatField.Shot) -> void:
	var way := shot.velocity.normalized()
	var size := shot.radius
	var color: Color = KelvinState.COLORS[KelvinState.FLOW]
	var bright: Color = KelvinState.BRIGHT[KelvinState.FLOW]
	for i in 6:
		draw_circle(shot.position - way * size * 0.8 * i, size * (1.0 - i * 0.15), Color(color, 0.42 - i * 0.06))
	draw_circle(shot.position, size, color)
	draw_circle(shot.position + way * size * 0.2, size * 0.6, bright)
	if shot.is_charged:
		for i in 3:
			var turn := _time * 14.0 + TAU * i / 3.0
			draw_arc(shot.position, size + 4.0, turn, turn + 1.2, 10, bright, 2.0)


func _draw_hand() -> void:
	var hand := _field.hand()
	var color: Color = KelvinState.COLORS[KelvinState.FLOW]
	var bright: Color = KelvinState.BRIGHT[KelvinState.FLOW]
	if _muzzle > 0.0:
		draw_circle(hand, 9.0 * _muzzle, Color(bright, _muzzle))
	var grown := clampf(_player.attack.charge / _player.tuning.charge_time, 0.0, 1.0)
	if grown < 0.25:
		return # Quick taps should not flicker.
	var pulse := 1.0 + sin(_time * (40.0 if grown >= 1.0 else 18.0)) * 0.12
	draw_circle(hand, 11.0 * grown * pulse, Color(color, 0.35))
	draw_circle(hand, 6.5 * grown * pulse, color)
	draw_circle(hand, 3.5 * grown * pulse, bright)
	for i in 5:
		var part := fposmod(_time * 2.6 + i * 0.2, 1.0)
		var out := Vector2.from_angle(i * 2.4 + floorf(_time * 2.6 + i * 0.2)) * lerpf(26.0, 6.0, part)
		draw_line(hand + out, hand + out * 0.8, Color(bright, part * grown), 1.5)
	if grown >= 1.0:
		draw_arc(hand, 13.0 * pulse, 0.0, TAU, 28, Color(bright, 0.9), 1.5)


func _draw_bit(bit: Dictionary) -> void:
	var part: float = bit.age / bit.life
	var color: Color = KelvinState.COLORS[bit.element]
	var bright: Color = KelvinState.BRIGHT[bit.element]
	var size: float = bit.size * (0.8 + part * 1.1 if bit.is_spray else 1.2 - part)
	var fade := 1.0 - part * part
	if bit.element == KelvinState.ICE:
		var long: Vector2 = Vector2.from_angle(bit.turn) * size * 1.2
		var side: Vector2 = long.orthogonal() * 0.45
		if bit.is_spray:
			draw_circle(bit.at, size * 1.2, Color(color, fade * 0.13))
		draw_colored_polygon(PackedVector2Array([bit.at + long, bit.at + side, bit.at - long, bit.at - side]), Color(bright.lerp(color, part), fade))
	else:
		if bit.element == KelvinState.FIRE:
			draw_rect(Rect2(bit.at - Vector2(size, size), Vector2(size, size) * 2.0), Color(Color("e2401a"), fade * 0.4))
		draw_rect(Rect2(bit.at - Vector2(size, size) * 0.55, Vector2(size, size) * 1.1), Color(bright.lerp(color, minf(part * 1.4, 1.0)), fade))
