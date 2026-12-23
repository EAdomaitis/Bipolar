class_name Temperature
extends RefCounted
## Kelvin's temperature: health, power and state in one number from 1 to 5.
## Only rules live here. The player moves by it, and the bar and art show it.
##
## Flow State is the goal. Using ice or fire carries him back to it: at once for a tapped dash,
## or after `interval` seconds of holding. There the power ends, and holding on costs nothing.

## `cause` is &"move" for a dash's cost, &"absorb" for a rebound, or &"set" for a reset.
signal changed(step: int, cause: StringName)
signal died(step: int)

const START := 3
## Letting go this soon after a rebound costs nothing, so a held key can be lifted and pressed again.
const FREE_RELEASE := 0.25

var step := START
## The power in use. It always matches his state, and is Flow when there is none.
var element := KelvinState.FLOW
var _held := 0.0
var _interval := 2.0
var _is_carried := false


func state() -> StringName:
	return KelvinState.at_step(step)


func is_dead() -> bool:
	return step <= KelvinState.FROZEN or step >= KelvinState.OVERHEATED


## True while an ice or fire power is being used.
func is_acting() -> bool:
	return element != KelvinState.FLOW


func set_step(value: int) -> void:
	element = KelvinState.FLOW
	_move_to(value, &"set")


## Starts using the current state's power. `carried` means dash was already held
## when he changed state, rather than pressed for a new dash.
func begin(carried := false) -> void:
	element = state()
	_held = 0.0
	_is_carried = carried


## Starts using the power on purpose, so even a tap costs its step.
## If one is already in use, both share it and its cost.
func commit() -> void:
	if is_acting():
		_is_carried = false
	else:
		begin()


func hold(delta: float, interval: float) -> void:
	if not is_acting():
		return
	_interval = maxf(interval, 0.1)
	_held += delta
	if _held >= _interval - 0.0001:
		_settle()


## Letting go. A short use still costs its one step.
func finish() -> void:
	if is_acting() and not (_is_carried and _held < FREE_RELEASE):
		_settle()
	element = KelvinState.FLOW


## Takes in a target's energy. He counts as being at the step his marker is nearest to,
## so more than halfway back to Flow is Flow.
func absorb(energy: StringName) -> void:
	if energy == KelvinState.FLOW:
		return
	if absf(lean()) >= 0.5:
		_settle()
	_move_to(step + (-1 if energy == KelvinState.ICE else 1), &"absorb")


## How far a held power is toward Flow: 0 to 1, negative when cooling down.
func lean() -> float:
	return _held / _interval * _toward_flow() if is_acting() else 0.0


## Using ice warms him up, and using fire cools him down.
func _toward_flow() -> int:
	return 1 if element == KelvinState.ICE else -1


func _settle() -> void:
	_move_to(step + _toward_flow(), &"move")


func _move_to(value: int, cause: StringName) -> void:
	if is_dead() and cause != &"set":
		return
	step = clampi(value, KelvinState.FROZEN, KelvinState.OVERHEATED)
	if element != state() or is_dead():
		element = KelvinState.FLOW # A power never outlasts its state.
	changed.emit(step, cause)
	if is_dead():
		died.emit(step)
