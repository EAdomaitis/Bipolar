class_name Threats
extends Node2D
## What enemies throw. A hit costs Kelvin one temperature step, or only a push when it has no element.
## A charged Flow shot wipes out any it passes. Some can be grabbed and thrown back with a rebound.

class Threat:
	var position := Vector2.ZERO
	var was_at := Vector2.INF
	var velocity := Vector2.ZERO
	var element := KelvinState.FLOW
	## Half its width and height. Waves are tall.
	var half := Vector2(6, 6)
	var look := &"orb"
	var pull := 0.0
	var life := 6.0
	var age := 0.0
	## It hangs still and harmless for this long first.
	var delay := 0.0
	var hits_walls := true
	## Turns toward Kelvin this fast, in radians a second.
	var homing := 0.0
	var target: ReboundField.Target
	## Thrown back by Kelvin: it hurts enemies now.
	var is_friendly := false
	var is_over := false

const BODY := Vector2(16, 40)
const RETURN_DAMAGE := 5.0
const MAX := 220

var all: Array[Threat] = []
var _field: CombatField
var _time := 0.0


func setup(field: CombatField) -> void:
	_field = field


func clear() -> void:
	for threat in all:
		_let_go(threat)
	all.clear()


func throw(at: Vector2, velocity: Vector2, element := KelvinState.FLOW, look := &"orb", size := 6.0) -> Threat:
	var threat := Threat.new()
	threat.position = at
	threat.velocity = velocity
	threat.element = element
	threat.look = look
	threat.half = Vector2(size, size)
	if all.size() < MAX:
		all.append(threat)
	return threat


## Something that runs along the ground and has to be jumped.
func wave(at: Vector2, speed: float, element: StringName, tall := 26.0) -> Threat:
	var threat := throw(at - Vector2(0, tall * 0.5), Vector2(speed, 0), element, &"wave")
	threat.half = Vector2(12, tall * 0.5)
	threat.hits_walls = false
	return threat


## A ring of shots, evenly spread from `turn`.
func ring(at: Vector2, count: int, speed: float, turn := 0.0, element := KelvinState.FLOW, look := &"star", size := 5.0) -> void:
	for i in count:
		throw(at, Vector2.from_angle(turn + TAU * i / count) * speed, element, look, size)


## Lets Kelvin rebound off it. The gold outline, sparks and trail show that he can.
func make_grabbable(threat: Threat) -> void:
	var target := ReboundField.Target.new()
	target.position = threat.position
	target.element = threat.element
	target.is_shot = true
	target.has_own_look = true
	target.return_time = 9.0
	threat.target = target
	_field.player.rebound_field.targets.append(target)


func _let_go(threat: Threat) -> void:
	if threat.target != null and _field.player.rebound_field != null:
		_field.player.rebound_field.targets.erase(threat.target)
		threat.target = null


func step(delta: float) -> void:
	var player := _field.player
	var body := Rect2(player.global_position - Vector2(BODY.x * 0.5, BODY.y), BODY)
	for threat: Threat in all.duplicate():
		if threat.delay > 0.0:
			threat.delay -= delta
			continue
		threat.age += delta
		if threat.target != null:
			if player.rebound_target == threat.target:
				continue
			if threat.target.was_redirected:
				threat.is_friendly = true
				threat.velocity = threat.target.velocity.normalized() * 520.0
				threat.pull = 0.0
				threat.homing = 0.0
				threat.life = threat.age + 2.0
				_let_go(threat)
		if threat.homing > 0.0:
			var wanted := (player.chest() - threat.position).angle()
			threat.velocity = threat.velocity.rotated(clampf(angle_difference(threat.velocity.angle(), wanted), -threat.homing * delta, threat.homing * delta))
		threat.velocity.y += threat.pull * delta
		var to := threat.position + threat.velocity * delta
		if threat.hits_walls and not _field._ray(threat.position, to, Player.SOLID_BIT).is_empty():
			threat.is_over = true
			_field.threat_ended.emit(threat)
			continue
		threat.position = to
		if threat.target != null:
			threat.target.position = to
			threat.target.velocity = Vector2.ZERO
		if threat.age > threat.life:
			threat.is_over = true
			continue
		var area := Rect2(threat.position - threat.half, threat.half * 2.0)
		if threat.is_friendly:
			for enemy in _field.enemies:
				if not enemy.is_gone and enemy.is_awake and enemy.meets(area.grow(4.0)):
					_field.damage(enemy, RETURN_DAMAGE, threat.position)
					threat.is_over = true
					break
		elif area.intersects(body.grow(-2.0)) and player.hurt(threat.position - Vector2(threat.velocity.x, 0).limit_length(20.0), threat.element):
			threat.is_over = true
			_field.threat_ended.emit(threat)
			if player.is_out:
				return
	for shot in _field.shots:
		if shot.kind == CombatField.Kind.BOLT:
			for threat in all:
				if threat.look != &"wave" and not threat.is_friendly and threat.position.distance_to(shot.position) < 24.0:
					threat.is_over = true
					_field.threat_ended.emit(threat)
	for threat in all:
		if threat.is_over:
			_let_go(threat)
	all = all.filter(func(t: Threat) -> bool: return not t.is_over)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for threat in all:
		_draw_one(threat)


func _draw_one(threat: Threat) -> void:
	var at := Smooth.between(threat.was_at, threat.position)
	var size := threat.half.x
	var color: Color = KelvinState.COLORS[threat.element]
	var bright: Color = KelvinState.BRIGHT[threat.element]
	if threat.is_friendly:
		color = ReboundField.GOLD
		bright = Color.WHITE
	if threat.element == KelvinState.FLOW and not threat.is_friendly:
		color = Color("ff5fae") # Plain ones are pink, so they never look like Kelvin's own.
		bright = Color("ffe3f1")
	var fade := clampf((threat.life - threat.age) * 5.0, 0.0, 1.0)
	if threat.delay > 0.0:
		fade = 0.45 + 0.3 * sin(_time * 24.0)
		_draw_coming(at, maxf(size, threat.half.y), color, bright)
	# It is thrown with a flash, and swells to its size at once.
	if threat.delay <= 0.0 and threat.age < 0.14:
		var part := threat.age / 0.14
		FlowBlast.light(self, at, size * (6.0 - 2.0 * part), Color(bright, 1.0 - part))
		draw_arc(at, size * (0.8 + 2.4 * part), 0.0, TAU, 24, Color(bright, 1.0 - part), 2.0 * (1.0 - part) + 0.4)
	FlowBlast.light(self, at, maxf(size, threat.half.y) * 3.0, Color(color, 0.5 * fade))
	# Gold marks what he can grab, and what he has thrown back.
	var is_gold := threat.target != null or threat.is_friendly
	if is_gold and threat.velocity.length() > 1.0:
		var way := threat.velocity.normalized()
		ReboundGlow.trail(self, at - way * size, way, size * 0.8, 46.0, _time, fade)
	match threat.look:
		&"wave":
			_draw_wave(threat, at, color, bright, fade)
		&"icicle":
			var way := threat.velocity.normalized() if threat.velocity.length() > 1.0 else Vector2.DOWN
			if is_gold:
				size *= 1.35 # Only how it looks. What it touches stays the same.
			var out := way.orthogonal() * size * 0.8
			if is_gold:
				ReboundGlow.outline(self, PackedVector2Array([at + way * size * 2.0, at + out, at - way * size * 1.6, at - out]), _time, fade)
			elif threat.velocity.length() > 1.0:
				_draw_frost_tail(at - way * size, way, size, fade, threat.age)
			draw_colored_polygon(PackedVector2Array([at + way * size * 2.0, at + out, at - way * size * 1.6, at - out]), Color(color, fade))
			draw_colored_polygon(PackedVector2Array([at + way * size * 2.0, at + out * 0.8, at - way * size * 1.6]), Color(bright, fade))
			# A glint runs along it.
			var glint := fposmod(_time * 2.2, 1.6)
			if glint < 1.0:
				var spot := at + way * size * lerpf(-1.2, 1.7, glint)
				draw_line(spot - out * 0.45, spot + out * 0.45, Color(1, 1, 1, sin(glint * PI) * fade), 2.0)
		&"hand":
			var art: Dictionary = EnemySheets.ALL[&"hand"]
			draw_line(Vector2(at.x, at.y), Vector2(at.x, at.y + 420.0), Color(1.0, 0.9, 0.55, 0.22 * float(threat.delay > 0.0)), 26.0)
			draw_set_transform(at, PI * 0.5, Vector2(0.9, 0.9))
			draw_texture_rect_region(art.art, Rect2(-art.foot, art.cell), Rect2(Vector2.ZERO, art.cell), Color(1, 1, 1, fade))
			draw_set_transform(Vector2.ZERO)
		&"star":
			_draw_star(threat, at, size, color, bright, fade)
		_:
			if is_gold:
				draw_arc(at, size + 2.0, 0, TAU, 28, Color(ReboundGlow.GOLD, (0.75 + 0.25 * sin(_time * 14.0)) * fade), 2.4)
			if threat.is_friendly or threat.element == KelvinState.FLOW:
				_draw_spore(threat, at, size, color, bright, fade)
			elif threat.element == KelvinState.FIRE:
				_draw_fireball(threat, at, size, fade)
			else:
				_draw_snowball(threat, at, size, fade)


## Something is about to be here: a ring closes on the spot, and marks turn around it.
func _draw_coming(at: Vector2, size: float, color: Color, bright: Color) -> void:
	var part := fposmod(_time * 2.4, 1.0)
	draw_arc(at, size * lerpf(3.4, 1.1, part), 0.0, TAU, 28, Color(bright, part), 0.6 + 1.6 * part)
	for i in 4:
		var way := Vector2.from_angle(TAU * i / 4.0 + _time * 4.0)
		draw_line(at + way * size * 1.7, at + way * size * 2.4, Color(color, 0.9), 2.0)


## Lava rock wrapped in fire, tumbling, with flames streaming behind.
func _draw_fireball(threat: Threat, at: Vector2, size: float, fade: float) -> void:
	var way := threat.velocity.normalized() if threat.velocity.length() > 1.0 else Vector2.UP
	var long := minf(threat.age * maxf(threat.velocity.length(), 60.0), size * 6.5)
	for i in 11:
		var part := fposmod(_time * 3.4 + i / 11.0, 1.0)
		var spot := at - way * long * part + way.orthogonal() * sin(_time * 21.0 + i * 2.3 + part * 5.0) * size * 0.55 * part
		SteamVent.puff(self, i + int(_time * 16.0), spot, size * (1.75 - 1.2 * part), way.angle() + PI * 0.5, Color(1.0, lerpf(0.80, 0.16, part), lerpf(0.32, 0.03, part), (1.0 - part) * 0.85 * fade))
	for i in 4:
		var part := fposmod(_time * 2.1 + i * 0.25, 1.0)
		draw_circle(at - way * long * 1.25 * part + way.orthogonal() * sin(i * 3.7 + part * 4.0) * size * 1.2, 1.4 * (1.0 - part) + 0.3, Color(1.0, 0.7, 0.25, (1.0 - part) * fade))
	draw_circle(at, size * 1.06, Color(1.0, 0.62, 0.14, fade))
	# The rock: dark plates with light in the gaps.
	var turn := _time * 7.0
	draw_circle(at, size * 0.9, Color(1.0, 0.80, 0.30, fade))
	# Three jagged plates of different sizes, so it is a rock and not a ball.
	for plate: Array in [[0.0, 0.42, 0.66], [2.3, 0.46, 0.52], [4.1, 0.50, 0.44]]:
		var middle := at + Vector2.from_angle(turn + plate[0]) * size * float(plate[1])
		var shape := PackedVector2Array()
		for k in 6:
			shape.append(middle + Vector2.from_angle(turn + TAU * k / 6.0) * size * float(plate[2]) * (0.72 + 0.34 * absf(sin(k * 2.4 + plate[0]))))
		draw_colored_polygon(shape, Color(0.30, 0.07, 0.05, 0.95 * fade))
		draw_line(shape[4], shape[5], Color(0.85, 0.34, 0.16, fade), 1.0)
	FlowBlast.light(self, at + way * size * 0.5, size * 0.9, Color(1.0, 0.85, 0.45, 0.75 * fade))


## Packed snow bristling with crystals.
func _draw_snowball(threat: Threat, at: Vector2, size: float, fade: float) -> void:
	var way := threat.velocity.normalized() if threat.velocity.length() > 1.0 else Vector2.UP
	_draw_frost_tail(at, way, size, fade, threat.age)
	for i in 6:
		var out := Vector2.from_angle(_time * 6.0 + TAU * i / 6.0)
		var side := out.orthogonal() * size * 0.34
		draw_colored_polygon(PackedVector2Array([at + side, at + out * size * 1.35, at]), Color(0.92, 0.99, 1.0, fade))
		draw_colored_polygon(PackedVector2Array([at, at + out * size * 1.35, at - side]), Color(0.32, 0.66, 0.95, fade))
	draw_circle(at, size * 0.55, Color(0.80, 0.95, 1.0, fade))
	draw_circle(at - Vector2(size, size) * 0.14, size * 0.28, Color(1, 1, 1, fade))


func _draw_frost_tail(at: Vector2, way: Vector2, size: float, fade: float, age: float) -> void:
	var long := size * 5.5 * minf(age * 5.0, 1.0)
	for i in 8:
		var part := fposmod(_time * 1.9 + i / 8.0, 1.0)
		var spot := at - way * long * part + way.orthogonal() * sin(i * 2.7 + _time * 5.0) * size * 0.8 * part
		var arm := (2.8 - 1.8 * part) * minf(size / 6.0, 1.4)
		for k in 3:
			var out := Vector2.from_angle(PI * k / 3.0 + _time * 4.0 + i)
			draw_line(spot - out * arm, spot + out * arm, Color(0.88, 0.98, 1.0, (1.0 - part) * 0.9 * fade), 1.0)


## A living seed: petals beat round a bright heart, and pollen drifts off behind.
func _draw_spore(threat: Threat, at: Vector2, size: float, color: Color, bright: Color, fade: float) -> void:
	var way := threat.velocity.normalized() if threat.velocity.length() > 1.0 else Vector2.UP
	var long := minf(threat.age * maxf(threat.velocity.length(), 60.0), size * 6.0)
	for side: float in [-1.0, 0.0, 1.0]:
		var last := at
		for k in range(1, 9):
			var part := k / 8.0
			var spot := at - way * long * part + way.orthogonal() * (sin(_time * 17.0 - k * 0.8 + side * 2.0) * size * 0.75 * part + side * size * 0.5 * (1.0 - part))
			draw_line(last, spot, Color(color.lerp(bright, 0.4 * (1.0 - part)), (1.0 - part) * 0.85 * fade), size * 0.55 * (1.0 - part) + 0.4)
			last = spot
	var beat := 1.0 + 0.14 * sin(_time * 15.0 + threat.age)
	for i in 5:
		var out := Vector2.from_angle(_time * 5.0 + TAU * i / 5.0)
		var across := out.orthogonal() * size * 0.46
		draw_colored_polygon(PackedVector2Array([at + out * size * 0.2, at + out * size * 0.72 + across, at + out * size * 1.28 * beat, at + out * size * 0.72 - across]), Color(color, fade))
		draw_line(at, at + out * size * beat, Color(bright, 0.8 * fade), 1.0)
	draw_circle(at, size * 0.6, Color(color.darkened(0.45), fade))
	draw_circle(at, size * 0.46 * beat, Color(bright, fade))
	draw_circle(at - Vector2(size, size) * 0.1, size * 0.2, Color(1, 1, 1, fade))


## A cut star that turns and flashes, with a smaller one turning against it.
func _draw_star(threat: Threat, at: Vector2, size: float, color: Color, bright: Color, fade: float) -> void:
	if threat.velocity.length() > 1.0:
		var way := threat.velocity.normalized()
		var long := minf(threat.age * threat.velocity.length(), size * 7.0)
		draw_polygon(PackedVector2Array([at + way.orthogonal() * size * 0.55, at - way * long - way.orthogonal() * 0.2, at - way * long, at - way.orthogonal() * size * 0.55]), PackedColorArray([Color(color, 0.7 * fade), Color(color, 0.0), Color(color, 0.0), Color(color, 0.7 * fade)]))
		for i in 3:
			var part := fposmod(_time * 1.8 + i / 3.0, 1.0)
			var spot := at - way * long * part + way.orthogonal() * sin(i * 4.0) * size * 0.7
			var arm := 3.0 * sin(PI * part)
			draw_line(spot - Vector2(arm, 0), spot + Vector2(arm, 0), Color(bright, fade), 0.9)
			draw_line(spot - Vector2(0, arm), spot + Vector2(0, arm), Color(bright, fade), 0.9)
	var gleam := 1.0 + 0.16 * sin(_time * 18.0 + threat.age * 3.0)
	for layer in 2:
		var turn := _time * (3.0 if layer == 0 else -5.0) + layer * PI / 4.0
		var far := size * (1.8 * gleam if layer == 0 else 1.05)
		for i in 4:
			var way := Vector2.from_angle(turn + TAU * i / 4.0)
			var side := way.orthogonal() * size * 0.40
			draw_colored_polygon(PackedVector2Array([at + side, at + way * far, at]), Color(bright if layer == 0 else color, fade))
			draw_colored_polygon(PackedVector2Array([at, at + way * far, at - side]), Color(color if layer == 0 else color.darkened(0.3), fade))
	draw_circle(at, size * 0.42, Color(bright, fade))
	draw_circle(at, size * 0.24, Color(1, 1, 1, fade))


## What runs along the ground: a wall of flame, crystals bursting up one after another, or a curling wave of force.
func _draw_wave(threat: Threat, at: Vector2, color: Color, bright: Color, fade: float) -> void:
	var foot := at.y + threat.half.y
	var high := threat.half.y * 2.0
	var way := signf(threat.velocity.x) if threat.velocity.x != 0.0 else 1.0
	var trail := minf(threat.age * absf(threat.velocity.x), 62.0)
	FlowBlast.light(self, Vector2(at.x, foot), 30.0, Color(bright, 0.6 * fade))
	if threat.element == KelvinState.FIRE and not threat.is_friendly:
		for i in 22:
			var part := fposmod(_time * 2.6 + i * 0.381, 1.0)
			var back := (i / 22.0) * trail
			var tall := high * (1.0 - 0.72 * i / 22.0)
			SteamVent.puff(self, i + int(_time * 14.0), Vector2(at.x - way * (back - 5.0) + way * part * 7.0, foot - 4.0 - tall * part * 0.92), (15.0 - 7.0 * part) * (1.0 - 0.45 * i / 22.0), way * 0.35, Color(1.0, lerpf(0.90, 0.20, part), lerpf(0.45, 0.03, part), (1.0 - part * part) * 0.9 * fade))
		return
	if threat.element == KelvinState.ICE and not threat.is_friendly:
		for i in 8:
			# Each spike stands where it came up, then sinks.
			var step_ := 9.0
			var x := (floorf(at.x * way / step_) - i + 1.0) * step_ * way
			var behind := (at.x - x) * way
			if behind > trail + 6.0:
				continue
			var up := smoothstep(-9.0, 3.0, behind) * (1.0 - smoothstep(22.0, 66.0, behind))
			var lean := way * 0.22 + sin(x * 1.7) * 0.16
			var tip := Vector2(x, foot) + Vector2(lean, -1.0).normalized() * high * up * (0.86 + 0.22 * sin(x * 2.9))
			draw_colored_polygon(PackedVector2Array([Vector2(x - 6, foot + 0.5), tip + Vector2(-0.2, 0), Vector2(x, foot + 0.5)]), Color(0.93, 0.99, 1.0, fade))
			draw_colored_polygon(PackedVector2Array([Vector2(x, foot + 0.5), tip + Vector2(0.2, 0), Vector2(x + 6, foot + 0.5)]), Color(0.30, 0.62, 0.94, fade))
			draw_circle(Vector2(x + sin(x) * 5.0, foot - high * 0.4 * up - 8.0 * fposmod(_time * 2.0 + x, 1.0)), 1.2, Color(1, 1, 1, up * fade))
		return
	for i in range(5, -1, -1):
		var x := at.x - way * i * trail / 6.0
		var tall := high * (1.0 - i * 0.14) * (1.0 + 0.08 * sin(_time * 24.0 + i * 1.6))
		# It leans forward, thins, and curls over at the top.
		var back := PackedVector2Array()
		var front := PackedVector2Array()
		for k in 9:
			var part := k / 8.0
			var middle := Vector2(x + way * (13.0 * part * part - 4.0), foot - tall * sin(part * PI * 0.56))
			var half := 9.5 * pow(1.0 - part, 0.8) + 0.4
			back.append(middle - Vector2(way * half, 0))
			front.append(middle + Vector2(way * half, 0))
		for k in 8:
			var high_part := k / 8.0
			var tint := Color(color.darkened(0.15).lerp(bright, high_part * 0.8), (0.9 - i * 0.14) * fade)
			draw_polygon(PackedVector2Array([back[k], front[k], front[k + 1], back[k + 1]]), PackedColorArray([tint, tint, tint, tint]))
		draw_polyline(back, Color(bright, (1.0 - i * 0.16) * fade), 1.8 - i * 0.2)
	for i in 6:
		var part := fposmod(_time * 2.2 + i * 0.29, 1.0)
		draw_circle(Vector2(at.x - way * (trail * part - 8.0), foot - 3.0 - 14.0 * sin(PI * part) * (0.5 + 0.5 * absf(sin(i * 2.0)))), 1.6, Color(bright, (1.0 - part) * fade))
