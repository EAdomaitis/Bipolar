class_name SceneryStone
extends Node2D
## Draws any level's blocks and platforms in a world's stone, the size of their collisions.
## Pieces are cut to fit StoneShape's worn outlines, so a level never needs its own stone art.

const SCALE := 0.5
const GROUND := Rect2(0, 0, 256, 128)
const GROUND_LEFT := Rect2(256, 0, 48, 128)
const GROUND_RIGHT := Rect2(304, 0, 48, 128)
const FILL := Rect2(352, 0, 160, 96)
const BLOCK_TOP := Rect2(352, 96, 160, 56)
const PILLAR_TOP := Rect2(512, 0, 64, 56)
const PILLAR := Rect2(512, 56, 64, 80)
const PILLAR_BASE := Rect2(512, 136, 64, 24)
const LEDGE := Rect2(0, 128, 304, 72)
## A sheet this tall also has plain ground and a plain wall, laid between the busy ones so nothing repeats too often.
const WITH_PLAIN := 328
const GROUND_PLAIN := Rect2(0, 200, 256, 128)
const FILL_PLAIN := Rect2(256, 200, 160, 96)
const SHADE := 0.72
## Walls and blocks stay lighter, because they are often seen without their tops.
const WALL_SHADE := 0.34
const SHADE_FROM := 14.0
const SHADE_OVER := 110.0
const EDGE_CELL := Vector2(80, 48)
## Space between the stones on a side, and between the pieces underneath.
const SIDE_SPACING := Vector2(54, 120)
const UNDER_SPACING := Vector2(76, 150)
const LINE := Color("1d1838")
const DEEP := Color(0.42, 0.40, 0.58)

var sheet: Texture2D
var level: LevelData
## Stone fades into this color lower down, so the lit surface stands out.
var shade := Color("0c1626")
## Round stones laid over the walls' edges: a corner, two for the sides and two for underneath.
var edges: Texture2D
## The outline of the block being drawn.
var _shape := PackedVector2Array()
var _box := Rect2()


func _draw() -> void:
	if level == null:
		return
	for rect in level.solids:
		if rect.size.y <= 16.0:
			_ledge(rect)
			continue
		_shape = StoneShape.outline(rect, level)
		_box = rect
		if rect.size.x <= 48.0 and rect.size.y > rect.size.x * 2.0:
			_pillar(rect)
		elif rect.size.x >= 128.0:
			_ground(rect)
		else:
			_block(rect)
	for rect in level.solids:
		if rect.size.y > 16.0:
			_dress(rect)
	for rect in level.platforms:
		_ledge(rect)


## Repeats one piece to fill `area`, cutting off whatever does not fit.
func _tile(piece: Rect2, area: Rect2, tint := Color.WHITE) -> void:
	var step := piece.size * SCALE
	var y := area.position.y
	while y < area.end.y - 0.01:
		var tall := minf(step.y, area.end.y - y)
		var x := area.position.x
		while x < area.end.x - 0.01:
			var wide := minf(step.x, area.end.x - x)
			_piece(Rect2(x, y, wide, tall), Rect2(_variant(piece, Vector2(x, y)).position, Vector2(wide, tall) / SCALE), tint)
			x += step.x
		y += step.y


## The busy picture at one place in three, and the plain one at the rest. Same place, same picture.
func _variant(piece: Rect2, at: Vector2) -> Rect2:
	if sheet.get_height() < WITH_PLAIN or piece not in [GROUND, FILL]:
		return piece
	var spot := (at / (piece.size * SCALE)).floor()
	return piece if posmod(int(spot.x) + int(spot.y) * 2, 3) == 0 else GROUND_PLAIN if piece == GROUND else FILL_PLAIN


## One picture, cut along the block's outline where it reaches the edge.
func _piece(to: Rect2, from: Rect2, tint := Color.WHITE) -> void:
	var inside := _box.grow(-StoneShape.CORNER - 1.0)
	if inside.size.x > 0.0 and inside.size.y > 0.0 and inside.encloses(to):
		draw_texture_rect_region(sheet, to, from, tint)
		return
	for part in StoneShape.cut(to, _shape):
		var spots := PackedVector2Array()
		for point in part:
			spots.append((from.position + (point - to.position) / to.size * from.size) / sheet.get_size())
		draw_colored_polygon(part, tint, spots, sheet)


func _ground(rect: Rect2) -> void:
	var top := minf(GROUND.size.y * SCALE, rect.size.y)
	_tile(GROUND, Rect2(rect.position, Vector2(rect.size.x, top)))
	var y := rect.position.y + top
	var step := FILL.size.y * SCALE
	var depth := 1
	while y < rect.end.y - 0.01:
		var tall := minf(step, rect.end.y - y)
		_tile(FILL, Rect2(rect.position.x, y, rect.size.x, tall), Color.WHITE.lerp(DEEP, minf(depth * 0.3, 1.0)))
		y += step
		depth += 1
	var cap := GROUND_LEFT.size.x * SCALE
	if StoneShape.is_open(Vector2(rect.position.x - 4.0, rect.position.y + 8.0), level):
		_tile(GROUND_LEFT, Rect2(rect.position, Vector2(cap, top)))
	if StoneShape.is_open(Vector2(rect.end.x + 4.0, rect.position.y + 8.0), level):
		_tile(GROUND_RIGHT, Rect2(rect.end.x - cap, rect.position.y, cap, top))
	_outline(rect, SHADE if rect.position.y > level.bounds.position.y + 1.0 else WALL_SHADE)


func _block(rect: Rect2) -> void:
	_tile(FILL, rect)
	_tile(BLOCK_TOP, Rect2(rect.position, Vector2(rect.size.x, minf(BLOCK_TOP.size.y * SCALE, rect.size.y))))
	_outline(rect)


func _pillar(rect: Rect2) -> void:
	# Stretched sideways to the wall's exact width, so the side Kelvin grips is where it looks.
	var top := PILLAR_TOP.size.y * SCALE
	var base := PILLAR_BASE.size.y * SCALE
	var y := rect.position.y + top
	while y < rect.end.y - base:
		var tall := minf(PILLAR.size.y * SCALE, rect.end.y - base - y)
		_piece(Rect2(rect.position.x, y, rect.size.x, tall), Rect2(PILLAR.position, Vector2(PILLAR.size.x, tall / SCALE)))
		y += tall
	_piece(Rect2(rect.position.x, rect.end.y - base, rect.size.x, base), PILLAR_BASE)
	_piece(Rect2(rect.position, Vector2(rect.size.x, top)), PILLAR_TOP)
	_outline(rect)


## Joins the two ends of the long ledge, repeating its middle when it has to be longer.
func _ledge(rect: Rect2) -> void:
	var size := LEDGE.size * SCALE
	var end := minf(rect.size.x, size.x) * 0.5
	var middle := rect.position.x + end
	while middle < rect.end.x - end - 0.01:
		var wide := minf(size.x * 0.5, rect.end.x - end - middle)
		draw_texture_rect_region(sheet, Rect2(middle, rect.position.y, wide, size.y),
				Rect2(LEDGE.position + Vector2(LEDGE.size.x * 0.25, 0), Vector2(wide / SCALE, LEDGE.size.y)))
		middle += wide
	draw_texture_rect_region(sheet, Rect2(rect.position, Vector2(end, size.y)), Rect2(LEDGE.position, Vector2(end / SCALE, LEDGE.size.y)))
	draw_texture_rect_region(sheet, Rect2(rect.end.x - end, rect.position.y, end, size.y),
			Rect2(LEDGE.end.x - end / SCALE, LEDGE.position.y, end / SCALE, LEDGE.size.y))


func _outline(rect: Rect2, dark := WALL_SHADE) -> void:
	var top := rect.position.y + SHADE_FROM
	if rect.end.y > top:
		var middle := minf(top + SHADE_OVER, rect.end.y)
		var low := Color(shade, dark * (middle - top) / SHADE_OVER)
		_wash(Rect2(rect.position.x, top, rect.size.x, middle - top), Color(shade, 0), low)
		if rect.end.y > middle:
			_wash(Rect2(rect.position.x, middle, rect.size.x, rect.end.y - middle), low, low)
	# Darker toward the edge, so the sides look round instead of cut.
	var line := PackedVector2Array()
	for i in _shape.size() + 1:
		var point := _shape[i % _shape.size()]
		var next := _shape[(i + 1) % _shape.size()]
		if _faces_air(point):
			line.append(point)
		if (not _faces_air(next) or i == _shape.size()) and line.size() > 1:
			_edge(line)
			line.clear()


func _wash(area: Rect2, high: Color, low: Color) -> void:
	for part in StoneShape.cut(area, _shape):
		var colors := PackedColorArray()
		for point in part:
			colors.append(high.lerp(low, clampf((point.y - area.position.y) / area.size.y, 0.0, 1.0)))
		draw_polygon(part, colors)


## True for points on the sides and underneath, where nothing touches the block.
func _faces_air(point: Vector2) -> bool:
	if point.y < _box.position.y + 1.0:
		return false
	var out := Vector2.ZERO
	var near := StoneShape.CORNER + 1.0
	if point.x - _box.position.x < near:
		out.x = -1
	elif _box.end.x - point.x < near:
		out.x = 1
	if _box.end.y - point.y < near:
		out.y = 1
	return (out.x != 0 and StoneShape.is_open(Vector2(_box.position.x - 3.0 if out.x < 0 else _box.end.x + 3.0, point.y), level)) \
			or (out.y != 0 and StoneShape.is_open(Vector2(point.x, _box.end.y + 3.0), level))


func _edge(line: PackedVector2Array) -> void:
	var middle := _box.get_center()
	for ring: Array in [[7.0, 5.0, 0.13], [4.5, 4.0, 0.20], [2.5, 3.0, 0.30]]:
		var inner := PackedVector2Array()
		for point in line:
			inner.append(point.move_toward(Vector2(middle.x, clampf(point.y, _box.position.y + 12.0, _box.end.y - 12.0)), ring[0] * 0.5))
		draw_polyline(inner, Color(LINE, ring[2]), ring[1])
	draw_polyline(line, LINE, 1.5)


## Lays round stones over a block's open corners, sides and underside. They stay inside its sides, so
## the wall Kelvin grips is where it looks.
func _dress(rect: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(rect.position.x * 13.0 + rect.position.y * 7.0 + rect.size.x) + 3
	var dark := SHADE if rect.size.x >= 128.0 and rect.position.y > level.bounds.position.y + 1.0 else WALL_SHADE
	var is_wide := rect.size.x >= 56.0
	for side: int in [-1, 1]:
		var x := rect.position.x if side < 0 else rect.end.x
		var y := rect.position.y + 10.0
		if is_wide and StoneShape.is_open(Vector2(x + side * 3.0, rect.position.y + 3.0), level) and StoneShape.is_open(Vector2(x - side * 3.0, rect.position.y - 3.0), level):
			_edge_piece(0, Vector2(x, rect.position.y), -side, Color.WHITE)
			y += 24.0
		y += rng.randf_range(4.0, SIDE_SPACING.x)
		while is_wide and y < rect.end.y - 30.0:
			var kind := rng.randi_range(1, 2)
			if StoneShape.is_open(Vector2(x + side * 3.0, y), level) and StoneShape.is_open(Vector2(x + side * 3.0, y + 22.0), level):
				_edge_piece(kind, Vector2(x, y), -side, _dim(y + 10.0 - rect.position.y, dark))
			y += rng.randf_range(SIDE_SPACING.x, SIDE_SPACING.y)
	if rect.size.y < 40.0:
		return
	var at := rect.position.x + rng.randf_range(24.0, UNDER_SPACING.x)
	while at < rect.end.x - 24.0:
		var kind := 4 if at > rect.position.x + 40.0 and at < rect.end.x - 40.0 and rng.randf() < 0.5 else 3
		if StoneShape.is_open(Vector2(at - 22.0, rect.end.y + 3.0), level) and StoneShape.is_open(Vector2(at + 22.0, rect.end.y + 3.0), level):
			_edge_piece(kind, Vector2(at - (18.0 if kind == 4 else 12.0), rect.end.y - 7.0), 1, _dim(rect.size.y, dark))
		at += rng.randf_range(UNDER_SPACING.x, UNDER_SPACING.y)


## As dark as the stone behind it.
func _dim(depth: float, dark: float) -> Color:
	return Color.WHITE.lerp(shade, dark * clampf((depth - SHADE_FROM) / SHADE_OVER, 0.0, 1.0))


## `way` is 1 as drawn, or -1 mirrored, with `at` its outer top corner.
func _edge_piece(kind: int, at: Vector2, way: int, tint: Color) -> void:
	draw_set_transform(at, 0.0, Vector2(way, 1))
	draw_texture_rect_region(edges, Rect2(Vector2.ZERO, EDGE_CELL * SCALE), Rect2(Vector2(EDGE_CELL.x * kind, 0), EDGE_CELL), tint)
	draw_set_transform(Vector2.ZERO)
