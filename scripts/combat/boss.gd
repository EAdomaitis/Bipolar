class_name Boss
extends Enemy
## What every boss shares. It sleeps until Kelvin enters its arena, then does one act at a time from a list that
## depends on how hurt it is. An act is a method named after it, called every step with `t` counting up from 0.
## To add a boss: extend this, fill `plans`, write the acts, and list it in CombatField.kinds and LevelData.ENEMIES.

var title := ""
## One list of acts per phase. They run in order, over and over, so a fight can be learned.
var plans: Array = [[]]
## It enters the next phase when its health falls below each of these shares.
var stages: Array[float] = []
var phase := 1
var act := &"sleep"
var t := 0.0
var pause := 0.7
## Its rest at the start of a fight. Some get quicker as they weaken, and each new try starts calm again.
var _calm := 0.0
var clock := 0.0
var _turn := 0
## The drawing it shows, the one before it, and when it changed.
var _pose: Array = []
var _pose_was: Array = []
var _pose_at := -9.0
var _step := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	is_boss = true
	can_freeze = false
	chip_damage = 1.5


func reset() -> void:
	super()
	is_awake = false
	phase = 1
	act = &"sleep"
	t = 0.0
	clock = 0.0
	_turn = 0
	_rng.seed = 7
	if _calm > 0.0:
		pause = _calm


## Ground level in its arena, and the middle of it.
func ground() -> float:
	return arena.end.y


func middle() -> float:
	return arena.get_center().x


func update(step: float, player: Player, combat: CombatField) -> void:
	_step = step
	clock += step
	warning = 0.0
	if not is_awake:
		if arena.has_point(player.global_position + Vector2(0, -4)):
			is_awake = true
			_calm = pause
			begin(&"rest")
			combat.boss_woke.emit(self)
			woke()
		return
	t += step
	if phase <= stages.size() and health <= max_health * stages[phase - 1]:
		phase += 1
		_turn = 0
		combat.slammed.emit(body().get_center())
		new_phase()
	if act == &"rest":
		rest_step(player)
		if t >= pause:
			_next()
	else:
		call(act, player)


func _next() -> void:
	var plan: Array = plans[mini(phase, plans.size()) - 1]
	begin(plan[_turn % plan.size()])
	_turn += 1


func begin(what: StringName) -> void:
	act = what
	t = 0.0
	if what != &"rest" and is_awake:
		field.warned.emit(position)


func done() -> void:
	begin(&"rest")


## True on the one step where `t` passes `at`.
func once(at: float) -> bool:
	return t >= at and t - _step < at


## The number of the shot due on this step, or -1: `count` of them, `gap` apart, from `start`.
func beat(start: float, gap: float, count: int) -> int:
	var now := int(floorf((t - start) / gap + 0.0001))
	var before := int(floorf((t - _step - start) / gap + 0.0001))
	return now if now != before and now >= 0 and now < count else -1


## Shows a warning that fills over `time`. True while it lasts.
func warn(time: float) -> bool:
	if t >= time:
		return false
	warning = clampf(t / time, 0.05, 1.0)
	return true


## Shots in a fan aimed at a point.
func aimed(at: Vector2, from: Vector2, count: int, spread: float, speed: float, element := KelvinState.FLOW, look_ := &"orb", size := 6.0) -> void:
	var way := (at - from).normalized()
	for i in count:
		field.threats.throw(from, way.rotated((i - (count - 1) * 0.5) * spread) * speed, element, look_, size)


## Something falls from the ceiling at `x` after a sign.
func drop(x: float, delay: float, element: StringName, look_ := &"icicle", size := 7.0) -> void:
	var threat := field.threats.throw(Vector2(clampf(x, arena.position.x + 12.0, arena.end.x - 12.0), arena.position.y + 14.0), Vector2(0, 50), element, look_, size)
	threat.delay = delay
	threat.pull = 820.0


## A jet out of the ground at `x` after a sign.
func spout(x: float, delay: float, element: StringName, tall := 130.0) -> void:
	for i in 4:
		var threat := field.threats.throw(Vector2(clampf(x, arena.position.x + 14.0, arena.end.x - 14.0), ground() - 8.0), Vector2(0, -sqrt(2.0 * 900.0 * tall)), element, &"orb", 7.0)
		threat.delay = delay + i * 0.07
		threat.pull = 900.0
		threat.life = threat.delay + 1.1
		threat.hits_walls = false


func slam(at: Vector2) -> void:
	field.slammed.emit(at)


func face(player: Player) -> void:
	side = 1 if player.global_position.x > position.x else -1


func woke() -> void:
	pass


func new_phase() -> void:
	pass


func rest_step(player: Player) -> void:
	face(player)


## For a boss with a drawing per move. It snaps into each new one and springs, so the change has weight.
## `kick` is how far it stretches. `flips` is for one that turns to Kelvin.
func posed(sheet: StringName, frame: int, kick := 0.07, flips := false) -> Dictionary:
	if _pose != [sheet, frame, flips]:
		_pose_was = _pose
		_pose = [sheet, frame, flips]
		_pose_at = clock if not _pose_was.is_empty() else -9.0
	var age := clock - _pose_at
	var spring := exp(-9.0 * age) * cos(age * 26.0) * kick if age >= 0.0 else 0.0
	return {"sheet": sheet, "frame": frame, "flips": flips, "size": Vector2(1.0 + spring * 0.7, 1.0 - spring)}


## The drawing it just left hangs behind it for a moment, so wings and necks smear across the gap.
func draw_smear(canvas: CanvasItem, color: Color) -> void:
	var age := clock - _pose_at
	if _pose_was.is_empty() or age < 0.0 or age > 0.16 or not canvas is EnemyArt:
		return
	(canvas as EnemyArt)._picture(canvas, {"sheet": _pose_was[0], "frame": _pose_was[1], "flips": _pose_was[2]}, position, side, Color(color, 0.55 * (1.0 - age / 0.16)), false)


## Light gathers from all around into one point while it winds up.
func draw_gather(canvas: CanvasItem, at: Vector2, color: Color, reach: float, count := 12) -> void:
	if warning <= 0.0:
		return
	FlowBlast.light(canvas, at, reach * (0.25 + 0.45 * warning), Color(color, 0.7 * warning))
	for i in count:
		var part := fposmod(clock * 1.9 + i * 0.381, 1.0)
		var way := Vector2.from_angle(i * 2.4 + part * 1.3)
		var far := reach * (1.0 - part * part)
		canvas.draw_line(at + way * far, at + way * (far + 5.0 + 8.0 * part), Color(color.lerp(Color.WHITE, part), part * minf(warning * 3.0, 1.0)), 0.8 + part)


## Where a point of the drawing is in the room. The drawings face left, so it is mirrored when he looks right.
func mark(spot: Vector2) -> Vector2:
	return position + Vector2(-side * spot.x, spot.y)


## Seconds since a moment `t` was at, as a share of `long`. Outside 0 to 1 it is not happening.
func since(at: float, long: float) -> float:
	return (t - at) / long


## Something heavy lands or breaks out: chunks fly up and fall, and dust rolls away along the floor.
func draw_impact(canvas: CanvasItem, at: Vector2, part: float, wide: float, high: float, rock: Color, hot: Color, count := 20) -> void:
	if part <= 0.0 or part >= 1.0:
		return
	FlowBlast.light(canvas, at + Vector2(0, -6), wide * (0.6 + 0.5 * part), Color(hot, 0.8 * pow(1.0 - part, 2.0)))
	# The blow runs out along the floor as two bright lines.
	for way: float in [-1.0, 1.0]:
		var run := wide * 1.15 * sqrt(part)
		var tip := at + Vector2(way * run, -1.0)
		canvas.draw_colored_polygon(PackedVector2Array([tip, tip - Vector2(way * run * 0.6, 1.0 + 3.0 * (1.0 - part)), tip - Vector2(way * run * 0.6, -1.0)]), Color(hot.lerp(Color.WHITE, 0.5), 1.0 - part))
	for i in count:
		var way := -1.0 if i % 2 == 0 else 1.0
		var reach := wide * (0.25 + 0.75 * fposmod(i * 0.618, 1.0))
		var lift := high * (0.15 + 0.85 * fposmod(sin(i * 12.9) * 43.7, 1.0))
		var spot := at + Vector2(way * reach * (0.35 + 0.65 * part), -lift * 4.0 * part * (1.0 - part))
		var turn := Vector2.from_angle(part * (5.0 + i % 4) * way + i) * (5.0 - 2.4 * part) * (0.4 + 0.45 * (i * 5 % 4) * (0.5 + high / 160.0))
		canvas.draw_colored_polygon(PackedVector2Array([spot + turn, spot + turn.orthogonal() * 0.8, spot - turn * 0.8, spot - turn.orthogonal()]), Color(hot if i % 3 == 0 else rock, 1.0 - pow(part, 3.0)))
	for i in 6:
		var way := -1.0 if i % 2 == 0 else 1.0
		SteamVent.puff(canvas, i, at + Vector2(way * wide * (0.35 + (0.35 + 0.2 * (i / 2)) * sqrt(part)), -4.0 - 7.0 * (i / 2) * part), 14.0 + 20.0 * part, i * 1.3 + part, Color(rock.lerp(Color.WHITE, 0.45), 0.5 * (1.0 - part)))


## A tongue of flame: hot at the root, thin and dark at its end. `seed_` keeps neighbors apart.
func draw_tongue(canvas: CanvasItem, from: Vector2, to: Vector2, size: float, count: int, strength := 1.0) -> void:
	for i in count:
		var part := fposmod(clock * 2.6 + i * 0.618, 1.0)
		var away := (to - from).orthogonal().normalized() * sin(i * 5.1 + clock * 17.0) * size * 0.45 * part
		var spot := from.lerp(to, part) + away - Vector2(0, size * 0.5 * part * part)
		SteamVent.puff(canvas, i + int(clock * 14.0), spot, size * (0.45 + 0.75 * part), i * 1.7 + clock * 2.0, Color(1.0, lerpf(0.92, 0.18, part), lerpf(0.55, 0.05, part), strength * (1.0 - part * part) * 0.8))
