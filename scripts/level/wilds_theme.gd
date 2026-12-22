class_name WildsTheme
extends RefCounted
## Dresses a room as the Luminous Wilds. Adds pictures only; collisions stay the same.

const FOREST := preload("res://art/sprites/wilds_forest.png")
const TRUNK := preload("res://art/sprites/wilds_trunk.png")
const VINES := preload("res://art/sprites/wilds_vines.png")
const BRANCH := preload("res://art/sprites/wilds_branch.png")
const TREE_DEPTH := 0.55
const VINE_DEPTH := 0.7
const TREE_TINT := Color(0.44, 0.42, 0.62)
const VINE_TINT := Color(0.52, 0.52, 0.72)


static func dress(room: MovementRoom, level: LevelData, music: MusicReactor) -> WildsBackdrop:
	var backdrop := WildsBackdrop.new()
	backdrop.reactor = music
	backdrop.ground_view = level.bounds.end.y - 180.0
	backdrop.strips = [
		{"art": FOREST, "depth": 0.14, "base": 6.0, "tint": Color(0.52, 0.50, 0.78), "flip": true},
		{"art": FOREST, "depth": 0.28, "base": 58.0, "tint": Color(0.66, 0.70, 0.86)},
	]
	backdrop.props = _props(level)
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

	var front := WildsForeground.new()
	front.setup(level)
	room.add_child(front)
	room.move_child(front, room.get_node("Camera").get_index())
	return backdrop


## Trees and hanging vines, spread along the whole level. Same level, same places.
static func _props(level: LevelData) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var props: Array[Dictionary] = [{"art": BRANCH, "x": -30.0, "depth": VINE_DEPTH, "base": -196.0, "tint": VINE_TINT}]
	var x := rng.randf_range(330.0, 420.0)
	while x < level.bounds.size.x * TREE_DEPTH + 640.0:
		props.append({"art": TRUNK, "x": x, "depth": TREE_DEPTH, "base": 34.0, "tint": TREE_TINT,
				"scale": rng.randf_range(1.0, 1.15), "flip": rng.randi() % 2 == 0})
		x += rng.randf_range(520.0, 860.0)
	x = rng.randf_range(420.0, 520.0)
	while x < level.bounds.size.x * VINE_DEPTH + 640.0:
		props.append({"art": VINES, "x": x, "depth": VINE_DEPTH, "hang": true, "tint": VINE_TINT,
				"scale": rng.randf_range(0.5, 0.75), "flip": rng.randi() % 2 == 0})
		x += rng.randf_range(300.0, 620.0)
	return props
