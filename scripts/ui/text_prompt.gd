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
	if TouchControls.is_on and OS.has_feature("web"):
		_ask_phone.call_deferred()


## A phone has no keyboard until something asks for one, so the browser asks for the words.
func _ask_phone() -> void:
	var words: Variant = JavaScriptBridge.eval("window.prompt(%s, %s)" % [JSON.stringify(_title), JSON.stringify(_text)], true)
	if words is String:
		_text = ""
		for letter: String in words.to_upper():
			_add(letter)
		_finish(true)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.pressed:
			_type(event)
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT and at.y > 14.0 and at.y < 50.0 and absf(at.x) < WIDE * 0.5:
			_finish(at.x < 0.0)


func _finish(is_done: bool) -> void:
	visible = false
	if is_done:
		answered.emit(_text.strip_edges())
	else:
		cancelled.emit()


## Braces and underscores are for key names on signs.
func _add(letter: String) -> void:
	if (PixelLetters.GLYPHS.has(letter) or letter in "{}_") and _text.length() < _most:
		_text += letter


func _type(event: InputEventKey) -> void:
	match event.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			_finish(true)
		KEY_ESCAPE:
			_finish(false)
		KEY_BACKSPACE:
			_text = "" if event.is_command_or_control_pressed() else _text.left(-1)
		_:
			var letter := char(event.unicode).to_upper() if event.unicode > 0 else ""
			if letter != "" and not event.is_command_or_control_pressed():
				_add(letter)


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
	PixelLetters.draw_centered(self, TouchControls.hint("ENTER  DONE      ESC  CANCEL", "DONE            CANCEL"), Vector2(0, 26), 1.0, MenuList.QUIET)
