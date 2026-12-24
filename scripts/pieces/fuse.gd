extends Piece
## {"path": [x, y, x, y, ...], "time": seconds, "starts": x, "link"}. Once Kelvin passes "starts", a flame runs along
## it. At the end, everything with the same link burns. Ice puts the flame out.

var _path := PackedVector2Array()
var _long := 0.0
var _far := -1.0
var is_out := false


func build() -> void:
	var flat: Variant = data.get("path")
	if flat is PackedFloat64Array:
		for i in range(0, flat.size() - 1, 2):
			_path.append(Vector2(flat[i], flat[i + 1]))
	for i in range(1, _path.size()):
		_long += _path[i - 1].distance_to(_path[i])


func start_over() -> void:
	_far = -1.0
	is_out = false


func place(far: float) -> Vector2:
	for i in range(1, _path.size()):
		var part := _path[i - 1].distance_to(_path[i])
		if far <= part:
			return _path[i - 1].lerp(_path[i], far / maxf(part, 0.01))
		far -= part
	return _path[-1] if not _path.is_empty() else Vector2.ZERO


func step(delta: float) -> void:
	if is_out or _path.size() < 2:
		return
	if _far < 0.0:
		var from := number("starts", 0.0)
		if player.global_position.x > from and player.global_position.x < from + 260.0 and absf(player.global_position.y - number("starts_y", player.global_position.y)) < 120.0:
			_far = 0.0
			field.lit.emit(_path[0])
		return
	_far += _long / maxf(number("time", 8.0), 0.5) * delta
	var at := place(_far)
	if is_iced(Rect2(at, Vector2.ZERO).grow(20.0)):
		is_out = true
		field.froze.emit(at)
		return
	if _far >= _long:
		is_out = true
		field.burn(link)
		return
	room.thermal.flames.add(at, Vector2(0, -60), 0.35, 20.0)


func _draw() -> void:
	if _path.size() < 2:
		return
	draw_polyline(_path, Color("1b1230"), 6.0)
	draw_polyline(_path, Color("8a6a4a"), 2.5)
	if _far < 0.0:
		draw_circle(_path[0], 5.0, Color("ffb04a"))
	elif not is_out:
		var at := place(_far)
		draw_circle(at, 20.0, Color(1.0, 0.5, 0.1, 0.22))
		draw_circle(at, 7.0 + sin(time * 30.0), Color("ff8a2a"))
		draw_circle(at, 4.0, Color("fff0b0"))
	elif _far < _long:
		var at := place(_far)
		draw_circle(at, 9.0, Color("8fd8ff"))
		draw_circle(at, 5.0, Color.WHITE)
