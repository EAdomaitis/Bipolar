class_name KelvinAttack
extends RefCounted
## What the attack button does. Only rules live here; CombatField moves the shots and flames.
##
## Flow State: a press fires a blast, and holding charges a bigger one for release. Both are free.
## Ice and Fire: a press gives a short burst and holding keeps it going. Both use up the state,
## on the same timer as a held dash, so doing both at once never costs double.

signal blasted(is_charged: bool)

## The shortest burst, so a quick tap still does something useful.
const BURST_TIME := 0.25
const EARLY_PRESS := 0.12

var charge := 0.0
## True while the freezing or flame spray is on.
var is_spraying := false
var _burst_left := 0.0
var _press_left := 0.0
var _cooldown_left := 0.0


func reset() -> void:
	charge = 0.0
	is_spraying = false
	_burst_left = 0.0
	_press_left = 0.0


func update(delta: float, controls: PlayerControls, temperature: Temperature, tuning: MovementTuning) -> void:
	_burst_left -= delta
	_cooldown_left -= delta
	_press_left = EARLY_PRESS if controls.attack_pressed else _press_left - delta
	var in_flow := temperature.state() == KelvinState.FLOW
	if _press_left > 0.0 and _cooldown_left <= 0.0:
		_press_left = 0.0
		if in_flow:
			_cooldown_left = tuning.blast_cooldown
			charge = 0.0
			blasted.emit(false)
		else:
			_burst_left = BURST_TIME
			temperature.commit()
	if not in_flow:
		charge = 0.0
	elif controls.attack_held:
		charge += delta
	else:
		if is_charged(tuning):
			blasted.emit(true)
		charge = 0.0
	is_spraying = not in_flow and (controls.attack_held or _burst_left > 0.0)


func is_charged(tuning: MovementTuning) -> bool:
	return charge >= tuning.charge_time
