class_name TextPrompt
extends Node2D
## Asks for a line of text: a level's name, the maker's name, the words on a sign. Its middle is at `position`.

signal answered(text: String)
signal cancelled

const WIDE := 420.0

var _title := ""
var _text := ""
var _most := 24
var _time := 0.0


func ask(title: String, text := "", most := 24) -> void:
	_title = title.to_upper()
	_text = text.to_upper()
	_most = most
	visible = true
	z_index = 50


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.pressed:
			_type(event)
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()


func _type(event: InputEventKey) -> void:
	match event.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			visible = false
			answered.emit(_text.strip_edges())
		KEY_ESCAPE:
			visible = false
			cancelled.emit()
		KEY_BACKSPACE:
			_text = "" if event.is_command_or_control_pressed() else _text.left(-1)
		_:
			var letter := char(event.unicode).to_upper() if event.unicode > 0 else ""
			# Braces and underscores are for key names on signs.
			if letter != "" and (PixelLetters.GLYPHS.has(letter) or letter in "{}_") and _text.length() < _most and not event.is_command_or_control_pressed():
				_text += letter


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-1000, -1000, 2000, 2000), Color(0.04, 0.02, 0.10, 0.6))
	draw_rect(Rect2(-WIDE * 0.5, -44, WIDE, 88), Color(0.07, 0.05, 0.16, 0.97))
	draw_rect(Rect2(-WIDE * 0.5, -44, WIDE, 88), KelvinState.COLORS[KelvinState.FLOW], false, 1.0)
	PixelLetters.draw_centered(self, _title, Vector2(0, -34), 1.5, Color.WHITE)
	var shown := _text.replace("{", "(").replace("}", ")").replace("_", "-")
	var size := 2.0 if _text.length() < 32 else 1.0
	PixelLetters.draw_centered(self, shown, Vector2(0, -8), size, KelvinState.BRIGHT[KelvinState.ICE])
	if fmod(_time, 0.8) < 0.45:
		draw_rect(Rect2(PixelLetters.width(shown, size) * 0.5 + 3, -9, 2, 9.0 * size), Color.WHITE)
	PixelLetters.draw_centered(self, "ENTER  DONE      ESC  CANCEL", Vector2(0, 26), 1.0, MenuList.QUIET)
