class_name ArtShelf
extends RefCounted
## Keeps the last level's and the last menu's pictures loaded, so going back and forth does not load them again. That
## took most of the wait between screens, and on a slow phone it was long enough for the song to break up.
## Enemy pictures are left to EnemySheets, because the bosses' are very big.

const FOLDER := "res://art/sprites/"

## The pictures each screen left behind, by its scene.
static var _kept := {}
static var _paths: PackedStringArray = []


## Call just before leaving a screen.
static func keep(scene: String) -> void:
	if _paths.is_empty():
		for file in ResourceLoader.list_directory(FOLDER):
			if file.get_extension() == "png" and not EnemySheets.is_sheet(FOLDER + file):
				_paths.append(FOLDER + file)
	var here := []
	for path in _paths:
		if ResourceLoader.has_cached(path):
			here.append(load(path))
	_kept[scene] = here


static func count() -> int:
	return _kept.values().reduce(func(sum: int, here: Array) -> int: return sum + here.size(), 0)
