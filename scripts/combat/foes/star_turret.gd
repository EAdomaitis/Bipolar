class_name StarTurret
extends Enemy
## A marble head inside a ring of eight stars. Every star fires at once, slowly, so there is always a way between.
## One ring is ice and the next is fire.
## "roam" sets how many rings it sends in a row: every 50 is one.

const EVERY := 2.7
const SIGHT := 420.0
const SPEED := 105.0

var _clock := 0.0
var _left := 0.0
var _turn := 0.0
var _sent := 0
## When it last fired. Only for drawing.
var _fired_at := -9.0


func _init() -> void:
	max_health = 7.0
	radius = 20.0
	perch = Vector2(52, 22)


func reset() -> void:
	super()
	_clock = 0.0
	_left = 1.0
	_turn = 0.0
	_sent = 0
	_fired_at = -9.0


func update(step: float, player: Player, combat: CombatField) -> void:
	_clock += step
	position = home + Vector2(0, sin(_clock * 1.6) * 5.0)
	if player.chest().distance_to(position) > SIGHT:
		_left = maxf(_left, 0.8)
		return
	_left -= step
	_turn += step * 0.5
	warning = clampf(1.0 - _left / 0.5, 0.0, 1.0)
	if _left <= 0.0:
		combat.threats.ring(position, 8, SPEED, _turn, KelvinState.ICE if _sent % 2 == 0 else KelvinState.FIRE)
		_sent += 1
		_fired_at = _clock
		_left = 0.42 if _sent % maxi(int(roam / 50.0), 1) != 0 else EVERY


func draw_over(canvas: CanvasItem, _time: float) -> void:
	for i in 8:
		var at := position + Vector2.from_angle(_turn + TAU * i / 8.0) * (30.0 + 4.0 * warning)
		# Four-pointed stars that grow and turn where the shots will leave.
		var points := PackedVector2Array()
		for k in 8:
			points.append(at + Vector2.from_angle(_turn + TAU * i / 8.0 + PI * 0.25 * k + warning * PI) * ((3.0 + 6.0 * warning) if k % 2 == 0 else (1.0 + 1.4 * warning)))
		FlowBlast.light(canvas, at, 5.0 + 9.0 * warning, Color(1.0, 0.8, 0.35, 0.15 + 0.4 * warning))
		canvas.draw_colored_polygon(points, Color(1.0, 0.95, 0.7, 0.3 + 0.7 * warning))


func pictures() -> Array[StringName]:
	return [&"star_turret"]


func look() -> Dictionary:
	var frame := 0 if health >= max_health * 0.5 else 7
	var since := _clock - _fired_at
	if since < 0.18:
		frame = 3
	elif _left < 0.5:
		frame = 1 if warning < 0.35 else 2
	elif since < 0.45:
		frame = 4
	elif since < 0.9:
		frame = 5
	if is_hurt():
		frame = 6
	return {"sheet": &"star_turret", "frame": frame, "flips": false, "size": Vector2.ONE * (1.0 + 0.05 * warning)}
