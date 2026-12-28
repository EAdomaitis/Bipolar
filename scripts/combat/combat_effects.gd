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
var _blast := FlowBlast.new()
var ice := IceShards.new()
var _bits: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
## Dead drones on their way down: {"at", "velocity", "side", "age"}.
var _wrecks: Array[Dictionary] = []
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
	add_child(_blast)
	add_child(ice)
	_player.respawned.connect(_blast.clear)
	_player.attack.fired.connect(func() -> void: _muzzle = 1.0)
	_player.attack.charged.connect(func(element: StringName) -> void:
		_muzzle = 1.0
		if element == KelvinState.FLOW:
			_blast.leave(_field.shown_hand(), _player.attack_side())
		else:
			_let_go(_field.shown_hand(), element)
		_thermal.shake = maxf(_thermal.shake, 0.3))
	field.burst.connect(func(at: Vector2) -> void:
		_snow.bloom(at, 70.0)
		_snow.burst(at, 14, 210.0, 13.0)
		ice.chips(at, 14, 260.0, 8.0, _floor(at))
		ice.puff(at, 6, 70.0, 20.0)
		_ring(at, KelvinState.ICE, 34.0))
	field.froze.connect(func(enemy: Enemy) -> void:
		_snow.burst(enemy.position, 12, 130.0, 12.0)
		_ring(enemy.position, KelvinState.ICE, 38.0))
	field.blocked.connect(func(at: Vector2) -> void: _burst(at, KelvinState.FLOW, 6, 190.0))
	_player.was_hurt.connect(func(element: StringName) -> void:
		_thermal.shake = maxf(_thermal.shake, 0.6)
		if element == KelvinState.FIRE:
			_flames.burst(_player.chest(), 14, 240.0, 26.0)
		else:
			_burst(_player.chest(), element, 14, 170.0))
	field.hit.connect(func(at: Vector2) -> void:
		_burst(at, KelvinState.FIRE, 5, 130.0)
		for shot in field.shots:
			if shot.kind == CombatField.Kind.BOLT and shot.position.distance_to(at) < 60.0:
				_land(at, shot.way, false)
				break)
	field.killed.connect(func(enemy: Enemy) -> void:
		_thermal.shake = maxf(_thermal.shake, 0.3)
		_ring(enemy.position, KelvinState.FIRE, 42.0)
		_flames.burst(enemy.position, 26, 260.0, 34.0)
		if enemy is Warden or enemy is Drone:
			_wrecks.append({"at": enemy.position, "velocity": Vector2(-enemy.side * 60.0, -150.0), "side": enemy.side, "age": 0.0, "is_warden": enemy is Warden})
		_burst(enemy.position, KelvinState.FLOW, 18, 240.0))
	field.blocks.rose.connect(func(area: Rect2) -> void:
		var foot := Vector2(area.get_center().x, area.end.y)
		ice.chips(foot - Vector2(0, 6), 9, 260.0, 6.0, area.end.y, Vector2(area.size.x * 0.5, 4))
		ice.puff(foot - Vector2(0, 6), 5, 90.0, 20.0)
		ice.puff(Vector2(foot.x, area.position.y), 3, 50.0, 14.0)
		_snow.burst(Vector2(foot.x, area.position.y), 5, 120.0, 8.0))
	field.blocks.broke.connect(func(area: Rect2) -> void:
		var middle := area.get_center()
		ice.chips(middle, 12 + int(area.size.y / 8.0), 190.0, 12.0, area.end.y, area.size * 0.42)
		ice.puff(middle, 6, 80.0, 24.0)
		_snow.burst(middle, 8, 140.0, 10.0))
	field.threat_ended.connect(_end_threat)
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
			_land(shot.drawn(shot.position), shot.way, true)
		_burst(shot.drawn(shot.position), shot.element, 5, 120.0))


## Where something dropped from here would come to rest, if there is a floor near.
func _floor(at: Vector2) -> float:
	var hit := _field._ray(at, at + Vector2(0, 260), Player.SOLID_BIT)
	return INF if hit.is_empty() else hit.position.y


## An enemy's shot goes out the way it was made: in flames, in splinters, or in a ring of pollen.
func _end_threat(threat: Threats.Threat) -> void:
	var at := threat.position
	_ring(at, threat.element, 15.0)
	_burst(at, threat.element, 8, 170.0)
	if threat.element == KelvinState.FIRE:
		_flames.burst(at, 9, 170.0, 19.0)
	elif threat.element == KelvinState.ICE:
		ice.chips(at, 7, 160.0, 4.5)
		ice.puff(at, 3, 40.0, 12.0)


func _land(at: Vector2, way: Vector2, is_wall: bool) -> void:
	_blast.land(at, way, is_wall)
	_thermal.shake = maxf(_thermal.shake, 0.4 if is_wall else 0.3)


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
		_flare(_charge_at(), _player.temperature.state())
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
			ice.chips(enemy.position, 20, 250.0, 9.0, _floor(enemy.position), Vector2(enemy.perch.x * 0.45, enemy.perch.y * 0.7))
			ice.puff(enemy.position, 7, 60.0, 16.0)
			if not enemy.is_gone and enemy is Drone:
				_breaking[enemy] = 0.0
	_iced = _field.enemies.filter(func(e: Enemy) -> bool: return e.frozen > 0.0 and not e.is_gone)
	_blast.follow(_field.shots, step)
	if _player.attack.charge > 0.0 and not _player.is_out:
		_gather(step)
	for ring in _rings:
		ring.age += step * 3.4
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r.age < 1.0)
	for bit in _bits:
		bit.age += step
		bit.velocity *= exp(-3.5 * step)
		bit.at += bit.velocity * step
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	queue_redraw()


## The charge is full: it goes off like a small star at his hand.
func _flare(at: Vector2, state: StringName) -> void:
	_blast.flare()
	match state:
		KelvinState.ICE:
			_snow.burst(at, 9, 130.0, 8.0)
			_snow.bloom(at, 46.0)
			ice.chips(at, 6, 150.0, 4.0)
		KelvinState.FIRE:
			_flames.burst(at, 14, 190.0, 18.0)
		_:
			_blast.plasma.burst(at, 14, 190.0, 18.0)


## What his state is made of is drawn in: violet fire, snow or flames.
func _gather(step: float) -> void:
	var charge := _player.attack.charge
	var at := _charge_at()
	if _player.temperature.state() == KelvinState.FLOW:
		_blast.charge_sparks(at, charge, step)
	elif _rng.randf() < step * 34.0 * charge:
		var out := Vector2.from_angle(_rng.randf() * TAU)
		if _player.temperature.state() == KelvinState.FIRE:
			_flames.add(at + out * 24.0, -out * 130.0, 0.2, _rng.randf_range(9.0, 18.0), 20.0)
		else:
			_snow.add(at + out * 30.0, -out * 130.0, 0.24, _rng.randf_range(5.0, 9.0), 0.0, 0.0)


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
	if _muzzle > 0.0 and not _player.is_out:
		_draw_muzzle(_field.shown_hand(), _player.attack_side(), _player.temperature.state())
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
			pass # FlowBlast draws it.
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
	var bright: Color = KelvinState.BRIGHT[shot.element]
	var at := shot.shown_at()
	var beat := sin(_time * 46.0 + shot.flown * 0.1)
	FlowBlast.light(self, at, 17.0 + beat * 2.0, Color(color, 0.6))
	# A tail that tapers and wags, never longer than it has flown.
	var long := minf(shot.flown, 26.0)
	var out := shot.way.orthogonal()
	for layer: Array in [[1.0, 5.0, Color(color, 0.45)], [0.72, 3.6, Color(bright, 0.6)], [0.42, 2.0, Color(1, 1, 1, 0.85)]]:
		var wag := out * sin(_time * 40.0) * 2.4
		draw_colored_polygon(PackedVector2Array([at + out * layer[1], at - shot.way * (long * layer[0] + 1.0) + wag, at - out * layer[1]]), layer[2])
	# Two motes circle it, so it is never still.
	for side: float in [0.0, PI]:
		var turn := _time * 34.0 + side
		draw_circle(at - shot.way * (3.0 + 2.0 * cos(turn)) + out * sin(turn) * 6.5, 1.3, Color(bright, 0.65 + 0.35 * cos(turn)))
	draw_circle(at, 4.6 + beat * 0.4, bright)
	draw_circle(at + shot.way * 0.6, 2.8, Color.WHITE)


## A long, pointed piece of ice.
func _draw_icicle(at: Vector2, way: Vector2, long: float, wide: float) -> void:
	var out := way.orthogonal() * wide
	var tip := at + way * long * 0.6
	var tail := at - way * long
	draw_colored_polygon(PackedVector2Array([tip, at + out, tail, at - out]), KelvinState.COLORS[KelvinState.ICE])
	draw_colored_polygon(PackedVector2Array([tip, at + out * 0.9, tail]), KelvinState.BRIGHT[KelvinState.ICE])
	draw_line(tip, tail, Color.WHITE, 1.0)


## The Ice charge: a spinning star with four long points, the slants it will burst along.
func _draw_shard(shot: CombatField.Shot) -> void:
	var at := shot.shown_at()
	var ice_color: Color = KelvinState.COLORS[KelvinState.ICE]
	var beat := sin(_time * 21.0)
	FlowBlast.light(self, at, 48.0 + beat * 4.0, Color(ice_color, 0.5))
	# Its own ghosts, a little behind and a little less turned.
	for echo: int in [3, 2, 1, 0]:
		if shot.flown < echo * 9.0:
			continue
		var spot := at - shot.way * echo * 9.0
		for i in 4:
			var way := Vector2.from_angle((_time - echo * 0.03) * 15.0 * shot.way.x + TAU * i / 4.0)
			if echo > 0:
				draw_line(spot + way * 4.0, spot + way * (16.0 - echo * 2.0), Color(ice_color, 0.42 - echo * 0.11), 4.0 - echo)
			else:
				_draw_icicle(spot + way * 7.0, way, 13.0 + beat, 5.0)
				_draw_icicle(spot + way.rotated(PI / 4.0) * 5.0, way.rotated(PI / 4.0), 7.0, 3.0)
	# Frost it leaves hanging in rings.
	for i in 2:
		var part := fposmod(_time * 3.4 + i * 0.5, 1.0)
		draw_arc(at, 10.0 + 17.0 * part, 0.0, TAU, 28, Color(KelvinState.BRIGHT[KelvinState.ICE], 0.65 * (1.0 - part)), 2.0 * (1.0 - part) + 0.4)
	FlowBlast.light(self, at, 11.0, Color.WHITE)
	draw_circle(at, 3.6, Color.WHITE)


## A flash in the shape of what he fired: spikes thrown forward from his palm, gone in a moment.
func _draw_muzzle(at: Vector2, side: float, state: StringName) -> void:
	var color: Color = KelvinState.COLORS[state]
	FlowBlast.light(self, at, 26.0 * _muzzle, Color(color, 0.8 * _muzzle))
	for i in 5:
		var way := Vector2(side, 0).rotated((i - 2) * 0.52)
		var long := (17.0 if i == 2 else 12.0 if i % 2 == 1 else 7.0) * (0.45 + 0.75 * _muzzle)
		var out := way.orthogonal() * 2.6 * _muzzle
		if out.length() > 0.3:
			draw_colored_polygon(PackedVector2Array([at + out, at + way * long, at - out]), Color(KelvinState.BRIGHT[state].lerp(Color.WHITE, 0.5), _muzzle))
	FlowBlast.light(self, at, 8.0 * _muzzle, Color.WHITE)


## A charged shot of ice or fire leaves his palm.
func _let_go(at: Vector2, state: StringName) -> void:
	var side := float(_player.attack_side())
	for i in 10:
		var way := Vector2(side, 0).rotated(_rng.randf_range(-0.9, 0.9)) * _rng.randf_range(90.0, 260.0)
		if state == KelvinState.FIRE:
			_flames.add(at, way, _rng.randf_range(0.15, 0.32), _rng.randf_range(12.0, 24.0), 40.0)
		else:
			_snow.add(at, way, _rng.randf_range(0.3, 0.7), _rng.randf_range(6.0, 11.0))
	if state == KelvinState.ICE:
		_snow.bloom(at, 52.0)


func _charge_at() -> Vector2:
	return _field.shown_hand(CombatField.CHARGE_AHEAD)


## Energy gathers at his hand while he charges. The shot itself only appears when he lets go.
func _draw_charge() -> void:
	var charge := _player.attack.charge
	if charge <= 0.0 or _player.is_out:
		return
	var state := _player.temperature.state()
	_blast.draw_charge(self, _charge_at(), charge, _player.attack_side(), state)


## Which picture of the ice to show: frost creeps on, the block closes, light runs over it, then it cracks.
static func ice_frame(frozen: float, time: float, froze_for := CombatField.FREEZE_TIME) -> int:
	var age := froze_for - frozen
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
	_draw_ice_frame(ice_frame(enemy.frozen, _time + enemy.home.x * 0.01, enemy.froze_for), at, enemy.side, Color.WHITE.lerp(Color(4, 4, 4), enemy.flash))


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
