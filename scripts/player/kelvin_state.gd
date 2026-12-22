class_name KelvinState
extends RefCounted
## Names, colors and places on the temperature bar for Kelvin's states.
## Looks only for now: no state changes how he moves until movement is approved.

const FLOW := &"flow"
const ICE := &"ice"
const FIRE := &"fire"
const ALL: Array[StringName] = [FLOW, ICE, FIRE]
const LABELS := {FLOW: "FLOW STATE", ICE: "ICE STATE", FIRE: "FIRE STATE"}
const COLORS := {FLOW: Color("b566ff"), ICE: Color("5cc8ff"), FIRE: Color("ff7a1e")}
const BRIGHT := {FLOW: Color("ecd6ff"), ICE: Color("e4f8ff"), FIRE: Color("ffe07a")}

## Steps on the bar: 1 frozen solid, 2 Ice, 3 Flow, 4 Fire, 5 overheated.
const FROZEN := 1
const OVERHEATED := 5


static func at_step(step: int) -> StringName:
	return ICE if step <= 2 else FIRE if step >= 4 else FLOW


static func step_of(state: StringName) -> int:
	return {ICE: 2, FLOW: 3, FIRE: 4}[state]
