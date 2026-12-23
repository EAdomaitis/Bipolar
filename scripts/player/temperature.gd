class_name Temperature
extends RefCounted
## Kelvin's temperature: health, power and state in one number from 1 to 5.
## Only rules live here. The player moves by it, and the bar and art show it.
##
## An Ice or Fire dash costs one step toward the other end. Held longer, it costs another
## step every `interval` seconds, and keeps its element until dash is released.

## `cause` is &"move" for a dash's cost, &"absorb" for a rebound, or &"set" for a reset.
signal changed(step: int, cause: StringName)
signal died(step: int)

const START := 3

var step := START
## The element of the dash in use, kept until release even if the state changes.
var element := KelvinState.FLOW
var _held := 0.0
var _next_cost := 0.0
var _has_paid := false


func state() -> StringName:
	return KelvinState.at_step(step)


func is_dead() -> bool:
	return step <= KelvinState.FROZEN or step >= KelvinState.OVERHEATED


## True while an Ice or Fire dash is being used.
func is_acting() -> bool:
	return element != KelvinState.FLOW


func set_step(value: int) -> void:
	element = KelvinState.FLOW
	_move_to(value, &"set")


## Starts a dash in the current state. Flow State dashes are free.
func begin() -> void:
	element = state()
	_held = 0.0
	_next_cost = 0.0
	_has_paid = false


func hold(delta: float, interval: float) -> void:
	if not is_acting():
		return
	_next_cost = maxf(interval, 0.1)
	_held += delta
	if _held >= _next_cost - 0.0001:
		_held = 0.0
		_pay()


## Ends the dash. A short one still costs its one step.
func finish() -> void:
	if not is_acting():
		return
	if not _has_paid:
		_pay()
	element = KelvinState.FLOW


## Takes in a target's energy. A dash that has not been paid for yet is paid first,
## so skating up to an ice moth is not a hidden death.
func absorb(energy: StringName) -> void:
	if energy == KelvinState.FLOW:
		return
	if is_acting() and not _has_paid:
		_held = 0.0
		_pay()
	_move_to(step + (-1 if energy == KelvinState.ICE else 1), &"absorb")


## How far a held dash is toward its next cost: 0 to 1, negative when moving toward cold.
func lean() -> float:
	if not is_acting() or _next_cost <= 0.0:
		return 0.0
	return _held / _next_cost * _cost()


## Ice powers warm him up, and Fire powers cool him down.
func _cost() -> int:
	return 1 if element == KelvinState.ICE else -1


func _pay() -> void:
	_has_paid = true
	_move_to(step + _cost(), &"move")


func _move_to(value: int, cause: StringName) -> void:
	if is_dead() and cause != &"set":
		return
	step = clampi(value, KelvinState.FROZEN, KelvinState.OVERHEATED)
	changed.emit(step, cause)
	if is_dead():
		element = KelvinState.FLOW
		died.emit(step)
