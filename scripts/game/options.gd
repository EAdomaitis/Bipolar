class_name Options
extends RefCounted
## Settings that last between sessions. Music settings live in MusicSettings.

## Tests point this at a file of their own.
static var save_path := "user://options.json"
## What can be given another key, in the order shown.
const ACTIONS := {
	"move_left": "Move left", "move_right": "Move right", "jump": "Jump", "move_down": "Down", "aim_up": "Aim up",
	"dash": "Dash", "attack": "Shoot", "turbo": "Turbo shots", "rebound": "Rebound", "reset_room": "Restart",
}
## Added later than the rest, so its usual key and button make way for whatever the player had already chosen.
const YIELDS := "turbo"
## A second set of keys beside the arrows and Z, X, C, for hands that expect WASD.
const MORE_KEYS := {
	"move_left": KEY_A, "move_right": KEY_D, "move_down": KEY_S, "aim_up": KEY_W,
	"jump": KEY_SPACE, "attack": KEY_J, "dash": KEY_K, "rebound": KEY_L, "turbo": KEY_I,
}
## A and S have two jobs. They steer for someone who moves with WASD, and are turbo and rebound for someone on the arrows.
const SHARED := {KEY_A: ["move_left", "turbo"], KEY_S: ["move_down", "rebound"]}
## Triggers are numbered from here, after all the buttons.
const TRIGGERS := 1000
const BUTTON_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_BACK: "BACK",
	JOY_BUTTON_LEFT_STICK: "L STICK", JOY_BUTTON_RIGHT_STICK: "R STICK", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "D-PAD UP", JOY_BUTTON_DPAD_DOWN: "D-PAD DOWN", JOY_BUTTON_DPAD_LEFT: "D-PAD LEFT", JOY_BUTTON_DPAD_RIGHT: "D-PAD RIGHT",
	TRIGGERS + JOY_AXIS_TRIGGER_LEFT: "LT", TRIGGERS + JOY_AXIS_TRIGGER_RIGHT: "RT",
}

## Things that are either on or off.
static var switches := {"fullscreen": false, "show_timer": true, "show_trace": true, "show_hitboxes": false, "effects": true, "open_all": false, "count_plays": true, "knows_cracks": false, "knows_controls": false, "fast_bot": false}
## The name on levels the player builds. "" until they give one.
static var maker := ""
## Whose times the player compares theirs with: a creator, a bot or "online:<name>". "" until they pin someone.
static var pinned := ""
static var shake := 100.0
## Volume of the sound effects. Music has its own.
static var sounds := 70.0
## Action name to key code. Only the main key changes. Any others keep working.
static var keys := {}
## Action name to controller button. See button_code().
static var buttons := {}
## True while the player steers with WASD. Pressing an arrow key in a level turns it off, and W or D turns it on again.
static var is_wasd := true
static var _is_loaded := false
static var _defaults := {}
## Actions whose trigger is still squeezed.
static var _held := {}


static func load_saved(path := save_path) -> void:
	if _is_loaded:
		return
	_is_loaded = true
	# Phones start with the lighter picture. It can be turned back on in Settings.
	switches.effects = not TouchControls.is_phone()
	for action: String in ACTIONS if _defaults.is_empty() else []:
		_defaults[action] = InputMap.action_get_events(action)
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if data is Dictionary:
		for key: String in switches:
			if data.get(key) is bool:
				switches[key] = data[key]
		var value: Variant = data.get("shake")
		if value is float and is_finite(value):
			shake = clampf(value, 0.0, 100.0)
		maker = MyLevels.clean_name(str(data.get("maker", "")))
		pinned = Records.clean_pin(str(data.get("pinned", "")))
		value = data.get("sounds")
		if value is float and is_finite(value):
			sounds = clampf(value, 0.0, 100.0)
		if data.get("keys") is Dictionary:
			for action: Variant in data.keys:
				if action in ACTIONS and data.keys[action] is float:
					keys[action] = int(data.keys[action])
		if data.get("buttons") is Dictionary:
			for action: Variant in data.buttons:
				if action in ACTIONS and data.buttons[action] is float and _is_button(data.buttons[action]):
					buttons[action] = int(data.buttons[action])
	_apply_all()
	apply_window()


static func save(path := save_path) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(switches.merged({"maker": maker, "pinned": pinned, "shake": shake, "sounds": sounds, "keys": keys, "buttons": buttons}), "\t"))


static func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var wanted := DisplayServer.WINDOW_MODE_FULLSCREEN if switches.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	var now := DisplayServer.window_get_mode()
	if switches.fullscreen != (now == DisplayServer.WINDOW_MODE_FULLSCREEN):
		DisplayServer.window_set_mode(wanted)


## Gives an action a new main key. Returns the name of another action already using it, or "".
static func set_key(action: String, code: Key) -> String:
	var event := InputEventKey.new()
	event.physical_keycode = code
	var taken := _user_of(event, action)
	if taken == "":
		keys[action] = int(code)
		_apply_all()
	return taken


## Watches which hand steers, so A and S do what that hand expects. Returns true when it changed.
static func watch_keys(event: InputEvent) -> bool:
	if not event is InputEventKey or not event.pressed or event.is_echo():
		return false
	var wasd := is_wasd
	if event.physical_keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		wasd = false
	elif event.physical_keycode in [KEY_W, KEY_D] and (event.is_action("aim_up") or event.is_action("move_right")):
		wasd = true
	if wasd == is_wasd:
		return false
	is_wasd = wasd
	for code: Key in SHARED:
		if Input.is_physical_key_pressed(code):
			for action: String in SHARED[code]:
				Input.action_release(action)
	_apply_all()
	return true


## The same for a controller button or trigger, numbered as button_code() does.
static func set_button(action: String, code: int) -> String:
	var taken := _user_of(_button_event(code), action)
	if taken == "":
		buttons[action] = code
		_apply(action)
	return taken


static func reset_keys() -> void:
	keys.clear()
	buttons.clear()
	_apply_all()


static func _user_of(event: InputEvent, except: String) -> String:
	for other: String in ACTIONS:
		if other == except:
			continue
		if event is InputEventKey:
			# The second set of keys makes way for whatever the player chooses, so only main keys are ever in use.
			if other == YIELDS and not keys.has(YIELDS):
				continue
			if _main_key(other) == event.physical_keycode:
				return ACTIONS[other]
		elif not (other == YIELDS and not buttons.has(YIELDS)) and InputMap.action_has_event(other, event):
			return ACTIONS[other]
	return ""


static func _main_key(action: String) -> int:
	if keys.has(action):
		return keys[action]
	for event: InputEvent in _defaults[action]:
		if event is InputEventKey:
			return event.physical_keycode
	return KEY_NONE


static func _apply_all() -> void:
	for action: String in ACTIONS:
		_apply(action)


## The keys an action has now, the one to show first.
static func _keys_of(action: String) -> Array[int]:
	if keys.has(action):
		return [int(keys[action])]
	var found: Array[int] = [_main_key(action)]
	if MORE_KEYS.has(action):
		found.append(MORE_KEYS[action])
		if is_wasd:
			found.reverse()
	return found.filter(func(code: int) -> bool:
		if keys.values().any(func(own: Variant) -> bool: return int(own) == code):
			return false
		if not SHARED.has(code):
			return true
		var steers: String = SHARED[code][0]
		return (action == steers) == (is_wasd and not keys.has(steers)))


## The usual controls, with the player's own key and button in place of the main ones.
static func _apply(action: String) -> void:
	_fill(action)
	if action != YIELDS:
		_fill(YIELDS)


static func _fill(action: String) -> void:
	var own_button := buttons.has(action)
	InputMap.action_erase_events(action)
	for code in _keys_of(action):
		var event := InputEventKey.new()
		event.physical_keycode = code as Key
		# Any keyboard, like the usual keys, so the two can be compared.
		event.device = -1
		InputMap.action_add_event(action, event)
	for event: InputEvent in _defaults[action]:
		if event is InputEventKey:
			continue
		if own_button and button_code(event) >= 0:
			event = _button_event(buttons[action])
			own_button = false
		elif action == YIELDS and _user_of(event, YIELDS) != "":
			continue
		InputMap.action_add_event(action, event)


## One number for any controller button or trigger, or -1. The stick always moves Kelvin, so it does not count.
static func button_code(event: InputEvent) -> int:
	if event is InputEventJoypadButton:
		return event.button_index
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		return TRIGGERS + event.axis
	return -1


## Whether this event is a new press of an action. A trigger sends a stream of events while it is squeezed, and only the first counts.
static func is_press(event: InputEvent, action: String) -> bool:
	if not event.is_action_pressed(action):
		return false
	if not event is InputEventJoypadMotion:
		return true
	if _held.has(action):
		return false
	_held[action] = true
	var tree: SceneTree = Engine.get_main_loop()
	if not tree.process_frame.is_connected(_watch_held):
		tree.process_frame.connect(_watch_held)
	return true


## Lets go of each trigger once the player does, whichever menu is open by then.
static func _watch_held() -> void:
	for action: String in _held.keys():
		if not Input.is_action_pressed(action):
			_held.erase(action)
	if _held.is_empty():
		(Engine.get_main_loop() as SceneTree).process_frame.disconnect(_watch_held)


static func _is_button(code: float) -> bool:
	return (code >= 0.0 and code < JOY_BUTTON_MAX) or int(code) in [TRIGGERS + JOY_AXIS_TRIGGER_LEFT, TRIGGERS + JOY_AXIS_TRIGGER_RIGHT]


static func _button_event(code: int) -> InputEvent:
	if code >= TRIGGERS:
		var pull := InputEventJoypadMotion.new()
		pull.axis = (code - TRIGGERS) as JoyAxis
		pull.axis_value = 1.0
		pull.device = -1
		return pull
	var event := InputEventJoypadButton.new()
	event.button_index = code as JoyButton
	event.device = -1
	return event


## An action's main controller button, by its Xbox name.
## True when no action uses this controller button.
static func is_free(code: int) -> bool:
	return _user_of(_button_event(code), "") == ""


static func button_name(action: String) -> String:
	for event in InputMap.action_get_events(action):
		var code := button_code(event)
		if code >= 0:
			return BUTTON_NAMES.get(code, "BUTTON %d" % code)
	return ""


## Signs name actions in braces, such as {jump}, so they always show the player's own key, or the button on the screen.
static func fill_keys(text: String) -> String:
	# The first sign about shooting also tells of turbo. The level files stay as they are, or their times would be cleared.
	if RegEx.create_from_string("^SHOOT +\\{attack\\}$").search(text) != null and (TouchControls.is_on or key_names(YIELDS) != ""):
		text += "\nTAP {turbo} TO KEEP FIRING" if TouchControls.is_on else "\nHOLD {turbo} TO KEEP FIRING"
	var on_pad := HoldRestart.is_on_pad() and not TouchControls.is_on
	if on_pad:
		text = text.replace("{move_left} / {move_right}", "LEFT STICK")
	for action: String in ACTIONS:
		if on_pad and button_name(action) != "":
			text = text.replace("{%s}" % action, button_name(action))
		if TouchControls.is_on:
			# "JUMP  {jump}" would read "JUMP  JUMP".
			text = RegEx.create_from_string("(?m)^%s +\\{%s\\}" % [TouchControls.NAMES[action], action]).sub(text, TouchControls.NAMES[action] + " BUTTON")
		if text.contains("{%s}" % action):
			text = text.replace("{%s}" % action, TouchControls.NAMES[action] if TouchControls.is_on else key_names(action).get_slice(" / ", 0))
	return text


## "A / LEFT" for a list of an action's keys.
static func key_names(action: String) -> String:
	var names: Array[String] = []
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			names.append(OS.get_keycode_string(event.physical_keycode).to_upper())
	return " / ".join(names)
