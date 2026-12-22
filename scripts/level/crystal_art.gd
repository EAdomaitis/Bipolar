class_name CrystalArt
extends Node2D
## Draws the crystal sprites. StageLights adds the glow on top.

var sheet: Texture2D = preload("res://art/sprites/crystals.png")
const CELL := Vector2(88, 80)
const LARGE_FROM := 30.0

var level: LevelData


func setup(data: LevelData) -> void:
	level = data
	queue_redraw()


func _draw() -> void:
	if level == null:
		return
	for crystal in level.crystals:
		var large: bool = crystal.size >= LARGE_FROM
		var size := CELL * 0.5
		draw_texture_rect_region(sheet, Rect2(crystal.at - Vector2(size.x * 0.5, size.y), size),
				Rect2(Vector2(StageLights.crystal_color_index(crystal), int(large)) * CELL, CELL))
