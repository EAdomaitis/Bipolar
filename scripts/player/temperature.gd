class_name Temperature
extends RefCounted
## Kelvin's temperature: health, power and state in one number from 1 to 5.
## Only rules live here. The player moves by it, and the bar and art show it.
##
## Flow State is the goal. A tapped dash is free. Sprinting in Ice or Fire State uses the state's energy up:
## after `interval` seconds of it, all at once or in parts, he is back in Flow. There the power ends, and holding on
## costs nothing. A charged shot uses up all of it at once. Energy that is spent stays spent until his temperature changes.

## `cause` is &"move" for energy sprinted away, &"absorb" for a rebound or hit,
## &"room" for a hot or cold room, or &"set" for a reset.
signal changed(step: int, cause: StringName)
signal died(step: int)

const START := 3

var step := START
## The power in use. It always matches his state, and is Flow when there is none.
var element := KelvinState.FLOW
## Seconds of this state's energy already sprinted away.
var _held := 0.0
var _interval := 2.0
var _drift := 0.0
var _is_fed := false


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


## Starts using the current state's power, with whatever energy is left.
func begin() -> void:
	element = state()


## A hot or cold room pulls him one step (`way` is 1 for hotter, -1 for colder) every `time` seconds.
## Using ice or fire holds it off.
func drift(way: int, delta: float, time: float) -> void:
	if is_dead() or is_acting():
		return
	_drift += way * delta / time
	if absf(_drift) >= 1.0:
		_move_to(step + way, &"room")


## Outside such rooms the pull fades.
func settle_drift(delta: float) -> void:
	_drift = move_toward(_drift, 0.0, delta)


## Where the bar's marker sits between steps, from -1 to 1.
func shown_lean() -> float:
	return clampf(lean() + _drift, -1.0, 1.0)


## Sprinting for `delta` seconds, where `interval` is how long a full state lasts.
func hold(delta: float, interval: float) -> void:
	if not is_acting():
		return
	_interval = maxf(interval, 0.1)
	if _is_fed:
		_is_fed = false
		return
	_held += delta
	if _held >= _interval - 0.0001:
		_settle()


## For this step the power costs nothing. Hot floors call it.
func feed() -> void:
	_is_fed = is_acting()


## Uses the power up at once and returns to Flow State.
func spend() -> void:
	if state() != KelvinState.FLOW and not is_dead():
		_move_to(START, &"move")
	element = KelvinState.FLOW


## Letting go. The energy that is left stays.
func finish() -> void:
	element = KelvinState.FLOW


## Takes in a target's energy. He counts as being at the step his marker is nearest to,
## so more than halfway back to Flow is Flow.
func absorb(energy: StringName) -> void:
	if energy == KelvinState.FLOW:
		return
	if absf(lean()) >= 0.5:
		_settle()
	_move_to(step + (-1 if energy == KelvinState.ICE else 1), &"absorb")


## How far his energy is toward used up: 0 to 1, negative when cooling down from fire.
func lean() -> float:
	return _held / _interval * _toward_flow() if state() != KelvinState.FLOW else 0.0


## Using ice warms him up, and using fire cools him down.
func _toward_flow() -> int:
	return 1 if state() == KelvinState.ICE else -1


func _settle() -> void:
	_move_to(step + _toward_flow(), &"move")


func _move_to(value: int, cause: StringName) -> void:
	if is_dead() and cause != &"set":
		return
	_drift = 0.0
	_held = 0.0
	step = clampi(value, KelvinState.FROZEN, KelvinState.OVERHEATED)
	if element != state() or is_dead():
		element = KelvinState.FLOW # A power never outlasts its state.
	changed.emit(step, cause)
	if is_dead():
		died.emit(step)
