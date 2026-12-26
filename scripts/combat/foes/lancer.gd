class_name Lancer
extends Enemy
## A hovering crossbow. A thin blue line follows Kelvin, stops moving, and then an icicle flies along it.
## The icicle can be grabbed: launch off it and it flies back.

const SIGHT := 430.0
const AIM_TIME := 1.05
const LOCK_TIME := 0.35
const RELOAD := 1.7
const SPEED := 430.0

var _left := 0.0
var _aim := Vector2.LEFT
var _is_aiming := false
var _since_shot := 9.0
var _clock := 0.0


func _init() -> void:
	max_health = 4.0
	radius = 17.0
	perch = Vector2(52, 16)


func reset() -> void:
	super()
	_left = 0.7
	_is_aiming = false
	_since_shot = 9.0
	_clock = 0.0
	_aim = Vector2.LEFT


func wake() -> void:
	_is_aiming = false
	_left = 1.0


func update(step: float, player: Player, combat: CombatField) -> void:
	_clock += step
	_left -= step
	_since_shot += step
	position = home + Vector2(sin(_clock * 0.8) * minf(roam, 30.0), sin(_clock * 2.1) * 4.0)
	var offset := player.chest() - position
	var can_see := offset.length() < SIGHT and combat.can_see(position, player.chest())
	if not _is_aiming:
		side = 1 if offset.x > 0.0 else -1
		_aim = offset.normalized()
		if _left <= 0.0 and can_see:
			_is_aiming = true
			_left = AIM_TIME
			combat.warned.emit(position)
		return
	if _left > LOCK_TIME:
		_aim = offset.normalized()
		side = 1 if offset.x > 0.0 else -1
	warning = clampf(1.0 - _left / AIM_TIME, 0.01, 1.0)
	if _left <= 0.0:
		_is_aiming = false
		warning = 0.0
		_left = RELOAD
		_since_shot = 0.0
		var icicle := combat.threats.throw(position + _aim * 24.0, _aim * SPEED, KelvinState.ICE, &"icicle", 7.0)
		combat.threats.make_grabbable(icicle)


func draw_under(canvas: CanvasItem, time: float) -> void:
	if warning <= 0.0:
		return
	var is_locked := _left <= LOCK_TIME
	var far := field.open_distance(position, _aim, 460.0)
	var color := Color(1, 1, 1, 0.85) if is_locked and int(time * 24.0) % 2 == 0 else Color(0.4, 0.85, 1.0, 0.25 + 0.4 * warning)
	canvas.draw_line(position + _aim * 26.0, position + _aim * far, color, 1.0 + warning)


func pictures() -> Array[StringName]:
	return [&"lancer"]


func look() -> Dictionary:
	var frame := int(_clock * 2.5) % 2
	if warning > 0.0:
		frame = 3 if _left <= LOCK_TIME else 2
	elif _since_shot < 0.25:
		frame = 4
	elif _since_shot < 1.0:
		frame = 5
	elif flash > 0.0 or health < max_health * 0.5:
		frame = 6
	var tilt := _aim.angle() if side > 0 else wrapf(_aim.angle() - PI, -PI, PI)
	return {"sheet": &"lancer", "frame": frame, "turn": clampf(tilt, -0.9, 0.9)}
