class_name Warden
extends Enemy
## A stone robot that hovers on the spot and guards a gap. Thick plates on both sides turn away
## anything that comes straight at it, but its top and bottom are open. Ice from a slant gets in,
## and a frozen warden is something to stand on. It cannot be rebounded.

## Anything flatter than this hits the plates.
const OPEN_SLANT := 0.5

var _clock := 0.0


func _init() -> void:
	max_health = 6.0
	radius = 18.0
	perch = Vector2(50, 21)


func reset() -> void:
	super()
	_clock = 0.0


func blocks(way: Vector2) -> bool:
	return absf(way.y) < OPEN_SLANT


func update(step: float, player: Player, _field: CombatField) -> void:
	_clock += step
	position = home + Vector2(0, sin(_clock * 1.8) * 3.0)
	side = 1 if player.global_position.x > position.x else -1
