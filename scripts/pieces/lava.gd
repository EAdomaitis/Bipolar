extends Piece
## {"box"}. Deadly to touch. With "rise", it climbs at that speed once Kelvin is above "starts" (a height), up to "top".
## It never falls far behind him.

const FAR_BELOW := 300.0

var _box := Rect2()
var _y := 0.0
var _is_rising := false


func build() -> void:
	_box = area("box")


func start_over() -> void:
	_is_rising = false
	_y = _box.position.y
	if number("rise", 0.0) > 0.0:
		# From a checkpoint it starts a fair way below him.
		_y = clampf(player.global_position.y + 210.0, number("top", _box.position.y), _box.position.y)


func surface() -> float:
	return _y


func step(delta: float) -> void:
	var feet := player.global_position
	var rise := number("rise", 0.0)
	if rise > 0.0:
		var is_beside := feet.x > _box.position.x and feet.x < _box.end.x
		if not _is_rising:
			_is_rising = is_beside and feet.y < number("starts", _box.position.y)
		elif _y > number("top", -INF):
			_y = maxf(minf(_y - rise * delta, maxf(feet.y + FAR_BELOW, number("top", 0.0))), number("top", 0.0))
	if feet.x > _box.position.x and feet.x < _box.end.x and feet.y > _y + 7.0 and feet.y - BODY.y < _box.end.y:
		player.temperature.set_step(KelvinState.OVERHEATED)


func _draw() -> void:
	var box := Rect2(_box.position.x, _y, _box.size.x, _box.end.y - _y)
	if box.size.y <= 0.0:
		return
	for i in 4:
		draw_rect(Rect2(box.position.x, box.position.y - 8.0 * (i + 1), box.size.x, 8.0), Color(1.0, 0.4, 0.1, 0.16 - i * 0.035))
	draw_rect(box, Color("7a1410"))
	draw_rect(Rect2(box.position, Vector2(box.size.x, minf(26.0, box.size.y))), Color("c8330f"))
	var step_size := 6.0
	var x := box.position.x
	while x < box.end.x:
		var lift := sin(x * 0.045 + time * 2.0) * 2.2 + sin(x * 0.11 - time * 1.3) * 1.4
		var wide := minf(step_size, box.end.x - x)
		draw_rect(Rect2(x, box.position.y + lift, wide, 9.0), Color("ff7a1e"))
		draw_rect(Rect2(x, box.position.y + lift, wide, 3.0), Color("ffe07a"))
		x += step_size
	for i in int(box.size.x / 70.0) + 1:
		var part := fposmod(time * 0.5 + i * 0.37, 1.0)
		var at := Vector2(box.position.x + fposmod(i * 83.0 + floorf(time * 0.5 + i * 0.37) * 31.0, box.size.x), box.position.y + 14.0 - part * 12.0)
		draw_arc(at, 2.0 + part * 5.0, PI, TAU, 10, Color(1.0, 0.9, 0.5, 1.0 - part), 1.5)
