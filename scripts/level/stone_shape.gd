class_name StoneShape
extends RefCounted
## Gives a level's plain rectangles a worn, hand-made outline: sides built of rounded stones, softened
## corners and hanging undersides. Never reaches outside the rectangle, and the top stays flat, so
## what players see still matches what Kelvin stands on. Same level, same shapes.

const STEP := 2.0
const STONE := Vector2(13, 27)
const CORNER := 9.0
const CREASE := 4.0
const BELOW := 8.0


## Points around `rect`, clockwise from the top left.
static func outline(rect: Rect2, level: LevelData) -> PackedVector2Array:
	var points := PackedVector2Array()
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var inward: Array[Vector2] = [Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2.RIGHT]
	for i in 4:
		var from := corners[i]
		var to := corners[(i + 1) % 4]
		var along := (to - from).normalized()
		var length := from.distance_to(to)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(from.x * 31.0 + from.y * 17.0 + i * 7.0) + 5
		# Too narrow to carve without looking broken.
		var room := minf(CORNER, (rect.size.x if i % 2 == 1 else rect.size.y) * 0.3)
		var starts_open := is_open(from - inward[i] * 3.0 + along * 3.0, level) and is_open(from - along * 3.0 + inward[i] * 3.0, level)
		var ends_open := is_open(to - inward[i] * 3.0 - along * 3.0, level) and is_open(to + along * 3.0 + inward[i] * 3.0, level)
		var at := 0.0
		var stone := 0.0
		var stone_end := 0.0
		var rest := 0.0
		var crease := 0.0
		while at < length:
			if at >= stone_end:
				stone = at
				stone_end = at + rng.randf_range(STONE.x, STONE.y)
				rest = rng.randf_range(0.0, 1.6)
				crease = rng.randf_range(0.6, 1.0) * (BELOW if i == 2 else CREASE)
			var depth := 0.0
			if i != 0 and is_open(from + along * at - inward[i] * 3.0, level):
				var part := (at - stone) / (stone_end - stone) * 2.0 - 1.0
				depth = minf(rest + crease * pow(absf(part), 4.0), room)
			if starts_open:
				depth = maxf(depth, _round(at, room))
			if ends_open:
				depth = maxf(depth, _round(length - at, room))
			var point := (from + along * at + inward[i] * depth).round()
			if points.is_empty() or point != points[-1]:
				points.append(point)
			at += STEP
	return points


## How far a rounded corner cuts in, `at` pixels from it.
static func _round(at: float, size: float) -> float:
	return size - sqrt(maxf(size * size - pow(size - at, 2.0), 0.0)) if at < size else 0.0


## The parts of `area` inside an outline, cut into pieces that can always be drawn.
static func cut(area: Rect2, shape: PackedVector2Array) -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	for part in Geometry2D.intersect_polygons(_corners(area), shape):
		if not Geometry2D.triangulate_polygon(part).is_empty():
			found.append(part)
		elif area.size.y > 4.0:
			# Edges that touch confuse the drawing, so halve it until they do not.
			var half := floorf(area.size.y * 0.5)
			return cut(Rect2(area.position, Vector2(area.size.x, half)), shape) + cut(Rect2(area.position + Vector2(0, half), area.size - Vector2(0, half)), shape)
	return found


static func _corners(area: Rect2) -> PackedVector2Array:
	return PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])


static func is_open(point: Vector2, level: LevelData) -> bool:
	if not level.bounds.has_point(point):
		return false
	# Asked thousands of times while a level opens, so it is a plain loop.
	for rect in level.solids:
		if rect.has_point(point):
			return false
	return true
