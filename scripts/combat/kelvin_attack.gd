class_name KelvinAttack
extends RefCounted
## What the attack button does: one press, one shot, straight ahead. Only so many can be out at once,
## so shots that hit something close come back fast and can be mashed. Attacks never touch temperature.

signal fired

const EARLY_PRESS := 0.1

## Set by CombatField: how many shots are still flying.
var shots_out := 0
var _press_left := 0.0
var _cooldown_left := 0.0


func reset() -> void:
	shots_out = 0
	_press_left = 0.0
	_cooldown_left = 0.0


func update(delta: float, controls: PlayerControls, tuning: MovementTuning) -> void:
	_cooldown_left -= delta
	_press_left = EARLY_PRESS if controls.attack_pressed else _press_left - delta
	if _press_left > 0.0 and _cooldown_left <= 0.0 and shots_out < int(tuning.max_shots):
		_press_left = 0.0
		_cooldown_left = tuning.blast_cooldown
		fired.emit()
