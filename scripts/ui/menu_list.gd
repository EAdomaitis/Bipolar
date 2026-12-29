class_name MenuList
extends Node2D
## A list of choices, for keyboard or mouse. Used by every menu.
## Items: {"label": text, "act": what Enter does, "value": text shown on the right, "adjust": what
## left and right do, called with -1 or 1, "color": its own color, "line": true for a line above it,
## "flip": true when it only turns on and off, so a click on its name turns it too,
## "rank": a place, in a column of its own ("" leaves it empty), "tag": small words after the label, "band": true to shade the row}. "label" and "value" can also be functions that return text.

signal backed

const ROW := 20.0
const LETTER := 2.0
## Letters kept for a value that can be changed, so its arrows stay put while the number gets longer or shorter.
const ROOM := 4
const QUIET := Color("a89fd0")
## Where names start in a list with places, counted from its left side.
const RANKS := 40.0

var items: Array[Dictionary] = []
var picked := 0
## Width of the whole list. Values line up on its right side.
var wide := 200.0
## Ignore presses for this long, so a jump at the finish does not pick something.
var wait := 0.0
var row := ROW
var letter := LETTER
var _time := 0.0
var _nudge := 0.0
## Which way the stick was last pushed. A stick reports many times per push, and only the first counts.
static var _stick := Vector2i.ZERO


func show_items(new_items: Array[Dictionary], first := 0, hold := 0.0) -> void:
	items = new_items
	picked = clampi(first, 0, maxi(items.size() - 1, 0))
	wait = hold
	visible = true
	queue_redraw()


func _process(delta: float) -> void:
	wait -= delta
	_time += delta
	_nudge = move_toward(_nudge, 0.0, delta * 7.0)
	if is_visible_in_tree():
		queue_redraw()


static func _text(value: Variant) -> String:
	return (value.call() if value is Callable else str(value)).to_upper()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or items.is_empty() or wait > 0.0:
		return
	if event is InputEventMouse:
		_point(event)
		return
	var way := direction_of(event)
	if way.y != 0:
		move(way.y)
	elif way.x != 0:
		adjust(way.x)
	elif event.is_action_pressed("ui_accept"):
		accept()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		backed.emit()
	else:
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()


## Arrow keys, a controller's stick or pad, and whatever keys he moves with.
static func direction_of(event: InputEvent) -> Vector2i:
	if event is InputEventJoypadMotion:
		return _stick_push(event)
	if event.is_action_pressed("ui_up", true) or event.is_action_pressed("aim_up", true):
		return Vector2i.UP
	if event.is_action_pressed("ui_down", true) or event.is_action_pressed("move_down", true):
		return Vector2i.DOWN
	if event.is_action_pressed("ui_left", true) or event.is_action_pressed("move_left", true):
		return Vector2i.LEFT
	if event.is_action_pressed("ui_right", true) or event.is_action_pressed("move_right", true):
		return Vector2i.RIGHT
	return Vector2i.ZERO


static func _stick_push(event: InputEventJoypadMotion) -> Vector2i:
	var axis := 0 if event.axis == JOY_AXIS_LEFT_X else 1
	if event.axis not in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		return Vector2i.ZERO
	var before := _stick[axis]
	var far := absf(event.axis_value)
	if far > 0.5:
		_stick[axis] = int(signf(event.axis_value))
	elif far < 0.3:
		_stick[axis] = 0
	var push := Vector2i.ZERO
	if _stick[axis] != before:
		push[axis] = _stick[axis]
	return push


func move(by: int) -> void:
	picked = posmod(picked + by, items.size())
	SoundBoard.menu(self, &"menu_move")
	_nudge = 1.0


func adjust(by: int) -> void:
	if items[picked].has("adjust"):
		items[picked].adjust.call(by)
		SoundBoard.menu(self, &"menu_move")
		_nudge = 1.0


func accept() -> void:
	if items[picked].has("act"):
		SoundBoard.menu(self, &"menu_pick")
		items[picked].act.call()
	else:
		adjust(1)


func _point(event: InputEventMouse) -> void:
	var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
	var over := int(floorf((at.y + 4.0) / row))
	if absf(at.x) > wide * 0.5 + 12.0 or over < 0 or over >= items.size():
		return
	if event is InputEventMouseMotion:
		picked = over
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		picked = over
		if items[over].has("adjust"):
			_click_value(items[over], at.x)
		else:
			accept()
		# The click may have left this screen.
		if is_inside_tree():
			get_viewport().set_input_as_handled()


## Where a value that can be changed sits, arrows included.
func arrows_at(item: Dictionary) -> Rect2:
	var across := PixelLetters.width("< %s >" % " ".repeat(maxi(_text(item.value).length(), ROOM)), letter)
	return Rect2(wide * 0.5 - across, items.find(item) * row, across, 7.0 * letter)


## The left half of the value turns it down and the right half turns it up. A click on the name only picks the row.
func _click_value(item: Dictionary, x: float) -> void:
	var place := arrows_at(item)
	if x >= place.position.x - 2.0 * 6.0 * letter:
		adjust(-1 if x < place.get_center().x else 1)
	elif item.get("flip", false):
		adjust(1)
	elif item.has("act"):
		accept()


func _draw_value(item: Dictionary, value: String, is_picked: bool, color: Color) -> void:
	var place := arrows_at(item)
	var arrow := color if is_picked else Color(color, 0.5)
	PixelLetters.draw_shaded(self, "<", place.position, letter, arrow)
	PixelLetters.draw_shaded(self, ">", Vector2(place.end.x - PixelLetters.width(">", letter), place.position.y), letter, arrow)
	PixelLetters.draw_centered(self, value, Vector2(place.get_center().x, place.position.y), letter, color)


func _draw() -> void:
	for i in items.size():
		var item := items[i]
		var is_picked := i == picked
		var y := i * row
		var color: Color = Color.WHITE if is_picked else item.get("color", QUIET)
		if item.get("band", false):
			draw_rect(Rect2(-wide * 0.5 - 10.0, y - (row - 7.0 * letter) * 0.5, wide + 20.0, row), Color(QUIET, 0.08))
		if item.get("line", false):
			draw_rect(Rect2(-wide * 0.5, y - 4.0, wide, 1.0), Color(QUIET, 0.4))
		var label := _text(item.label)
		if is_picked:
			var glow: Color = KelvinState.COLORS[KelvinState.FLOW]
			var out := wide * 0.5 + 10.0 + _nudge * 4.0
			var tall := 7.0 * letter + 6.0
			draw_polygon(PackedVector2Array([Vector2(-out, y - 3), Vector2(0, y - 3), Vector2(0, y - 3 + tall), Vector2(-out, y - 3 + tall)]),
					PackedColorArray([Color(KelvinState.COLORS[KelvinState.ICE], 0.0), Color(glow, 0.38), Color(glow, 0.38), Color(KelvinState.COLORS[KelvinState.ICE], 0.0)]))
			draw_polygon(PackedVector2Array([Vector2(0, y - 3), Vector2(out, y - 3), Vector2(out, y - 3 + tall), Vector2(0, y - 3 + tall)]),
					PackedColorArray([Color(glow, 0.38), Color(KelvinState.COLORS[KelvinState.FIRE], 0.0), Color(KelvinState.COLORS[KelvinState.FIRE], 0.0), Color(glow, 0.38)]))
		if not item.has("value"):
			PixelLetters.draw_centered(self, label, Vector2(0, y), letter, color)
			continue
		var value := _text(item.value)
		var left := -wide * 0.5
		if item.has("rank"):
			var rank := _text(item.rank)
			PixelLetters.draw_shaded(self, rank, Vector2(left + RANKS - 14.0 - PixelLetters.width(rank, letter), y), letter, color)
			left += RANKS
		PixelLetters.draw_shaded(self, label, Vector2(left, y), letter, color)
		if item.has("tag"):
			PixelLetters.draw_shaded(self, _text(item.tag), Vector2(left + PixelLetters.width(label, letter) + 12.0, y + 7.0 * (letter - 1.0) * 0.5), 1.0, Color(color, 0.75))
		if item.has("adjust"):
			_draw_value(item, value, is_picked, KelvinState.BRIGHT[KelvinState.FIRE] if is_picked else color)
			continue
		PixelLetters.draw_shaded(self, value, Vector2(wide * 0.5 - PixelLetters.width(value, letter), y), letter, KelvinState.BRIGHT[KelvinState.FIRE] if is_picked else color)
