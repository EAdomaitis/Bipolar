class_name SceneryTheme
extends RefCounted
## Dresses a room as one of the worlds. Adds pictures only; collisions stay the same.
## To add a world: put its images in art/sprites, describe it in WORLDS, and list its name in
## LevelData.THEMES. A world whose art is missing falls back to the plain look.

const CENTER_DEPTH := 0.55
const HANG_DEPTH := 0.7
## How far decorations and crystals fade into the air behind them, from 0 to 1.
const DECOR_FADE := 0.38
const CRYSTAL_FADE := 0.36
const AIR_DARK := 0.55

## `art` starts each image's name: <art>_sky, _middle, _stone, _center, _reach, _hang, _decor and,
## if it has them, _decor2 (eight more decorations, with their glow in `lights2`) and _front.
## _stone_glow holds the parts of the stone that shine with the music. Colors darken the art so Kelvin and anything glowing stand out.
const WORLDS := {
	"luminous_wilds": {
		"art": "wilds", "sky_tint": Color(0.50, 0.44, 0.66), "light_at": Vector2(328, 286), "light_radius": 62.0,
		"light_color": Color(1.0, 0.70, 0.66), "haze": Color(0.50, 0.36, 0.78),
		"far_tint": Color(0.52, 0.50, 0.78), "near_tint": Color(0.66, 0.70, 0.86),
		"center_tint": Color(0.44, 0.42, 0.62), "hang_tint": Color(0.52, 0.52, 0.72), "sway": 1.0,
		"edge": Color("9a5cff"), "platform": Color("4fd8f0"), "motes": [Color("9a5cff"), Color("4fd8f0"), Color("ff6fd8")],
		"lights": [Color("2f8f8a"), Color("3f9fb0"), Color("a86bff"), Color("4fd8f0"), Color("b07cff"), Color("6fe6f5"), Color("9a5cff"), Color("e89cf0")],
		"lights2": [Color("c9a0ff"), Color("4fd8d8"), Color("6a5a9a"), Color("c08aff"), Color("6fc8ff"), Color("d8a8f0"), Color("5fe0ff"), Color("b98aff")],
		"below": Color("0c1626"), "shine": 0.50, "ripple": 0.45,
	},
	"ember_sanctum": {
		"art": "ember", "sky_tint": Color(0.92, 0.86, 0.92), "light_at": Vector2(300, 294), "light_radius": 46.0,
		"light_color": Color(1.0, 0.45, 0.18), "haze": Color(0.62, 0.25, 0.20),
		"far_tint": Color(0.62, 0.52, 0.60), "near_tint": Color(0.80, 0.74, 0.80),
		"center_tint": Color(0.62, 0.54, 0.60), "hang_tint": Color(0.62, 0.55, 0.60), "sway": 0.0,
		"edge": Color("ff8a3c"), "platform": Color("ffc266"), "motes": [Color("ff7a2e"), Color("ffb84d"), Color("e8452c")],
		"lights": [Color("ff7a2e"), Color("ff7a2e"), Color("ff8a3c"), Color("ff8a3c"), Color("5a2418"), Color("c24a20"), Color("7a2020"), Color("ff9a45")],
		"lights2": [Color("ff7a2e"), Color("ff7a2e"), Color("a85a28"), Color("5a3030"), Color("a03028"), Color("a86a30"), Color("ffa040"), Color("7a3a28")],
		"crystals": [Color("ff7a2e"), Color("ffb84d"), Color("e8452c")], "below": Color("1c1218"), "shine": 0.38, "ripple": 0.15, "mist": 0.07, "center_gap": 2.0,
	},
	"frost_citadel": {
		"art": "frost", "sky_tint": Color(0.86, 0.84, 0.92), "light_at": Vector2(215, 160), "light_radius": 60.0,
		"light_color": Color(0.35, 0.80, 0.95), "haze": Color(0.42, 0.50, 0.86),
		"far_tint": Color(0.70, 0.66, 0.84), "near_tint": Color(0.88, 0.86, 0.96),
		"center_tint": Color(0.50, 0.52, 0.68), "hang_tint": Color(0.46, 0.50, 0.68), "sway": 0.0,
		"edge": Color("8fd8ff"), "platform": Color("ffb3d4"), "motes": [Color("dff4ff"), Color("8ff0ff"), Color("ffb3d4")],
		"lights": [Color("ff9ecb"), Color("ff9ecb"), Color("6fd8ff"), Color("6fd8ff"), Color("4a7fc0"), Color("ffb3d4"), Color("6fb8e8"), Color("5a90d0")],
		"lights2": [Color("8fc8ff"), Color("8fc8ff"), Color("7fd0ff"), Color("6a90d0"), Color("6fb8e8"), Color("8fb8e8"), Color("ffb3d4"), Color("ffb3d4")],
		"crystals": [Color("5aa8ff"), Color("8ff0ff"), Color("ff9ecb")], "below": Color("0a1430"), "shine": 0.70, "ripple": 0.20, "reach_base": -146.0, "reach_x": 182.0,
	},
	"astral_ruins": {
		"art": "astral", "sky_tint": Color(0.88, 0.84, 0.90), "light_at": Vector2(315, 276), "light_radius": 80.0,
		"light_color": Color(1.0, 0.72, 0.55), "haze": Color(0.62, 0.30, 0.48),
		"far_tint": Color(0.52, 0.46, 0.60), "near_tint": Color(0.68, 0.60, 0.72),
		"center_tint": Color(0.50, 0.44, 0.54), "hang_tint": Color(0.55, 0.48, 0.52), "sway": 0.0,
		"edge": Color("ffd98a"), "platform": Color("ff9fb8"), "motes": [Color("ffe2a0"), Color("ff9fb8"), Color("fff4e0")],
		"lights": [Color("ffcf7a"), Color("ffcf7a"), Color("ff8aa8"), Color("ff8aa8"), Color("6a4050"), Color("c08a90"), Color("ffe6c0"), Color("ffe0a0")],
		"lights2": [Color("ffcf7a"), Color("c0a0ff"), Color("ffe6c0"), Color("ffcf7a"), Color("ff9ec8"), Color("ffcf7a"), Color("c0a0ff"), Color("ff9ec8")],
		"crystals": [Color("ffcf5a"), Color("f08aa8"), Color("ffa88a")], "below": Color("1e0f22"), "shine": 0.60, "ripple": 0.10, "center_gap": 1.5,
		"reach_base": 34.0, "reach_x": 150.0, "stone_tint": Color(0.78, 0.74, 0.82),
	},
	"the_equinox": {
		"art": "equinox", "sky_tint": Color(0.92, 0.88, 0.96), "light_at": EquinoxBackdrop.MOON, "light_radius": 78.0,
		"light_color": Color(0.74, 0.50, 1.0), "haze": Color(0.40, 0.30, 0.62),
		"far_tint": Color(0.52, 0.47, 0.62), "near_tint": Color(0.72, 0.66, 0.78),
		"center_tint": Color(0.50, 0.45, 0.58), "hang_tint": Color(0.50, 0.45, 0.58), "sway": 0.0,
		"edge": Color("b46bff"), "platform": Color("ffe3c8"), "motes": [Color("a9e6ff"), Color("b46bff"), Color("ff8a3c")],
		"lights": [Color("b46bff"), Color("7fb8d8"), Color("c08aff"), Color("b46bff"), Color("b46bff"), Color("6a7f9a"), Color("6a5a8a"), Color("c07aff")],
		"lights2": [Color("7a7f9a"), Color("b46bff"), Color("8a7a8a"), Color("6a5a7a"), Color("c86a38"), Color("b46bff"), Color("b46bff"), Color("7fb8e8")],
		"crystals": [Color("6fd0ff"), Color("b06bff"), Color("ff8a3c")], "below": Color("160d26"), "shine": 0.55, "ripple": 0.12, "mist": 0.10,
		"center_gap": 1.75, "center_x": -335.0, "reach_base": -190.0, "reach_x": -200.0, "stone_tint": Color(0.80, 0.77, 0.86),
	},
}


## Returns null for the plain look.
static func dress(room: MovementRoom, level: LevelData, music: MusicReactor) -> SceneryBackdrop:
	if not has_art(level.theme):
		return null
	var world: Dictionary = WORLDS[level.theme]
	var backdrop := backdrop_for(level, music)
	if backdrop is EquinoxBackdrop:
		backdrop.player = room.player
	room.get_node("Sky/Backdrop").hide()
	room.get_node("Sky").add_child(backdrop)

	room.get_node("Level").show_blocks = false
	var stone := SceneryStone.new()
	stone.sheet = _art(world, "stone")
	stone.level = level
	stone.shade = world.below
	stone.edges = _art(world, "edges")
	room.slides.sheet = stone.sheet
	room.pieces.stone = stone.sheet
	room.pieces.stone_tint = world.get("stone_tint", Color.WHITE)
	room.slides.modulate = world.get("stone_tint", Color.WHITE)
	stone.modulate = world.get("stone_tint", Color.WHITE)
	room.add_child(stone)
	room.move_child(stone, room.get_node("Level").get_index())
	if ResourceLoader.exists(_path(world, "stone_glow")):
		var light := StoneLight.new()
		light.sheet = _art(world, "stone_glow")
		light.level = level
		light.reactor = music
		room.add_child(light)
		room.move_child(light, stone.get_index() + 1)

	var plants := SceneryPlants.new()
	plants.sheets.append(_art(world, "decor"))
	if ResourceLoader.exists(_path(world, "decor2")):
		plants.sheets.append(_art(world, "decor2"))
	plants.sway_amount = world.sway
	plants.modulate = world.get("stone_tint", Color.WHITE)
	plants.setup(level, music)
	room.add_child(plants)
	room.move_child(plants, stone.get_index())
	plants.material = _distance(world, DECOR_FADE)
	var crystals: Node2D = room.get_node("Crystals")
	crystals.material = _distance(world, CRYSTAL_FADE)
	crystals.position.y = SceneryPlants.BEHIND
	crystals.reactor = music
	room.move_child(crystals, stone.get_index())
	var lights: StageLights = room.get_node("StageLights")
	lights.edge_strength = 0.4
	lights.plants = plants.plants
	lights.plant_lights = world.lights + world.get("lights2", world.lights)
	lights.edge_color = world.edge
	lights.platform_color = world.platform
	lights.mote_colors = world.motes
	if world.has("crystals"):
		lights.crystal_colors = world.crystals
		room.get_node("Crystals").sheet = _art(world, "crystals")

	if ResourceLoader.exists(_path(world, "front")):
		var front := SceneryForeground.new()
		front.sheet = _art(world, "front")
		front.setup(level)
		room.add_child(front)
		room.move_child(front, room.get_node("Camera").get_index())
	var polish := ScenePolish.new()
	polish.setup(level, world)
	room.add_child(polish)
	room.move_child(polish, room.get_node("Camera").get_index())
	lights.player = room.player
	var places: Array[Vector2] = []
	for plant in plants.plants:
		places.append(plant.at)
	for crystal in level.crystals:
		places.append(crystal.at)
	var wakes := WakeField.new()
	wakes.setup(places, room.player)
	room.add_child(wakes)
	plants.wakes = wakes
	lights.follow(wakes)
	polish.reactor = music
	polish.climate = room.climate
	return backdrop


static func _distance(world: Dictionary, fade: float) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = preload("res://scripts/effects/distance.gdshader")
	var air: Color = world.haze * AIR_DARK
	look.set_shader_parameter("air", Vector3(air.r, air.g, air.b))
	look.set_shader_parameter("fade", fade)
	return look


## Just the scenery behind a level. Menus use it too.
static func backdrop_for(level: LevelData, music: MusicReactor) -> SceneryBackdrop:
	var world: Dictionary = WORLDS[level.theme]
	var backdrop := _equinox(world) if level.theme == "the_equinox" else SceneryBackdrop.new()
	backdrop.reactor = music
	backdrop.ground_view = level.bounds.end.y - 180.0
	backdrop.sky = _art(world, "sky")
	backdrop.sky_tint = world.sky_tint
	backdrop.light_at = world.light_at
	backdrop.light_radius = world.light_radius
	backdrop.light_color = world.light_color
	backdrop.haze = world.haze
	backdrop.mist = world.get("mist", backdrop.mist)
	var middle := _art(world, "middle")
	backdrop.strips = [
		{"art": middle, "depth": 0.14, "base": 6.0, "tint": world.far_tint, "flip": true, "below": world.below},
		{"art": middle, "depth": 0.28, "base": 58.0, "tint": world.near_tint, "below": world.below},
	]
	backdrop.props = _props(level, world)
	return backdrop


static func _equinox(world: Dictionary) -> EquinoxBackdrop:
	var backdrop := EquinoxBackdrop.new()
	for part: String in ["moon", "beam", "ice_pan", "fire_pan", "gem", "rubble", "center"]:
		backdrop.set(part, _art(world, part))
	backdrop.center_tint = world.center_tint
	return backdrop


static func has_art(theme: String) -> bool:
	return WORLDS.has(theme) and ResourceLoader.exists(_path(WORLDS[theme], "stone"))


static func _path(world: Dictionary, part: String) -> String:
	return "res://art/sprites/%s_%s.png" % [world.art, part]


static func _art(world: Dictionary, part: String) -> Texture2D:
	return load(_path(world, part))


## Big scenery pieces, spread along the whole level. Same level, same places.
static func _props(level: LevelData, world: Dictionary) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var center := _art(world, "center")
	var hang := _art(world, "hang")
	var props: Array[Dictionary] = [{"art": _art(world, "reach"), "x": world.get("reach_x", -30.0), "depth": HANG_DEPTH, "base": world.get("reach_base", -196.0), "tint": world.hang_tint}]
	var x: float = rng.randf_range(330.0, 420.0) + world.get("center_x", 0.0)
	while x < level.bounds.size.x * CENTER_DEPTH + 640.0:
		props.append({"art": center, "x": x, "depth": CENTER_DEPTH, "base": 34.0, "tint": world.center_tint,
				"scale": rng.randf_range(1.0, 1.15), "flip": rng.randi() % 2 == 0})
		x += rng.randf_range(520.0, 860.0) * world.get("center_gap", 1.0)
	x = rng.randf_range(420.0, 520.0)
	while x < level.bounds.size.x * HANG_DEPTH + 640.0:
		props.append({"art": hang, "x": x, "depth": HANG_DEPTH, "hang": true, "tint": world.hang_tint,
				"scale": rng.randf_range(0.5, 0.75), "flip": rng.randi() % 2 == 0})
		x += rng.randf_range(300.0, 620.0)
	return props
