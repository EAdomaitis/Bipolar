class_name Dials
extends RefCounted
## The settings a player has changed in the arena's challenges. They last until the game closes, so a restart or a race
## keeps them. Everything a level gives no dial for stays at the official speed.

static var _set := {}


## The usual value of a setting, on every other level.
static func normal(key: String) -> float:
	var official := MovementTuning.new()
	official.apply_dict(Records.official_tuning())
	return official.get(key)


static func value(level_id: String, dial: Dictionary) -> float:
	return clampf(_set.get(level_id, {}).get(dial.key, normal(dial.key)), dial.from, dial.to)


static func change(level_id: String, dial: Dictionary, to: float) -> void:
	_set.get_or_add(level_id, {})[dial.key] = clampf(to, dial.from, dial.to)


static func forget(level_id: String) -> void:
	_set.erase(level_id)


static func apply(level_id: String, dials: Array[Dictionary], tuning: MovementTuning) -> void:
	for dial in dials:
		tuning.set(dial.key, value(level_id, dial))
