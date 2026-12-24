class_name SceneryPlants
extends Node2D
## Puts a world's decorations on any level's ground and hangs some under its platforms.
## Decoration only. The same level always gets the same plants. They sway and glow with the music.

const CELL := 128.0
const SCALE := 0.5
## Each sheet holds eight decorations: six that stand, then two that hang.
const PER_SHEET := 8
const STANDING := 6
const CLEAR_OF_CRYSTAL := 26.0
const CLEAR_OF_VENT := 44.0
const SPACING := Vector2(58.0, 150.0)

## Each: {"at": root position, "kind": 0-7 on the first sheet, 8-15 on the second, "flip": bool, "phase": float}
var plants: Array[Dictionary] = []
var sheets: Array[Texture2D] = []
## How far each piece bends in the wind. Stone things use 0.
var sway_amount := 1.0
var reactor: MusicReactor
## Which plants are awake. Null keeps them all half lit.
var wakes: WakeField
## Never brighter than drawn, so a decoration is not mistaken for something to use.
const ASLEEP := Color(0.46, 0.46, 0.58)
const AWAKE := Color(0.86, 0.86, 0.92)
## Standing pieces are rooted this far behind the ground's edge, which covers their feet.
const BEHIND := 3.0
## How far a plant dips on a hit.
const DIP := 0.10
var _time := 0.0


func setup(level: LevelData, music: MusicReactor) -> void:
	reactor = music
	plants = grow(level, sheets.size())


static func hangs(kind: int) -> bool:
	return kind % PER_SHEET >= STANDING


## Never repeats either of the last two decorations, so neighbors always differ.
static func _pick(first: int, count: int, sets: int, recent: Array[int], rng: RandomNumberGenerator) -> int:
	var choices: Array[int] = []
	for page in maxi(sets, 1):
		for i in count:
			var kind := page * PER_SHEET + first + i
			if kind not in recent:
				choices.append(kind)
	var picked := choices[rng.randi() % choices.size()]
	recent.append(picked)
	if recent.size() > mini(2, count * maxi(sets, 1) - 1):
		recent.pop_front()
	return picked


static func grow(level: LevelData, sets := 1) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var result: Array[Dictionary] = []
	var recent: Array[int] = []
	var recent_hanging: Array[int] = []
	for rect in level.solids:
		var x := rect.position.x + rng.randf_range(12.0, 40.0)
		while x < rect.end.x - 12.0:
			var at := Vector2(x, rect.position.y)
			if _is_open(level, at):
				result.append(_plant(at, _pick(0, STANDING, sets, recent, rng), rng))
			x += rng.randf_range(SPACING.x, SPACING.y)
	for rect in level.platforms:
		for x: float in [rect.position.x + 18.0, rect.end.x - 18.0]:
			result.append(_plant(Vector2(x, rect.end.y - 2.0), _pick(STANDING, PER_SHEET - STANDING, sets, recent_hanging, rng), rng))
	return result


static func _plant(at: Vector2, kind: int, rng: RandomNumberGenerator) -> Dictionary:
	return {"at": at, "kind": kind, "flip": rng.randi() % 2 == 0, "phase": rng.randf() * TAU}


## True where a plant has room: nothing solid above it, and no crystal or frost vent in the same spot.
static func _is_open(level: LevelData, at: Vector2) -> bool:
	for rect in level.solids:
		if rect.grow_individual(10.0, 0.0, 10.0, 0.0).has_point(at - Vector2(0, 8)):
			return false
	for crystal in level.crystals:
		if crystal.at.distance_to(at) < CLEAR_OF_CRYSTAL:
			return false
	for vent in level.vents:
		if vent.at.distance_to(at) < CLEAR_OF_VENT:
			return false
	return true


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var view := Rect2(get_canvas_transform().affine_inverse().origin, get_viewport_rect().size).grow(70.0)
	for i in plants.size():
		var plant := plants[i]
		if not view.has_point(plant.at):
			continue
		var is_hanging := hangs(plant.kind)
		var light := reactor.flow.light_at(plant.at.x) if reactor != null else 0.3
		var awake := wakes.glow[i] if wakes != null else 0.4
		var tint := ASLEEP.lerp(AWAKE, clampf(awake * 0.85 + light * 0.30, 0.0, 1.0))
		var loose := 1.0 if is_hanging else sway_amount
		var sway := (sin(_time * 1.1 + plant.at.x * 0.008 + plant.phase * 0.25) * 0.06 - (wakes.lean[i] if wakes != null else 0.0) * (-1.0 if is_hanging else 1.0)) * loose
		var dip := 1.0 - (reactor.flow.pulse_at(plant.at.x) * DIP * loose if reactor != null else 0.0)
		var side := -1.0 if plant.flip else 1.0
		# Lean from the root, so the base stays planted.
		draw_set_transform_matrix(Transform2D(Vector2(side, 0) * SCALE, Vector2(sway, dip) * SCALE, plant.at + Vector2(0, 0.0 if is_hanging else BEHIND)))
		draw_texture_rect_region(sheets[plant.kind / PER_SHEET], Rect2(-CELL * 0.5, 0.0 if is_hanging else -CELL, CELL, CELL),
				Rect2(plant.kind % PER_SHEET * CELL, 0, CELL, CELL), tint)
	draw_set_transform_matrix(Transform2D.IDENTITY)
