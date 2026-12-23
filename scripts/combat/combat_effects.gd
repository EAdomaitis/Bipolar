class_name CombatEffects
extends Node2D
## Draws shots, drones, their flames and what breaks. Visual only.

const MAX_BITS := 260
const FLAMES_PER_SECOND := 210.0
const WARN := Color("fff3d6")
const DRONE := preload("res://art/sprites/drone.png")
const DRONE_CELL := Vector2(112, 96)
## Where the glowing core sits in the drone picture, from its center.
const CORE := Vector2(1.75, 1.75)
const CORES := preload("res://art/sprites/drone_core.png")
const CORE_CELL := 24.0
## Pictures in the core sheet: resting 0 and 1, filling 2 to 5, firing 6 and 7.
const CORE_FILL := 2
const CORE_STEPS := 4
const CORE_FIRE := 6
const WRECK_LIFE := 0.7

var _field: CombatField
var _player: Player
var _thermal: ThermalField
var _flames := Flames.new()
var _bits: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
## Dead drones on their way down: {"at", "velocity", "side", "age"}.
var _wrecks: Array[Dictionary] = []
var _owed := 0.0
var _muzzle := 0.0
var _time := 0.0
var _rng := RandomNumberGenerator.new()


func setup(field: CombatField, thermal: ThermalField) -> void:
	_field = field
	_player = field.player
	_thermal = thermal
	_rng.seed = 21
	add_child(_flames)
	_player.attack.fired.connect(func() -> void: _muzzle = 1.0)
	_player.was_hurt.connect(func(element: StringName) -> void:
		_thermal.shake = maxf(_thermal.shake, 0.6)
		_ring(_player.chest(), element, 34.0)
		if element == KelvinState.FIRE:
			_flames.burst(_player.chest(), 14, 240.0, 26.0)
		else:
			_burst(_player.chest(), element, 14, 170.0))
	field.hit.connect(func(at: Vector2) -> void: _burst(at, KelvinState.FIRE, 5, 130.0))
	field.killed.connect(func(enemy: Enemy) -> void:
		_thermal.shake = maxf(_thermal.shake, 0.3)
		_ring(enemy.position, KelvinState.FIRE, 42.0)
		_flames.burst(enemy.position, 26, 260.0, 34.0)
		_wrecks.append({"at": enemy.position, "velocity": Vector2(-enemy.side * 60.0, -150.0), "side": enemy.side, "age": 0.0})
		_burst(enemy.position, KelvinState.FLOW, 18, 240.0))
	field.shot_ended.connect(func(shot: CombatField.Shot) -> void: _burst(shot.position, KelvinState.FLOW, 5, 120.0))


func _ring(at: Vector2, element: StringName, size: float) -> void:
	_rings.append({"at": at, "color": KelvinState.BRIGHT[element], "size": size, "age": 0.0})


func _burst(at: Vector2, element: StringName, count: int, speed: float) -> void:
	for i in count:
		if _bits.size() < MAX_BITS:
			_bits.append({"at": at, "velocity": Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.3, 1.0) * speed,
					"element": element, "life": _rng.randf_range(0.2, 0.45), "size": _rng.randf_range(1.2, 2.6), "age": 0.0})


func _process(delta: float) -> void:
	if _player == null:
		return
	var step := delta * (ReboundField.AIM_SPEED if _player.is_aiming_rebound else 1.0)
	_time += step
	_muzzle = move_toward(_muzzle, 0.0, step * 12.0)
	for enemy in _field.enemies:
		if enemy.flame.size.x > 0.0:
			_breathe(enemy, step)
	for wreck in _wrecks:
		wreck.age += step
		wreck.velocity.y += 900.0 * step
		wreck.at += wreck.velocity * step
	_wrecks = _wrecks.filter(func(w: Dictionary) -> bool: return w.age < WRECK_LIFE)
	for ring in _rings:
		ring.age += step * 3.4
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r.age < 1.0)
	for bit in _bits:
		bit.age += step
		bit.velocity *= exp(-3.5 * step)
		bit.at += bit.velocity * step
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	queue_redraw()


func _breathe(enemy: Enemy, step: float) -> void:
	var from := enemy.position + Vector2(enemy.side * Drone.VENT, 0)
	var length := maxf(enemy.flame.size.x, 8.0)
	_owed += FLAMES_PER_SECOND * step
	while _owed >= 1.0:
		_owed -= 1.0
		var speed := _rng.randf_range(420.0, 620.0)
		# Fire slows as it flies, so it needs a little longer than distance over speed.
		var life := length / speed * _rng.randf_range(0.9, 1.5) + 0.04
		_flames.add(from, Vector2(enemy.side * speed, _rng.randf_range(-70.0, 70.0)), life, _rng.randf_range(14.0, 34.0), 60.0)


func _draw() -> void:
	if _player == null:
		return
	for enemy in _field.enemies:
		if not enemy.is_gone:
			_draw_drone(enemy)
	for wreck in _wrecks:
		draw_set_transform(wreck.at, wreck.age * 5.0 * wreck.side, Vector2(-wreck.side, 1))
		_draw_frame(7, Color(1, 1, 1, 1.0 - pow(wreck.age / WRECK_LIFE, 3.0)))
	draw_set_transform(Vector2.ZERO)
	for bit in _bits:
		var part: float = bit.age / bit.life
		var color: Color = KelvinState.BRIGHT[bit.element].lerp(KelvinState.COLORS[bit.element], part)
		draw_line(bit.at, bit.at - bit.velocity * 0.045, Color(color, 1.0 - part * part), bit.size)
	for ring in _rings:
		draw_arc(ring.at, 6.0 + ring.size * sqrt(ring.age), 0.0, TAU, 40, Color(ring.color, 1.0 - ring.age), 3.0 * (1.0 - ring.age) + 0.5)
	for shot in _field.shots:
		_draw_shot(shot)
	if _muzzle > 0.0 and not _player.is_out:
		draw_circle(_field.hand(), 8.0 * _muzzle, Color(KelvinState.BRIGHT[KelvinState.FLOW], _muzzle))


## Which core picture shows what the drone is about to do. It fills in steps before a flame and empties after.
static func core_frame(enemy: Enemy, time: float) -> int:
	if enemy.flame.size.x > 0.0:
		return CORE_FIRE + int(time * 20.0) % 2
	if enemy.warning > 0.0:
		return CORE_FILL + mini(int(enemy.warning * CORE_STEPS), CORE_STEPS - 1)
	if enemy.cooling > 0.0:
		return CORE_FILL + mini(int(enemy.cooling * (CORE_STEPS - 1)), CORE_STEPS - 2)
	return int(time * 1.5) % 2


func _draw_drone(enemy: Enemy) -> void:
	var at := enemy.position
	var heat := enemy.warning
	if heat > 0.0:
		at += Vector2(sin(_time * 90.0), cos(_time * 71.0)) * 1.5 * heat
	var core := core_frame(enemy, _time)
	var lit := clampf((core - 1) / float(CORE_STEPS), 0.0, 1.0)
	for i in 3:
		draw_circle(at, 16.0 + i * 7.0 + lit * 8.0, Color(1.0, 0.35 + 0.35 * lit, 0.15, 0.02 + lit * 0.09))
	# The art faces left. It turns by flipping.
	draw_set_transform(at, enemy.side * 0.05, Vector2(-enemy.side, 1))
	var hot := Color.WHITE.lerp(Color(1.5, 0.95, 0.75), heat).lerp(Color(4, 4, 4), enemy.flash)
	var beat := int(_time * (14.0 if heat > 0.0 else 3.0)) % 2
	var frame := beat
	if enemy.flame.size.x > 0.0:
		frame = 4 + beat
	elif heat > 0.0:
		frame = 2 if heat < 0.4 else 3
	elif enemy.health <= enemy.max_health * 0.5:
		frame = 6
	_draw_frame(frame, hot)
	var wide := CORE_CELL * 0.5
	draw_texture_rect_region(CORES, Rect2(CORE - Vector2.ONE * wide * 0.5, Vector2.ONE * wide), Rect2(CORE_CELL * core, 0, CORE_CELL, CORE_CELL), Color.WHITE.lerp(Color(4, 4, 4), enemy.flash))
	if lit > 0.0:
		draw_circle(CORE, 4.0 + lit * 5.0, Color(1.0, 0.5 + 0.4 * lit, 0.3, lit * 0.25))
	draw_set_transform(Vector2.ZERO)
	if heat > 0.0 and enemy.flame.size.x <= 0.0:
		draw_rect(Rect2(at + Vector2(-1.5, -36), Vector2(3, 9)), WARN)
		draw_rect(Rect2(at + Vector2(-1.5, -25), Vector2(3, 3)), WARN)


func _draw_frame(frame: int, tint: Color) -> void:
	draw_texture_rect_region(DRONE, Rect2(-DRONE_CELL * 0.25, DRONE_CELL * 0.5), Rect2(Vector2(DRONE_CELL.x * frame, 0), DRONE_CELL), tint)


func _draw_shot(shot: CombatField.Shot) -> void:
	var back := Vector2(-shot.side, 0)
	var color: Color = KelvinState.COLORS[KelvinState.FLOW]
	for i in 5:
		draw_circle(shot.position + back * 4.5 * i, 5.0 - i * 0.8, Color(color, 0.5 - i * 0.09))
	draw_circle(shot.position, 5.0, color)
	draw_circle(shot.position, 3.4, KelvinState.BRIGHT[KelvinState.FLOW])
	draw_circle(shot.position - back, 1.8, Color.WHITE)
