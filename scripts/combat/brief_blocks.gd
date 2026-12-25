class_name BriefBlocks
extends Node2D
## Ice pillars that attacks leave behind and that break again. Solid only from above, so they never trap Kelvin.
## They burst up out of the floor, crack to say their time is nearly up, and shatter.

signal rose(area: Rect2)
signal broke(area: Rect2)

const RISE_TIME := 0.18
const SIGN_TIME := 1.6
## Made by tools/build_ledges.py: one picture for each size, two picture pixels to a game pixel.
const ART := preload("res://art/sprites/ice_ledges.png")
const CELL := Vector2(184, 284)
## How far down its picture the surface he stands on is.
const TOP := 24.0
const SIZES: Array[Vector2] = [Vector2(58, 42), Vector2(54, 84), Vector2(54, 122), Vector2(60, 64), Vector2(56, 122)]
const CRACK := Color("0e1c52")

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
	rose.emit(area)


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
			broke.emit(block.area)
	_all = _all.filter(func(b: Dictionary) -> bool: return b.age < b.life)


func _process(delta: float) -> void:
	_time += delta
	if not _all.is_empty() or _time < 0.1:
		queue_redraw()


func _draw() -> void:
	for block in _all:
		_pillar(block)
	draw_set_transform(Vector2.ZERO)


## The picture made for this size, or the nearest one stretched to fit.
func _picture(size: Vector2) -> int:
	var best := 0
	for i in SIZES.size():
		if SIZES[i].distance_to(size) < SIZES[best].distance_to(size):
			best = i
	return best


func _pillar(block: Dictionary) -> void:
	var area: Rect2 = block.area
	var left: float = block.life - block.age
	var age: float = block.age
	var worn := clampf(1.0 - left / SIGN_TIME, 0.0, 1.0)
	var base := Vector2(area.get_center().x, area.end.y)
	# Up fast, a little too far, and back.
	var grow := minf(age / RISE_TIME, 1.0)
	grow = 1.0 - pow(1.0 - grow, 2.0)
	var stretch := 1.0
	if age > RISE_TIME:
		stretch += 0.07 * sin((age - RISE_TIME) * 26.0) * exp(-(age - RISE_TIME) * 9.0)
	if worn > 0.0:
		# It shivers in fits, harder each time.
		base.x += sin(_time * 74.0) * 1.5 * worn * float(fmod(left, 0.4) > 0.16)
	var index := _picture(area.size)
	var fit := area.size / SIZES[index]
	var tall := (SIZES[index].y * 2.0 + TOP) * grow
	# Light from inside the ice, so it stands out from the frozen hall behind it.
	FlowBlast.light(self, base - Vector2(0, area.size.y * 0.5 * grow), area.size.y * 0.55 + 34.0, Color(0.35, 0.75, 1.0, 0.34))
	draw_set_transform(base, 0.0, Vector2(0.5 * fit.x * (2.0 - stretch), 0.5 * fit.y * stretch))
	var from := Rect2(CELL.x * index, 0, CELL.x, tall)
	var flash := maxf(1.0 - age / 0.35, 0.0)
	draw_texture_rect_region(ART, Rect2(-CELL.x * 0.5, -tall, CELL.x, tall), from, Color.WHITE.lerp(Color(2.6, 2.6, 2.6), flash))
	if grow < 1.0:
		return
	var wide := SIZES[index].x
	var high := SIZES[index].y * 2.0
	_gleam(area, wide, high)
	if worn > 0.0:
		_cracks(area, wide, high, worn)


## A band of light that slides down across it now and then.
func _gleam(area: Rect2, wide: float, high: float) -> void:
	var part := fposmod(_time * 0.42 + area.position.x * 0.013, 1.0) * 2.6
	if part >= 1.0:
		return
	var y := -high + 26.0 + part * (high - 30.0)
	for band: Vector2 in [Vector2(0, 9), Vector2(14, 3)]:
		var a := y + band.x
		var points := PackedVector2Array()
		for corner: Vector2 in [Vector2(-wide + 7, a + 16), Vector2(wide - 7, a - 16), Vector2(wide - 7, a - 16 + band.y), Vector2(-wide + 7, a + 16 + band.y)]:
			points.append(Vector2(corner.x, clampf(corner.y, -high + 24.0, -8.0)))
		if points[3].y - points[0].y > 1.0 and points[2].y - points[1].y > 1.0:
			draw_colored_polygon(points, Color(1, 1, 1, 0.38 * sin(PI * part)))


## Cracks run down from where he stands, further and wider until it breaks.
func _cracks(area: Rect2, wide: float, high: float, worn: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = int(area.position.x) * 31 + int(area.size.y)
	for i in 4:
		var spot := Vector2(lerpf(-wide * 0.7, wide * 0.7, (i + dice.randf() * 0.6) / 4.0), -high + 10.0)
		var points := PackedVector2Array([spot])
		var steps := 9
		for k in steps:
			spot += Vector2(dice.randf_range(-13, 13), (high - 18.0) / steps)
			spot.x = clampf(spot.x, -wide + 9.0, wide - 9.0)
			if float(k) / steps < worn * 1.15 - i * 0.08:
				points.append(spot)
				if dice.randf() < 0.4:
					var branch := spot + Vector2(dice.randf_range(-16, 16), dice.randf_range(4, 14))
					branch.x = clampf(branch.x, -wide + 6.0, wide - 6.0)
					draw_line(spot, branch, Color(CRACK, 0.8), 1.6)
		if points.size() > 1:
			draw_polyline(points, Color(CRACK, 0.95), 2.0 + 2.0 * worn)
			draw_set_transform_matrix(draw_offset(area))
			draw_polyline(points, Color(1, 1, 1, 0.55), 1.2)
			draw_set_transform_matrix(draw_offset(area, 0.0))


func draw_offset(area: Rect2, by := 1.0) -> Transform2D:
	return Transform2D(0.0, Vector2(0.5, 0.5), 0.0, Vector2(area.get_center().x + by, area.end.y))
