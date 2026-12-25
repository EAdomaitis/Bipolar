class_name KelvinAttack
extends RefCounted
## What the attack button does. One press, one shot, straight ahead. Only so many can be out at once,
## so shots that hit something close come back fast and can be mashed. Holding the button charges a
## bigger attack, let go to use it. Which one depends on his state. Small shots are free;
## a charged one takes all of his ice or fire (see Player).

signal fired
## A full charge was let go in this state.
signal charged(element: StringName)

const EARLY_PRESS := 0.1
## Holding for this long is still a tap. After it the charge builds for CHARGE_TIME.
const TAP_TIME := 0.18
const CHARGE_TIME := 0.55

## Set by CombatField: how many shots are still flying, and whether his flame is still burning.
var shots_out := 0
var is_busy := false
## 0 to 1. At 1 it is ready.
var charge := 0.0
var _held := 0.0
var _press_left := 0.0
var _cooldown_left := 0.0


func reset() -> void:
	shots_out = 0
	is_busy = false
	charge = 0.0
	_held = 0.0
	_press_left = 0.0
	_cooldown_left = 0.0


func update(delta: float, controls: PlayerControls, tuning: MovementTuning, state := KelvinState.FLOW) -> void:
	_cooldown_left -= delta
	_press_left = EARLY_PRESS if controls.attack_pressed else _press_left - delta
	if controls.attack_held:
		_held += delta
		charge = clampf((_held - TAP_TIME) / CHARGE_TIME, 0.0, 1.0)
	else:
		if charge >= 1.0 and not is_busy:
			charged.emit(state)
		_held = 0.0
		charge = 0.0
	if _press_left > 0.0 and _cooldown_left <= 0.0 and shots_out < int(tuning.max_shots) and not is_busy:
		_press_left = 0.0
		_cooldown_left = tuning.blast_cooldown
		fired.emit()
