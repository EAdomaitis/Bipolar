class_name Hopper
extends Enemy
## A hare in a shell of snow. It leaps to where Kelvin was. Shots only chip the shell, but fire melts it,
## and without it the hare is something to launch off.

enum Doing { SIT, SQUASH, LEAP, LAND }

const SIGHT := 270.0
const PULL := 1500.0
const LEAP_TIME := 0.62
const FAR := 190.0

var doing := Doing.SIT
var has_shell := true
var _left := 0.0
var _velocity := Vector2.ZERO
var _clock := 0.0


func _init() -> void:
	max_health = 5.0
	radius = 15.0
	perch = Vector2(44, 18)


func reset() -> void:
	super()
	doing = Doing.SIT
	has_shell = true
	_left = 0.5
	_velocity = Vector2.ZERO
	_clock = 0.0


func takes(element: StringName, _kind: int) -> float:
	if element == KelvinState.FIRE and has_shell:
		_melt()
		return 0.2
	return 1.0


func _melt() -> void:
	has_shell = false
	health = minf(health, 2.0)
	offer_grab(KelvinState.FLOW)


func update(step: float, player: Player, combat: CombatField) -> void:
	_clock += step
	_left -= step
	var offset := player.global_position - position
	match doing:
		Doing.SIT:
			if absf(offset.x) > 4.0:
				side = 1 if offset.x > 0.0 else -1
			if _left <= 0.0 and offset.length() < SIGHT and combat.can_see(position, player.chest()):
				doing = Doing.SQUASH
				_left = 0.42
		Doing.SQUASH:
			warning = clampf(1.0 - _left / 0.42, 0.01, 1.0)
			if _left <= 0.0:
				warning = 0.0
				doing = Doing.LEAP
				var far := clampf(offset.x, -FAR, FAR)
				# It never leaves the ground it was put on.
				far = clampf(position.x + far, home.x - roam, home.x + roam) - position.x
				_velocity = Vector2(far / LEAP_TIME, -PULL * LEAP_TIME * 0.5)
		Doing.LEAP:
			_velocity.y += PULL * step
			position += _velocity * step
			if _velocity.y > 0.0 and position.y >= home.y:
				position.y = home.y
				doing = Doing.LAND
				_left = 0.22
		Doing.LAND:
			if _left <= 0.0:
				doing = Doing.SIT
				_left = 0.55


func pictures() -> Array[StringName]:
	return [&"hopper"]


func look() -> Dictionary:
	var frame := 1 if fmod(_clock, 1.9) < 0.14 else 0
	match doing:
		Doing.SQUASH:
			frame = 2
		Doing.LEAP:
			frame = 3
		Doing.LAND:
			frame = 4
	if not has_shell:
		frame = 7 if doing == Doing.LEAP else 6
	elif health < max_health * 0.5 and frame < 2:
		frame = 5
	return {"sheet": &"hopper", "frame": frame, "at": Vector2(0, 16)}
