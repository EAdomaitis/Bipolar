class_name CombatEffects
extends Node2D
## Draws shots, drones, their flames and what breaks. Visual only.

const MAX_BITS := 260
const FLAMES_PER_SECOND := 210.0
const WARN := Color("fff3d6")
const DRONE := preload("res://art/sprites/drone.png")
const WARDEN := preload("res://art/sprites/warden.png")
const WARDEN_CELL := Vector2(128, 96)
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
const BLAST := preload("res://art/sprites/flow_blast.png")
const BLAST_CELL := Vector2(176, 128)
const BLAST_CORE := Vector2(112, 64)
## Pictures in the blast sheet: flying 0 to 3, gathering 4 and 5, bursting 6 and 7.
const BLAST_GATHER := 4
const BLAST_BURST := 6
const IMPACT_LIFE := 0.30
const ICE_BLOCK := preload("res://art/sprites/drone_frozen.png")
const ICE_CELL := Vector2(144, 120)
const ICE_BURST := 5
const GLINT_EVERY := 1.7
const BREAK_LIFE := 0.16
## Seconds before a thaw when the ice starts to rattle.
const THAW_SIGN := 1.5

var _field: CombatField
var _player: Player
var _thermal: ThermalField
var _flames := Flames.new()
var _snow := Snowflakes.new()
var _bits: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
## Dead drones on their way down: {"at", "velocity", "side", "age"}.
var _wrecks: Array[Dictionary] = []
## Where a Flow blast has just landed: {"at", "turn", "age"}.
var _impacts: Array[Dictionary] = []
## Enemies that were frozen a moment ago, and drones whose ice is breaking: enemy to age.
var _iced: Array[Enemy] = []
var _breaking := {}
var _owed := 0.0
var _poured := 0.0
var _was_ready := false
var _muzzle := 0.0
var _time := 0.0
var _rng := RandomNumberGenerator.new()


func setup(field: CombatField, thermal: ThermalField) -> void:
	_field = field
	_player = field.player
	_thermal = thermal
	_rng.seed = 21
	add_child(_flames)
	add_child(_snow)
	_player.attack.fired.connect(func() -> void: _muzzle = 1.0)
	_player.attack.charged.connect(func(element: StringName) -> void:
		_muzzle = 1.0
		_ring(_field.hand(), element, 26.0)
		_thermal.shake = maxf(_thermal.shake, 0.2))
	field.burst.connect(func(at: Vector2) -> void:
		_snow.bloom(at, 70.0)
		_snow.burst(at, 10, 170.0, 12.0)
		_ring(at, KelvinState.ICE, 34.0))
	field.froze.connect(func(enemy: Enemy) -> void:
		_snow.burst(enemy.position, 12, 130.0, 12.0)
		_ring(enemy.position, KelvinState.ICE, 38.0))
	field.blocked.connect(func(at: Vector2) -> void: _burst(at, KelvinState.FLOW, 6, 190.0))
	_player.was_hurt.connect(func(element: StringName) -> void:
		_thermal.shake = maxf(_thermal.shake, 0.6)
		_ring(_player.chest(), element, 34.0)
		if element == KelvinState.FIRE:
			_flames.burst(_player.chest(), 14, 240.0, 26.0)
		else:
			_burst(_player.chest(), element, 14, 170.0))
	field.hit.connect(func(at: Vector2) -> void:
		_burst(at, KelvinState.FIRE, 5, 130.0)
		for shot in field.shots:
			if shot.kind == CombatField.Kind.BOLT and shot.position.distance_to(at) < 60.0:
				_impact(at)
				break)
	field.killed.connect(func(enemy: Enemy) -> void:
		_thermal.shake = maxf(_thermal.shake, 0.3)
		_ring(enemy.position, KelvinState.FIRE, 42.0)
		_flames.burst(enemy.position, 26, 260.0, 34.0)
		if enemy is Warden or enemy is Drone:
			_wrecks.append({"at": enemy.position, "velocity": Vector2(-enemy.side * 60.0, -150.0), "side": enemy.side, "age": 0.0, "is_warden": enemy is Warden})
		_burst(enemy.position, KelvinState.FLOW, 18, 240.0))
	field.threat_ended.connect(func(threat: Threats.Threat) -> void: _burst(threat.position, threat.element, 5, 130.0))
	field.slammed.connect(func(at: Vector2) -> void:
		_thermal.shake = maxf(_thermal.shake, 0.55)
		_burst(at, KelvinState.FLOW, 14, 260.0))
	field.killed.connect(func(enemy: Enemy) -> void:
		if enemy.is_boss:
			_thermal.shake = 1.2
			for i in 5:
				_ring(enemy.body().get_center(), KelvinState.ALL[i % 3], 60.0 + i * 34.0)
				_flames.burst(enemy.body().get_center(), 26, 200.0 + i * 70.0, 40.0)
				_snow.burst(enemy.body().get_center(), 10, 180.0 + i * 60.0, 16.0))
	field.shot_ended.connect(func(shot: CombatField.Shot) -> void:
		if shot.kind == CombatField.Kind.BOLT:
			_impact(shot.position)
		_burst(shot.position, shot.element, 5, 120.0))


func _impact(at: Vector2) -> void:
	_impacts.append({"at": at, "turn": _rng.randf() * TAU, "age": 0.0})
	_burst(at, KelvinState.FLOW, 12, 260.0)
	_ring(at, KelvinState.FLOW, 40.0)
	_thermal.shake = maxf(_thermal.shake, 0.22)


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
	if _field.flame.size.x > 0.0:
		_pour(step)
	for shot in _field.shots:
		_trail(shot, step)
	var is_ready := _player.attack.charge >= 1.0
	if is_ready and not _was_ready:
		_ring(_field.hand(), _player.temperature.state(), 20.0)
	_was_ready = is_ready
	for wreck in _wrecks:
		wreck.age += step
		wreck.velocity.y += 900.0 * step
		wreck.at += wreck.velocity * step
	_wrecks = _wrecks.filter(func(w: Dictionary) -> bool: return w.age < WRECK_LIFE)
	for enemy: Enemy in _breaking.keys():
		_breaking[enemy] += step
		if _breaking[enemy] > BREAK_LIFE or enemy.is_gone or enemy.frozen > 0.0:
			_breaking.erase(enemy)
	for enemy in _iced:
		if enemy.frozen <= 0.0 or enemy.is_gone:
			_snow.burst(enemy.position, 14, 190.0, 12.0)
			_burst(enemy.position, KelvinState.ICE, 14, 210.0)
			if not enemy.is_gone and enemy is Drone:
				_breaking[enemy] = 0.0
	_iced = _field.enemies.filter(func(e: Enemy) -> bool: return e.frozen > 0.0 and not e.is_gone)
	for impact in _impacts:
		impact.age += step
	_impacts = _impacts.filter(func(i: Dictionary) -> bool: return i.age < IMPACT_LIFE)
	for ring in _rings:
		ring.age += step * 3.4
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r.age < 1.0)
	for bit in _bits:
		bit.age += step
		bit.velocity *= exp(-3.5 * step)
		bit.at += bit.velocity * step
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	queue_redraw()


## The Fire charge, thicker and wilder than a drone's flame.
func _pour(step: float) -> void:
	var way := _player.attack_side()
	var length := maxf(_field.flame.size.x, 10.0)
	_poured += FLAMES_PER_SECOND * 1.5 * step
	while _poured >= 1.0:
		_poured -= 1.0
		var speed := _rng.randf_range(420.0, 680.0)
		_flames.add(_field.shown_hand(), Vector2(way * speed, _rng.randf_range(-90.0, 90.0)) + _player.velocity * 0.4, length / speed * _rng.randf_range(0.9, 1.5) + 0.04, _rng.randf_range(15.0, 38.0), 70.0)


func _trail(shot: CombatField.Shot, step: float) -> void:
	if shot.kind == CombatField.Kind.BOLT:
		# Loose sparks peel off its ribbons.
		if _bits.size() < MAX_BITS and _rng.randf() < step * 50.0:
			_bits.append({"at": shot.shown_at() - shot.way * _rng.randf_range(10.0, 34.0) + Vector2(0, _rng.randf_range(-13.0, 13.0)), "velocity": shot.way * 60.0 + Vector2(0, _rng.randf_range(-50.0, 50.0)),
					"element": KelvinState.FLOW, "life": _rng.randf_range(0.2, 0.4), "size": _rng.randf_range(1.5, 2.5), "age": 0.0})
		return
	if shot.element == KelvinState.FLOW or _rng.randf() > step * 34.0:
		return
	if shot.element == KelvinState.FIRE:
		_flames.add(shot.shown_at(), shot.way * 90.0, 0.22, _rng.randf_range(8.0, 15.0), 60.0)
	else:
		_snow.add(shot.shown_at(), shot.way * 40.0, 0.45, _rng.randf_range(5.0, 9.0), 2.0, 40.0)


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
		if not enemy.is_gone and (enemy is Warden or enemy is Drone):
			enemy.draw_smoothly(_draw_enemy.bind(enemy))
	for wreck in _wrecks:
		draw_set_transform(wreck.at, wreck.age * 5.0 * wreck.side, Vector2(-wreck.side, 1))
		var fade := Color(1, 1, 1, 1.0 - pow(wreck.age / WRECK_LIFE, 3.0))
		if wreck.is_warden:
			_draw_warden_frame(5, fade)
		else:
			_draw_frame(7, fade)
	draw_set_transform(Vector2.ZERO)
	for bit in _bits:
		var part: float = bit.age / bit.life
		var color: Color = KelvinState.BRIGHT[bit.element].lerp(KelvinState.COLORS[bit.element], part)
		draw_line(bit.at, bit.at - bit.velocity * 0.045, Color(color, 1.0 - part * part), bit.size)
	for ring in _rings:
		draw_arc(ring.at, 6.0 + ring.size * sqrt(ring.age), 0.0, TAU, 40, Color(ring.color, 1.0 - ring.age), 3.0 * (1.0 - ring.age) + 0.5)
	for shot in _field.shots:
		_draw_shot(shot)
	for impact in _impacts:
		_draw_impact(impact)
	if _muzzle > 0.0 and not _player.is_out:
		draw_circle(_field.shown_hand(), 8.0 * _muzzle, Color(KelvinState.BRIGHT[_player.temperature.state()], _muzzle))
	_draw_charge()


## Which core picture shows what the drone is about to do. It fills in steps before a flame and empties after.
static func core_frame(enemy: Enemy, time: float) -> int:
	if enemy.flame.size.x > 0.0:
		return CORE_FIRE + int(time * 20.0) % 2
	if enemy.warning > 0.0:
		return CORE_FILL + mini(int(enemy.warning * CORE_STEPS), CORE_STEPS - 1)
	if enemy.cooling > 0.0:
		return CORE_FILL + mini(int(enemy.cooling * (CORE_STEPS - 1)), CORE_STEPS - 2)
	return int(time * 1.5) % 2


func _draw_enemy(enemy: Enemy) -> void:
	if enemy is Warden:
		_draw_warden(enemy)
	elif enemy.frozen > 0.0:
		_draw_ice(enemy)
	elif _breaking.has(enemy):
		_draw_ice_frame(ICE_BURST, enemy.position, enemy.side, Color.WHITE)
	else:
		_draw_drone(enemy)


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
	match shot.kind:
		CombatField.Kind.BOLT:
			_draw_bolt(shot)
		CombatField.Kind.SHARD:
			_draw_shard(shot)
		CombatField.Kind.CHIP:
			_draw_icicle(shot.shown_at(), shot.way, 13.0, 4.0)
		_:
			_draw_pellet(shot)


## A tap looks like his state: a violet pulse, an icicle or a small fireball.
func _draw_pellet(shot: CombatField.Shot) -> void:
	if shot.element == KelvinState.ICE:
		draw_circle(shot.shown_at(), 8.0, Color(KelvinState.COLORS[KelvinState.ICE], 0.22))
		_draw_icicle(shot.shown_at(), shot.way, 11.0, 3.6)
		return
	var color: Color = KelvinState.COLORS[shot.element]
	var is_fire := shot.element == KelvinState.FIRE
	for i in 5:
		var wag := Vector2(0, sin(_time * 40.0 + i * 1.7) * i * 0.6) if is_fire else Vector2.ZERO
		draw_circle(shot.shown_at() - shot.way * 4.5 * i + wag, 5.0 - i * 0.8, Color(color, 0.5 - i * 0.09))
	draw_circle(shot.shown_at(), 5.0, color)
	draw_circle(shot.shown_at(), 3.4, KelvinState.BRIGHT[shot.element])
	draw_circle(shot.shown_at() + shot.way, 1.8, Color.WHITE)


## A long, pointed piece of ice.
func _draw_icicle(at: Vector2, way: Vector2, long: float, wide: float) -> void:
	var out := way.orthogonal() * wide
	var tip := at + way * long * 0.6
	var tail := at - way * long
	draw_colored_polygon(PackedVector2Array([tip, at + out, tail, at - out]), KelvinState.COLORS[KelvinState.ICE])
	draw_colored_polygon(PackedVector2Array([tip, at + out * 0.9, tail]), KelvinState.BRIGHT[KelvinState.ICE])
	draw_line(tip, tail, Color.WHITE, 1.0)


## The Flow charge: a living comet with two fading echoes behind it.
func _draw_bolt(shot: CombatField.Shot) -> void:
	var color: Color = KelvinState.COLORS[KelvinState.FLOW]
	var frame := int(_time * 18.0) % 4
	for i in 4:
		draw_circle(shot.shown_at() - shot.way * i * 7.0, 25.0 - i * 4.0, Color(color, 0.07))
	for echo: int in [2, 1, 0]:
		# Echoes only show once it has flown far enough to leave them.
		if shot.flown < echo * 16.0:
			continue
		var tint := Color(1, 1, 1) if echo == 0 else Color(color, 0.42 - echo * 0.13)
		_draw_blast((frame + echo) % 4, shot.shown_at() - shot.way * echo * 16.0, 1.0 - echo * 0.10, 0.0, tint, shot.way.x)


## One picture of the blast, with its core at `at`.
func _draw_blast(frame: int, at: Vector2, size: float, turn: float, tint: Color, side := 1.0) -> void:
	draw_set_transform(at, turn, Vector2(signf(side), 1) * size * 0.5)
	draw_texture_rect_region(BLAST, Rect2(-BLAST_CORE, BLAST_CELL), Rect2(Vector2(BLAST_CELL.x * frame, 0), BLAST_CELL), tint)
	draw_set_transform(Vector2.ZERO)


## A white starburst, then crescents flying apart.
func _draw_impact(impact: Dictionary) -> void:
	var part: float = impact.age / IMPACT_LIFE
	if part < 0.35:
		_draw_blast(BLAST_BURST, impact.at, 0.75 + part * 1.2, impact.turn, Color.WHITE)
	else:
		_draw_blast(BLAST_BURST + 1, impact.at, 0.85 + part * 0.6, impact.turn + part * 0.8, Color(1, 1, 1, 1.0 - pow(part, 3.0)))


## The Ice charge: a spinning star with four long points, the slants it will burst along.
func _draw_shard(shot: CombatField.Shot) -> void:
	draw_circle(shot.shown_at(), 19.0, Color(KelvinState.COLORS[KelvinState.ICE], 0.16))
	draw_circle(shot.shown_at(), 13.0, Color(KelvinState.COLORS[KelvinState.ICE], 0.20))
	for i in 4:
		var way := Vector2.from_angle(_time * 15.0 * shot.way.x + TAU * i / 4.0)
		_draw_icicle(shot.shown_at() + way * 6.0, way, 11.0, 4.4)
	draw_circle(shot.shown_at(), 3.5, Color.WHITE)


## Light gathers at his hand while he charges, and pulses once it is ready.
func _draw_charge() -> void:
	var charge := _player.attack.charge
	if charge <= 0.0 or _player.is_out:
		return
	var state := _player.temperature.state()
	var at := _field.shown_hand()
	var color: Color = KelvinState.COLORS[state]
	var bright: Color = KelvinState.BRIGHT[state]
	for i in 7:
		var part := fposmod(_time * 2.6 + i * 0.37, 1.0)
		var way := Vector2.from_angle(i * 2.4 + floorf(_time * 2.6 + i * 0.37) * 1.3)
		draw_line(at + way * (26.0 * (1.0 - part) + 5.0), at + way * (20.0 * (1.0 - part) + 3.0), Color(bright, part * charge), 1.5)
	var beat := 1.0 + 0.18 * sin(_time * 32.0) if charge >= 1.0 else 1.0
	if state == KelvinState.FLOW:
		# Energy swirls into a ball, then spins hard once it is ready to go.
		draw_circle(at, (8.0 + 12.0 * charge) * beat, Color(color, 0.16))
		_draw_blast(BLAST_GATHER if charge < 1.0 else BLAST_GATHER + 1, at, (0.25 + 0.55 * charge) if charge < 1.0 else 0.56 * beat, _time * (9.0 + 9.0 * charge) * _player.attack_side(), Color.WHITE)
		return
	draw_circle(at, (4.0 + 7.0 * charge) * beat, Color(color, 0.35))
	draw_circle(at, (2.0 + 4.0 * charge) * beat, bright)
	if charge >= 1.0:
		draw_circle(at, 3.0 * beat, Color.WHITE)
		draw_arc(at, 13.0 * beat, 0.0, TAU, 28, Color(bright, 0.7), 1.5)


## Which picture of the ice to show: frost creeps on, the block closes, light runs over it, then it cracks.
static func ice_frame(frozen: float, time: float) -> int:
	var age := CombatField.FREEZE_TIME - frozen
	if age < 0.14:
		return 0 if age < 0.06 else 1
	if frozen < THAW_SIGN:
		return 4
	return 3 if fmod(time, GLINT_EVERY) < 0.12 else 2


## The drone inside its block of ice. It rattles before it breaks.
func _draw_ice(enemy: Enemy) -> void:
	var thaw := clampf(1.0 - enemy.frozen / THAW_SIGN, 0.0, 1.0)
	var at := enemy.position + Vector2(sin(_time * 70.0) * 1.6 * thaw, 0)
	for i in 3:
		draw_circle(at, 44.0 - i * 9.0, Color(0.45, 0.80, 1.0, 0.05))
	_draw_ice_frame(ice_frame(enemy.frozen, _time + enemy.home.x * 0.01), at, enemy.side, Color.WHITE.lerp(Color(4, 4, 4), enemy.flash))


func _draw_ice_frame(frame: int, at: Vector2, side: float, tint: Color, size := 1.0) -> void:
	draw_set_transform(at, 0.0, Vector2(-side, 1) * size)
	draw_texture_rect_region(ICE_BLOCK, Rect2(-ICE_CELL * 0.25, ICE_CELL * 0.5), Rect2(Vector2(ICE_CELL.x * frame, 0), ICE_CELL), tint)
	draw_set_transform(Vector2.ZERO)


## Hovering 2, plates lit, hurt, frozen, broken.
func _draw_warden(enemy: Enemy) -> void:
	var frame := int(_time * 3.0) % 2
	if enemy.guard > 0.0:
		frame = 2
	elif enemy.flash > 0.0 or enemy.health < enemy.max_health * 0.5:
		frame = 3
	var at := enemy.position
	if enemy.frozen > 0.0:
		frame = 4
		var thaw := clampf(1.0 - enemy.frozen / THAW_SIGN, 0.0, 1.0)
		at.x += sin(_time * 70.0) * 1.6 * thaw
	draw_circle(at, 30.0, Color(0.35, 0.65, 1.0, 0.07))
	draw_set_transform(at, 0.0, Vector2(enemy.side, 1))
	_draw_warden_frame(frame, Color.WHITE.lerp(Color(4, 4, 4), enemy.flash))
	draw_set_transform(Vector2.ZERO)
	if enemy.frozen > 0.0 and enemy.frozen < THAW_SIGN:
		var crack := Color(0.06, 0.14, 0.4, 1.0 - enemy.frozen / THAW_SIGN)
		draw_polyline(PackedVector2Array([at + Vector2(8, -21), at + Vector2(3, -9), at + Vector2(11, -1), at + Vector2(5, 19)]), crack, 1.5)
		draw_polyline(PackedVector2Array([at + Vector2(3, -9), at + Vector2(-12, -2), at + Vector2(-17, 8)]), crack, 1.5)


func _draw_warden_frame(frame: int, tint: Color) -> void:
	draw_texture_rect_region(WARDEN, Rect2(-WARDEN_CELL * 0.25, WARDEN_CELL * 0.5), Rect2(Vector2(WARDEN_CELL.x * frame, 0), WARDEN_CELL), tint)
