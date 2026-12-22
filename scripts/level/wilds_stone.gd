class_name WildsStone
extends Node2D
## Draws any level's blocks and platforms as mossy ruins, exactly the size of their collisions.
## Pieces are cut to fit, so a level never needs its own stone art.

const SHEET := preload("res://art/sprites/wilds_stone.png")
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
const LINE := Color("1d1838")
const DEEP := Color(0.42, 0.40, 0.58)

var level: LevelData


func _draw() -> void:
	if level == null:
		return
	for rect in level.solids:
		if rect.size.y <= 16.0:
			_ledge(rect)
		elif rect.size.x <= 48.0 and rect.size.y > rect.size.x * 2.0:
			_pillar(rect)
		elif rect.size.x >= 128.0:
			_ground(rect)
		else:
			_block(rect)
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
			draw_texture_rect_region(SHEET, Rect2(x, y, wide, tall), Rect2(piece.position, Vector2(wide, tall) / SCALE), tint)
			x += step.x
		y += step.y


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
	if _is_open(Vector2(rect.position.x - 4.0, rect.position.y + 8.0)):
		_tile(GROUND_LEFT, Rect2(rect.position, Vector2(cap, top)))
	if _is_open(Vector2(rect.end.x + 4.0, rect.position.y + 8.0)):
		_tile(GROUND_RIGHT, Rect2(rect.end.x - cap, rect.position.y, cap, top))
	_outline(rect)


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
		draw_texture_rect_region(SHEET, Rect2(rect.position.x, y, rect.size.x, tall), Rect2(PILLAR.position, Vector2(PILLAR.size.x, tall / SCALE)))
		y += tall
	draw_texture_rect_region(SHEET, Rect2(rect.position.x, rect.end.y - base, rect.size.x, base), PILLAR_BASE)
	draw_texture_rect_region(SHEET, Rect2(rect.position, Vector2(rect.size.x, top)), PILLAR_TOP)
	_outline(rect)


## Joins the two ends of the long ledge, repeating its middle when it has to be longer.
func _ledge(rect: Rect2) -> void:
	var size := LEDGE.size * SCALE
	var end := minf(rect.size.x, size.x) * 0.5
	var middle := rect.position.x + end
	while middle < rect.end.x - end - 0.01:
		var wide := minf(size.x * 0.5, rect.end.x - end - middle)
		draw_texture_rect_region(SHEET, Rect2(middle, rect.position.y, wide, size.y),
				Rect2(LEDGE.position + Vector2(LEDGE.size.x * 0.25, 0), Vector2(wide / SCALE, LEDGE.size.y)))
		middle += wide
	draw_texture_rect_region(SHEET, Rect2(rect.position, Vector2(end, size.y)), Rect2(LEDGE.position, Vector2(end / SCALE, LEDGE.size.y)))
	draw_texture_rect_region(SHEET, Rect2(rect.end.x - end, rect.position.y, end, size.y),
			Rect2(LEDGE.end.x - end / SCALE, LEDGE.position.y, end / SCALE, LEDGE.size.y))


func _outline(rect: Rect2) -> void:
	draw_rect(Rect2(rect.position.x, rect.position.y + 3.0, 1, rect.size.y - 3.0), LINE)
	draw_rect(Rect2(rect.end.x - 1.0, rect.position.y + 3.0, 1, rect.size.y - 3.0), LINE)


func _is_open(point: Vector2) -> bool:
	return level.bounds.has_point(point) and not level.solids.any(func(r: Rect2) -> bool: return r.has_point(point))
