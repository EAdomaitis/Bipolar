class_name Moth
extends Enemy
## Flutters in place. When it sees Kelvin it stops and shakes, swoops at where he was, then flies home.

enum Doing { HOVER, WARN, SWOOP, RETURN }

const SIGHT := 190.0
const WARN_TIME := 0.55
const SWOOP_SPEED := 300.0
const RETURN_SPEED := 120.0
const PAUSE := 0.9
const OVERSHOOT := 40.0

var doing := Doing.HOVER
var _clock := 0.0
var _wait := 0.0
var _goal := Vector2.ZERO


func reset() -> void:
	super()
	doing = Doing.HOVER
	_clock = 0.0
	_wait = 0.4


func update(step: float, player: Player, field: CombatField) -> void:
	if is_calm:
		return
	_clock += step
	_wait -= step
	target.wobble = Vector2.ZERO
	match doing:
		Doing.HOVER:
			target.position = home + Vector2(sin(_clock * 1.7) * 14.0, sin(_clock * 3.1) * 7.0)
			if _wait <= 0.0 and field.can_see(target.position, player.chest(), SIGHT):
				doing = Doing.WARN
				_wait = WARN_TIME
		Doing.WARN:
			warning = 1.0 - maxf(_wait, 0.0) / WARN_TIME
			target.wobble = Vector2(sin(_clock * 90.0), cos(_clock * 71.0)) * 2.0 * warning
			if _wait <= 0.0:
				warning = 0.0
				doing = Doing.SWOOP
				var way := (player.chest() - target.position).normalized()
				var far := target.position.distance_to(player.chest()) + OVERSHOOT
				_goal = target.position + way * field.open_distance(target.position, way, far, radius)
		Doing.SWOOP:
			if _fly(step, _goal, SWOOP_SPEED):
				doing = Doing.RETURN
		Doing.RETURN:
			if _fly(step, home, RETURN_SPEED):
				doing = Doing.HOVER
				_clock = 0.0
				_wait = PAUSE


func _fly(step: float, to: Vector2, speed: float) -> bool:
	target.position = target.position.move_toward(to, speed * step)
	return target.position == to
