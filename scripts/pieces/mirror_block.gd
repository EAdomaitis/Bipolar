extends Piece
## {"at": middle, "lean": "/" or "\\"}. Turns every shot by a right angle.

const HALF := 17.0

var _at := Vector2.ZERO
var _is_rising := true
var _flash := 0.0
var _seen: Array[CombatField.Shot] = []


func build() -> void:
	_at = point("at")
	_is_rising = data.get("lean", "/") == "/"


func start_over() -> void:
	_seen.clear()


func step(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 4.0)
	_seen = _seen.filter(func(s: CombatField.Shot) -> bool: return s in room.combat.shots and s.position.distance_to(_at) < 40.0)
	for shot in shots_in(Rect2(_at, Vector2.ZERO).grow(HALF - 4.0)):
		if shot in _seen:
			continue
		_seen.append(shot)
		shot.position = _at
		shot.way = Vector2(-shot.way.y, -shot.way.x) if _is_rising else Vector2(shot.way.y, shot.way.x)
		_flash = 1.0
		room.combat.blocked.emit(_at)


func _draw() -> void:
	var look: Dictionary = EnemySheets.ALL[&"mirror"]
	draw_circle(_at, 26.0, Color(0.6, 0.9, 1.0, 0.10 + 0.25 * _flash))
	draw_set_transform(_at, 0.0, Vector2(1 if _is_rising else -1, 1))
	draw_texture_rect_region(look.art, Rect2(-look.foot * 0.5, look.cell * 0.5), Rect2(Vector2.ZERO, look.cell), Color.WHITE.lerp(Color(3, 3, 3), _flash))
	draw_line(Vector2(-13, 13), Vector2(13, -13), Color(1, 1, 1, 0.9), 2.0)
	draw_set_transform(Vector2.ZERO)
