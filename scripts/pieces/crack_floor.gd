extends Piece
## {"box": [x, y, width]}. Ice that breaks shortly after Kelvin steps on it, and grows back. Fire melts it at once.

const HOLD := 0.5
const MELT := 0.05
const BACK := 3.0
const EDGE := Color("2f6fae")

var _box := Rect2()
var _body: StaticBody2D
var _left := INF
var _is_gone := false
var _under := PackedVector2Array()
var _cracks: Array[PackedVector2Array] = []
var _bubbles := PackedVector2Array()


func build() -> void:
	_box = area("box")
	_box.size.y = 16.0
	_body = solid(_box)
	_shape()
	z_index = 1 # In front of the water and its reflections, or nobody can see it.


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
	if _left < INF and player.is_burning():
		_left = minf(_left, MELT)
	if _left <= 0.0:
		_is_gone = true
		_left = BACK
		set_solid(_body, false)
		field.broke.emit(_box.get_center())


## Every slab gets its own ragged underside, cracks and bubbles. The same spot always looks the same.
func _shape() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_box.position.x * 7.0 + _box.position.y * 13.0) + 5
	var wide := _box.size.x
	_under.clear()
	var x := 1.0
	while x < wide - 1.0:
		# Thickest in the middle, thin at the ends, like a floe.
		var middle := sin(PI * x / wide)
		_under.append(Vector2(x, 6.0 + 7.0 * middle + rng.randf_range(-2.0, 3.0)))
		x += rng.randf_range(5.0, 11.0)
	_under.append(Vector2(wide - 1.0, 5.0))
	_cracks.clear()
	for start: float in [rng.randf_range(0.18, 0.3), rng.randf_range(0.45, 0.6), rng.randf_range(0.72, 0.86)]:
		var way := -1.0 if rng.randf() < 0.5 else 1.0
		var at := Vector2(start * wide, 1.5)
		var line := PackedVector2Array([at])
		for k in 3:
			at += Vector2(way * rng.randf_range(2.0, 8.0), rng.randf_range(2.0, 4.0))
			line.append(at)
			if k == 0:
				_cracks.append(PackedVector2Array([at, at + Vector2(-way * rng.randf_range(4.0, 9.0), rng.randf_range(2.0, 5.0))]))
		_cracks.append(line)
	_bubbles.clear()
	for k in 5:
		_bubbles.append(Vector2(rng.randf_range(8.0, wide - 8.0), rng.randf_range(4.5, 8.5)))


func _draw() -> void:
	if _is_gone:
		if _left < 0.6:
			# It freezes over again from both ends.
			var part := 1.0 - _left / 0.6
			var half := _box.size.x * 0.5 * part
			for from: float in [_box.position.x, _box.end.x - half]:
				draw_rect(Rect2(from, _box.position.y, half, 3.0), Color(0.8, 0.95, 1.0, 0.7 * part))
		return
	var is_going := _left < INF
	var at := _box.position + Vector2(sin(time * 80.0) * 1.3 if is_going else 0.0, 0.0)
	var outline := PackedVector2Array([at + Vector2(_box.size.x - 1.0, 0), at + Vector2(1, 0)])
	for low in _under:
		outline.append(at + low)
	# See-through toward the bottom, where it meets the water.
	var shades := PackedColorArray()
	for point in outline:
		shades.append(Color(0.88, 0.98, 1.0, 0.95).lerp(Color(0.42, 0.78, 0.96, 0.6), clampf((point.y - at.y) / 12.0, 0.0, 1.0)))
	draw_polygon(outline, shades)
	var rim := outline.slice(1)
	rim.append(outline[0])
	draw_polyline(rim, EDGE, 1.5)
	for bubble in _bubbles:
		draw_circle(at + bubble, 1.0, Color(1, 1, 1, 0.75))
	for line in _cracks:
		draw_polyline(at_of(line, at), Color(EDGE, 1.0 if is_going else 0.75), 2.2 if is_going else 1.0)
	# Snow along the top, and a glint that runs over it so it never looks like stone.
	draw_line(at + Vector2(1, 1), at + Vector2(_box.size.x - 1.0, 1), Color.WHITE, 2.5)
	var glint := fposmod(time * 70.0 + _box.position.x, 260.0)
	if glint < _box.size.x - 14.0:
		draw_colored_polygon(PackedVector2Array([at + Vector2(glint + 5.0, 1), at + Vector2(glint + 11.0, 1), at + Vector2(glint + 7.0, 6), at + Vector2(glint + 1.0, 6)]), Color(1, 1, 1, 0.85))


static func at_of(line: PackedVector2Array, at: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, at) * line
