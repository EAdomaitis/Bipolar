class_name SettingsPage
extends Node2D
## Settings and controls. Opened from the title and from the pause menu.

signal closed

const PICK := "PICK ONE, THEN PRESS ITS NEW KEY OR CONTROLLER BUTTON"
## Letters across, so the keys and the buttons line up in two columns.
const KEY_WIDE := 10
const BUTTON_WIDE := 11

var _list := MenuList.new()
var _music: MusicReactor
var _heading := "SETTINGS"
var _note := ""
## The action waiting for a new key or button, or "".
var _waiting := ""


func setup(music: MusicReactor) -> void:
	_music = music
	_list.wide = 330.0
	_list.row = 19.0
	add_child(_list)
	_list.backed.connect(_back)
	open()


func open() -> void:
	visible = true
	_show_main()


func _back() -> void:
	_waiting = ""
	if _heading == "SETTINGS":
		Options.save()
		_music.settings.save()
		visible = false
		closed.emit()
	else:
		_show_main()


func _show_main(first := 0) -> void:
	_heading = "SETTINGS"
	_note = ""
	_list.row = 15.4
	_list.letter = 1.5
	var items: Array[Dictionary] = [
		_amount("Music", "volume", 5.0, "%"),
		{"label": "Sounds", "value": func() -> String: return "%d%%" % Options.sounds, "adjust": func(by: int) -> void:
			Options.sounds = clampf(Options.sounds + by * 5.0, 0.0, 100.0)
			SoundBoard.apply_volume()},
		_amount("Glow", "glow", 0.1, "x"),
		_amount("Music reaction", "reaction", 0.1, "x"),
		{"label": "Screen shake", "value": func() -> String: return "%d%%" % Options.shake, "adjust": func(by: int) -> void: Options.shake = clampf(Options.shake + by * 10.0, 0.0, 100.0)},
		_switch("Full screen", "fullscreen", Options.apply_window),
		_switch("Rich visuals", "effects"),
		_switch("Show timer", "show_timer"),
		_switch("Ghost trail", "show_trace"),
		_switch("Show hitboxes", "show_hitboxes"),
		_switch("Open everything", "open_all", func() -> void:
			if not Options.switches.open_all:
				Progress.forget_seen()),
		{"label": "Controls", "act": _show_controls},
		{"label": "Erase my times", "act": _show_erase},
		{"label": "Back", "act": _back},
	]
	_list.position = Vector2(0, 48)
	_list.show_items(items, first)


func _amount(label: String, key: String, step: float, unit: String) -> Dictionary:
	var spec: Dictionary = MusicSettings.SPECS.filter(func(s: Dictionary) -> bool: return s.key == key)[0]
	return {"label": label,
		"value": func() -> String: return ("%d%s" if step >= 1.0 else "%.1f%s") % [_music.settings.get(key), unit],
		"adjust": func(by: int) -> void:
			_music.settings.set(key, clampf(_music.settings.get(key) + by * step, spec.min, spec.max))
			_music.apply_volume()}


func _switch(label: String, key: String, after := Callable()) -> Dictionary:
	return {"label": label, "flip": true, "value": func() -> String: return "On" if Options.switches[key] else "Off",
		"adjust": func(_by: int) -> void:
			Options.switches[key] = not Options.switches[key]
			if after.is_valid():
				after.call()}


func _show_controls(first := 0) -> void:
	_heading = "CONTROLS"
	_note = PICK
	_waiting = ""
	var items: Array[Dictionary] = []
	for action: String in Options.ACTIONS:
		items.append({"label": Options.ACTIONS[action],
			"value": func() -> String: return "Press a key or button" if _waiting == action else Options.key_names(action).rpad(KEY_WIDE) + Options.button_name(action).rpad(BUTTON_WIDE),
			"act": func() -> void:
				_waiting = action
				_note = "ESC OR START TO CANCEL"})
	items.append({"label": "Put them all back", "act": func() -> void:
		Options.reset_keys()
		_note = "ALL KEYS AND BUTTONS ARE BACK TO NORMAL"})
	items.append({"label": "Back", "act": func() -> void: _show_main(11)})
	_list.position = Vector2(0, 54)
	_list.row = 15.6
	_list.letter = 1.5
	_list.show_items(items, first)


func _show_erase() -> void:
	_heading = "ERASE YOUR TIMES?"
	_note = "ALL YOUR BEST TIMES AND GHOSTS. THIS CANNOT BE UNDONE."
	_list.position = Vector2(0, 110)
	_list.show_items([
		{"label": "Keep them", "act": func() -> void: _show_main(12)},
		{"label": "Erase", "act": func() -> void:
			Records.erase_best()
			_show_main(12)
			_note = "YOUR TIMES ARE GONE"},
	])


## Catches the new key before anything else can act on it.
func _input(event: InputEvent) -> void:
	if _waiting == "" or not is_visible_in_tree():
		return
	if Options.button_code(event) >= 0 and event.is_pressed():
		_take_button(Options.button_code(event))
		return
	if not event is InputEventKey or not event.pressed or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	var action := _waiting
	_waiting = ""
	_note = PICK
	if event.physical_keycode == KEY_ESCAPE:
		return
	if event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_note = "ENTER IS KEPT FOR MENUS"
		return
	var taken := Options.set_key(action, event.physical_keycode)
	if taken != "":
		_note = "THAT KEY IS ALREADY " + taken.to_upper()


func _take_button(code: int) -> void:
	get_viewport().set_input_as_handled()
	var action := _waiting
	_waiting = ""
	_note = PICK
	if code in [JOY_BUTTON_START, JOY_BUTTON_GUIDE]:
		return
	var taken := Options.set_button(action, code)
	if taken != "":
		_note = "THAT BUTTON IS ALREADY " + taken.to_upper()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-200, 6, 400, 262), Color(0.05, 0.03, 0.12, 0.72))
	PixelLetters.draw_centered(self, _heading, Vector2(0, 14), 3.0, Color.WHITE)
	if _heading == "CONTROLS":
		var column := PixelLetters.width("A".repeat(KEY_WIDE), _list.letter)
		var left := _list.wide * 0.5 - PixelLetters.width("A".repeat(KEY_WIDE + BUTTON_WIDE), _list.letter)
		PixelLetters.draw_shaded(self, "KEYBOARD", Vector2(left, 40), 1.0, MenuList.QUIET)
		PixelLetters.draw_shaded(self, "CONTROLLER", Vector2(left + column, 40), 1.0, MenuList.QUIET)
	PixelLetters.draw_centered(self, _note, Vector2(0, 250 if _heading != "ERASE YOUR TIMES?" else 74), 1.0, KelvinState.BRIGHT[KelvinState.FIRE])
