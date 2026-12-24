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
var clock := 0.0
var _turn := 0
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
