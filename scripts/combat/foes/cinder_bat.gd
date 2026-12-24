class_name CinderBat
extends Enemy
## Hangs from a ceiling and dives when Kelvin comes near below, then hovers a moment to catch its breath. It carries fire, and he can launch off it in the air.

enum Doing { HANG, WAKE, DIVE, HOVER, RETURN }

const SIGHT := Vector2(120, 240)
const SPEED := 270.0

var doing := Doing.HANG
var _left := 0.0
var _way := Vector2.DOWN
var _clock := 0.0


func _init() -> void:
	max_health = 1.0
	radius = 15.0
	perch = Vector2(44, 14)
	touch = KelvinState.FIRE


func reset() -> void:
	super()
	doing = Doing.HANG
	_left = 0.3
	_clock = 0.0


func wake() -> void:
	doing = Doing.RETURN


func update(step: float, player: Player, combat: CombatField) -> void:
	_clock += step
	_left -= step
	var offset := player.chest() - position
	match doing:
		Doing.HANG:
			position = home
			side = 1 if offset.x > 0.0 else -1
			if _left <= 0.0 and absf(offset.x) < SIGHT.x and offset.y > 0.0 and offset.y < SIGHT.y and combat.can_see(position, player.chest()):
				doing = Doing.WAKE
				_left = 0.45
				combat.warned.emit(position)
		Doing.WAKE:
			warning = clampf(1.0 - _left / 0.45, 0.01, 1.0)
			position = home + Vector2(sin(_clock * 60.0) * 1.5, 0)
			if _left <= 0.0:
				warning = 0.0
				doing = Doing.DIVE
				_left = 1.1
				_way = offset.normalized()
				offer_grab(KelvinState.FIRE)
		Doing.DIVE:
			# It curves a little after him, then gives up.
			_way = _way.rotated(clampf(angle_difference(_way.angle(), offset.angle()), -1.6 * step, 1.6 * step))
			position += _way * SPEED * step
			side = 1 if _way.x > 0.0 else -1
			if _left <= 0.0 or not combat.can_see(position, position + _way * 14.0):
				doing = Doing.HOVER
				_left = 1.1
		Doing.HOVER:
			position.y = move_toward(position.y, player.chest().y, 50.0 * step) + sin(_clock * 9.0) * 0.4
			side = 1 if offset.x > 0.0 else -1
			if _left <= 0.0:
				doing = Doing.RETURN
		Doing.RETURN:
			position = position.move_toward(home, 150.0 * step)
			if position.distance_to(home) < 1.0:
				drop_grab()
				doing = Doing.HANG
				_left = 0.7


func look() -> Dictionary:
	var is_flying := doing in [Doing.DIVE, Doing.HOVER, Doing.RETURN]
	var flap := 1.0 + 0.32 * sin(_clock * 26.0) if is_flying else 1.0
	return {"sheet": &"bat", "size": Vector2(flap, -1.0 if is_flying else 1.0), "tint": Color(1.6, 1.2, 1.0) if warning > 0.0 else Color.WHITE}


func bot_plan(player: Player) -> Dictionary:
	var from := 1.0 if player.global_position.x > position.x else -1.0
	if doing in [Doing.HANG, Doing.WAKE, Doing.RETURN]:
		return {"x": home.x + from * 85.0, "attack": ""}
	return {"x": position.x + from * 90.0, "attack": "tap"}
