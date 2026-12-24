extends Piece
## {"box"}. Falling water drags Kelvin down. A piece of an ice charge, or a small ice shot, freezes it into a wall he
## can climb. "stays" is how long it stays frozen.

const DRAG := 2600.0

var _box := Rect2()
var _body: StaticBody2D
var _frozen := 0.0


func build() -> void:
	_box = area("box")
	_body = solid(_box)


func start_over() -> void:
	_frozen = 0.0
	set_solid(_body, false)


func is_frozen() -> bool:
	return _frozen > 0.0


func step(delta: float) -> void:
	var is_in := him().intersects(_box)
	if is_frozen():
		_frozen -= delta
		if _frozen <= 0.0 or is_burned(_box.grow(2.0)):
			_frozen = 0.0
			set_solid(_body, false)
			field.broke.emit(_box.get_center())
		return
	if is_iced(_box) and not is_in:
		_frozen = number("stays", 7.0)
		set_solid(_body, true)
		for shot in shots_in(_box):
			shot.is_over = true
		field.froze.emit(_box.get_center())
	elif is_in:
		player.velocity.y = minf(player.velocity.y + DRAG * delta, 460.0)


func _draw() -> void:
	if is_frozen():
		var shake := sin(time * 70.0) * 1.2 if _frozen < 1.4 else 0.0
		var box := Rect2(_box.position + Vector2(shake, 0), _box.size)
		draw_rect(box, Color("4d9fe0"))
		var x := box.position.x + 4.0
		while x < box.end.x - 2.0:
			var light := 0.35 + 0.25 * sin(x * 0.9)
			draw_line(Vector2(x, box.position.y), Vector2(x + 3.0 * sin(x), box.end.y), Color(0.86, 0.97, 1.0, light), 3.0)
			x += 7.0
		var y := box.position.y + 14.0
		while y < box.end.y:
			draw_line(Vector2(box.position.x, y), Vector2(box.position.x + 5, y + 5), Color.WHITE, 1.5)
			draw_line(Vector2(box.end.x, y + 9), Vector2(box.end.x - 5, y + 14), Color.WHITE, 1.5)
			y += 28.0
		draw_rect(box, Color(0.92, 0.99, 1.0), false, 2.0)
		return
	draw_rect(_box, Color(0.10, 0.36, 0.60, 0.72))
	var x := _box.position.x + 3.0
	while x < _box.end.x:
		var y := _box.position.y + fposmod(time * 330.0 + x * 47.0, 46.0) - 46.0
		while y < _box.end.y:
			var from := maxf(y, _box.position.y)
			var to := minf(y + 22.0, _box.end.y)
			if to > from:
				draw_line(Vector2(x, from), Vector2(x, to), Color(0.65, 0.93, 1.0, 0.75), 2.0)
			y += 46.0
		x += 6.0
	for i in 8:
		var at := Vector2(_box.position.x + _box.size.x * fposmod(i * 0.37 + time * 0.6, 1.0), _box.end.y - absf(sin(time * 5.0 + i)) * 9.0)
		draw_circle(at, 3.5, Color(0.9, 0.98, 1.0, 0.7))
