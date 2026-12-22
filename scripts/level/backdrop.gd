class_name Backdrop
extends Node2D
## Drawn night sky with drifting ruins. Placeholder until real backgrounds exist.

const TOP := Color("0b0a1d")
const BOTTOM := Color("33205c")

var scroll := Vector2.ZERO
var reactor: MusicReactor
var _stars: Array[Vector3] = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 90:
		_stars.append(Vector3(rng.randf(), rng.randf() * 0.7, rng.randf_range(0.15, 0.7)))


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	draw_polygon(
			PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
			PackedColorArray([TOP, TOP, BOTTOM, BOTTOM]))
	for star in _stars:
		var x := fposmod(star.x * size.x - scroll.x * 0.03, size.x)
		draw_rect(Rect2(x, star.y * size.y, 1, 1), Color(0.85, 0.8, 1.0, star.z))
	var moon := Vector2(size.x * 0.3 - scroll.x * 0.02, 82)
	var swell := 0.0
	var shine := 1.0
	if reactor != null:
		swell = reactor.bass * reactor.settings.reaction
		shine = reactor.settings.glow
	for i in 7:
		draw_circle(moon, 28.0 + i * (9.0 + swell * 4.0), Color(0.68, 0.5, 1.0, minf((0.04 + swell * 0.03) * shine, 0.2)))
	draw_circle(moon, 24.0 + swell * 2.0, Color("cbb8ff"))
	_draw_arches(size, 0.10, 178.0, 128.0, Color("241a4a"))
	_draw_arches(size, 0.24, 236.0, 192.0, Color("1b143a"))


func _draw_arches(size: Vector2, depth: float, top: float, spacing: float, color: Color) -> void:
	var y := top - scroll.y * depth
	draw_rect(Rect2(0, y, size.x, 10), color)
	var x := -fposmod(scroll.x * depth, spacing) - spacing
	while x < size.x + spacing:
		draw_rect(Rect2(x, y, 20, size.y), color)
		var points := PackedVector2Array([Vector2(x + 19, y + 9), Vector2(x + spacing + 1, y + 9)])
		for i in 13:
			var angle := PI * i / 12.0
			var centre := x + 20.0 + (spacing - 20.0) * 0.5
			points.append(Vector2(centre + cos(angle) * (spacing - 20.0) * 0.5, y + 50.0 - sin(angle) * 34.0))
		draw_colored_polygon(points, color)
		x += spacing
