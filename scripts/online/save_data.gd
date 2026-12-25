class_name SaveData
extends RefCounted
## Everything a player has done, as one list of parts, and how two devices' lists become one.
## Parts: "me" (name and key), "done", "awards", "run:<level>", "speed:<world>" and "level:<id>" for levels they built.
## Merging looks at three things: what is here, what is there, and what both had last time. So a part that was changed
## or deleted on one device changes on the other, and only parts changed on both need a rule. No progress is ever lost.

const CODE := "BIPOLARSAVE1:"
const MAX_BYTES := 16 * 1024 * 1024

## Packed runs, so each is only squeezed once.
static var _packed := {}


# Reading and writing what is on this device.

static func collect() -> Dictionary:
	var parts := {}
	if Online.has_name():
		parts.me = {"key": Online.key_text(), "name": Online.name_or_blank()}
	var done := Progress._load()
	if not done.finished.is_empty() or not done.seen.is_empty():
		parts.done = {"finished": _sorted(done.finished), "seen": _sorted(done.seen)}
	var awards := Achievements._load()
	if awards.values().any(func(part: Dictionary) -> bool: return not part.is_empty()):
		parts.awards = _plain(awards)
	for id: String in Speedrun._load():
		parts["speed:" + id] = _plain(Speedrun._load()[id])
	for id: String in _files(MyLevels.folder):
		var level := MyLevels.read(id)
		if not level.is_empty():
			parts["level:" + id] = _plain(level)
	for id: String in _files(Records.folder):
		var run := Records.saved_run(id)
		if run != null:
			parts["run:" + id] = {"stamp": run.stamp, "ticks": float(run.ticks)}
	return parts


static func _files(folder: String) -> Array:
	return Array(DirAccess.get_files_at(folder)).filter(func(f: String) -> bool: return f.ends_with(".json")).map(func(f: String) -> String: return f.get_basename()) if DirAccess.dir_exists_absolute(folder) else []


static func _sorted(set_of: Dictionary) -> Array:
	var keys := set_of.keys()
	keys.sort()
	return keys


## The same as after a trip through a file, so it can be compared.
static func _plain(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value))


static func _write(key: String, value: Variant) -> void:
	var kind := key.get_slice(":", 0)
	var id := key.get_slice(":", 1)
	match kind:
		"me":
			Online.adopt(value.key if value != null else "", value.name if value != null else "")
		"done":
			Progress.replace(value if value != null else {})
		"awards":
			Achievements.replace(value if value != null else {})
		"speed":
			Speedrun.replace(id, value if value != null else {})
		"level":
			if value != null:
				MyLevels.write(id, value)
			else:
				MyLevels.remove(id)
		"run":
			Records.put_run(id, GhostRun.unpack(value.run) if value != null else null)


# One line of text, for the database.

static func pack(parts: Dictionary) -> String:
	var whole := {}
	for key: String in parts:
		whole[key] = parts[key]
		if key.begins_with("run:"):
			whole[key] = {"stamp": parts[key].stamp, "ticks": parts[key].ticks, "run": _run_text(key.trim_prefix("run:"), parts[key])}
	return CODE + Marshalls.raw_to_base64(JSON.stringify(whole).to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE))


static func _run_text(id: String, part: Dictionary) -> String:
	if part.has("run"):
		return part.run
	var print_of := "%s/%s/%s" % [Records.folder, id, fingerprint("run:", part)]
	if not _packed.has(print_of):
		_packed[print_of] = Records.saved_run(id).pack()
	return _packed[print_of]


## Only what a save can hold. Anything else in it is left out.
static func unpack(text: String) -> Dictionary:
	var body := text.trim_prefix(CODE)
	if not text.begins_with(CODE) or body.length() % 4 != 0 or RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$").search(body) == null:
		return {}
	var reader := JSON.new()
	if reader.parse(Marshalls.base64_to_raw(body).decompress_dynamic(MAX_BYTES, FileAccess.COMPRESSION_DEFLATE).get_string_from_utf8()) != OK or not reader.data is Dictionary:
		return {}
	var parts := {}
	for key: Variant in reader.data:
		var value: Variant = _clean(str(key), reader.data[key])
		if value != null:
			parts[str(key)] = value
	return parts


static func _clean(key: String, value: Variant) -> Variant:
	if not value is Dictionary or RegEx.create_from_string("^(me|done|awards|(run|speed|level):[a-z0-9_]{1,40})$").search(key) == null:
		return null
	match key.get_slice(":", 0):
		"me":
			var name := Online.clean_name(str(value.get("name", "")))
			return {"key": value.key, "name": name} if Online.is_key(str(value.get("key", ""))) and name != "" else null
		"done":
			return {"finished": _words(value.get("finished")), "seen": _words(value.get("seen"))}
		"awards":
			var out := {"counts": {}, "levels": {}, "won": {}}
			if value.get("counts") is Dictionary:
				for what: String in value.counts:
					if value.counts[what] is float and is_finite(value.counts[what]):
						out.counts[what] = value.counts[what]
			if value.get("levels") is Dictionary:
				for how: String in value.levels:
					if value.levels[how] is Dictionary:
						out.levels[how] = _trues(value.levels[how].keys())
			if value.get("won") is Dictionary:
				out.won = _trues(value.won.keys())
			return _plain(out)
		"speed":
			if not value.get("ticks") is float or value.ticks < 1.0 or not value.get("splits") is Array or not value.splits.all(func(s: Variant) -> bool: return s is float):
				return null
			return {"stamp": str(value.get("stamp", "")), "ticks": value.ticks, "splits": value.splits}
		"level":
			var level := MyLevels.clean(value)
			return null if level.is_empty() or not key.begins_with("level:my_") else _plain(level)
		"run":
			if not value.get("ticks") is float or not value.get("run") is String:
				return null
			return {"stamp": str(value.get("stamp", "")), "ticks": value.ticks, "run": value.run}
	return null


static func _words(from: Variant) -> Array:
	return _sorted(_trues(from)) if from is Array else []


static func _trues(from: Array) -> Dictionary:
	var out := {}
	for word: Variant in from:
		out[str(word).left(60)] = true
	return out


# Merging.

## Short text that changes whenever the part does.
static func fingerprint(key: String, value: Variant) -> String:
	if key.begins_with("run:"):
		return "%s:%d" % [value.stamp, int(value.ticks)]
	return JSON.stringify(value).md5_text().left(16)


static func fingerprints(parts: Dictionary) -> Dictionary:
	var out := {}
	for key: String in parts:
		out[key] = fingerprint(key, parts[key])
	return out


## Brings what another device saved into this one. `last` holds the fingerprints both had last time.
## Returns the parts that changed here.
static func take_in(theirs: Dictionary, last: Dictionary) -> Array[String]:
	var changed: Array[String] = []
	var ours := collect()
	var keys := ours.merged(theirs).keys()
	# Levels first, because whether a run still counts depends on its level.
	keys.sort_custom(func(a: String, b: String) -> bool: return int(a.begins_with("level:")) > int(b.begins_with("level:")) if a.begins_with("level:") != b.begins_with("level:") else a < b)
	for key: String in keys:
		var mine: Variant = ours.get(key)
		var other: Variant = theirs.get(key)
		var mine_print := fingerprint(key, mine) if mine != null else ""
		var other_print := fingerprint(key, other) if other != null else ""
		if mine_print == other_print:
			continue
		var wanted: Variant = other
		if key in ["done", "awards"]:
			wanted = _both(key, mine, other)
		elif other_print == last.get(key, ""):
			continue # Only changed here.
		elif mine_print != last.get(key, ""):
			# Changed on both.
			if mine == null or other == null:
				wanted = other if mine == null else mine
			else:
				wanted = _choose(key, mine, other)
		if wanted == null or mine == null or fingerprint(key, wanted) != mine_print:
			_write(key, wanted)
			changed.append(key)
	return changed


static func _choose(key: String, mine: Dictionary, other: Dictionary) -> Dictionary:
	if key.begins_with("run:") or key.begins_with("speed:"):
		if mine.stamp == other.stamp:
			return other if other.ticks < mine.ticks else mine
		return mine if mine.stamp == _stamp_now(key) else other
	if key.begins_with("level:"):
		_keep_copy(key.trim_prefix("level:"), mine)
	return other


## The level was changed on two devices, so the one here stays too, under a name of its own.
static func _keep_copy(id: String, level: Dictionary) -> void:
	var copy := level.duplicate(true)
	copy.name = str(copy.name).left(MyLevels.LONGEST_NAME - 7) + " (COPY)"
	copy.erase("code")
	copy.erase("code_stamp")
	var copy_id := "my_" + JSON.stringify(level).md5_text().left(8)
	var run := Records.saved_run(id)
	MyLevels.write(copy_id, copy)
	if run != null:
		Records.put_run(copy_id, run)


static func _stamp_now(key: String) -> String:
	var id := key.get_slice(":", 1)
	if key.begins_with("speed:"):
		return Speedrun.stamp_of("" if id == "game" else id)
	for world: Dictionary in Game.catalog().worlds:
		for info: Dictionary in world.levels:
			if info.id == id:
				return Records.stamp_of(info)
	var own := MyLevels.info_of(id)
	return Records.stamp_of(own) if not own.is_empty() else ""


## Finished levels and awards only ever add up.
static func _both(key: String, mine: Variant, other: Variant) -> Variant:
	if mine == null or other == null:
		return other if mine == null else mine
	if key == "done":
		return {"finished": _words(mine.finished + other.finished), "seen": _words(mine.seen + other.seen)}
	var out: Dictionary = mine.duplicate(true)
	for what: String in other.counts:
		out.counts[what] = maxf(out.counts.get(what, 0.0), other.counts[what])
	for how: String in other.levels:
		out.levels[how] = out.levels.get(how, {}).merged(other.levels[how])
	out.won = out.won.merged(other.won)
	return _plain(out)


## Brings in what was played here without an account. Never takes anything away, and the account's own name stays.
static func bring_in(guest: Dictionary, last: Dictionary) -> void:
	var here := collect()
	var fresh := {}
	for key: String in guest:
		if fingerprint(key, guest[key]) != last.get(key, "") and not (key == "me" and here.has("me")):
			fresh[key] = guest[key]
	# Everything the guest did not touch stays as it is.
	var same := fingerprints(here)
	for key: String in fresh:
		same.erase(key)
	take_in(here.merged(fresh, true), same)
