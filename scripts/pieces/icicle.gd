extends Piece
## {"at": where it hangs}. Shakes when Kelvin passes below, then drops. A shot drops it at once.
## It sticks in the floor, where it is a step up. "grow" is how long until a new one hangs there.

enum Doing { HANG, SHAKE, DROP, STUCK, AWAY }

const SHAKE_TIME := 0.45
const PULL := 1500.0
const LONG := 42.0
const REACH := 26.0

var _at := Vector2.ZERO
var _tip := 0.0
var _speed := 0.0
var _doing := Doing.HANG
var _left := 0.0
var _floor := 0.0
var _step_body: StaticBody2D


func pictures() -> Array[StringName]:
	return [&"icicle", &"icicle_stuck"]


func build() -> void:
	_at = point("at")
	_step_body = solid(Rect2(-15, 0, 30, 8), Player.ONE_WAY_LAYER, true)
	set_solid(_step_body, false)


func start_over() -> void:
	_doing = Doing.HANG
	_tip = _at.y + LONG
	_speed = 0.0
	set_solid(_step_body, false)


func step(delta: float) -> void:
	_left -= delta
	match _doing:
		Doing.HANG:
			var box := Rect2(_at.x - 9, _at.y, 18, LONG)
			if not shots_in(box.grow(5.0)).is_empty():
				_drop()
			elif absf(player.global_position.x + player.velocity.x * 0.12 - _at.x) < REACH and player.global_position.y > _at.y + LONG and player.global_position.y < _at.y + 330.0:
				_doing = Doing.SHAKE
				_left = SHAKE_TIME
		Doing.SHAKE:
			if _left <= 0.0:
				_drop()
		Doing.DROP:
			_speed = minf(_speed + PULL * delta, 760.0)
			_tip += _speed * delta
			if Rect2(_at.x - 7, _tip - LONG, 14, LONG).intersects(him()):
				player.hurt(Vector2(_at.x, _tip), KelvinState.ICE)
			if _tip >= _floor:
				_tip = _floor
				_doing = Doing.STUCK
				_step_body.position = Vector2(_at.x, _floor - LONG + 6.0)
				set_solid(_step_body, true)
				field.broke.emit(Vector2(_at.x, _floor))
				if _floor < room.level.bounds.end.y:
					field.ice.chips(Vector2(_at.x, _floor - 3.0), 12, 210.0, 6.0, _floor)
					field.ice.puff(Vector2(_at.x, _floor - 4.0), 7, 60.0, 17.0)
				if _floor > room.level.bounds.end.y:
					_doing = Doing.AWAY
					_left = number("grow", 4.0)
		Doing.AWAY:
			if _left <= 0.0:
				start_over()


func _drop() -> void:
	field.ice.chips(_at + Vector2(0, 4), 5, 70.0, 4.0)
	field.ice.puff(_at + Vector2(0, 3), 3, 26.0, 11.0)
	_doing = Doing.DROP
	_speed = 60.0
	var hit := room.combat._ray(Vector2(_at.x, _at.y + LONG), Vector2(_at.x, _at.y + 900.0), Player.SOLID_BIT)
	_floor = hit.position.y if not hit.is_empty() else _at.y + 1200.0


func _draw() -> void:
	if _doing == Doing.AWAY:
		return
	var sheet := &"icicle_stuck" if _doing == Doing.STUCK else &"icicle"
	var look: Dictionary = EnemySheets.of(sheet)
	var at := Vector2(_at.x, _tip if _doing == Doing.STUCK else _tip - LONG)
	if _doing == Doing.SHAKE:
		at.x += sin(time * 70.0) * 1.6
	draw_texture_rect_region(look.art, Rect2(at - look.foot * 0.5, look.cell * 0.5), Rect2(Vector2.ZERO, look.cell))
