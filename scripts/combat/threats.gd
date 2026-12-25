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
		threat.was_at = threat.position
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
	var at := Smooth.between(threat.was_at, threat.position) if threat.was_at.is_finite() else threat.position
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
	draw_circle(at, size * 2.1, Color(color, 0.16 * fade))
	# Gold marks what he can grab, and what he has thrown back.
	var is_gold := threat.target != null or threat.is_friendly
	if is_gold and threat.velocity.length() > 1.0:
		var way := threat.velocity.normalized()
		ReboundGlow.trail(self, at - way * size, way, size * 0.8, 46.0, _time, fade)
	match threat.look:
		&"wave":
			var foot := at.y + threat.half.y
			for i in 5:
				var tall := threat.half.y * 2.0 * (1.0 - i * 0.17) * (1.0 + 0.12 * sin(_time * 30.0 + i * 2.0))
				var x := at.x - signf(threat.velocity.x) * i * 7.0
				draw_colored_polygon(PackedVector2Array([Vector2(x - 7, foot), Vector2(x + signf(threat.velocity.x) * 5.0, foot - tall), Vector2(x + 7, foot)]), Color(color.lerp(bright, 0.5 - i * 0.1), (0.95 - i * 0.16) * fade))
		&"icicle":
			var way := threat.velocity.normalized() if threat.velocity.length() > 1.0 else Vector2.DOWN
			if is_gold:
				size *= 1.35 # Only how it looks. What it touches stays the same.
			var out := way.orthogonal() * size * 0.8
			if is_gold:
				ReboundGlow.outline(self, PackedVector2Array([at + way * size * 2.0, at + out, at - way * size * 1.6, at - out]), _time, fade)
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
			for i in 4:
				var way := Vector2.from_angle(_time * 3.0 + TAU * i / 4.0)
				var out := way.orthogonal() * size * 0.42
				draw_colored_polygon(PackedVector2Array([at + way * size * 1.7, at + out, at - out]), Color(color, fade))
			draw_circle(at, size * 0.62, Color(bright, fade))
		_:
			if is_gold:
				draw_arc(at, size + 2.0, 0, TAU, 28, Color(ReboundGlow.GOLD, (0.75 + 0.25 * sin(_time * 14.0)) * fade), 2.4)
			for i in 3:
				draw_circle(at - threat.velocity * 0.014 * (i + 1), size * (0.85 - i * 0.2), Color(color, (0.4 - i * 0.1) * fade))
			draw_circle(at, size, Color(color, fade))
			draw_circle(at, size * 0.62, Color(bright, fade))
