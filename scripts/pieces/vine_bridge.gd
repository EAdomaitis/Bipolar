extends Piece
## {"box": [x, y, width], "link"}. A bridge of living vine. Any fire burns it away, until Kelvin starts again.

const BURN_TIME := 0.55

var _box := Rect2()
var _body: StaticBody2D
var is_gone := false
var _burn := -1.0
var _falling: Array[Dictionary] = []


func build() -> void:
	_box = area("box")
	_box.size.y = 8.0
	_body = solid(_box, Player.ONE_WAY_LAYER, true)


func start_over() -> void:
	is_gone = false
	_falling.clear()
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
	# All along it, however long it is.
	for i in maxi(int(_box.size.x / 45.0), 2):
		room.thermal.flames.add(_box.position + Vector2(randf() * _box.size.x, 5), Vector2(randf_range(-20, 20), -50), 0.42, randf_range(17.0, 30.0))
	if _burn > BURN_TIME:
		is_gone = true
		_drop_embers()
		set_solid(_body, false)


## Charred ends let go and tumble, still glowing.
func _drop_embers() -> void:
	var x := 6.0
	while x < _box.size.x:
		_falling.append({"at": _box.position + Vector2(x, 5), "velocity": Vector2(randf_range(-26, 26), randf_range(-70, 10)), "turn": randf() * TAU, "spin": randf_range(-7, 7), "long": randf_range(6.0, 14.0), "age": 0.0})
		x += 11.0
	for i in int(_box.size.x / 9.0):
		room.thermal.flames.add(_box.position + Vector2(randf() * _box.size.x, 4), Vector2(randf_range(-50, 50), randf_range(-120, 20)), randf_range(0.25, 0.55), randf_range(12.0, 24.0))


func _process(delta: float) -> void:
	queue_redraw()
	for one in _falling:
		one.age += delta
		one.velocity.y += 520.0 * delta
		one.at += one.velocity * delta
		one.turn += one.spin * delta
	_falling = _falling.filter(func(f: Dictionary) -> bool: return f.age < 1.1)


## How far down the vines are pressed at `x`, under his boots.
func _dip(x: float) -> float:
	if player == null or not player.is_on_floor() or absf(player.global_position.y - _box.position.y) > 3.0:
		return 0.0
	return 2.4 * exp(-pow((x - player.global_position.x) / 26.0, 2.0))


func _draw() -> void:
	for one in _falling:
		var part: float = one.age / 1.1
		var way: Vector2 = Vector2.from_angle(one.turn) * float(one.long) * 0.5
		draw_line(one.at - way, one.at + way, Color(0.13, 0.07, 0.06, 1.0 - part * part), 4.0)
		draw_line(one.at - way * 0.8, one.at + way * 0.8, Color(1.0, 0.5, 0.15, pow(1.0 - part, 2.0)), 1.6)
	if is_gone:
		_draw_stubs()
		return
	var scorch := clampf(_burn / BURN_TIME, 0.0, 1.0)
	var top := _box.position.y
	# Vines hanging under it, with flowers that breathe light.
	var k := 0
	var x := _box.position.x + 8.0
	while x < _box.end.x - 4.0:
		var hang := 13.0 + 11.0 * absf(sin(k * 1.7 + 0.6))
		var sway := sin(time * 1.4 + k * 1.1) * 3.0
		var root := Vector2(x, top + 9.0 + _dip(x))
		var tip := root + Vector2(sway, hang)
		var middle := root + Vector2(sway * 0.3, hang * 0.55)
		draw_polyline(PackedVector2Array([root, middle, tip]), Color("0f2f34"), 3.4)
		draw_polyline(PackedVector2Array([root, middle, tip]), Color("3fae8a").lerp(Color("7a3a1a"), scorch), 1.6)
		for side: float in [-1.0, 1.0]:
			_leaf(middle, Vector2(side, 0.7 + 0.2 * sin(time * 2.0 + k)).normalized(), 6.5, scorch)
		if k % 2 == 0:
			_flower(tip, 4.6, k, scorch)
		x += 17.0
		k += 1
	# Three ropes of vine plaited together. Whichever is in front is drawn last.
	for pass_ in 2:
		for strand in 3:
			var last := Vector2.ZERO
			x = _box.position.x - 8.0
			while x <= _box.end.x + 8.0:
				var angle := x * 0.085 + strand * TAU / 3.0
				var spot := Vector2(x, top + 5.6 + sin(angle) * 3.3 + _dip(x))
				var is_front := cos(angle) > 0.0
				if last != Vector2.ZERO and is_front == (pass_ == 1):
					var shade: Color = [Color("2f9d7c"), Color("4cc79a"), Color("257a6c")][strand]
					draw_line(last, spot, Color("0b2228").lerp(Color("1c0c08"), scorch), 7.2)
					draw_line(last, spot, shade.lerp(Color("5a2412"), scorch), 4.4)
					draw_line(last - Vector2(0, 1.2), spot - Vector2(0, 1.2), Color(0.72, 1.0, 0.80, 0.55 * (1.0 - scorch)), 1.1)
				last = spot
				x += 5.0
	# Leaves lie flat along the top, so it is plain where he can stand.
	k = 0
	x = _box.position.x + 2.0
	while x < _box.end.x:
		var side := 1.0 if k % 2 == 0 else -1.0
		_leaf(Vector2(x, top + 2.6 + _dip(x)), Vector2(side, -0.16 + 0.10 * sin(time * 2.3 + k)).normalized(), 10.0 + 2.5 * sin(k * 2.1), scorch)
		if k % 5 == 2:
			_flower(Vector2(x + 4.0, top + 1.0 + _dip(x)), 5.4, k + 3, scorch)
		x += 9.0
		k += 1
	var lip := PackedVector2Array()
	x = _box.position.x
	while x < _box.end.x:
		lip.append(Vector2(x, top + 0.8 + _dip(x)))
		x += 8.0
	lip.append(Vector2(_box.end.x, top + 0.8))
	draw_polyline(lip, Color("d8ffb8").lerp(Color("ff8a3a"), scorch), 1.8)
	# Sap runs through it as light.
	if scorch <= 0.0:
		for i in 2:
			var at := _box.position.x + fposmod(time * 62.0 + i * _box.size.x * 0.5, _box.size.x)
			FlowBlast.light(self, Vector2(at, top + 5.0), 17.0, Color(0.65, 1.0, 0.75, 0.6))
	else:
		x = _box.position.x + 4.0
		while x < _box.end.x:
			draw_circle(Vector2(x, top + 5.0 + 3.0 * sin(x)), 1.8, Color(1.0, 0.55, 0.15, scorch * (0.6 + 0.4 * sin(time * 30.0 + x))))
			x += 8.0


func _leaf(root: Vector2, way: Vector2, long: float, scorch: float) -> void:
	long *= 1.0 - 0.45 * scorch
	var out := way.orthogonal() * long * 0.30
	var tip := root + way * long
	var middle := root + way * long * 0.45
	draw_colored_polygon(PackedVector2Array([root, middle + out, tip]), Color("5fd6a0").lerp(Color("8a3a16"), scorch))
	draw_colored_polygon(PackedVector2Array([root, tip, middle - out]), Color("2a8a78").lerp(Color("4a1c0c"), scorch))
	draw_line(root, tip, Color(0.85, 1.0, 0.8, 0.5 * (1.0 - scorch)), 0.8)


func _flower(at: Vector2, size: float, seed_: int, scorch: float) -> void:
	var open := 0.8 + 0.2 * sin(time * 2.1 + seed_ * 1.3)
	FlowBlast.light(self, at, size * 3.4, Color(0.85, 0.45, 1.0, 0.45 * open * (1.0 - scorch)))
	for i in 5:
		var way := Vector2.from_angle(TAU * i / 5.0 + seed_ + 0.15 * sin(time * 1.3 + seed_))
		draw_circle(at + way * size * 0.55 * open, size * 0.42, Color("d77bff").lerp(Color("5a1c10"), scorch))
	draw_circle(at, size * 0.36, Color("fff3c0").lerp(Color("ff8a3a"), scorch))


## Burnt ends left on both banks, so it is clear a bridge was here.
func _draw_stubs() -> void:
	for side: float in [-1.0, 1.0]:
		var root := Vector2(_box.position.x if side < 0.0 else _box.end.x, _box.position.y + 5.0)
		for i in 3:
			var tip := root + Vector2(-side * (9.0 + 4.0 * i), 6.0 + 7.0 * i + sin(time * 1.6 + i) * 1.5)
			draw_line(root + Vector2(0, (i - 1) * 2.5), tip, Color("1c0f10"), 3.6)
			draw_circle(tip, 1.8, Color(1.0, 0.45, 0.12, 0.45 + 0.35 * sin(time * 4.0 + i * 2.0)))
