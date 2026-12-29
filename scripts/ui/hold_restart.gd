class_name HoldRestart
extends Node2D
## Holding the top face button of a controller (Triangle or Y) starts the level over. A ring fills up meanwhile, so
## a slip of the thumb does nothing. If the player gave that button another job, it keeps that one.

signal held
## The player took up a controller or put it down, or moved their hand between WASD and the arrows.
signal hands_changed

const BUTTON := JOY_BUTTON_Y
const TIME := 0.4
## Pressed shorter than this, nothing shows.
const QUIET := 0.06
const SIZE := 15.0

## Whether the player last used a controller. Until they press anything, one that is plugged in counts.
static var _is_on_pad: Variant = null

var _for := -1.0
var _flash := 0.0


static func is_button(event: InputEvent) -> bool:
	return event is InputEventJoypadButton and event.button_index == BUTTON and event.pressed and _is_free(event)


static func _is_free(event: InputEvent) -> bool:
	return not Options.ACTIONS.keys().any(func(action: String) -> bool: return event.is_action(action))


## Whether the player is holding a controller, as far as anyone can tell.
static func is_on_pad() -> bool:
	if _is_on_pad == null:
		return DisplayServer.get_name() != "headless" and not Input.get_connected_joypads().is_empty()
	return _is_on_pad


## How to start over, in the words of whatever the player is holding. Empty on a touch screen, which has the pause button.
static func hint() -> String:
	if TouchControls.is_on:
		return ""
	if is_on_pad():
		return "HOLD %s TO RETRY" % Options.BUTTON_NAMES[BUTTON] if Options.is_free(BUTTON) else "%s TO RETRY" % Options.button_name("reset_room")
	return "%s TO RETRY" % Options.key_names("reset_room").get_slice(" / ", 0)


func _input(event: InputEvent) -> void:
	var before := is_on_pad()
	if event is InputEventJoypadButton or event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		_is_on_pad = true
	elif event is InputEventKey:
		_is_on_pad = false
	if Options.watch_keys(event) or is_on_pad() != before:
		hands_changed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if is_button(event):
		_for = 0.0
	elif event is InputEventJoypadButton and event.button_index == BUTTON:
		_for = -1.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED: # Letting go while paused is never seen.
		_for = -1.0


func _process(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 3.0)
	if _for >= 0.0:
		_for += delta
		if _for >= TIME:
			_for = -1.0
			_flash = 1.0
			held.emit()
	queue_redraw()


func _draw() -> void:
	var at := Vector2(get_viewport_rect().size.x * 0.5, 84.0)
	if _flash > 0.0:
		draw_arc(at, SIZE + (1.0 - _flash) * 26.0, 0, TAU, 40, Color(1, 1, 1, _flash), 3.0 * _flash)
	if _for < QUIET:
		return
	var part := clampf((_for - QUIET) / (TIME - QUIET), 0.0, 1.0)
	draw_circle(at, SIZE + 4.0, Color(0.05, 0.03, 0.12, 0.8))
	draw_arc(at, SIZE, 0, TAU, 40, Color(MenuList.QUIET, 0.35), 3.0)
	var color: Color = KelvinState.COLORS[KelvinState.ICE].lerp(KelvinState.COLORS[KelvinState.FIRE], part)
	draw_arc(at, SIZE, -PI * 0.5, -PI * 0.5 + TAU * part, 40, color, 3.0)
	# An arrow going round.
	draw_set_transform(at, TAU * part)
	draw_arc(Vector2.ZERO, 6.5, -PI * 0.3, PI * 1.25, 20, Color.WHITE, 2.0)
	var tip := Vector2.from_angle(-PI * 0.3) * 6.5
	draw_colored_polygon(PackedVector2Array([tip + Vector2(-5.0, -2.0), tip + Vector2(2.5, -4.0), tip + Vector2(1.5, 3.5)]), Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	PixelLetters.draw_centered(self, "RESTART", at + Vector2(0, 24), 1.0, Color.WHITE)
