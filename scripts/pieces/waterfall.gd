extends Piece
## {"box"}. Falling water drags Kelvin down. A piece of an ice charge, or a small ice shot, freezes it into a wall he
## can climb. "stays" is how long it stays frozen.

const DRAG := 2600.0
## Only for show: how long frost takes to cover it, and how early it starts to crack.
const SPREAD_TIME := 0.28
const THAW_TIME := 1.8

var _box := Rect2()
var _body: StaticBody2D
var _frozen := 0.0
## Where the ice arrived.
var _hit_y := 0.0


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
			for i in 5:
				var part := Vector2(_box.get_center().x, _box.position.y + _box.size.y * (i + 0.5) / 5.0)
				field.ice.chips(part, 8, 190.0, 9.0, _box.end.y, Vector2(_box.size.x * 0.4, _box.size.y * 0.1))
				field.ice.puff(part, 3, 50.0, 18.0)
		return
	if is_iced(_box) and not is_in:
		_frozen = number("stays", 7.0)
		set_solid(_body, true)
		_hit_y = _box.end.y - 20.0
		for shot in shots_in(_box):
			_hit_y = clampf(shot.position.y, _box.position.y, _box.end.y)
			shot.is_over = true
		field.froze.emit(_box.get_center())
	elif is_in:
		player.velocity.y = minf(player.velocity.y + DRAG * delta, 460.0)


func _draw() -> void:
	if is_frozen():
		_draw_ice()
	else:
		_draw_water()


## How far the left (-1) or right (1) edge bulges out at a height. Only looks: he still touches the straight box.
func _edge(y: float, side: int) -> float:
	return 1.6 * sin(y * 0.071 + side * 1.9) + 1.1 * sin(y * 0.19 + side * 4.0) + 0.6


## An upright strip that swells and narrows, lit from `left` color to `right` color.
func _fold(middle: float, half: float, top: float, bottom: float, seed_: float, left: Color, right: Color) -> void:
	var y := top
	var points := PackedVector2Array()
	while y < bottom:
		points.append(Vector2(middle + sin(y * 0.045 + seed_) * 1.6, half * (0.78 + 0.22 * sin(y * 0.083 + seed_ * 2.3))))
		points.append(Vector2(y, 0))
		y += 9.0
	points.append(Vector2(middle + sin(bottom * 0.045 + seed_) * 1.6, half * 0.7))
	points.append(Vector2(bottom, 0))
	for i in range(0, points.size() - 2, 2):
		var a := points[i]
		var b := points[i + 2]
		var ya := points[i + 1].x
		var yb := points[i + 3].x
		if yb - ya < 0.5:
			continue
		draw_polygon(PackedVector2Array([Vector2(a.x - a.y, ya), Vector2(a.x + a.y, ya), Vector2(b.x + b.y, yb), Vector2(b.x - b.y, yb)]), PackedColorArray([left, right, right, left]))


## A hanging point of ice.
func _spike(at: Vector2, half: float, long: float, color: Color) -> void:
	draw_polygon(PackedVector2Array([at + Vector2(-half, 0), at + Vector2(half, 0), at + Vector2(half * 0.2, long)]), PackedColorArray([color.lightened(0.35), color, Color(0.93, 0.99, 1.0, color.a)]))


func _draw_ice() -> void:
	var left := _box.position.x
	var right := _box.end.x
	var middle := _box.get_center().x
	var wide := _box.size.x
	# Frost runs up and down from where the shot landed.
	var spread := clampf((number("stays", 7.0) - _frozen) / SPREAD_TIME, 0.0, 1.0)
	var top := lerpf(_hit_y, _box.position.y, spread)
	var bottom := lerpf(_hit_y, _box.end.y, spread)
	if spread < 1.0:
		_draw_water()
	var warm := clampf(1.0 - _frozen / THAW_TIME, 0.0, 1.0)
	draw_set_transform(Vector2(sin(time * 70.0) * 0.9 * warm, 0))
	# The dark heart of the ice, with an uneven outline.
	var y := top
	while y < bottom:
		var next := minf(y + 8.0, bottom)
		if next - y > 0.5:
			draw_polygon(PackedVector2Array([Vector2(left - _edge(y, -1), y), Vector2(right + _edge(y, 1), y), Vector2(right + _edge(next, 1), next), Vector2(left - _edge(next, -1), next)]),
					PackedColorArray([Color("4f9fd8"), Color("2a5fa8"), Color("2a5fa8"), Color("4f9fd8")]))
		y = next
	# Folds of frozen water, the nearest one last.
	for fold: Array in [[-0.36, 0.17, 1.0], [0.37, 0.16, 2.7], [-0.14, 0.17, 4.1], [0.18, 0.18, 5.6], [0.02, 0.12, 0.3]]:
		_fold(middle + wide * fold[0], wide * fold[1], top, bottom, fold[2], Color("c4ecff"), Color("3c86cc"))
	# Rows of icicles where the water dropped in steps.
	var row := _box.position.y + 5.0
	var n := 0
	while row < bottom - 26.0:
		if row > top:
			for i in 4:
				var across := left + wide * (i + 0.5) / 4.0 + sin(n * 3.1 + i) * 1.4
				_spike(Vector2(across, row + 2.0 * sin(i * 2.0 + n)), 3.0, 9.0 + 6.0 * absf(sin(n * 1.7 + i * 2.9)), Color("8fd2f5"))
		row += 34.0 + 9.0 * sin(n * 2.3)
		n += 1
	# Shine down the lit side, broken up so that it does not look ruled.
	y = top + 6.0
	while y < bottom - 8.0:
		var long := 9.0 + 7.0 * absf(sin(y * 0.37))
		var x := left + 4.0 + sin(y * 0.045) * 1.5
		draw_line(Vector2(x, y), Vector2(x + 0.6, minf(y + long, bottom)), Color(1, 1, 1, 0.75), 1.5)
		y += long + 8.0
	for i in 5:
		var glint := maxf(sin(time * 1.6 + i * 1.9), 0.0)
		var at := Vector2(left + wide * fposmod(i * 0.41 + 0.2, 1.0), _box.position.y + _box.size.y * fposmod(i * 0.27 + 0.12, 1.0))
		if glint > 0.7 and at.y > top and at.y < bottom:
			var size := (glint - 0.7) * 12.0
			draw_line(at - Vector2(size, 0), at + Vector2(size, 0), Color.WHITE, 1.0)
			draw_line(at - Vector2(0, size), at + Vector2(0, size), Color.WHITE, 1.0)
	if spread >= 1.0:
		_draw_frozen_lip()
		_draw_frozen_splash()
	else:
		for edge: float in [top, bottom]:
			for i in 7:
				draw_circle(Vector2(left + wide * i / 6.0, edge + 3.0 * sin(i * 2.4 + time * 40.0)), 3.2, Color(0.95, 1.0, 1.0, 0.85))
	if warm > 0.0:
		_draw_thaw(warm)
	draw_set_transform(Vector2.ZERO)


## Snowy ice rolling over the top edge.
func _draw_frozen_lip() -> void:
	for i in 5:
		var at := Vector2(_box.position.x + _box.size.x * i / 4.0, _box.position.y + 2.0 + sin(i * 2.2))
		draw_circle(at, 4.4 + sin(i * 3.3), Color("7cc4ee"))
	# One snowy cap with a soft wave to it.
	var cap := PackedVector2Array()
	for i in 13:
		cap.append(Vector2(_box.position.x - 4.0 + (_box.size.x + 8.0) * i / 12.0, _box.position.y - 2.4 * sin(PI * i / 12.0) - 0.8 * sin(i * 1.7)))
	for i in 13:
		var back := 12 - i
		cap.append(Vector2(_box.position.x - 4.0 + (_box.size.x + 8.0) * back / 12.0, _box.position.y + 1.2 + 3.0 * sin(PI * back / 12.0) + 1.3 * sin(back * 2.3)))
	draw_colored_polygon(cap, Color("eefbff"))


## The splash at the foot, stopped in the air: a low mound with points thrown outward.
func _draw_frozen_splash() -> void:
	var foot := Vector2(_box.get_center().x, _box.end.y)
	var half := _box.size.x * 0.5
	for i in 7:
		var part := i / 6.0 * 2.0 - 1.0
		var root := foot + Vector2(part * (half + 5.0), 0)
		var tip := root + Vector2(part * 9.0, -(13.0 - 7.0 * absf(part) + 4.0 * sin(i * 2.7)))
		draw_polygon(PackedVector2Array([root + Vector2(-3.4, 0), root + Vector2(3.4, 0), tip]), PackedColorArray([Color("d9f6ff"), Color("4c97d6"), Color("f4fdff")]))
	var mound := PackedVector2Array()
	for i in 13:
		var part := i / 12.0 * 2.0 - 1.0
		mound.append(foot + Vector2(part * (half + 9.0), -5.0 * (1.0 - part * part) - 0.9 * sin(i * 2.1) * (1.0 - absf(part)) - 0.2))
	mound.append(foot + Vector2(half + 9.0, 0.8))
	mound.append(foot + Vector2(-half - 9.0, 0.8))
	draw_colored_polygon(mound, Color("dff6ff"))


## About to let go: cracks grow, and water runs and drips.
func _draw_thaw(warm: float) -> void:
	var middle := _box.get_center().x
	for i in 4:
		var at := Vector2(middle + sin(i * 2.6) * _box.size.x * 0.3, _box.position.y + _box.size.y * (i + 0.5) / 4.0)
		for way: float in [-1.0, 1.0]:
			var points := PackedVector2Array([at])
			for k in 5:
				points.append(points[-1] + Vector2(3.4 * sin(i * 5.1 + k * 2.3 + way), way * (4.0 + 2.0 * sin(k + i))) * warm)
			draw_polyline(points, Color(0.09, 0.24, 0.52, 0.85 * warm), 1.2)
			# A short branch off the middle of each.
			draw_line(points[3], points[3] + Vector2(5.0 * signf(sin(i * 3.0 + way)), way * 4.0) * warm, Color(0.09, 0.24, 0.52, 0.7 * warm), 1.0)
	for i in 6:
		var part := fposmod(time * 0.9 + i * 0.37, 1.0)
		var x := _box.position.x + _box.size.x * fposmod(i * 0.29 + 0.1, 1.0)
		var y := _box.position.y + _box.size.y * part * part
		draw_line(Vector2(x, y - 6.0), Vector2(x, y), Color(0.75, 0.95, 1.0, 0.8 * warm), 1.5)
		draw_circle(Vector2(x, y), 1.8, Color(0.9, 1.0, 1.0, warm))


func _draw_water() -> void:
	var left := _box.position.x
	var wide := _box.size.x
	var top := _box.position.y
	var bottom := _box.end.y
	# The sheet behind, with edges that sway as it falls.
	var y := top
	while y < bottom:
		var next := minf(y + 10.0, bottom)
		if next - y > 0.5:
			var a := 1.5 * sin(y * 0.09 - time * 7.0)
			var b := 1.5 * sin(next * 0.09 - time * 7.0)
			var deep := Color(0.09, 0.33, 0.62, 0.72)
			var clear := Color(0.22, 0.62, 0.86, 0.62)
			draw_polygon(PackedVector2Array([Vector2(left - 1.0 + a, y), Vector2(left + wide + 1.0 - a, y), Vector2(left + wide + 1.0 - b, next), Vector2(left - 1.0 + b, next)]), PackedColorArray([clear, deep, deep, clear]))
		y = next
	# Streaks of three speeds. Each is thin at its top and full at its head, as falling water is.
	for layer in 3:
		var count := 5 - layer
		var long := 34.0 + layer * 16.0
		for i in count:
			var x := left + wide * (i + 0.5 + 0.25 * sin(i * 3.7 + layer * 2.0)) / count
			var gap := long + 24.0 + 11.0 * sin(i * 5.3 + layer)
			var from := top - gap + fposmod(time * (250.0 + layer * 95.0) + i * 41.0 + layer * 23.0, gap)
			while from < bottom:
				var a := maxf(from, top)
				var b := minf(from + long, bottom)
				if b - a > 1.0:
					var half := 1.0 + 0.55 * layer
					var color := Color(0.55 + layer * 0.17, 0.88 + layer * 0.05, 1.0, 0.42 + layer * 0.16)
					draw_polygon(PackedVector2Array([Vector2(x - 0.3, a), Vector2(x + 0.3, a), Vector2(x + half, b - 2.0 if b - a > 3.0 else b), Vector2(x, b), Vector2(x - half, b - 2.0 if b - a > 3.0 else b)]),
							PackedColorArray([Color(color, 0.0), Color(color, 0.0), color, color, color]))
				from += gap
	# Foam rolling over the edge at the top.
	for i in 6:
		var at := Vector2(left + wide * i / 5.0, top + 1.0 + sin(time * 6.0 + i * 1.7))
		draw_circle(at, 3.0 + 0.6 * sin(time * 9.0 + i * 2.0), Color(0.88, 0.98, 1.0, 0.85))
	# Mist, foam and drops where it lands.
	for i in 7:
		var part := fposmod(time * 0.55 + i * 0.143, 1.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		draw_circle(Vector2(left + wide * 0.5 + side * (4.0 + part * (wide * 0.5 + 12.0)), bottom - 3.0 - part * 13.0), 4.0 + part * 7.0, Color(0.75, 0.93, 1.0, 0.20 * (1.0 - part)))
	for i in 9:
		draw_circle(Vector2(left - 5.0 + (wide + 10.0) * i / 8.0, bottom - 1.5 - 2.4 * absf(sin(time * 8.0 + i * 1.3))), 3.0 - 0.18 * absf(i - 4), Color(0.93, 0.99, 1.0, 0.9))
	for i in 6:
		var part := fposmod(time * 1.7 + i * 0.31, 1.0)
		var way := sin(i * 12.9)
		draw_circle(Vector2(left + wide * 0.5 + way * (6.0 + part * 17.0), bottom - 26.0 * part * (1.0 - part) * (2.0 + absf(way))), 1.4, Color(0.92, 1.0, 1.0, 1.0 - part * 0.6))
