class_name Drone
extends Enemy
## A stone drone with a heat vent. It drifts left and right. When it sees Kelvin it turns to him, heats up,
## and blows a straight flame. The flame burns whatever it touches, so it can be baited into opening the way.

enum Doing { PATROL, WARN, FLAME }

const SPEED := 48.0
const SIGHT := Vector2(165, 62)
const WARN_TIME := 0.6
const FLAME_TIME := 0.9
const PAUSE := 1.1
const REACH := 150.0
const GROW_SPEED := 620.0
const VENT := 20.0
const HALF_HEIGHT := 12.0
## With less room than this it hovers in place and watches Kelvin, since a patrol would only spin it around.
const SMALLEST_PATROL := 16.0

var doing := Doing.PATROL
var _wait := 0.0
var _clock := 0.0
var _way := -1
var _length := 0.0


func reset() -> void:
	super()
	doing = Doing.PATROL
	_wait = 0.4
	_clock = 0.0
	_way = -1
	side = -1


func wake() -> void:
	doing = Doing.PATROL
	_wait = PAUSE


func update(step: float, player: Player, field: CombatField) -> void:
	_clock += step
	_wait -= step
	cooling = maxf(cooling - step / PAUSE, 0.0)
	position.y = home.y + sin(_clock * 2.6) * 3.0
	flame = Rect2()
	match doing:
		Doing.PATROL:
			if roam < SMALLEST_PATROL:
				position.x = home.x
				var gap := player.global_position.x - position.x
				if absf(gap) > 8.0:
					_way = int(signf(gap))
			else:
				position.x += _way * SPEED * step
			if roam >= SMALLEST_PATROL and absf(position.x - home.x) >= roam:
				position.x = home.x + roam * _way
				_way = -_way
			side = _way
			var offset := player.chest() - position
			if _wait <= 0.0 and absf(offset.x) < SIGHT.x and absf(offset.y) < SIGHT.y and field.can_see(position, player.chest()):
				doing = Doing.WARN
				_wait = WARN_TIME
				side = 1 if offset.x > 0.0 else -1
		Doing.WARN:
			warning = clampf(1.0 - _wait / WARN_TIME, 0.0, 1.0)
			if _wait <= 0.0:
				doing = Doing.FLAME
				_wait = FLAME_TIME
				_length = 0.0
		Doing.FLAME:
			var vent := position + Vector2(side * VENT, 0)
			_length = minf(_length + GROW_SPEED * step, field.open_distance(vent, Vector2(side, 0), REACH))
			flame = Rect2(vent, Vector2.ZERO).expand(vent + Vector2(side * _length, 0)).grow_individual(0, HALF_HEIGHT, 0, HALF_HEIGHT)
			if _wait <= 0.0:
				warning = 0.0
				flame = Rect2()
				doing = Doing.PATROL
				_wait = PAUSE
				cooling = 1.0
				_way = side
