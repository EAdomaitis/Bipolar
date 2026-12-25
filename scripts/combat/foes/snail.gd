class_name Snail
extends Enemy
## A snail with a glowing pod. It never hurts anyone. Fire opens the pod, and an open pod throws Kelvin high up.
## Ice shuts it and stops the snail, so it can be parked and stood on.

const SPEED := 26.0
const OPEN_TIME := 7.0
const THROW := 205.0

var open := 0.0
var _way := 1
var _clock := 0.0
var _pop := 0.0


func _init() -> void:
	max_health = 3.0
	radius = 24.0
	perch = Vector2(52, 24)
	is_harmful = false


func reset() -> void:
	super()
	open = 0.0
	_way = 1
	side = 1
	_clock = 0.0
	_pop = 0.0


func is_perch() -> bool:
	return open <= 0.0


## Attacks never harm it.
func takes(element: StringName, _kind: int) -> float:
	if element == KelvinState.FIRE:
		frozen = 0.0 # It thaws first, or an open pod would throw nobody.
		open = OPEN_TIME
		_pop = 1.0
	return 0.0 if element != KelvinState.ICE else 0.001


func update(step: float, player: Player, _combat: CombatField) -> void:
	health = max_health
	_clock += step
	open = maxf(open - step, 0.0)
	_pop = move_toward(_pop, 0.0, step * 3.0)
	if open <= 0.0:
		position.x += _way * SPEED * step
		if absf(position.x - home.x) >= roam:
			position.x = home.x + roam * _way
			_way = -_way
		side = _way
		return
	var feet := player.global_position
	if absf(feet.x - position.x) < 30.0 and feet.y > position.y - 34.0 and feet.y < position.y + 27.0 and player.velocity.y >= -20.0:
		player.blast_up(THROW)
		_pop = 1.0


func look() -> Dictionary:
	var breath := sin(_clock * 5.0) * 0.03 if open <= 0.0 else sin(_clock * 12.0) * 0.05
	var size := Vector2(1.0 + breath + (0.12 if open > 0.0 else 0.0), 1.0 - breath + _pop * 0.35)
	return {"sheet": &"snail", "at": Vector2(0, 24), "size": size, "tint": Color(1.5, 1.2, 1.0) if open > 0.0 else Color.WHITE}


func draw_over(canvas: CanvasItem, time: float) -> void:
	if open <= 0.0:
		return
	var at := position + Vector2(-side * 5.0, -20)
	for i in 3:
		var part := fposmod(time * 1.4 + i / 3.0, 1.0)
		var y := at.y - part * 46.0
		canvas.draw_polyline(PackedVector2Array([Vector2(at.x - 9, y + 6), Vector2(at.x, y), Vector2(at.x + 9, y + 6)]), Color(1.0, 0.85, 0.5, (1.0 - part) * minf(open, 1.0)), 2.5)
