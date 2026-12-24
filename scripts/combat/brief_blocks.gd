class_name BriefBlocks
extends Node2D
## Ledges that attacks leave behind and that melt again. Solid only from above, so they never trap Kelvin.

const RISE_TIME := 0.18
const SIGN_TIME := 1.2

var _all: Array[Dictionary] = []
var _time := 0.0


func clear() -> void:
	for block in _all:
		block.body.queue_free()
	_all.clear()
	queue_redraw()


## `area` is drawn down to its bottom, but only its top holds him.
func add(area: Rect2, life: float, element := KelvinState.ICE) -> void:
	for block in _all:
		if block.area.is_equal_approx(area):
			block.life = maxf(block.life, block.age + life)
			return
	var shape := RectangleShape2D.new()
	shape.size = Vector2(area.size.x, 8)
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.one_way_collision = true
	var body := StaticBody2D.new()
	body.position = Vector2(area.get_center().x, area.position.y + 4.0)
	body.collision_layer = 0
	body.set_collision_layer_value(Player.ONE_WAY_LAYER, true)
	body.add_child(collider)
	add_child(body)
	_all.append({"area": area, "life": life, "age": 0.0, "body": body, "element": element})


func has_at(area: Rect2) -> bool:
	return _all.any(func(b: Dictionary) -> bool: return b.area.is_equal_approx(area))


func areas() -> Array[Rect2]:
	var found: Array[Rect2] = []
	for block in _all:
		found.append(block.area)
	return found


func count() -> int:
	return _all.size()


func step(delta: float) -> void:
	for block in _all:
		block.age += delta
		if block.age >= block.life:
			block.body.queue_free()
	_all = _all.filter(func(b: Dictionary) -> bool: return b.age < b.life)


func _process(delta: float) -> void:
	_time += delta
	if not _all.is_empty() or _time < 0.1:
		queue_redraw()


func _draw() -> void:
	for block in _all:
		var left: float = block.life - block.age
		var grow := minf(block.age / RISE_TIME, 1.0)
		var area: Rect2 = block.area
		area.position.y = lerpf(area.end.y, area.position.y, grow)
		area.size.y *= grow
		if left < SIGN_TIME:
			area.position.x += sin(_time * 60.0) * 1.4 * (1.0 - left / SIGN_TIME)
		var fade := clampf(left * 4.0, 0.0, 1.0)
		var color: Color = KelvinState.COLORS[block.element]
		var bright: Color = KelvinState.BRIGHT[block.element]
		_ice(area, color, bright, fade)


## A jagged block: flat on top where he stands, with facets and splinters down its sides.
func _ice(area: Rect2, color: Color, bright: Color, fade: float) -> void:
	var a := area.position
	var b := area.end
	var wide := area.size.x
	var tall := area.size.y
	var seed := area.position.x * 0.37
	var outline := PackedVector2Array([a, Vector2(b.x, a.y), Vector2(b.x - 3.0, a.y + minf(9.0, tall * 0.4))])
	var count := int(tall / 22.0)
	for i in count:
		var y := a.y + 14.0 + i * 22.0
		outline.append(Vector2(b.x + 2.0 + 4.0 * sin(seed + i * 2.3), minf(y + 6.0, b.y)))
		outline.append(Vector2(b.x - 5.0, minf(y + 13.0, b.y)))
	outline.append(Vector2(b.x + 5.0, b.y))
	outline.append(Vector2(a.x - 5.0, b.y))
	for i in range(count - 1, -1, -1):
		var y := a.y + 14.0 + i * 22.0
		outline.append(Vector2(a.x + 5.0, minf(y + 13.0, b.y)))
		outline.append(Vector2(a.x - 2.0 - 4.0 * sin(seed + i * 1.7), minf(y + 6.0, b.y)))
	outline.append(Vector2(a.x + 3.0, a.y + minf(9.0, tall * 0.4)))
	if tall < 4.0:
		return
	var shades := PackedColorArray()
	for point in outline:
		shades.append(Color(bright.lerp(color.darkened(0.55), clampf((point.y - a.y) / maxf(tall, 1.0), 0.0, 1.0)), 0.86 * fade))
	draw_polygon(outline, shades)
	var middle := Vector2(a.x + wide * (0.5 + 0.18 * sin(seed)), a.y + tall * 0.55)
	for corner: Vector2 in [a, Vector2(b.x, a.y), Vector2(a.x + wide * 0.45, a.y), Vector2(b.x, b.y), Vector2(a.x, b.y)]:
		draw_line(corner, middle, Color(1, 1, 1, 0.28 * fade), 1.5)
	draw_colored_polygon(PackedVector2Array([a + Vector2(4, 4), Vector2(a.x + wide * 0.45, a.y + 4), middle]), Color(1, 1, 1, 0.22 * fade))
	var edge := outline.duplicate()
	edge.append(outline[0])
	draw_polyline(edge, Color(0.05, 0.12, 0.34, 0.9 * fade), 2.0)
	draw_rect(Rect2(a - Vector2(1, 0), Vector2(wide + 2.0, 3)), Color(1, 1, 1, fade))
