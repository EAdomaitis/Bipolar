class_name WildsForeground
extends Node2D
## Dark plants close to the camera, drifting past faster than the level for depth.
## They stay below the lowest ground, so they never cover Kelvin or a place to stand.

const SHEET := preload("res://art/sprites/wilds_foreground.png")
const SCALE := 0.5
const DEPTH := 1.3
const CLUMPS := 4
const TINT := Color(0.80, 0.80, 0.95)

var ground_view := 0.0
var _clumps: Array[Dictionary] = []


func setup(level: LevelData) -> void:
	ground_view = level.bounds.end.y - 180.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var x := -60.0
	while x < level.bounds.size.x * DEPTH + 700.0:
		_clumps.append({"x": x, "kind": rng.randi() % CLUMPS, "flip": rng.randi() % 2 == 0, "sink": rng.randf_range(4.0, 26.0)})
		x += rng.randf_range(150.0, 420.0)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var view := get_viewport_rect().size
	var corner := get_canvas_transform().affine_inverse().origin
	var center := corner + view * 0.5
	var cell := Vector2(SHEET.get_width() / float(CLUMPS), SHEET.get_height())
	var size := cell * SCALE
	for clump in _clumps:
		var at := Vector2(clump.x - center.x * DEPTH, view.y - size.y + clump.sink + maxf(ground_view - center.y, 0.0) * DEPTH)
		if at.x > view.x or at.x + size.x < 0.0 or at.y > view.y:
			continue
		draw_set_transform(corner + at + Vector2(size.x if clump.flip else 0.0, 0.0), 0.0, Vector2(-1.0 if clump.flip else 1.0, 1.0))
		draw_texture_rect_region(SHEET, Rect2(Vector2.ZERO, size), Rect2(Vector2(cell.x * clump.kind, 0), cell), TINT)
	draw_set_transform(Vector2.ZERO)
