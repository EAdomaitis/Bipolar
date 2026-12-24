extends Piece
## {"box": [x, y, width], "link"}. A bridge of living vine. Any fire burns it away, until Kelvin starts again.

const BURN_TIME := 0.55

var _box := Rect2()
var _body: StaticBody2D
var is_gone := false
var _burn := -1.0


func build() -> void:
	_box = area("box")
	_box.size.y = 8.0
	_body = solid(_box, Player.ONE_WAY_LAYER, true)


func start_over() -> void:
	is_gone = false
	_burn = -1.0
	set_solid(_body, true)


func burn() -> void:
	if _burn < 0.0:
		_burn = 0.0
		field.lit.emit(_box.get_center())


func step(delta: float) -> void:
	if is_gone:
		return
	if _burn < 0.0:
		var lit_thorn := room.thermal.thorns.any(func(t: ThermalField.Thorn) -> bool: return t.is_lit and not t.is_gone and t.box.grow(4.0).intersects(_box))
		if lit_thorn or is_burned(_box.grow(3.0)):
			burn()
			field.burn(link)
		return
	_burn += delta
	for i in 2:
		room.thermal.flames.add(_box.position + Vector2(fposmod(time * 733.0 + i * 91.0, _box.size.x), 2), Vector2(0, -50), 0.5, 24.0)
	if _burn > BURN_TIME:
		is_gone = true
		set_solid(_body, false)


func _draw() -> void:
	if is_gone:
		return
	var fade := 1.0 - maxf(_burn, 0.0) / BURN_TIME
	var dark := Color("123038").lerp(Color("40200f"), 1.0 - fade)
	var light := Color("48b8a4").lerp(Color("ff9a3c"), 1.0 - fade)
	for strand in 3:
		var points := PackedVector2Array()
		var x := _box.position.x - 6.0
		while x <= _box.end.x + 6.0:
			points.append(Vector2(x, _box.position.y + 4.0 + sin(x * 0.11 + strand * 2.1 + time) * 3.0))
			x += 6.0
		draw_polyline(points, Color(dark, fade), 6.0)
		draw_polyline(points, Color(light.darkened(0.15 * strand), fade), 2.4)
	var x := _box.position.x + 9.0
	while x < _box.end.x:
		var hang := 8.0 + 5.0 * sin(x * 1.7)
		draw_line(Vector2(x, _box.position.y + 6), Vector2(x + sin(time * 1.5 + x) * 2.0, _box.position.y + 8 + hang), Color(light, 0.7 * fade), 1.5)
		draw_circle(Vector2(x + sin(time * 1.5 + x) * 2.0, _box.position.y + 9 + hang), 2.6, Color(Color("d77bff"), fade))
		x += 23.0
	draw_rect(Rect2(_box.position, Vector2(_box.size.x, 1.5)), Color(light.lightened(0.4), 0.9 * fade))
