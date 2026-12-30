class_name Game
extends RefCounted
## Which worlds and levels exist, what is being played, and moving between screens.

const CATALOG := "res://data/worlds.json"
const LEVEL_SCENE := "res://scenes/level.tscn"
const MAP_SCENE := "res://scenes/map.tscn"
const TITLE_SCENE := "res://scenes/title.tscn"
const EDITOR_SCENE := "res://scenes/editor.tscn"

## The level opened from the map. Empty when a room scene is run on its own.
static var level := {}
## Whose ghost runs along: "" for nobody, "best" for your own, or a creator from Records.
static var rival := ""
## True to watch the rival's run instead of playing.
static var is_watching := false
## The world whose map is open. "" is the overworld.
static var place := ""
## True while playing from the list of level times, which is then where leaving goes.
static var is_from_times := false
## True while trying out a level from the editor, which is then where leaving goes.
static var is_building := false
## Where to begin when trying out only part of a level. INF for its start. Such a run is never saved.
static var start_at := Vector2.INF
static var _catalog := {}
## Worlds marked "in_progress" are only in the makers' own copy, played from the project. No released game has them.
static var shows_unfinished := not OS.has_feature("template"):
	set(value):
		shows_unfinished = value
		_catalog = {}


static func catalog() -> Dictionary:
	if _catalog.is_empty():
		_catalog = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
		if not shows_unfinished:
			_catalog.worlds = _catalog.worlds.filter(func(entry: Dictionary) -> bool: return not entry.get("in_progress", false))
	return _catalog


static func world(id: String) -> Dictionary:
	for entry: Dictionary in catalog().worlds:
		if entry.id == id:
			return entry
	return {}


static func level_path(info: Dictionary) -> String:
	if info.has("path"):
		return info.path
	return "res://data/levels/%s.json" % info.file


## False for a level that is only planned so far. The map shows it, but it cannot be opened.
static func is_built(info: Dictionary) -> bool:
	return info.has("file")


## A world's levels that can be played.
static func built_levels(id: String) -> Array:
	return world(id).get("levels", []).filter(is_built)


## True for a level a player built, instead of one of the game's own.
static func is_custom(info := level) -> bool:
	return info.has("path")


static func is_lab() -> bool:
	return level.get("is_lab", false)


## The level after this one on the same map, or an empty dictionary.
static func next_level() -> Dictionary:
	var levels: Array = world(place).get("levels", [])
	for i in levels.size() - 1:
		if levels[i].id == level.get("id"):
			return levels[i + 1] if is_built(levels[i + 1]) else {}
	return {}


static func play(tree: SceneTree, info: Dictionary, against := "", watch := false) -> void:
	level = info
	rival = against
	is_watching = watch
	start_at = Vector2.INF
	_go(tree, LEVEL_SCENE)


static func play_from_times(tree: SceneTree, world_id: String, info: Dictionary, against: String, watch := false) -> void:
	is_from_times = true
	place = world_id
	play(tree, info, against, watch)


## Out of a level, to wherever it was opened from.
static func leave_level(tree: SceneTree) -> void:
	if is_custom():
		if is_building:
			open_editor(tree, level.id)
		else:
			TitleScreen.opens_build_at = level.id
			open_title(tree)
	elif Speedrun.is_on():
		TitleScreen.opens_speedruns = true
		open_title(tree)
	elif is_from_times:
		TitleScreen.times_at = level.get("id", "")
		open_title(tree)
	else:
		open_map(tree, place)


## What the way out of a level is called.
static func exit_name() -> String:
	if is_custom():
		return "Back to building" if is_building else "Your levels"
	return "Level times" if is_from_times else "Map"


static func open_editor(tree: SceneTree, id: String) -> void:
	level = {}
	start_at = Vector2.INF
	is_building = true
	LevelEditor.wanted = id
	_go(tree, EDITOR_SCENE)


## Plays a level from the editor, from its start or from a place in it.
static func try_out(tree: SceneTree, info: Dictionary, from := Vector2.INF) -> void:
	is_building = true
	play(tree, info)
	start_at = from


## The first time, Start goes right into the first level. The map can wait until there is somewhere else to go.
static func begin(tree: SceneTree) -> void:
	var first: Dictionary = catalog().worlds[0]
	if Progress.is_new():
		is_from_times = false
		place = first.id
		play(tree, first.levels[0])
	else:
		open_map(tree)


static func open_map(tree: SceneTree, world_id := "") -> void:
	MapScreen.came_from = place if world_id == "" else level.get("id", "")
	level = {}
	Speedrun.stop()
	is_from_times = false
	place = world_id
	_go(tree, MAP_SCENE)


static func open_title(tree: SceneTree) -> void:
	level = {}
	is_building = false
	Speedrun.stop()
	is_from_times = false
	place = ""
	_go(tree, TITLE_SCENE)


static func _go(tree: SceneTree, scene: String) -> void:
	tree.paused = false
	if tree.current_scene != null:
		ArtShelf.keep(tree.current_scene.scene_file_path)
	tree.change_scene_to_file(scene)
