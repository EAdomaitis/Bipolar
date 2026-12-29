class_name Progress
extends RefCounted
## Which levels the player has ever finished, and what that opens. Unlike best times, this
## survives a level being changed, and erasing times does not touch it.
## A world is beaten when every one of its levels is finished. "after" in worlds.json lists the
## worlds that must be beaten before it opens, or "after_any" of them when only some are needed.

static var _data := {}
static var _from := ""


## Next to the best runs, so tests that move those never touch the player's own file.
static func path() -> String:
	return Records.folder + "_progress.json"


static func _load() -> Dictionary:
	if _from == path():
		return _data
	_from = path()
	_data = {"finished": {}, "seen": {}}
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(path())) if FileAccess.file_exists(path()) else null
	if saved is Dictionary:
		for part: String in _data:
			if saved.get(part) is Array:
				for id: Variant in saved[part]:
					_data[part][str(id)] = true
	# Levels finished before this file existed left a best run behind.
	if DirAccess.dir_exists_absolute(Records.folder):
		for file in DirAccess.get_files_at(Records.folder):
			if file.ends_with(".json") and not file.begins_with("my_"):
				_data.finished[file.get_basename()] = true
	return _data


static func _mark(part: String, id: String) -> void:
	if _load()[part].has(id):
		return
	_data[part][id] = true
	_save()


static func _save() -> void:
	var file := FileAccess.open(path(), FileAccess.WRITE)
	if file == null:
		push_warning("Could not save progress")
		return
	file.store_string(JSON.stringify({"finished": _data.finished.keys(), "seen": _data.seen.keys()}))
	CloudSave.touch()


## What another device and this one have together.
static func replace(data: Dictionary) -> void:
	_load()
	for part: String in _data:
		_data[part] = {}
		for id: String in data.get(part, []):
			_data[part][id] = true
	_save()


static func finish(info: Dictionary) -> void:
	if info.has("id") and not Game.is_custom(info):
		_mark("finished", info.id)


## Nothing finished yet.
static func is_new() -> bool:
	return _load().finished.is_empty()


static func has_finished(info: Dictionary) -> bool:
	return _load().finished.has(info.get("id", ""))


static func is_beaten(world: Dictionary) -> bool:
	var levels: Array = world.get("levels", [])
	return not levels.is_empty() and levels.all(func(info: Dictionary) -> bool: return Game.is_built(info) and (has_finished(info) or info.get("is_lab", false)))


static func is_unlocked(world: Dictionary) -> bool:
	return Options.switches.open_all or missing(world).is_empty()


## The worlds still to be beaten before this one opens.
static func missing(world: Dictionary) -> Array:
	var after: Array = world.get("after", []).map(Game.world)
	var left := after.filter(func(w: Dictionary) -> bool: return not is_beaten(w))
	return [] if after.size() - left.size() >= int(world.get("after_any", after.size())) else left


## The whole game is won once its last world is.
static func is_game_beaten() -> bool:
	return Options.switches.open_all or is_beaten(Game.world("fortress"))


## The map shows each world's opening once.
static func has_seen(id: String) -> bool:
	return _load().seen.has(id)


static func see(id: String) -> void:
	_mark("seen", id)


static func unsee(id: String) -> void:
	if _load().seen.erase(id):
		_save()


static func forget_seen() -> void:
	_load().seen.clear()
	_save()
