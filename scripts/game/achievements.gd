class_name Achievements
extends RefCounted
## What the player has done, and the awards for it. The list is data/achievements.json. Each entry has
## a "goal" and one way to count: "count" (something done, all added up), "levels" (different levels
## finished that way), "beat" ("creator" or "claude" times beaten), "world" (one beaten) or "bosses".
## A goal of "all" means every timed level.

const LIST := "res://data/achievements.json"

## Won but not shown yet.
static var fresh: Array[Dictionary] = []
static var _list: Array = []
static var _data := {}
static var _from := ""


static func all() -> Array:
	if _list.is_empty():
		_list = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	return _list


## Next to the best runs, so tests that move those never touch the player's own file.
static func path() -> String:
	return Records.folder + "_achievements.json"


static func _load() -> Dictionary:
	if _from == path():
		return _data
	_from = path()
	_data = {"counts": {}, "levels": {}, "won": {}}
	fresh.clear()
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(path())) if FileAccess.file_exists(path()) else null
	if saved is Dictionary:
		for part: String in _data:
			if saved.get(part) is Dictionary:
				_data[part] = saved[part]
	return _data


static func save() -> void:
	# Read what is there first. Opening the file to write empties it.
	var text := JSON.stringify(_load())
	var file := FileAccess.open(path(), FileAccess.WRITE)
	if file == null:
		push_warning("Could not save achievements")
		return
	file.store_string(text)
	CloudSave.touch()


## What another device and this one have together. Awards that came from there are not shown again.
static func replace(data: Dictionary) -> void:
	_load()
	for part: String in _data:
		_data[part] = data.get(part, {}).duplicate(true)
	save()


static func add(what: String, much := 1) -> void:
	var counts: Dictionary = _load().counts
	counts[what] = int(counts.get(what, 0)) + much
	check("count", what)


static func add_level(how: String, id: String) -> void:
	var levels: Dictionary = _load().levels
	if not levels.get(how) is Dictionary:
		levels[how] = {}
	levels[how][id] = true
	check("levels", how)


static func has_won(id: String) -> bool:
	return _load().won.has(id)


static func goal_of(award: Dictionary) -> int:
	return TimesPage.all_levels().size() if award.get("goal") is String else int(award.get("goal", 1))


static func progress_of(award: Dictionary) -> int:
	if award.has("count"):
		return int(_load().counts.get(award.count, 0))
	if award.has("levels"):
		return _load().levels.get(award.levels, {}).size()
	if award.has("world"):
		return int(Progress.is_beaten(Game.world(award.world)))
	if award.has("bosses"):
		return TimesPage.all_levels().filter(func(l: Dictionary) -> bool: return l.get("focus") == "boss" and Progress.has_finished(l)).size()
	if award.has("beat"):
		return TimesPage.all_levels().filter(func(l: Dictionary) -> bool: return has_beaten(award.beat, l)).size()
	return 0


static func has_beaten(whose: String, info: Dictionary) -> bool:
	var mine := Records.run_of("best", info)
	var theirs := Records.run_of(Records.fastest_creator(info) if whose == "creator" else whose, info)
	return mine != null and theirs != null and mine.ticks < theirs.ticks


## Looks for newly won awards: all of them, or only those that count one way.
static func check(way := "", what := "") -> void:
	var is_new := false
	for award: Dictionary in all():
		if has_won(award.id) or (way != "" and award.get(way) != what) or progress_of(award) < goal_of(award):
			continue
		_load().won[award.id] = true
		fresh.append(award)
		is_new = true
	if is_new:
		save()
