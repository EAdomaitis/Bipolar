class_name MyLevels
extends RefCounted
## Levels players built or were given. Each is one file in the player's own folder, and a shared level is the same
## file squeezed into a line of text. Everything that comes in is checked and copied field by field, so it can only
## ever hold what a level can hold.
## Besides the level itself a file has "author", "code" once it is shared online, "is_shared" when someone else made it, and "maker_run": the
## maker's own run, for others to race.

const CODE := "BIPOLAR1:"
const MAX_BYTES := 4 * 1024 * 1024
## Left out when checking whether a level changed, because they do not change how it plays.
const LABELS := ["name", "author", "maker_run", "is_shared", "code", "code_stamp"]
const LONGEST_NAME := 24

## Tests point this somewhere else.
static var folder := "user://my_levels"


static func path_of(id: String) -> String:
	return "%s/%s.json" % [folder, id]


## What the rest of the game needs to know to play one, like an entry in worlds.json.
static func info_of(id: String) -> Dictionary:
	var data := read(id)
	if data.is_empty():
		return {}
	return {"id": id, "name": data.name, "path": path_of(id), "author": data.get("author", ""), "is_shared": data.get("is_shared", false), "has_run": data.has("maker_run"),
			"code": data.get("code", ""), "code_stamp": data.get("code_stamp", "")}


## Newest first.
static func all() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(folder):
		return found
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".json"):
			var info := info_of(file.get_basename())
			if not info.is_empty():
				info.changed = FileAccess.get_modified_time(info.path)
				found.append(info)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.changed > b.changed if a.changed != b.changed else a.id < b.id)
	return found


static func read(id: String) -> Dictionary:
	return clean(JSON.parse_string(FileAccess.get_file_as_string(path_of(id)))) if FileAccess.file_exists(path_of(id)) else {}


## Returns whether it worked.
static func write(id: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(path_of(id), FileAccess.WRITE)
	if file == null:
		push_warning("Could not save the level")
		return false
	file.store_string(JSON.stringify(clean(data)))
	file.close()
	Records.level_changed(path_of(id))
	CloudSave.touch()
	return true


## Saves a new level and returns its id.
static func add(data: Dictionary) -> String:
	var id := "my_%08x" % (randi() ^ int(Time.get_unix_time_from_system() * 1000.0) & 0xffffffff)
	return id if write(id, data) else ""


static func remove(id: String) -> void:
	for path: String in [path_of(id), "%s/%s.json" % [Records.folder, id]]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Records.level_changed(path_of(id))
	CloudSave.touch()


# Checking.

## Copies only what a level can hold. Returns an empty dictionary if it is not a level.
static func clean(from: Variant) -> Dictionary:
	if not from is Dictionary:
		return {}
	var out := {"name": clean_name(str(from.get("name", "")))}
	if out.name == "":
		out.name = "UNTITLED"
	var author := clean_name(str(from.get("author", "")))
	if author != "":
		out.author = author
	if from.get("is_shared") == true:
		out.is_shared = true
	# The short code it was shared under, and the version of the level that code stands for.
	if from.get("code") is String and Online.code_in(from.code) == from.code and from.get("code_stamp") is String:
		out.code = from.code
		out.code_stamp = from.code_stamp.left(12)
	out.theme = str(from.get("theme", "")) if from.get("theme") in LevelData.THEMES else ""
	for key: String in ["spawn", "goal"]:
		var at: Variant = _clean_value(from.get(key))
		if not at is Array or at.size() != 2:
			return {}
		out[key] = at
	for key: String in LevelDraft.LISTS:
		if not from.get(key) is Array:
			continue
		var items := []
		for item: Variant in from[key].slice(0, LevelData.MAX_ITEMS):
			var kept: Variant = _clean_item(key, item)
			if kept != null:
				items.append(kept)
		if not items.is_empty():
			out[key] = items
	var draft := LevelDraft.new(out)
	draft.to_level()
	if from.get("maker_run") is Dictionary:
		var run := GhostRun.from_dict(from.maker_run)
		if run != null:
			out.maker_run = run.to_dict()
	return out


static func clean_name(text: String) -> String:
	var out := ""
	for letter in text.to_upper():
		if PixelLetters.GLYPHS.has(letter):
			out += letter
	return out.strip_edges().left(LONGEST_NAME)


static func _clean_item(key: String, item: Variant) -> Variant:
	if key == "signs":
		if not item is Array or item.size() != 3 or not item[2] is String:
			return null
		var at: Variant = _clean_value([item[0], item[1]])
		return null if at == null else [at[0], at[1], item[2].left(120)]
	if item is Array:
		var numbers: Variant = _clean_value(item)
		var entry := LevelParts.part_of(key, []) if numbers != null else {}
		return numbers if not entry.is_empty() and numbers.size() == entry.item.size() else null
	if not item is Dictionary:
		return null
	var out := {}
	for name: Variant in item.keys().slice(0, 24):
		var value: Variant = _clean_value(item[name])
		if value != null:
			out[str(name).left(24)] = value
	var entry := LevelParts.part_of(key, out)
	if entry.is_empty():
		return null
	# Every place a part has must be there, with the right count of numbers.
	for name: String in entry.item:
		var usual: Variant = entry.item[name]
		if usual is Array:
			var have: Variant = out.get(name)
			if not have is Array or (name not in ["path", "box"] and have.size() != usual.size()) or (name == "box" and have.size() not in [3, 4]) \
					or (name == "path" and (have.size() < 4 or have.size() % 2 == 1)):
				return null
			if name == "box" and entry.form == "box" and have.size() != 4:
				return null
		elif out.has(name) and is_same(typeof(out[name]), TYPE_STRING) != (usual is String):
			out.erase(name)
		if not out.has(name) and name in ["way", "a_way", "b_way", "lean"]:
			out[name] = usual
	return out


## Numbers, true or false, short text, and lists of numbers. Anything else becomes null.
static func _clean_value(value: Variant) -> Variant:
	if value is bool:
		return value
	if value is float or value is int:
		return snappedf(value, 0.01) if is_finite(value) and absf(value) <= LevelData.MAX_COORDINATE else null
	if value is String:
		return value.left(24)
	if value is Array and not value.is_empty() and value.size() <= 200:
		var out := []
		for one: Variant in value:
			if not (one is float or one is int) or not is_finite(one) or absf(one) > LevelData.MAX_COORDINATE:
				return null
			out.append(snappedf(one, 0.01))
		return out
	return null


## The part of a level that changes how it plays, as text. The same on every computer.
static func stamp_text(path: String) -> String:
	var data := clean(JSON.parse_string(FileAccess.get_file_as_string(path)))
	for key: String in LABELS:
		data.erase(key)
	return JSON.stringify(data)


# Sharing.

## The maker's own best run on the level as it is now, or null. A level is only shared once this exists.
static func proof(info: Dictionary) -> GhostRun:
	return Records.run_of("maker" if info.get("is_shared", false) else "best", info)


## One line of text that holds the whole level and its maker's run. "" if the maker has not beaten it yet.
static func to_code(id: String) -> String:
	var info := info_of(id)
	var run := proof(info) if not info.is_empty() else null
	if run == null:
		return ""
	var data := read(id)
	data.erase("is_shared")
	data.erase("bounds")
	data.erase("code")
	data.erase("code_stamp")
	# Steps between places are small numbers, which squeeze far better.
	var packed := run.to_dict()
	packed.path = GhostRun.steps(packed.path)
	data.maker_run = packed
	var bytes := JSON.stringify(data).to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE)
	return CODE + Marshalls.raw_to_base64(bytes)


## Reads a level code, or a level written out as plain JSON. Returns an empty dictionary if it is neither.
static func from_code(text: String) -> Dictionary:
	text = text.strip_edges()
	if text.length() > MAX_BYTES:
		return {}
	var parsed: Variant = null
	# An AI often puts words or a code fence around the level it wrote.
	if not text.begins_with(CODE) and text.contains("{") and text.contains("}"):
		text = text.substr(text.find("{"), text.rfind("}") - text.find("{") + 1)
	if text.begins_with("{"):
		parsed = _parse(text)
	elif text.begins_with(CODE):
		var body := text.trim_prefix(CODE).replace("\n", "").replace("\r", "").replace(" ", "")
		if RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$").search(body) == null or body.length() % 4 != 0:
			return {}
		var bytes := Marshalls.base64_to_raw(body).decompress_dynamic(MAX_BYTES, FileAccess.COMPRESSION_DEFLATE)
		parsed = _parse(bytes.get_string_from_utf8())
		if parsed is Dictionary and parsed.get("maker_run") is Dictionary and parsed.maker_run.get("path") is Array:
			parsed.maker_run.path = GhostRun.sums(parsed.maker_run.path)
	if not parsed is Dictionary:
		return {}
	var data := clean(parsed)
	data.erase("code")
	data.erase("code_stamp")
	# One without a run was only just written, by hand or by an AI. It belongs to whoever adds it, who has to beat it first.
	if data.has("maker_run"):
		data.is_shared = true
	else:
		data.erase("is_shared")
		data.erase("author")
	return data


## Without an error in the log when it is not JSON.
static func _parse(text: String) -> Variant:
	var reader := JSON.new()
	return reader.data if reader.parse(text) == OK else null
