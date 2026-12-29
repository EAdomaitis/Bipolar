class_name ControlsCard
extends Node2D
## The first screen says the game is made for a controller, and shows each move on a controller and on the keys, or on
## a phone, at the same moment. (0, 0) is the middle of the screen, at Kelvin's feet.

const EVERY := 1.15
const DARK := Color(0.05, 0.03, 0.12, 0.92)
const EDGE := Color(0.62, 0.58, 0.82)
## What each move lights up: a spot on the controller, the keys, and its color.
const MOVES := [
	{"name": "MOVE", "pad": "stick", "keys": ["A", "D"], "state": KelvinState.FLOW},
	{"name": "JUMP", "pad": "A", "keys": ["SPACE"], "state": KelvinState.ICE},
	{"name": "DASH", "pad": "RT", "keys": ["K"], "state": KelvinState.FIRE},
	{"name": "SHOOT", "pad": "X", "keys": ["J"], "state": KelvinState.ICE},
	{"name": "REBOUND", "pad": "B", "keys": ["L"], "state": KelvinState.FIRE},
]
const PAD_BUTTONS := {"A": Vector2(37, 9), "B": Vector2(48, -2), "X": Vector2(26, -2), "Y": Vector2(37, -13)}
const KEYS := {"W": Vector2(-62, -22), "A": Vector2(-81, -3), "S": Vector2(-62, -3), "D": Vector2(-43, -3),
	"J": Vector2(18, -3), "K": Vector2(37, -3), "L": Vector2(56, -3), "SPACE": Vector2(-12, 17)}

var _clock := 0.0


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


## 1 at the press, fading until the next move.
func _push() -> float:
	return pow(1.0 - fmod(_clock, EVERY) / EVERY, 1.6)


func _draw() -> void:
	var come := ease(clampf(_clock / 0.45, 0.0, 1.0), 0.3)
	var move: Dictionary = MOVES[int(_clock / EVERY) % MOVES.size()]
	var color: Color = KelvinState.COLORS[move.state]
	_pad(Vector2(-172 - 60 * (1.0 - come), -62), move, color, come)
	if TouchControls.is_on:
		_phone(Vector2(172 + 60 * (1.0 - come), -62), move, color, come)
	else:
		_keys(Vector2(178 + 60 * (1.0 - come), -62), move, color, come)
	# The move's name jumps out under both.
	var grow := 2.0 if fmod(_clock, EVERY) > 0.07 else 3.0
	for x: float in [-172.0, 172.0]:
		PixelLetters.draw_centered(self, move.name, Vector2(x, -14 - (grow - 2.0) * 3.0), grow, Color(color.lightened(0.35 + 0.4 * _push()), come))
	draw_rect(Rect2(-190, 20, 380, 41), Color(DARK, 0.8 * come))
	PixelLetters.draw_centered(self, "MADE FOR A CONTROLLER", Vector2(0, 26), 2.0, Color(1, 1, 1, come))
	var ready := not Input.get_connected_joypads().is_empty()
	var other := "YOURS IS READY" if ready else TouchControls.hint("NO CONTROLLER? THE KEYBOARD WORKS TOO", "NO CONTROLLER? TOUCH WORKS TOO")
	PixelLetters.draw_centered(self, other, Vector2(0, 47), 1.0, Color(KelvinState.BRIGHT[KelvinState.ICE if ready else KelvinState.FIRE], come))


func _box(rect: Rect2, fill: Color, edge: Color) -> void:
	# Cut corners, like the rest of the menus.
	draw_rect(rect.grow_individual(-2, 0, -2, 0), edge)
	draw_rect(rect.grow_individual(0, -2, 0, -2), edge)
	draw_rect(rect.grow_individual(-2, -1, -2, -1), fill)
	draw_rect(rect.grow_individual(-1, -2, -1, -2), fill)


func _ring(at: Vector2, size: float, color: Color) -> void:
	var push := _push()
	draw_arc(at, size + (1.0 - push) * 16.0, 0, TAU, 28, Color(color, push * 0.8), 1.0 + 2.0 * push)


## The same for keys and triggers, which are not round.
func _burst(rect: Rect2, color: Color) -> void:
	var push := _push()
	draw_rect(rect.grow(1.0 + (1.0 - push) * 9.0), Color(color, push * 0.8), false, 1.0 + push)


func _pad(at: Vector2, move: Dictionary, color: Color, come: float) -> void:
	var push := _push()
	var edge := Color(EDGE, come)
	for side: float in [-1.0, 1.0]:
		var is_down: bool = side > 0 and move.pad == "RT"
		_box(Rect2(at + Vector2(side * 38 - 16, -42 + (4.0 * push if is_down else 0.0)), Vector2(32, 17)), color if is_down else DARK, edge)
		draw_circle(at + Vector2(side * 47, 16), 21, edge)
	_box(Rect2(at + Vector2(-64, -27), Vector2(128, 47)), DARK, edge)
	for side: float in [-1.0, 1.0]:
		draw_circle(at + Vector2(side * 47, 16), 19.5, Color(DARK, 1.0))
	draw_rect(Rect2(at + Vector2(-62, -25), Vector2(124, 30)), Color(DARK, 1.0))
	if move.pad == "RT":
		_burst(Rect2(at + Vector2(22, -42), Vector2(32, 17)), color)
	var stick := at + Vector2(-37, -2)
	draw_circle(stick, 13, Color(EDGE, 0.35 * come))
	var lean := Vector2(sin(_clock * TAU / EVERY) * 6.0, 0) if move.pad == "stick" else Vector2.ZERO
	draw_circle(stick + lean, 9, color if move.pad == "stick" else edge)
	draw_circle(stick + lean + Vector2(-2, -2), 4, Color(1, 1, 1, 0.35 * come))
	for letter: String in PAD_BUTTONS:
		var spot: Vector2 = at + PAD_BUTTONS[letter]
		var is_on: bool = move.pad == letter
		draw_circle(spot, 7.0 - (1.5 * push if is_on else 0.0), color if is_on else Color(EDGE, 0.35 * come))
		PixelLetters.draw_centered(self, letter, spot + Vector2(0, -3), 1.0, Color(1, 1, 1, come))
		if is_on:
			_ring(spot, 8, color)


func _keys(at: Vector2, move: Dictionary, color: Color, come: float) -> void:
	for key: String in KEYS:
		var wide := 66.0 if key == "SPACE" else 17.0
		var is_on: bool = key in move.keys
		# A and D take turns.
		if is_on and move.keys.size() > 1:
			is_on = (sin(_clock * TAU / EVERY) < 0.0) == (key == "A")
		var spot: Vector2 = at + KEYS[key] + Vector2(0, 2.0 if is_on else 0.0)
		if not is_on:
			draw_rect(Rect2(spot + Vector2(-wide * 0.5 + 2, 8), Vector2(wide - 4, 3)), Color(EDGE, 0.45 * come))
		_box(Rect2(spot - Vector2(wide, 17) * 0.5, Vector2(wide, 17)), Color(color, come) if is_on else DARK, Color(EDGE, come))
		PixelLetters.draw_centered(self, key, spot + Vector2(0, -3), 1.0, Color(1, 1, 1, come))
		if is_on:
			_burst(Rect2(spot - Vector2(wide, 17) * 0.5, Vector2(wide, 17)), color)


func _phone(at: Vector2, move: Dictionary, color: Color, come: float) -> void:
	_box(Rect2(at - Vector2(62, 32), Vector2(124, 62)), DARK, Color(EDGE, come))
	var spots := {"MOVE": Vector2(-38, 12), "JUMP": Vector2(44, 16), "DASH": Vector2(24, 18), "SHOOT": Vector2(28, -2), "REBOUND": Vector2(46, -8)}
	for act: String in spots:
		var is_on: bool = act == move.name
		var spot: Vector2 = at + spots[act]
		draw_circle(spot, 11.0 if act == "MOVE" else 8.0, color if is_on else Color(EDGE, 0.35 * come))
		if is_on:
			_ring(spot, 10, color)
