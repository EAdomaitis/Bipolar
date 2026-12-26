class_name TouchControls
extends CanvasLayer
## Buttons on the screen for phones and tablets. They press the same actions as the keyboard, so
## nothing else in the game needs to know. The first touch shows them, and a key or controller hides them.
## Each screen says what it needs through a touch_mode() function.

enum Mode {
	NONE, ## A menu, where he taps the choices themselves.
	BACK, ## Only a way back.
	WATCH, ## Watching a ghost: pause, and left and right for the speed.
	PLAY,
}

## What signs call each action when there are no keys.
const NAMES := {
	"move_left": "LEFT", "move_right": "RIGHT", "move_down": "DOWN", "aim_up": "UP",
	"jump": "JUMP", "dash": "DASH", "attack": "SHOOT", "turbo": "TURBO", "rebound": "REBOUND", "reset_room": "RESTART",
}
## Fingers press this much beyond a button's edge.
const REACH := 1.3
const PAD := 46.0
## How far the thumb moves before it counts.
const PAD_DEAD := 9.0
## Room the buttons in the corner take from the words there.
const CORNER := 78.0
const DARK := Color(0.05, 0.03, 0.12)

## True once the player touches the screen. False again after a key or controller button.
static var is_on := is_phone()
static var _made: TouchControls

## Where each finger is, by its number: {"at": where, "pad": whether it steers}.
var fingers := {}
var _face := Node2D.new()
var _turn_notice := Control.new()
var _held := {}
## Turbo stays on after one tap, since the same thumb also has to jump and dash.
var _is_turbo := false
## How far in each button is pressed, from 0 to 1, and the ring that leaves it.
var _press := {}
var _ring := {}
var _pad_at := Vector2.ZERO
var _lean := Vector2.ZERO
var _time := 0.0
var _show := 0.0
var _mode := Mode.NONE
var _scene: Node
## The frame in which a tap went to a menu, so the same tap does not also press a button.
var _menu_tap := -1


## Every screen calls this. The buttons are made once and stay while screens change.
static func join(tree: SceneTree) -> void:
	if not is_instance_valid(_made):
		_made = TouchControls.new()
		tree.root.add_child.call_deferred(_made)


static func is_phone() -> bool:
	return OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")


## Help at the bottom of a screen: one line for keys, another for fingers.
static func hint(keys: String, touch: String) -> String:
	return touch if is_on else keys


## How far words in the top left corner move over, to leave room for `wide` of buttons.
static func corner(wide := CORNER) -> float:
	return wide if is_on else 0.0


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_face)
	_face.draw.connect(_draw_buttons)
	_turn_notice.set_anchors_preset(Control.PRESET_FULL_RECT)
	_turn_notice.draw.connect(_draw_turn_notice)
	_turn_notice.visible = false
	var front := CanvasLayer.new()
	front.layer = 60
	add_child(front)
	front.add_child(_turn_notice)


func _exit_tree() -> void:
	let_go()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		let_go()


func mode() -> Mode:
	var scene := get_tree().current_scene
	if not is_on or is_upright() or scene == null or not scene.has_method("touch_mode"):
		return Mode.NONE
	return scene.touch_mode()


## The game is too wide to play on a phone held upright.
func is_upright() -> bool:
	# The window, since browsers keep the picture wide and put bars above and below it.
	var window := get_window().size
	return is_on and window.x < window.y


func _view() -> Vector2:
	return get_viewport().get_visible_rect().size


## The buttons for what is on screen now: {"at", "size", "act"}.
func buttons(for_mode := mode()) -> Array[Dictionary]:
	var view := _view()
	var found: Array[Dictionary] = []
	if for_mode == Mode.NONE:
		return found
	found.append({"act": "pause", "at": Vector2(24, 23), "size": 15.0})
	if for_mode == Mode.PLAY:
		found.append({"act": "reset_room", "at": Vector2(61, 23), "size": 15.0})
		found.append({"act": "jump", "at": view - Vector2(48, 50), "size": 33.0})
		found.append({"act": "dash", "at": view - Vector2(114, 34), "size": 26.0})
		found.append({"act": "attack", "at": view - Vector2(101, 95), "size": 26.0})
		found.append({"act": "rebound", "at": view - Vector2(38, 118), "size": 26.0})
		found.append({"act": "turbo", "at": view - Vector2(96, 149), "size": 21.0})
	return found


func _has_pad(for_mode: Mode) -> bool:
	return for_mode == Mode.PLAY or for_mode == Mode.WATCH


func _pad_home() -> Vector2:
	return Vector2(78, _view().y - 72)


func _in_pad_area(at: Vector2) -> bool:
	return at.x < maxf(_view().x * 0.3, 160.0) and at.y > _view().y * 0.36


## The button under a finger, or "". The closest wins, so there are no gaps between them.
func _button_under(at: Vector2, for_mode: Mode) -> String:
	var best := ""
	var nearest := REACH
	for button in buttons(for_mode):
		var far: float = at.distance_to(button.at) / button.size
		if far < nearest:
			nearest = far
			best = button.act
	return best


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_set_on(true)
		if event is InputEventScreenTouch:
			_touch(event)
		elif fingers.has(event.index):
			fingers[event.index].at = event.position
			_send()
	elif event is InputEventKey or event is InputEventJoypadButton:
		if event.pressed:
			_set_on(false)
	elif event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION and event.pressed:
		# The same touch also arrives as a click, and arrives first. Clicks on a button stop here.
		var now := mode()
		if now == Mode.NONE:
			_menu_tap = Engine.get_process_frames()
		elif _button_under(event.position, now) != "":
			get_viewport().set_input_as_handled()


func _touch(event: InputEventScreenTouch) -> void:
	if not event.pressed:
		fingers.erase(event.index)
		_send()
		return
	var now := mode()
	if now == Mode.NONE or _menu_tap == Engine.get_process_frames():
		return
	var act := _button_under(event.position, now)
	if act in ["pause", "reset_room"]:
		_press[act] = 1.0
		_ring[act] = 0.0
		_emit(act, true)
		_emit(act, false)
	elif act == "turbo":
		_is_turbo = not _is_turbo
	elif act != "":
		fingers[event.index] = {"at": event.position, "pad": false}
	elif _has_pad(now) and _in_pad_area(event.position):
		_pad_at = _pad_home()
		fingers[event.index] = {"at": event.position, "pad": true}
	_send()


func _set_on(on: bool) -> void:
	if is_on == on:
		return
	is_on = on
	if not on:
		let_go()
	# Signs in the level name the buttons or the keys.
	var scene := get_tree().current_scene
	if scene is MovementRoom:
		scene.get_node("Level").queue_redraw()


func let_go() -> void:
	_is_turbo = false
	fingers.clear()
	_send()


## Compares what the fingers are on with what was pressed before, and presses or releases the difference.
func _send() -> void:
	var now := mode() if is_inside_tree() else Mode.NONE
	var wanted := {}
	_lean = Vector2.ZERO
	for finger: Dictionary in fingers.values():
		if finger.pad:
			_steer(finger.at, wanted)
		else:
			var act := _button_under(finger.at, now)
			if act not in ["", "pause", "reset_room", "turbo"]:
				wanted[act] = true
	if _is_turbo and now == Mode.PLAY:
		wanted["turbo"] = true
	for act: String in _held.keys():
		if not wanted.has(act):
			_held.erase(act)
			_emit(act, false)
	for act: String in wanted:
		if not _held.has(act):
			_held[act] = true
			_ring[act] = 0.0
			_emit(act, true)


## Sideways is easier to hit than up and down, since running matters most.
func _steer(at: Vector2, wanted: Dictionary) -> void:
	var off := at - _pad_at
	# The pad follows a thumb that slides too far, so turning around is always a short way.
	if off.length() > PAD:
		_pad_at = at - off.limit_length(PAD)
		off = off.limit_length(PAD)
	_lean = off / PAD
	if off.length() < PAD_DEAD:
		return
	if absf(off.x) > absf(off.y) * 0.5:
		wanted["move_right" if off.x > 0.0 else "move_left"] = true
	if absf(off.y) > absf(off.x) * 0.9:
		wanted["move_down" if off.y > 0.0 else "aim_up"] = true


func _emit(act: String, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = act
	event.pressed = down
	event.strength = float(down)
	Input.parse_input_event(event)


func _process(delta: float) -> void:
	_time += delta
	var scene := get_tree().current_scene
	var now := mode()
	if scene != _scene or now != _mode:
		# Nothing stays pressed when a menu opens or the screen changes.
		if (not fingers.is_empty() or _is_turbo) and (now != _mode or scene != _scene):
			let_go()
		_scene = scene
		_mode = now
	var up := is_upright()
	if up and not _turn_notice.visible and scene is MovementRoom and scene.pause_menu != null and not get_tree().paused and now == Mode.NONE and scene.touch_mode() == Mode.PLAY:
		scene.pause_menu.open()
	_turn_notice.visible = up
	if up:
		_turn_notice.queue_redraw()
	_show = move_toward(_show, float(now != Mode.NONE), delta * 6.0)
	if fingers.values().all(func(finger: Dictionary) -> bool: return not finger.pad):
		_pad_at = _pad_at.lerp(_pad_home(), 1.0 - exp(-20.0 * delta))
	for act: String in NAMES.keys() + ["pause"]:
		var goal := float(_held.has(act))
		_press[act] = lerpf(_press.get(act, 0.0), goal, 1.0 - exp(-(40.0 if goal > 0.0 else 12.0) * delta))
		_ring[act] = _ring.get(act, 1.0) + delta * 3.6
	_face.visible = _show > 0.0
	_face.modulate.a = _show
	if _face.visible:
		_face.queue_redraw()


## The color of the state he is in, so the buttons change with him.
func _color() -> Color:
	if _scene is MovementRoom and is_instance_valid(_scene) and _scene.player != null and not _scene.player.temperature.is_dead():
		return KelvinState.COLORS[_scene.player.temperature.state()]
	return KelvinState.COLORS[KelvinState.FLOW]


func _draw_buttons() -> void:
	var color := _color()
	if _has_pad(_mode):
		_draw_pad(color)
	for button in buttons(_mode):
		_draw_button(button, color)


func _draw_disc(at: Vector2, size: float, color: Color, press: float, ring: float) -> void:
	if ring < 1.0:
		_face.draw_arc(at, size * (1.0 + 0.45 * ring), 0.0, TAU, 40, Color(color.lightened(0.5), 0.8 * (1.0 - ring)), 2.5 * (1.0 - ring) + 0.5, true)
	_face.draw_circle(at, size, Color(DARK, 0.42), true, -1.0, true)
	_face.draw_circle(at, size, Color(color, 0.14 + 0.5 * press), true, -1.0, true)
	_face.draw_arc(at, size, 0.0, TAU, 48, Color(color.lightened(0.35 + 0.5 * press), 0.75 + 0.25 * press), 1.5 + press, true)
	# Light falls on it from above.
	_face.draw_arc(at, size - 3.0, PI * 1.15, PI * 1.85, 20, Color(1, 1, 1, 0.22 + 0.3 * press), 1.0, true)


func _draw_button(button: Dictionary, color: Color) -> void:
	var act: String = button.act
	var press: float = _press.get(act, 0.0)
	var size: float = button.size * (1.0 - 0.09 * press)
	_draw_disc(button.at, size, color, press, _ring.get(act, 1.0))
	var ink := Color(1, 1, 1, 0.85 + 0.15 * press)
	var at: Vector2 = button.at
	match act:
		"pause":
			if _mode == Mode.BACK:
				_line([Vector2(3, -6), Vector2(-4, 0), Vector2(3, 6)], at, ink)
			else:
				_face.draw_rect(Rect2(at + Vector2(-5, -6), Vector2(3.5, 12)), ink)
				_face.draw_rect(Rect2(at + Vector2(1.5, -6), Vector2(3.5, 12)), ink)
			return
		"reset_room":
			_face.draw_arc(at, 6.0, -PI * 0.3, PI * 1.35, 20, ink, 2.0, true)
			var tip := at + Vector2.from_angle(-PI * 0.3) * 6.0
			_face.draw_colored_polygon(PackedVector2Array([tip + Vector2(-5, -3), tip + Vector2(3, -4), tip + Vector2(2, 4)]), ink)
			return
		"jump":
			at.y -= 6.0 + 4.0 * press
			_line([Vector2(-10, 1), Vector2(0, -9), Vector2(10, 1)], at, ink)
			_line([Vector2(-7, 9), Vector2(0, 2), Vector2(7, 9)], at, Color(ink, ink.a * 0.55))
		"dash":
			at += Vector2(4.0 * press, -6.0)
			_line([Vector2(0, -7), Vector2(7, 0), Vector2(0, 7)], at, ink)
			for i in 3:
				_line([Vector2(-10 + absi(i - 1) * 3, (i - 1) * 5), Vector2(-2, (i - 1) * 5)], at, Color(ink, ink.a * 0.6), 1.5)
		"attack":
			at.y -= 6.0
			# Fills while a charged shot builds.
			_face.draw_circle(at, 5.0 + 1.5 * press + 0.6 * press * sin(_time * 30.0), ink, true, -1.0, true)
			for i in 4:
				var way := Vector2.from_angle(TAU * i / 4.0 + PI * 0.25 + _time * 3.0 * press)
				_line([way * (12.0 - 3.0 * press), way * 8.0], at, Color(ink, ink.a * 0.7), 1.5)
		"turbo":
			at.y -= 5.0
			# Three shots in a row, flying while it is on.
			for i in 3:
				var along := fposmod(i / 3.0 + _time * 3.0 * press, 1.0)
				_face.draw_circle(at + Vector2(-9.0 + 18.0 * along, 0), 2.2 + 1.2 * press, Color(ink, ink.a * (sin(PI * along) * 0.8 + 0.2)), true, -1.0, true)
		"rebound":
			at.y -= 5.0
			# In, off the wall and away.
			_line([Vector2(-9, -6), Vector2(4, 0), Vector2(-7, 6)], at, ink)
			_line([Vector2(-7, 1), Vector2(-7, 6), Vector2(-2, 6.5)], at, ink)
			_line([Vector2(8, -8), Vector2(8, 8)], at, Color(ink, ink.a * 0.55), 2.5)
	PixelLetters.draw_centered(_face, NAMES[act], button.at + Vector2(0, 8 if act != "jump" else 11), 1.0, ink)


func _draw_pad(color: Color) -> void:
	_draw_disc(_pad_at, PAD, color, 0.0, 1.0)
	for act: String in ["move_left", "move_right", "aim_up", "move_down"]:
		if _mode == Mode.WATCH and act in ["aim_up", "move_down"]:
			continue
		var way: Vector2 = {"move_left": Vector2.LEFT, "move_right": Vector2.RIGHT, "aim_up": Vector2.UP, "move_down": Vector2.DOWN}[act]
		var press: float = _press.get(act, 0.0)
		var side := way.orthogonal() * (6.0 + 1.5 * press)
		var tip := _pad_at + way * (PAD - 9.0 + 3.0 * press)
		_face.draw_colored_polygon(PackedVector2Array([tip, tip - way * 9.0 + side, tip - way * 9.0 - side]), Color(color.lightened(0.6 + 0.4 * press), 0.6 + 0.4 * press))
	var thumb := _pad_at + _lean * (PAD - 20.0)
	_draw_disc(thumb, 15.0, color, 0.8 if _lean != Vector2.ZERO else 0.15, 1.0)


func _line(points: Array, at: Vector2, color: Color, wide := 3.0) -> void:
	var placed := PackedVector2Array()
	for point: Vector2 in points:
		placed.append(at + point)
	_face.draw_polyline(placed, color, wide, true)


func _draw_turn_notice() -> void:
	var view := _view()
	var middle := view * 0.5
	_turn_notice.draw_rect(Rect2(Vector2.ZERO, view), Color.BLACK)
	# A phone that tips onto its side, waits, and starts over.
	var along := fmod(_time, 2.4)
	var tip := ease(clampf((along - 0.4) / 0.6, 0.0, 1.0), -2.4)
	_turn_notice.draw_set_transform(middle - Vector2(0, 62), -PI * 0.5 * tip, Vector2.ONE * 2.4)
	var color: Color = KelvinState.COLORS[KelvinState.ICE].lerp(KelvinState.COLORS[KelvinState.FIRE], tip)
	_turn_notice.draw_rect(Rect2(-17, -30, 34, 60), Color(color, 0.25))
	_turn_notice.draw_rect(Rect2(-17, -30, 34, 60), color.lightened(0.3), false, 3.0)
	_turn_notice.draw_rect(Rect2(-5, 23, 10, 2), Color.WHITE)
	_turn_notice.draw_set_transform(Vector2.ZERO)
	PixelLetters.draw_centered(_turn_notice, "TURN YOUR PHONE", middle + Vector2(0, 46), 5.0, Color.WHITE)
	PixelLetters.draw_centered(_turn_notice, "SIDEWAYS TO PLAY", middle + Vector2(0, 100), 5.0, Color.WHITE)
