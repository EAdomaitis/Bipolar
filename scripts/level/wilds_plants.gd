class_name WildsPlants
extends Node2D
## Grows Luminous Wilds plants on any level's ground and vines under its platforms.
## Decoration only. The same level always gets the same plants. They sway and glow with the music.

const SHEET := preload("res://art/sprites/wilds_plants.png")
const CELL := 128.0
const SCALE := 0.5
const STANDING := 6
const CLEAR_OF_CRYSTAL := 26.0
const SPACING := Vector2(58.0, 150.0)
## Center height and color of the light each plant gives off. Ferns give almost none.
const LIGHT: Array[Color] = [Color("2f8f8a"), Color("3f9fb0"), Color("a86bff"), Color("4fd8f0"),
		Color("b07cff"), Color("6fe6f5"), Color("9a5cff"), Color("e89cf0")]

## Each: {"at": root position, "kind": 0-7, "flip": bool, "phase": float}
var plants: Array[Dictionary] = []
var reactor: MusicReactor
var _time := 0.0


func setup(level: LevelData, music: MusicReactor) -> void:
	reactor = music
	plants = grow(level)


static func grow(level: LevelData) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var result: Array[Dictionary] = []
	for rect in level.solids:
		var x := rect.position.x + rng.randf_range(12.0, 40.0)
		while x < rect.end.x - 12.0:
			var at := Vector2(x, rect.position.y)
			if _is_open(level, at):
				result.append(_plant(at, rng.randi() % STANDING, rng))
			x += rng.randf_range(SPACING.x, SPACING.y)
	for rect in level.platforms:
		for x: float in [rect.position.x + 18.0, rect.end.x - 18.0]:
			result.append(_plant(Vector2(x, rect.end.y - 2.0), STANDING + rng.randi() % 2, rng))
	return result


static func _plant(at: Vector2, kind: int, rng: RandomNumberGenerator) -> Dictionary:
	return {"at": at, "kind": kind, "flip": rng.randi() % 2 == 0, "phase": rng.randf() * TAU}


## True where a plant has room: nothing solid above it, and no crystal in the same spot.
static func _is_open(level: LevelData, at: Vector2) -> bool:
	for rect in level.solids:
		if rect.grow_individual(10.0, 0.0, 10.0, 0.0).has_point(at - Vector2(0, 8)):
			return false
	for crystal in level.crystals:
		if crystal.at.distance_to(at) < CLEAR_OF_CRYSTAL:
			return false
	return true


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var view := Rect2(get_canvas_transform().affine_inverse().origin, get_viewport_rect().size).grow(70.0)
	var mid := reactor.mid * reactor.settings.reaction if reactor != null else 0.0
	var shine := 1.0 + mid * 0.35
	for plant in plants:
		if not view.has_point(plant.at):
			continue
		var hangs: bool = plant.kind >= STANDING
		var sway := sin(_time * 1.3 + plant.phase) * (0.05 + mid * 0.05)
		var side := -1.0 if plant.flip else 1.0
		# Lean from the root, so the base stays planted.
		draw_set_transform_matrix(Transform2D(Vector2(side, 0) * SCALE, Vector2(sway, 1.0) * SCALE, plant.at))
		draw_texture_rect_region(SHEET, Rect2(-CELL * 0.5, 0.0 if hangs else -CELL, CELL, CELL),
				Rect2(plant.kind * CELL, 0, CELL, CELL), Color(shine, shine, shine))
	draw_set_transform_matrix(Transform2D.IDENTITY)
