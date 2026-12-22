class_name WildsTheme
extends RefCounted
## Dresses a room as the Luminous Wilds. Adds pictures only; collisions stay the same.

const FOREST := preload("res://art/sprites/wilds_forest.png")


static func dress(room: MovementRoom, level: LevelData, music: MusicReactor) -> WildsBackdrop:
	var backdrop := WildsBackdrop.new()
	backdrop.reactor = music
	backdrop.ground_view = level.bounds.end.y - 180.0
	backdrop.strips = [
		{"art": FOREST, "depth": 0.14, "base": 6.0, "tint": Color(0.52, 0.50, 0.78), "flip": true},
		{"art": FOREST, "depth": 0.28, "base": 58.0, "tint": Color(0.66, 0.70, 0.86)},
	]
	room.get_node("Sky/Backdrop").hide()
	room.get_node("Sky").add_child(backdrop)

	room.get_node("Level").show_blocks = false
	room.get_node("StageLights").edge_strength = 0.4
	var stone := WildsStone.new()
	stone.level = level
	room.add_child(stone)
	room.move_child(stone, room.get_node("Level").get_index())

	var plants := WildsPlants.new()
	plants.setup(level, music)
	room.add_child(plants)
	room.move_child(plants, room.get_node("Crystals").get_index())
	room.get_node("StageLights").plants = plants.plants
	return backdrop
