class_name LevelData
extends RefCounted
## A level as plain data: rectangles, platforms, text signs and a start point.
## It reads JSON only, so a shared level file can never contain or run code.

const MAX_ITEMS := 5000
const MAX_COORDINATE := 100000.0
## What the camera shows at once.
const SCREEN := Vector2(640, 360)

## Enemies a level can use.
const ENEMIES := ["drone", "warden", "hopper", "lancer", "snail", "puppet", "bat", "crab", "turret", "twin", "gatekeeper", "minotaur",
		"lockjaw", "rootmother", "bellows", "wyrm", "mirror_knight", "astronomer", "imbalance", "half"]

## Rooms that pull his temperature.
const CLIMATES := ["hot", "cold"]

## Thorns are split into squares of this size, so fire can spread through them.
const THORN := 16.0
const MAX_THORNS := 1500

## Looks a level can ask for. "" is the plain night look.
const THEMES := ["", "luminous_wilds", "ember_sanctum", "frost_citadel", "astral_ruins", "the_equinox"]

var display_name := ""
var theme := ""
var spawn := Vector2.ZERO
var bounds := Rect2()
var solids: Array[Rect2] = []
var platforms: Array[Rect2] = []
## Signs whose advice went out of date. Changing them in the level files would clear every time set there.
const REWORDED := {
	"MOVE  {move_left} / {move_right}": "MOVE  {move_left} / {move_right}\nJUMP  {jump}",
	"THE STORM MAKES YOU COLD\nDASH TO WARM UP": "THE STORM MAKES YOU COLD\nSPRINT TO WARM UP",
	"THIS ROOM HEATS YOU UP\nDASH IN FIRE STATE TO COOL OFF": "THIS ROOM HEATS YOU UP\nSPRINT TO COOL OFF",
}
## Levels that look different from what their file says. The Equinox borrowed the other worlds' scenery until it had
## its own, and changing the word in these files would clear every time set there.
const RELOOKED := {"fortress_thaw": "the_equinox", "fortress_grown": "the_equinox", "fortress_storm": "the_equinox",
		"fortress_everything": "the_equinox", "fortress_imbalance": "the_equinox"}
var signs: Array[Dictionary] = []
## Decoration only: {"at": base position, "size": height}.
var crystals: Array[Dictionary] = []
## Rebound targets: floating, moving, or a shooter that fires them.
var targets: Array[Dictionary] = []
var checkpoints: Array[Vector2] = []
## Kelvin can only cross water by skating. Ice walls stand on the point given, and only fire burns them.
var water: Array[Rect2] = []
var ice_walls: Array[Vector2] = []
## Squares of dry thorns. Fire burns them and spreads from one to the next.
var thorns: Array[Rect2] = []
## {"area", "kind": "hot" or "cold", "every": seconds per step}.
var climates: Array[Dictionary] = []
## Frost vents: {"at", "way": up, down, left or right, "reach", "every", "lasts", "offset": seconds}.
var vents: Array[Dictionary] = []
## Ice slides: {"at": top, "way": 1 right or -1 left, "drop": how far down its lowest point is,
## "lip": degrees it points up at the end, "base": where the stone under it stops}.
var slides: Array[Dictionary] = []
## Where the level ends. INF means it has no end.
var goal := Vector2.INF
## {"kind", "at", "roam": distance it wanders to each side, "returns": comes back after a while}.
var enemies: Array[Dictionary] = []
## Settings the player may change here, and how far: {"key", "from", "to"}. Only the arena's challenges have any.
var dials: Array[Dictionary] = []
## Everything in scripts/pieces, like gates, portals and lava: {"kind", and whatever that piece reads}.
var pieces: Array[Dictionary] = []


## Returns null and reports an error when the file is missing or malformed.
static func load_file(path: String) -> LevelData:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("Level is not valid JSON: " + path)
		return null
	var level := from_dict(parsed)
	if level != null:
		level.theme = RELOOKED.get(path.get_file().get_basename(), level.theme)
	return level


static func from_dict(data: Dictionary) -> LevelData:
	var level := LevelData.new()
	level.display_name = str(data.get("name", "Untitled"))
	var wanted := str(data.get("theme", ""))
	level.theme = wanted if wanted in THEMES else ""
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
	for item: Variant in _items(data, "checkpoints"):
		var n := _numbers(item, 2)
		if not n.is_empty():
			level.checkpoints.append(Vector2(n[0], n[1]))
	for item: Variant in _items(data, "water"):
		var n := _numbers(item, 4)
		if not n.is_empty() and n[2] > 0.0 and n[3] > 0.0:
			level.water.append(Rect2(n[0], n[1], n[2], n[3]))
	for item: Variant in _items(data, "ice_walls"):
		var n := _numbers(item, 2)
		if not n.is_empty():
			level.ice_walls.append(Vector2(n[0], n[1]))
	for item: Variant in _items(data, "targets"):
		var target := _target(item)
		if not target.is_empty():
			level.targets.append(target)
	for item: Variant in _items(data, "enemies"):
		var enemy := _enemy(item)
		if not enemy.is_empty():
			level.enemies.append(enemy)
	for item: Variant in _items(data, "pieces"):
		var piece := _piece(item)
		if not piece.is_empty():
			level.pieces.append(piece)
	for item: Variant in _items(data, "thorns"):
		var n := _numbers(item, 4)
		if not n.is_empty():
			_add_thorns(level, Rect2(n[0], n[1], n[2], n[3]))
	for item: Variant in _items(data, "climates"):
		if item is Dictionary and item.get("kind") in CLIMATES:
			var n := _numbers(item.get("area"), 4)
			var every := _numbers([item.get("every", 4.0)], 1)
			if not n.is_empty() and n[2] > 0.0 and n[3] > 0.0 and not every.is_empty():
				level.climates.append({"area": Rect2(n[0], n[1], n[2], n[3]), "kind": item.kind, "every": maxf(every[0], 0.5)})
	for item: Variant in _items(data, "vents"):
		var vent := _vent(item)
		if not vent.is_empty():
			level.vents.append(vent)
	for item: Variant in _items(data, "slides"):
		var slide := _slide(item)
		if not slide.is_empty():
			level.slides.append(slide)
	for item: Variant in _items(data, "dials").slice(0, 5):
		var spec := MovementTuning.spec_of(str(item.get("key", ""))) if item is Dictionary else {}
		var ends := _numbers([item.get("from"), item.get("to")], 2) if not spec.is_empty() else PackedFloat64Array()
		if not ends.is_empty() and ends[0] < ends[1]:
			# A little past the sliders, but never so far that a jump divides by nothing.
			level.dials.append({"key": spec.key, "from": clampf(ends[0], spec.min * 0.5, spec.max * 2.0), "to": clampf(ends[1], spec.min * 0.5, spec.max * 2.0)})
	var goal_values := _numbers(data.get("goal"), 2)
	if not goal_values.is_empty():
		level.goal = Vector2(goal_values[0], goal_values[1])
	for item: Variant in _items(data, "signs"):
		if item is Array and item.size() == 3:
			var n := _numbers(item.slice(0, 2), 2)
			if not n.is_empty():
				var text := str(item[2]).left(120)
				level.signs.append({"at": Vector2(n[0], n[1]), "text": REWORDED.get(text, text)})
	return level


## True when all of it is on screen at once.
func fits_screen() -> bool:
	return bounds.size.x <= SCREEN.x and bounds.size.y <= SCREEN.y


static func _enemy(item: Variant) -> Dictionary:
	if not item is Dictionary or not item.get("kind") in ENEMIES:
		return {}
	var at := _numbers(item.get("at"), 2)
	if at.is_empty():
		return {}
	var roam := _numbers([item.get("roam", 50.0)], 1)
	return {"kind": item.kind, "at": Vector2(at[0], at[1]), "roam": 50.0 if roam.is_empty() else maxf(roam[0], 1.0),
			"returns": item.get("returns") == true, "arena": _area(item.get("arena")), "link": str(item.get("link", "")).left(24)}


static func _area(value: Variant) -> Rect2:
	var n := _numbers(value, 4)
	return Rect2() if n.is_empty() or n[2] <= 0.0 or n[3] <= 0.0 else Rect2(n[0], n[1], n[2], n[3])


## A piece keeps only numbers, true or false, short names and lists of numbers. What they mean is up to the piece.
static func _piece(item: Variant) -> Dictionary:
	if not item is Dictionary or not PieceField.KINDS.has(item.get("kind")):
		return {}
	var piece := {}
	for key: Variant in item.keys().slice(0, 24):
		var value: Variant = item[key]
		if value is bool:
			piece[str(key)] = value
		elif value is String:
			piece[str(key)] = value.left(24)
		elif value is Array:
			var n := _numbers(value, value.size()) if value.size() <= 200 else PackedFloat64Array()
			if not n.is_empty():
				piece[str(key)] = n
		elif not _numbers([value], 1).is_empty():
			piece[str(key)] = float(value)
	return piece


static func _vent(item: Variant) -> Dictionary:
	if not item is Dictionary or not item.get("way") in VentField.WAYS:
		return {}
	var at := _numbers(item.get("at"), 2)
	var times := _numbers([item.get("reach", 90.0), item.get("every", 2.6), item.get("lasts", 0.9), item.get("offset", 0.0)], 4)
	if at.is_empty() or times.is_empty():
		return {}
	var every := clampf(times[1], 1.0, 60.0)
	return {"at": Vector2(at[0], at[1]), "way": item.way, "reach": clampf(times[0], 10.0, 600.0), "every": every,
			"lasts": clampf(times[2], 0.2, every - 0.6), "offset": times[3]}


static func _slide(item: Variant) -> Dictionary:
	if not item is Dictionary or not item.get("way") in ["right", "left"]:
		return {}
	var at := _numbers(item.get("at"), 2)
	var sizes := _numbers([item.get("drop", 200.0), item.get("lip", 35.0)], 2)
	if at.is_empty() or sizes.is_empty():
		return {}
	var drop := clampf(sizes[0], 60.0, 4000.0)
	var base := _numbers([item.get("base", at[1] + drop + 90.0)], 1)
	return {"at": Vector2(at[0], at[1]), "way": 1 if item.way == "right" else -1, "drop": drop,
			"lip": clampf(sizes[1], 0.0, 60.0), "base": at[1] + drop + 90.0 if base.is_empty() else maxf(base[0], at[1] + drop + 24.0)}


static func _add_thorns(level: LevelData, area: Rect2) -> void:
	var y := area.position.y
	while y < area.end.y:
		var x := area.position.x
		while x < area.end.x:
			if level.thorns.size() >= MAX_THORNS:
				return
			level.thorns.append(Rect2(x, y, minf(THORN, area.end.x - x), minf(THORN, area.end.y - y)))
			x += THORN
		y += THORN


static func _element(item: Dictionary) -> StringName:
	var element := StringName(str(item.get("element", "")))
	return element if element in KelvinState.ALL else KelvinState.FLOW


static func _target(item: Variant) -> Dictionary:
	if not item is Dictionary:
		return {}
	var at := _numbers(item.get("at"), 2)
	if at.is_empty():
		return {}
	var target := {"type": "float", "at": Vector2(at[0], at[1])}
	target.element = _element(item)
	target.is_moth = str(item.get("look", "")) == "moth"
	if item.get("type") == "shooter":
		var velocity := _numbers(item.get("velocity"), 2)
		var every := _numbers([item.get("every")], 1)
		if velocity.is_empty() or every.is_empty():
			return {}
		target.type = "shooter"
		target.velocity = Vector2(velocity[0], velocity[1]).limit_length(2000.0)
		target.every = maxf(every[0], 0.2)
		return target
	var to := _numbers(item.get("to"), 2)
	var time := _numbers([item.get("time")], 1)
	if not to.is_empty() and not time.is_empty():
		target.to = Vector2(to[0], to[1])
		target.time = maxf(time[0], 0.1)
	return target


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


## True when Kelvin can stand there: ground under both feet and no wall in his body.
func can_stand(at: Vector2) -> bool:
	var body := Rect2(at + Vector2(-8, -40), Vector2(16, 38))
	if solids.any(func(s: Rect2) -> bool: return s.intersects(body)):
		return false
	return [-7.0, 7.0].all(func(foot: float) -> bool:
		return (solids + platforms).any(func(s: Rect2) -> bool:
			return absf(s.position.y - at.y) < 4.0 and at.x + foot >= s.position.x and at.x + foot <= s.end.x))


## The nearest place beside `at` where he can stand, or `at` itself when there is none.
func footing(at: Vector2) -> Vector2:
	for far in range(0, 200, 5):
		for way: int in [-1, 1]:
			var place := at + Vector2(far * way, 0)
			if can_stand(place):
				return place
	return at
