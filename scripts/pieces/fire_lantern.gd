extends Piece
## {"at": middle, "every": seconds to light again}. Touching it heats Kelvin one step. With "full" it heats him
## all the way to Fire State. It never overheats him.

const REACH := 24.0

var _at := Vector2.ZERO
var _rest := 0.0


func build() -> void:
	_at = point("at")


func start_over() -> void:
	_rest = 0.0


func is_lit() -> bool:
	return _rest <= 0.0


func step(delta: float) -> void:
	_rest -= delta
	if is_lit() and player.temperature.state() != KelvinState.FIRE and player.chest().distance_to(_at) < REACH + 8.0:
		_rest = number("every", 8.0)
		player.temperature.absorb(KelvinState.FIRE)
		if data.get("full", false) == true and player.temperature.state() != KelvinState.FIRE:
			player.temperature.absorb(KelvinState.FIRE)
		field.lit.emit(_at)


func _draw() -> void:
	var look: Dictionary = EnemySheets.ALL[&"lantern"]
	if is_lit():
		var beat := 1.0 + 0.10 * sin(time * 9.0)
		for i in 3:
			draw_circle(_at, (38.0 - i * 9.0) * beat, Color(1.0, 0.6, 0.2, 0.08))
	else:
		draw_arc(_at, 30.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - _rest / number("every", 8.0)), 32, Color(1.0, 0.7, 0.3, 0.5), 2.0)
	draw_line(_at + Vector2(0, -26), _at + Vector2(0, -44), Color("2a3560"), 3.0)
	draw_texture_rect_region(look.art, Rect2(_at - look.foot * 0.5, look.cell * 0.5), Rect2(Vector2(look.cell.x if is_lit() else 0.0, 0), look.cell))
