class_name TemperatureMeter
extends Node2D
## The temperature bar: five steps from frozen solid to overheated, with Kelvin's marker on it.
## Shows whatever step it is given. It holds no rules.

const ART := preload("res://art/sprites/thermal_meter.png")
const SCALE := 0.4
## Where the five steps sit in the picture.
const STEPS := [84.0, 203.0, 320.0, 438.0, 560.0]
const LINE_Y := 107.0

var step := 3
## How far a held dash is toward its next step, from -1 to 1. The marker creeps to show it coming.
var lean := 0.0
var _shown := 3.0
var _bump := 0.0
var _time := 0.0


func set_step(value: int) -> void:
	if value != step:
		_bump = 1.0
	step = clampi(value, KelvinState.FROZEN, KelvinState.OVERHEATED)


func _process(delta: float) -> void:
	_time += delta
	_shown = lerpf(_shown, clampf(step + lean * 0.6, 1.0, 5.0), 1.0 - exp(-16.0 * delta))
	_bump = move_toward(_bump, 0.0, delta * 2.6)
	queue_redraw()


## Drawn around its own top center.
func _draw() -> void:
	var size := ART.get_size() * SCALE
	var left := Vector2(-size.x * 0.5, 0)
	draw_texture_rect(ART, Rect2(left, size), false)
	var low := clampi(int(_shown), 1, 4)
	var along := lerpf(STEPS[low - 1], STEPS[low], _shown - low)
	var at := left + Vector2(along, LINE_Y) * SCALE
	var danger := step == KelvinState.FROZEN or step == KelvinState.OVERHEATED
	var state := KelvinState.at_step(step)
	var bright: Color = KelvinState.BRIGHT[state]
	var ring := (15.0 if danger else 9.5) + _bump * 7.0 + sin(_time * 5.0) * 0.6
	draw_circle(at, ring + 3.0, Color(KelvinState.COLORS[state], 0.25 + _bump * 0.35))
	draw_arc(at, ring, 0.0, TAU, 40, Color.WHITE, 2.0)
	var tip := at + Vector2(0, -ring - 2.0)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-5, -7), tip + Vector2(5, -7)]), Color.WHITE)
	var label: String = KelvinState.LABELS[state]
	if danger:
		label = "FROZEN SOLID" if step == KelvinState.FROZEN else "OVERHEATED"
	var letter := 1.5 + _bump * 0.25
	var place := Vector2(-PixelLetters.width(label, letter) * 0.5, 70.0)
	PixelLetters.draw(self, label, place + Vector2(1, 1), letter, Color("0d0720"))
	PixelLetters.draw(self, label, place, letter, bright)
