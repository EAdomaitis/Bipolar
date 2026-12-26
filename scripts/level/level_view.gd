class_name LevelView
extends Node2D
## Builds collisions for a LevelData and draws it as a clean greybox.

## Walls this close to the top of a level, and shaped like this, have no way over them.
const SKY_GAP := 64.0
const WALL_WIDE := 40.0
const WALL_TALL := 200.0
const SKY_MORE := 4000.0
const TILE := 16.0
const FACE := Color("241d3f")
const FACE_GRID := Color("32295a")
const EDGE := Color("b79cff")
const EDGE_GLOW := Color(0.55, 0.36, 1.0, 0.16)
const PLATFORM := Color("5fd6e8")
const SIGN := Color(0.90, 0.87, 1.0, 0.9)
const SIGN_SHADOW := Color(0.07, 0.05, 0.16, 0.75)

var level: LevelData
## Off when a theme draws the ground instead.
var show_blocks := true:
	set(value):
		show_blocks = value
		queue_redraw()


func build(data: LevelData) -> void:
	level = data
	for child in get_children():
		child.free()
	for rect in level.solids:
		_add_body(up_to_the_sky(rect, level.bounds), Player.SOLID_LAYER, false)
	for rect in level.platforms:
		_add_body(rect, Player.ONE_WAY_LAYER, true)
	queue_redraw()


func _add_body(rect: Rect2, layer: int, one_way: bool) -> void:
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.one_way_collision = one_way
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	body.collision_layer = 0
	body.set_collision_layer_value(layer, true)
	body.add_child(collider)
	add_child(body)


func _draw() -> void:
	if level == null:
		return
	if show_blocks:
		_draw_blocks()
	_draw_signs()


func _draw_blocks() -> void:
	for rect in level.solids:
		draw_rect(rect, FACE)
		var x := ceilf(rect.position.x / TILE) * TILE
		while x < rect.end.x:
			draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), FACE_GRID, 1.0)
			x += TILE
		var y := ceilf(rect.position.y / TILE) * TILE
		while y < rect.end.y:
			draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), FACE_GRID, 1.0)
			y += TILE
		for i in 3:
			draw_rect(Rect2(rect.position + Vector2(0, 2), Vector2(rect.size.x, 4.0 * (i + 1))), EDGE_GLOW)
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2)), EDGE)
	for rect in level.platforms:
		draw_rect(rect, Color(PLATFORM, 0.18))
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2)), PLATFORM)


func _draw_signs() -> void:
	var font := ThemeDB.fallback_font
	for sign_data in level.signs:
		var lines: PackedStringArray = Options.fill_keys(sign_data.text).split("\n")
		for i in lines.size():
			var width := font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			var at: Vector2 = sign_data.at + Vector2(-width * 0.5, i * 11.0)
			draw_string_outline(font, at, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 4, SIGN_SHADOW)
			draw_string(font, at, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, SIGN)


## A wall that ends at the top of the picture goes on above it, so nobody can climb over the edge of a level and
## drop down beside its finish. The level file stays as it is, so its times still count.
static func up_to_the_sky(rect: Rect2, bounds: Rect2) -> Rect2:
	var gap := rect.position.y - bounds.position.y
	if gap > SKY_GAP or rect.size.x > WALL_WIDE or rect.size.y < WALL_TALL:
		return rect
	return rect.grow_side(SIDE_TOP, SKY_MORE)
