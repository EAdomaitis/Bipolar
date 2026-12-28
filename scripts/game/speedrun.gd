class_name Speedrun
extends RefCounted
## Playing a world, or the whole game, back to back on one clock. The clock counts every step of
## play, falls and restarts included. It waits between levels until Kelvin moves.

## The world being run, or "" for the whole game.
static var world := ""
static var levels: Array = []
static var at := 0
static var ticks := 0
## The clock at the end of each finished level.
static var splits: Array[int] = []
## The best run so far when this one started, or an empty dictionary.
static var rival := {}
static var _saved := {}
static var _from := ""


static func is_on() -> bool:
	return not levels.is_empty()


static func is_over() -> bool:
	return is_on() and splits.size() == levels.size()


## The levels of a world, or of the whole game for "".
static func levels_of(id: String) -> Array:
	if id == "":
		return TimesPage.all_levels()
	# In the arena every level has other rules, so it is not a race.
	return TimesPage.timed_levels(Game.world(id)).filter(func(info: Dictionary) -> bool: return not info.get("is_local", false))


## A world can be run once it is beaten, and the game once all of it is.
static func is_open(id: String) -> bool:
	if levels_of(id).is_empty():
		return false
	return Progress.is_game_beaten() if id == "" else Options.switches.open_all or Progress.is_beaten(Game.world(id))


static func name_of(id: String) -> String:
	return "Whole game" if id == "" else Game.world(id).name


## Everything that can be run now, the whole game first.
static func choices() -> Array[String]:
	var found: Array[String] = []
	for id: String in [""] + Game.catalog().worlds.map(func(w: Dictionary) -> String: return w.id):
		if is_open(id):
			found.append(id)
	return found


static func start(tree: SceneTree, id: String) -> void:
	world = id
	levels = levels_of(id)
	at = 0
	ticks = 0
	splits.clear()
	rival = best(id)
	_play(tree)


static func _play(tree: SceneTree) -> void:
	Game.is_from_times = false
	for place: Dictionary in Game.catalog().worlds:
		if levels[at] in place.levels:
			Game.place = place.id
	Game.play(tree, levels[at])


static func next(tree: SceneTree) -> void:
	at = splits.size()
	_play(tree)


static func stop() -> void:
	levels = []


## Called at each goal. Returns true when that ended a run that is the new best.
static func finish_level() -> bool:
	splits.append(ticks)
	if not is_over():
		return false
	if not rival.is_empty() and rival.ticks <= ticks:
		return false
	_load()[_key(world)] = {"stamp": _stamp(levels), "ticks": ticks, "splits": splits.duplicate()}
	_save()
	return true


## How far ahead (below zero) or behind the best run he was at the last finished level.
static func gap() -> int:
	return 0 if rival.is_empty() or splits.is_empty() else splits[-1] - int(rival.splits[splits.size() - 1])


## {"ticks", "splits"}, or empty when there is none for the levels as they are now.
static func best(id: String) -> Dictionary:
	var found: Variant = _load().get(_key(id))
	var wanted := levels_of(id)
	if not found is Dictionary or found.get("stamp") != _stamp(wanted) or not found.get("splits") is Array or found.splits.size() != wanted.size():
		return {}
	return found


static func _key(id: String) -> String:
	return "game" if id == "" else id


## Changes whenever one of its levels does.
static func stamp_of(id: String) -> String:
	return _stamp(levels_of(id))


static func _stamp(some: Array) -> String:
	return "".join(some.map(Records.stamp_of)).md5_text().left(12)


## Next to the best runs, so tests that move those never touch the player's own file.
static func path() -> String:
	return Records.folder + "_speedruns.json"


static func _load() -> Dictionary:
	if _from != path():
		_from = path()
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path())) if FileAccess.file_exists(path()) else null
		_saved = data if data is Dictionary else {}
	return _saved


static func _save() -> void:
	var file := FileAccess.open(path(), FileAccess.WRITE)
	if file == null:
		push_warning("Could not save the speedrun")
		return
	file.store_string(JSON.stringify(_saved))
	CloudSave.touch()


## Puts in a run from another device, or takes one away with nothing in it.
static func replace(id: String, data: Dictionary) -> void:
	_load()
	if data.is_empty():
		_saved.erase(id)
	else:
		_saved[id] = data
	_save()


static func erase() -> void:
	_from = ""
	_saved = {}
	if FileAccess.file_exists(path()):
		DirAccess.remove_absolute(path())
