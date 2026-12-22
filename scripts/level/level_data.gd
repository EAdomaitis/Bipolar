class_name LevelData
extends RefCounted
## A level as plain data: rectangles, platforms, text signs and a start point.
## It reads JSON only, so a shared level file can never contain or run code.

const MAX_ITEMS := 5000
const MAX_COORDINATE := 100000.0

var display_name := ""
var spawn := Vector2.ZERO
var bounds := Rect2()
var solids: Array[Rect2] = []
var platforms: Array[Rect2] = []
var signs: Array[Dictionary] = []
## Decoration only: {"at": base position, "size": height}.
var crystals: Array[Dictionary] = []


## Returns null and reports an error when the file is missing or malformed.
static func load_file(path: String) -> LevelData:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("Level is not valid JSON: " + path)
		return null
	return from_dict(parsed)


static func from_dict(data: Dictionary) -> LevelData:
	var level := LevelData.new()
	level.display_name = str(data.get("name", "Untitled"))
	var spawn_values := _numbers(data.get("spawn"), 2)
	var bounds_values := _numbers(data.get("bounds"), 4)
	if spawn_values.is_empty() or bounds_values.is_empty():
		push_error("Level needs a valid spawn and bounds")
		return null
	level.spawn = Vector2(spawn_values[0], spawn_values[1])
	level.bounds = Rect2(bounds_values[0], bounds_values[1],
			bounds_values[2] - bounds_values[0], bounds_values[3] - bounds_values[1])
	if level.bounds.size.x <= 0.0 or level.bounds.size.y <= 0.0:
		push_error("Level bounds must have a positive size")
		return null
	for item: Variant in _items(data, "solids"):
		var n := _numbers(item, 4)
		if not n.is_empty() and n[2] > 0.0 and n[3] > 0.0:
			level.solids.append(Rect2(n[0], n[1], n[2], n[3]))
	for item: Variant in _items(data, "platforms"):
		var n := _numbers(item, 3)
		if not n.is_empty() and n[2] > 0.0:
			level.platforms.append(Rect2(n[0], n[1], n[2], 8.0))
	for item: Variant in _items(data, "crystals"):
		var n := _numbers(item, 3)
		if not n.is_empty() and n[2] > 0.0:
			level.crystals.append({"at": Vector2(n[0], n[1]), "size": minf(n[2], 200.0)})
	for item: Variant in _items(data, "signs"):
		if item is Array and item.size() == 3:
			var n := _numbers(item.slice(0, 2), 2)
			if not n.is_empty():
				level.signs.append({"at": Vector2(n[0], n[1]), "text": str(item[2]).left(120)})
	return level


static func _items(data: Dictionary, key: String) -> Array:
	var items: Variant = data.get(key, [])
	return items.slice(0, MAX_ITEMS) if items is Array else []


static func _numbers(value: Variant, count: int) -> PackedFloat64Array:
	var result := PackedFloat64Array()
	if not value is Array or value.size() != count:
		return result
	for n: Variant in value:
		if not (n is float or n is int) or not is_finite(n) or absf(n) > MAX_COORDINATE:
			return PackedFloat64Array()
		result.append(n)
	return result
