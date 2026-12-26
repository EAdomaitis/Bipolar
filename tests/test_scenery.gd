extends SceneTree
## Scenery tests: the Luminous Wilds look must never change how a level plays.
##   Godot --headless --audio-driver Dummy --fixed-fps 60 --path . -s tests/test_scenery.gd

var _failures := 0
var _checks := 0


func _initialize() -> void:
	_run.call_deferred()


func check(passed: bool, what: String) -> void:
	_checks += 1
	_failures += int(not passed)
	print(("ok    " if passed else "FAIL  ") + what)


func _run() -> void:
	var level := LevelData.load_file("res://data/levels/movement_room.json")
	check(level.theme == "luminous_wilds", "the movement room asks for the Luminous Wilds")
	check(LevelData.from_dict({"spawn": [0, 0], "bounds": [0, 0, 9, 9], "theme": "res://x.gd"}).theme == "", "an unknown theme falls back to the plain look")

	var plants := SceneryPlants.grow(level)
	check(plants.size() > 10, "plants grow on the level (%d)" % plants.size())
	check(str(plants) == str(SceneryPlants.grow(level)), "the same level always grows the same plants")
	var buried := plants.filter(func(p: Dictionary) -> bool:
		return not SceneryPlants.hangs(p.kind) and level.solids.any(func(r: Rect2) -> bool: return r.has_point(p.at - Vector2(0, 8))))
	check(buried.is_empty(), "no plant grows inside a wall")

	var mixed := SceneryPlants.grow(level, 2)
	var kinds := {}
	for plant in mixed:
		kinds[plant.kind] = true
	check(kinds.keys().any(func(k: int) -> bool: return k >= SceneryPlants.PER_SHEET), "a second sheet mixes in (%d different decorations)" % kinds.size())
	var standing := mixed.filter(func(p: Dictionary) -> bool: return not SceneryPlants.hangs(p.kind))
	var repeats := range(1, standing.size()).filter(func(i: int) -> bool: return standing[i].kind == standing[i - 1].kind)
	check(repeats.is_empty(), "neighbors are never the same decoration")

	for path: String in ["movement_room", "rebound_room"]:
		var room: MovementRoom = load("res://scenes/%s.tscn" % path).instantiate()
		room.load_saved_settings = false
		root.add_child(room)
		await physics_frame
		var shapes := room.find_children("*", "CollisionShape2D", true, false).size()
		var backdrops := room.get_node("Sky").get_children().filter(func(n: Node) -> bool: return n is SceneryBackdrop)
		var lowest: float = room.level.solids.map(func(r: Rect2) -> float: return r.position.y).max()
		var top: float = room.level.bounds.end.y - load("res://art/sprites/wilds_front.png").get_height() * SceneryForeground.SCALE
		check(top > lowest, path + " foreground plants stay below the lowest ground")
		check(backdrops.size() == 1, path + " shows the Wilds backdrop")
		check(shapes == room.level.solids.size() + room.level.platforms.size() + 1, path + " scenery adds no collisions (%d shapes)" % shapes)
		room.free()
	# Every finished world must dress a room without touching its collisions.
	for world: String in SceneryTheme.WORLDS:
		if not SceneryTheme.has_art(world):
			continue
		MovementRoom.picked_world = world
		var room: MovementRoom = load("res://scenes/movement_room.tscn").instantiate()
		room.load_saved_settings = false
		root.add_child(room)
		await physics_frame
		var shapes := room.find_children("*", "CollisionShape2D", true, false).size()
		check(room.scenery != null, world + " dresses the room")
		check(shapes == room.level.solids.size() + room.level.platforms.size() + 1, world + " adds no collisions")
		room.free()
	MovementRoom.picked_world = MovementRoom.NO_PICK
	# The Equinox has a look of its own, and its level files stay as they are so nobody's time is cleared.
	for info: Dictionary in Game.built_levels("fortress"):
		check(LevelData.load_file(Game.level_path(info)).theme == "the_equinox", info.name + " looks like The Equinox")
	check(LevelData.RELOOKED.keys().all(func(id: String) -> bool: return FileAccess.file_exists("res://data/levels/%s.json" % id)), "every level with another look exists")
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures else 0)
