class_name Options
extends RefCounted
## Settings that last between sessions. Music settings live in MusicSettings.

## Tests point this at a file of their own.
static var save_path := "user://options.json"
## What can be given another key, in the order shown.
const ACTIONS := {
	"move_left": "Move left", "move_right": "Move right", "jump": "Jump", "move_down": "Down", "aim_up": "Aim up",
	"dash": "Dash", "attack": "Shoot", "rebound": "Rebound", "reset_room": "Restart",
}

## Things that are either on or off.
static var switches := {"fullscreen": false, "show_timer": true, "show_trace": true, "effects": true}
static var shake := 100.0
## Volume of the sound effects. Music has its own.
static var sounds := 70.0
## Action name to key code. Only the main key changes. Any others keep working.
static var keys := {}
static var _is_loaded := false
static var _defaults := {}


static func load_saved(path := save_path) -> void:
	if _is_loaded:
		return
	_is_loaded = true
	for action: String in ACTIONS:
		_defaults[action] = InputMap.action_get_events(action)
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if data is Dictionary:
		for key: String in switches:
			if data.get(key) is bool:
				switches[key] = data[key]
		var value: Variant = data.get("shake")
		if value is float and is_finite(value):
			shake = clampf(value, 0.0, 100.0)
		value = data.get("sounds")
		if value is float and is_finite(value):
			sounds = clampf(value, 0.0, 100.0)
		if data.get("keys") is Dictionary:
			for action: Variant in data.keys:
				if action in ACTIONS and data.keys[action] is float:
					keys[action] = int(data.keys[action])
	for action: String in keys:
		_apply_key(action)
	apply_window()


static func save(path := save_path) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(switches.merged({"shake": shake, "sounds": sounds, "keys": keys}), "\t"))


static func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var wanted := DisplayServer.WINDOW_MODE_FULLSCREEN if switches.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	var now := DisplayServer.window_get_mode()
	if switches.fullscreen != (now == DisplayServer.WINDOW_MODE_FULLSCREEN):
		DisplayServer.window_set_mode(wanted)


## Gives an action a new main key. Returns the name of another action already using it, or "".
static func set_key(action: String, code: Key) -> String:
	for other: String in ACTIONS:
		if other != action and InputMap.action_get_events(other).any(func(e: InputEvent) -> bool: return e is InputEventKey and e.physical_keycode == code):
			return ACTIONS[other]
	keys[action] = int(code)
	_apply_key(action)
	return ""


static func reset_keys() -> void:
	keys.clear()
	for action: String in ACTIONS:
		_set_events(action, _defaults[action])


static func _apply_key(action: String) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keys[action] as Key
	_set_events(action, [event] + _defaults[action].slice(1))


static func _set_events(action: String, events: Array) -> void:
	InputMap.action_erase_events(action)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)


## Signs name actions in braces, such as {jump}, so they always show the player's own key.
static func fill_keys(text: String) -> String:
	for action: String in ACTIONS:
		if text.contains("{%s}" % action):
			text = text.replace("{%s}" % action, key_names(action).get_slice(" / ", 0))
	return text


## "A / LEFT" for a list of an action's keys.
static func key_names(action: String) -> String:
	var names: Array[String] = []
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			names.append(OS.get_keycode_string(event.physical_keycode).to_upper())
	return " / ".join(names)
