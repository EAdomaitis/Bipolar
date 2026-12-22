class_name WildsTheme
extends RefCounted
## Dresses a room as the Luminous Wilds. Adds pictures only; collisions stay the same.


static func dress(room: MovementRoom, level: LevelData, music: MusicReactor) -> WildsBackdrop:
	var backdrop := WildsBackdrop.new()
	backdrop.reactor = music
	backdrop.ground_view = level.bounds.end.y - 180.0
	room.get_node("Sky/Backdrop").hide()
	room.get_node("Sky").add_child(backdrop)

	var plants := WildsPlants.new()
	plants.setup(level, music)
	room.add_child(plants)
	room.move_child(plants, room.get_node("Crystals").get_index())
	room.get_node("StageLights").plants = plants.plants
	return backdrop
