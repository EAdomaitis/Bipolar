class_name ImbalanceHalf
extends Enemy
## The fire half of the last boss. It does nothing by itself: Imbalance moves it, attacks through it, and takes over
## whatever harm it is done.

var is_joined := false
var owner_fell := false
var _clock := 0.0


func _init() -> void:
	max_health = 1000.0
	box = Rect2(-28, -170, 56, 170)
	can_freeze = false
	is_boss = true
	touch = KelvinState.FIRE


func reset() -> void:
	super()
	is_joined = false
	owner_fell = false
	is_awake = false


func _is_out() -> bool:
	return not is_joined


func is_near(point: Vector2, reach: float) -> bool:
	return not is_joined and super(point, reach)


func meets(area: Rect2, share := 1.0) -> bool:
	return not is_joined and super(area, share)


func takes(element: StringName, _kind: int) -> float:
	return float(element == KelvinState.ICE)


func update(step: float, player: Player, _combat: CombatField) -> void:
	_clock += step
	side = 1 if player.global_position.x > position.x else -1


func look() -> Dictionary:
	if is_joined:
		return {}
	return {"sheet": &"fire_half", "at": Vector2(0, sin(_clock * 2.3) * 2.0 - 2.0), "size": Vector2(1.0, 1.0 + sin(_clock * 5.0) * 0.01)}
