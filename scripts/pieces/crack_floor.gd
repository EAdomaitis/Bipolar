extends Piece
## {"box": [x, y, width]}. Ice that breaks shortly after Kelvin steps on it, and grows back.

const HOLD := 0.5
const BACK := 3.0
const TILE := 32.0

var _box := Rect2()
var _body: StaticBody2D
var _left := INF
var _is_gone := false


func build() -> void:
	_box = area("box")
	_box.size.y = 16.0
	_body = solid(_box)


func start_over() -> void:
	_left = INF
	_is_gone = false
	set_solid(_body, true)


func step(delta: float) -> void:
	_left -= delta
	if _is_gone:
		# It waits until he is out of the way.
		if _left <= 0.0 and not _box.grow(3.0).intersects(him()):
			start_over()
		return
	var feet := player.global_position
	if _left == INF and player.is_on_floor() and absf(feet.y - _box.position.y) < 3.0 and feet.x > _box.position.x - 8.0 and feet.x < _box.end.x + 8.0:
		_left = number("hold", HOLD)
	if _left <= 0.0:
		_is_gone = true
		_left = BACK
		set_solid(_body, false)
		field.broke.emit(_box.get_center())


func _draw() -> void:
	var look: Dictionary = EnemySheets.ALL[&"crack"]
	if _is_gone:
		if _left < 0.6:
			draw_rect(_box, Color(0.6, 0.85, 1.0, 0.35 * (1.0 - _left / 0.6)), false, 1.5)
		return
	var shake := sin(time * 80.0) * 1.3 if _left < INF else 0.0
	var x := _box.position.x
	while x < _box.end.x - 0.1:
		var wide := minf(TILE, _box.end.x - x)
		draw_texture_rect_region(look.art, Rect2(x + shake, _box.position.y, wide, 18), Rect2(2, 2, 68 * wide / TILE, 40))
		x += TILE
	draw_rect(Rect2(_box.position + Vector2(shake, 0), Vector2(_box.size.x, 2)), Color(1, 1, 1, 0.8 if _left < INF else 0.55))
