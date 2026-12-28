class_name GhostRun
extends RefCounted
## One recorded run: where Kelvin was, how he looked and what he did. Plain numbers, so a shared
## run can be watched and raced but can never change the game.

## Steps between two recorded places. Those in between are filled in.
const EVERY := 2
const TICKS := 60.0
const MAX_SAMPLES := 18000
const MAX_EVENTS := 20000
const POSES: Array[StringName] = [&"idle", &"run", &"rise", &"fall", &"dash", &"wall", &"coil", &"launch"]
const EVENTS := ["jump", "dash", "rebound", "shot", "charge", "wall", "thorn", "kill", "target"]

## Identifies the level file and speed rules. A run made with others does not count.
var stamp := ""
var ticks := 0
var places := PackedVector2Array()
var looks := PackedInt32Array()
## Each: [tick, kind, number]. The number is a list index, or an angle in degrees for a rebound.
var events: Array[Array] = []


static func pack_look(pose: StringName, state: StringName, facing: int, is_held: bool, is_out: bool) -> int:
	return maxi(POSES.find(pose), 0) | KelvinState.ALL.find(state) << 3 | int(facing > 0) << 5 | int(is_held) << 6 | int(is_out) << 7


static func pose_of(look: int) -> StringName:
	return POSES[look & 7]


static func state_of(look: int) -> StringName:
	return KelvinState.ALL[mini(look >> 3 & 3, 2)]


static func facing_of(look: int) -> int:
	return 1 if look >> 5 & 1 else -1


static func is_held(look: int) -> bool:
	return look >> 6 & 1 == 1


static func is_out(look: int) -> bool:
	return look >> 7 & 1 == 1


func add(at: Vector2, look: int) -> void:
	if places.size() < MAX_SAMPLES:
		places.append(at)
		looks.append(look)


func add_event(tick: int, kind: String, number := 0) -> void:
	if events.size() < MAX_EVENTS:
		events.append([tick, kind, number])


func place_at(tick: float) -> Vector2:
	if places.is_empty():
		return Vector2.ZERO
	var spot := clampf(tick / EVERY, 0.0, places.size() - 1.0)
	var low := int(spot)
	var high := mini(low + 1, places.size() - 1)
	if places[low].distance_to(places[high]) > 60.0:
		return places[low] # Sent back to a checkpoint.
	return places[low].lerp(places[high], spot - low)


func look_at(tick: float) -> int:
	return 0 if looks.is_empty() else looks[clampi(int(tick / EVERY), 0, looks.size() - 1)]


func to_dict() -> Dictionary:
	var path := []
	for at in places:
		path.append(roundi(at.x * 10.0))
		path.append(roundi(at.y * 10.0))
	return {"stamp": stamp, "ticks": ticks, "path": path, "looks": Array(looks), "events": events}


## The whole run as one line of text. Steps between places are small numbers, which squeeze far better.
func pack() -> String:
	var data := to_dict()
	data.path = steps(data.path)
	return Marshalls.raw_to_base64(JSON.stringify(data).to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE))


## The same without squeezing it, for the leaderboards: their database reads it, to check that it is real.
func plain() -> String:
	var data := to_dict()
	data.path = steps(data.path)
	return Marshalls.raw_to_base64(JSON.stringify(data).to_utf8_buffer())


## Reads both kinds. Returns null for anything that is not a sound run.
static func unpack(text: String) -> GhostRun:
	if text.length() % 4 != 0 or RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$").search(text) == null:
		return null
	var bytes := Marshalls.base64_to_raw(text)
	if bytes[0] != 123: # Not "{", so it is squeezed.
		bytes = bytes.decompress_dynamic(2 * 1024 * 1024, FileAccess.COMPRESSION_DEFLATE)
	var reader := JSON.new()
	if reader.parse(bytes.get_string_from_utf8()) != OK or not reader.data is Dictionary or not reader.data.get("path") is Array:
		return null
	reader.data.path = sums(reader.data.path)
	return from_dict(reader.data)


static func steps(path: Array) -> Array:
	var out := []
	for i in path.size():
		out.append(path[i] - (path[i - 2] if i >= 2 else 0))
	return out


static func sums(from: Array) -> Array:
	var out := []
	for i in from.size():
		if not (from[i] is float or from[i] is int):
			return []
		out.append(from[i] + (out[i - 2] if i >= 2 else 0))
	return out


## Returns null for anything that is not a sound run.
static func from_dict(data: Variant) -> GhostRun:
	if not data is Dictionary or not data.get("path") is Array or not data.get("looks") is Array or not data.get("events") is Array:
		return null
	var ticks_value: Variant = data.get("ticks")
	if not _is_number(ticks_value) or ticks_value < 1:
		return null
	var path: Array = data.path
	if path.is_empty() or path.size() != data.looks.size() * 2 or data.looks.size() > MAX_SAMPLES:
		return null
	var run := GhostRun.new()
	run.stamp = str(data.get("stamp", ""))
	run.ticks = int(ticks_value)
	for i in data.looks.size():
		if not _is_number(path[i * 2]) or not _is_number(path[i * 2 + 1]) or not _is_number(data.looks[i]):
			return null
		run.add(Vector2(path[i * 2], path[i * 2 + 1]) / 10.0, int(data.looks[i]) & 255)
	for event: Variant in data.events.slice(0, MAX_EVENTS):
		if event is Array and event.size() == 3 and _is_number(event[0]) and event[1] is String and event[1] in EVENTS and _is_number(event[2]):
			run.events.append([int(event[0]), event[1], int(event[2])])
	return run


static func _is_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value) and absf(value) < 10000000.0


## 754 becomes "12.56", and 4000 becomes "1:06.66".
static func time_text(count: int) -> String:
	var hundredths := int(count * 100 / TICKS)
	var minutes := hundredths / 6000
	return ("%d:%02d.%02d" % [minutes, hundredths / 100 % 60, hundredths % 100]) if minutes > 0 else "%d.%02d" % [hundredths / 100, hundredths % 100]
