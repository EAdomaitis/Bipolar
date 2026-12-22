class_name SceneryForeground
extends Node2D
## Dark shapes close to the camera, drifting past faster than the level for depth.
## They stay below the lowest ground, so they never cover Kelvin or a place to stand.

const SCALE := 0.5
const DEPTH := 1.3

var sheet: Texture2D
## How many equal pictures the sheet holds, and how much of each cell to use.
var clumps := 4
var tint := Color(0.80, 0.80, 0.95)
var size_factor := 1.0
var ground_view := 0.0
var _clumps: Array[Dictionary] = []


func setup(level: LevelData) -> void:
	ground_view = level.bounds.end.y - 180.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var x := -60.0
	while x < level.bounds.size.x * DEPTH + 700.0:
		_clumps.append({"x": x, "kind": rng.randi() % clumps, "flip": rng.randi() % 2 == 0, "sink": rng.randf_range(4.0, 26.0)})
		x += rng.randf_range(150.0, 420.0)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var view := get_viewport_rect().size
	var corner := get_canvas_transform().affine_inverse().origin
	var center := corner + view * 0.5
	var cell := Vector2(sheet.get_width() / float(clumps), sheet.get_height())
	var size := cell * SCALE * size_factor
	for clump in _clumps:
		var at := Vector2(clump.x - center.x * DEPTH, view.y - size.y + clump.sink + maxf(ground_view - center.y, 0.0) * DEPTH)
		if at.x > view.x or at.x + size.x < 0.0 or at.y > view.y:
			continue
		draw_set_transform(corner + at + Vector2(size.x if clump.flip else 0.0, 0.0), 0.0, Vector2(-1.0 if clump.flip else 1.0, 1.0))
		draw_texture_rect_region(sheet, Rect2(Vector2.ZERO, size), Rect2(Vector2(cell.x * clump.kind, 0), cell), tint)
	draw_set_transform(Vector2.ZERO)
