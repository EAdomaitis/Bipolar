class_name LevelDraft
extends RefCounted
## A level being built: the same plain data as a level file, with undo. The editor draws it and changes it only
## through here. An item is named by [the list it is in, its number], or ["spawn", 0] and ["goal", 0].

const MAX_UNDO := 120
const LISTS := ["solids", "platforms", "water", "ice_walls", "thorns", "slides", "climates", "vents", "checkpoints", "targets", "enemies", "pieces", "crystals", "signs"]
const SMALLEST := Vector2(640, 360)
## How much of the game's own boss room comes along: past its sides, above it and below it.
const ROOM_EDGE := Rect2(-28, -170, 56, 270)

var data := {}
var _undo: Array[Dictionary] = []
var _redo: Array[Dictionary] = []
var _before := {}


func _init(from := {}) -> void:
	data = from


static func blank(name: String, theme: String) -> Dictionary:
	return as_numbers({"name": name, "theme": theme, "spawn": [80, 304], "goal": [1200, 304], "bounds": [0, -96, 1280, 416],
			"solids": [[0, -96, 16, 400], [0, 304, 1280, 112]]})


## A copy in which every number is a float, like one read from a file.
static func as_numbers(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value))


# Undo.

## Call before a change, and commit() after it. Several small steps in between count as one.
func begin() -> void:
	_before = data.duplicate(true)


## Returns whether anything changed.
func commit() -> bool:
	if _before.is_empty() or _before == data:
		_before = {}
		return false
	_undo.append(_before)
	if _undo.size() > MAX_UNDO:
		_undo.pop_front()
	_redo.clear()
	_before = {}
	return true


func can_undo() -> bool:
	return not _undo.is_empty()


func can_redo() -> bool:
	return not _redo.is_empty()


func undo() -> void:
	_step(_undo, _redo)


func redo() -> void:
	_step(_redo, _undo)


func _step(from: Array[Dictionary], to: Array[Dictionary]) -> void:
	if from.is_empty():
		return
	to.append(data)
	data = from.pop_back()


# Looking.

func item(ref: Array) -> Variant:
	if ref[0] in ["spawn", "goal"]:
		return data[ref[0]]
	var list: Array = data.get(ref[0], [])
	return list[ref[1]] if ref[1] < list.size() else null


func part(ref: Array) -> Dictionary:
	var found: Variant = item(ref)
	return {} if found == null else LevelParts.part_of(ref[0], found)


func rect(ref: Array) -> Rect2:
	return LevelParts.rect_of(part(ref), item(ref))


func all_refs() -> Array[Array]:
	var refs: Array[Array] = []
	for key: String in LISTS:
		for i in data.get(key, []).size():
			refs.append([key, i])
	refs.append(["spawn", 0])
	refs.append(["goal", 0])
	return refs


## The smallest thing under a point, so a moth in front of a wall can always be picked. [] for none.
func at_point(point: Vector2, spare := 0.0) -> Array:
	var best := []
	var least := INF
	for ref in all_refs():
		if not LevelParts.is_hit(part(ref), item(ref), point, 0.0 if ref[0] in ["solids", "climates"] else spare):
			continue
		var size := rect(ref).get_area() * (100.0 if ref[0] == "climates" else 1.0)
		if size < least:
			least = size
			best = ref
	return best


func inside(area: Rect2) -> Array[Array]:
	return all_refs().filter(func(ref: Array) -> bool: return area.encloses(rect(ref)))


## The top of the floor just under or just above a place, or INF.
func floor_near(x: float, y: float, reach := 56.0) -> float:
	var best := INF
	for box: Array in data.get("solids", []) + data.get("platforms", []):
		if x >= box[0] and x <= box[0] + box[2] and absf(box[1] - y) < minf(reach, absf(best - y)):
			best = box[1]
	return best


## Sets things that stand on floors down on the nearest one.
func settle(ref: Array) -> void:
	var entry := part(ref)
	if not entry.has("above") or (ref[0] == "vents" and item(ref).way != "up"):
		return
	var at := LevelParts.place_of(entry, item(ref))
	if entry.id == "avalanche":
		at.y = item(ref).get("foot", 0.0)
	var top := floor_near(at.x, at.y + entry.above)
	if top != INF:
		LevelParts.shift(entry, item(ref), Vector2(0, top - entry.above - at.y))


# Changing.

func add(entry: Dictionary, at: Vector2) -> Array:
	var made: Variant = as_numbers(entry.item)
	LevelParts.shift(entry, made, at)
	if not data.has(entry.key):
		data[entry.key] = []
	data[entry.key].append(made)
	return [entry.key, data[entry.key].size() - 1]


## Takes things out. Gates and portals name enemies by number, so those numbers are kept right.
func remove(refs: Array) -> void:
	var gone := {}
	for ref: Array in refs:
		if ref[0] in LISTS:
			gone.get_or_add(ref[0], []).append(ref[1])
	# The two halves of the last boss only make sense together.
	for i: int in gone.get("enemies", []).duplicate():
		if data.enemies[i].kind in ["imbalance", "half"]:
			for j in data.enemies.size():
				if data.enemies[j].kind in ["imbalance", "half"] and j not in gone.enemies:
					gone.enemies.append(j)
	var moved := {}
	var left := 0
	for i in data.get("enemies", []).size():
		moved[i] = -1 if i in gone.get("enemies", []) else left
		left += int(moved[i] >= 0)
	for key: String in gone:
		var numbers: Array = gone[key]
		numbers.sort()
		numbers.reverse()
		for i: int in numbers:
			data[key].remove_at(i)
	if gone.has("enemies"):
		data.pieces = _renumbered(data.get("pieces", []), moved)


## Pieces with their enemy numbers changed. Boss doors go away with their boss.
static func _renumbered(pieces: Array, moved: Dictionary) -> Array:
	var kept := []
	for piece: Dictionary in pieces:
		if piece.has("boss"):
			var now: int = moved.get(int(piece.boss), -1)
			if now < 0:
				continue
			piece.boss = float(now)
		if piece.get("guards") is Array:
			piece.guards = piece.guards.map(func(n: float) -> float: return float(moved.get(int(n), -1))).filter(func(n: float) -> bool: return n >= 0.0)
			if piece.guards.is_empty():
				piece.erase("guards")
		kept.append(piece)
	return kept


## A copy of some things, to put down again somewhere else. Enemy numbers count within the copy.
func copy(refs: Array) -> Dictionary:
	var out := {}
	var moved := {}
	for ref: Array in refs:
		if ref[0] in LISTS:
			if ref[0] == "enemies":
				moved[ref[1]] = out.get("enemies", []).size()
			out.get_or_add(ref[0], []).append(item(ref).duplicate(true) if item(ref) is Dictionary else item(ref).duplicate())
	if out.has("pieces"):
		out.pieces = _renumbered(out.pieces, moved)
	return out


## Puts a copy down, moved by `by`. Returns what was added.
func paste(bundle: Dictionary, by: Vector2) -> Array[Array]:
	var added: Array[Array] = []
	var first: int = data.get("enemies", []).size()
	var moved := {}
	for i in bundle.get("enemies", []).size():
		moved[i] = first + i
	var links := {}
	for key: String in LISTS:
		var items: Array = bundle.get(key, []).duplicate(true)
		if key == "pieces":
			items = _renumbered(items, moved)
		for one: Variant in items:
			LevelParts.shift(LevelParts.part_of(key, one), one, by)
			if one is Dictionary and one.get("link", "") != "":
				if not links.has(one.link):
					links[one.link] = _new_link(links.values())
				one.link = links[one.link]
			data.get_or_add(key, []).append(one)
			added.append([key, data[key].size() - 1])
	return added


## Puts down a boss with its whole room, copied from the game's own level. `at` is the left end of its floor.
func add_boss(entry: Dictionary, at: Vector2) -> Array[Array]:
	var bundle := boss_room(entry)
	return paste(bundle, at)


## Everything in the room the boss fights in, with the left end of its floor at zero.
static func boss_room(entry: Dictionary) -> Dictionary:
	var source := LevelDraft.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/%s.json" % entry.room)))
	var arena := Rect2()
	for enemy: Dictionary in source.data.enemies:
		if enemy.kind == entry.id:
			arena = Rect2(enemy.arena[0], enemy.arena[1], enemy.arena[2], enemy.arena[3])
	var area := Rect2(arena.position + ROOM_EDGE.position, arena.size + ROOM_EDGE.size)
	var refs: Array[Array] = []
	var ground := []
	for ref in source.all_refs():
		if ref[0] == "solids":
			var box := source.rect(ref).intersection(area)
			if box.has_area():
				ground.append([box.position.x, box.position.y, box.size.x, box.size.y])
		elif ref[0] in LISTS and ref[0] != "checkpoints" and area.has_point(source.rect(ref).get_center()):
			refs.append(ref)
	var bundle := source.copy(refs)
	bundle.solids = ground
	var out := LevelDraft.new({})
	out.paste(bundle, -Vector2(arena.position.x, arena.end.y))
	return out.data


## Cuts a hole in the ground. What is left stays as smaller blocks.
func dig(hole: Rect2) -> void:
	var left: Array = []
	for box: Array in data.get("solids", []):
		var area := Rect2(box[0], box[1], box[2], box[3])
		if not area.intersects(hole):
			left.append(box)
			continue
		var cut := area.intersection(hole)
		for part_left: Rect2 in [Rect2(area.position, Vector2(cut.position.x - area.position.x, area.size.y)),
				Rect2(cut.end.x, area.position.y, area.end.x - cut.end.x, area.size.y),
				Rect2(cut.position.x, area.position.y, cut.size.x, cut.position.y - area.position.y),
				Rect2(cut.position.x, cut.end.y, cut.size.x, area.end.y - cut.end.y)]:
			if part_left.size.x >= 1.0 and part_left.size.y >= 1.0:
				left.append([part_left.position.x, part_left.position.y, part_left.size.x, part_left.size.y])
	data.solids = left


## Makes room for a pit: digs its box, and the ground above it if that is only a thin crust.
func dig_for(ref: Array) -> void:
	var hole := rect(ref)
	for box: Array in data.get("solids", []):
		if box[0] < hole.end.x and box[0] + box[2] > hole.position.x and box[1] < hole.position.y and box[1] + box[3] > hole.position.y and hole.position.y - box[1] <= 64.0:
			hole = hole.expand(Vector2(hole.position.x, box[1]))
	dig(hole)


# Connecting.

func _new_link(also: Array = []) -> String:
	var used := also.duplicate()
	for key: String in ["pieces", "enemies"]:
		for one: Dictionary in data.get(key, []):
			used.append(one.get("link", ""))
	var n := 1
	while "l%d" % n in used:
		n += 1
	return "l%d" % n


## Ties two things together, or unties them. Enemies become a gate's guards. Everything else shares a link.
## Returns what happened, to show the player.
func connect_items(a: Array, b: Array) -> String:
	if a == b or a.is_empty() or b.is_empty():
		return ""
	var first: Variant = item(a)
	var second: Variant = item(b)
	for pair: Array in [[a, b], [b, a]]:
		if part(pair[0]).get("id") == "gate" and pair[1][0] == "enemies" and part(pair[1]).id not in ["half"]:
			var gate: Dictionary = item(pair[0])
			var number := float(pair[1][1])
			var guards: Array = gate.get("guards", [])
			if number in guards:
				guards.erase(number)
			else:
				guards.append(number)
			gate.guards = guards
			if guards.is_empty():
				gate.erase("guards")
				return "No longer a guard"
			return "Beat it to open the gate"
	if not part(a).get("links", false) or not part(b).get("links", false):
		return "Those two cannot be connected"
	if first.get("link", "") != "" and first.get("link", "") == second.get("link", ""):
		second.link = ""
		return "Disconnected"
	var link: String = first.get("link", "")
	if link == "":
		link = second.get("link", "")
	if link == "":
		link = _new_link()
	first.link = link
	second.link = link
	return "Connected"


## Lines to draw between connected things: [from, to].
func ties() -> Array[Array]:
	var found: Array[Array] = []
	var by_link := {}
	for key: String in ["pieces", "enemies"]:
		for i in data.get(key, []).size():
			var one: Dictionary = data[key][i]
			var middle := rect([key, i]).get_center()
			if one.get("link", "") != "":
				if by_link.has(one.link):
					found.append([by_link[one.link], middle])
				else:
					by_link[one.link] = middle
			for n: float in one.get("guards", []):
				if int(n) < data.enemies.size():
					found.append([middle, rect(["enemies", int(n)]).get_center()])
	return found


# The finished level.

## The data with its edges worked out from what is in it.
func to_level() -> Dictionary:
	var area := Rect2(Vector2(data.spawn[0], data.spawn[1]), Vector2.ZERO)
	var low := -INF
	for ref in all_refs():
		if ref[0] == "climates" or part(ref).id == "avalanche":
			continue
		var box := rect(ref)
		area = area.merge(box) if ref[0] in ["solids", "platforms", "water", "slides"] else area.expand(box.position)
		if ref[0] in ["solids", "platforms", "spawn", "goal"]:
			low = maxf(low, box.position.y)
	# At least a little ground always shows under the lowest floor.
	area = area.grow_individual(0, 60, 0, maxf(low + 96.0 - area.end.y, 0.0))
	if area.size.x < SMALLEST.x:
		area.size.x = SMALLEST.x
	if area.size.y < SMALLEST.y:
		area = area.grow_individual(0, SMALLEST.y - area.size.y, 0, 0)
	data.bounds = [area.position.x, area.position.y, area.end.x, area.end.y]
	return data
