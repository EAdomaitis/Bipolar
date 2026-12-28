class_name DialPanel
extends CanvasLayer
## A challenge's dials, along the bottom of the screen. The world stands still while they are open, and a line in it
## shows how he would jump. Opens by itself the first time, then with Tab, BACK on a controller, or from the pause menu.

signal changed

const WIDE := 360.0
const ROW := 17.0
const STEPS := 20.0
const TOUCHED := Color("ffd27a")

## Challenges whose dials have been seen, so a restart does not bring them up again.
static var _seen := {}

var _room: MovementRoom
var _id := ""
var _face := Node2D.new()
var _list := MenuList.new()
var _preview := DialPreview.new()
var _time := 0.0


func setup(room: MovementRoom, level_id: String) -> void:
	_room = room
	_id = level_id
	layer = 18
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_face)
	_face.draw.connect(_draw_face)
	_face.add_child(_list)
	_list.wide = WIDE
	_list.letter = 1.5
	_list.row = ROW
	_list.visible = false
	_list.backed.connect(close)
	_preview.setup(room)
	room.add_child(_preview)
	_preview.visible = false
	Dials.apply(_id, room.level.dials, room.player.tuning)
	if room.load_saved_settings and not _seen.has(_id):
		_seen[_id] = true
		open.call_deferred()


func is_open() -> bool:
	return _list.visible


func open() -> void:
	if not is_inside_tree() or is_open() or _room.trial.is_watching or _room.trial.phase == TimeTrial.Phase.DONE:
		return
	get_tree().paused = true
	_show(0)
	_preview.show()


func close() -> void:
	_list.visible = false
	_preview.hide()
	get_tree().paused = false
	_room.hold_until_release()


func _show(at: int) -> void:
	var items: Array[Dictionary] = []
	for dial in _room.level.dials:
		items.append({"label": MovementTuning.spec_of(dial.key).label, "value": _text.bind(dial), "adjust": _turn.bind(dial),
			"color": TOUCHED if _is_turned(dial) else MenuList.QUIET, "act": func() -> void: _list.picked = _room.level.dials.size()})
	items.append({"label": "Try it", "act": close})
	items.append({"label": "Back to normal", "act": _reset})
	_list.show_items(items, at)


func _is_turned(dial: Dictionary) -> bool:
	return not is_equal_approx(Dials.value(_id, dial), clampf(Dials.normal(dial.key), dial.from, dial.to))


func _text(dial: Dictionary) -> String:
	var spec := MovementTuning.spec_of(dial.key)
	return (("%.2f %s" if spec.step < 0.1 else "%.1f %s" if spec.step < 1.0 else "%d %s") % [Dials.value(_id, dial), spec.unit]).strip_edges()


func _turn(by: int, dial: Dictionary) -> void:
	var spec := MovementTuning.spec_of(dial.key)
	var step := maxf(snappedf((dial.to - dial.from) / STEPS, spec.step), spec.step)
	Dials.change(_id, dial, snappedf(Dials.value(_id, dial) + by * step, spec.step))
	_after()


func _reset() -> void:
	Dials.forget(_id)
	_after()


func _after() -> void:
	Dials.apply(_id, _room.level.dials, _room.player.tuning)
	_show(_list.picked)
	changed.emit()


func _unhandled_input(event: InputEvent) -> void:
	var is_key: bool = event.is_action_pressed("toggle_lab") or event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK and Options.is_free(JOY_BUTTON_BACK)
	if not is_key or _room.pause_menu.visible:
		return
	if is_open():
		close()
	elif not get_tree().paused:
		open()
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	var view := get_viewport().get_visible_rect().size
	_face.position = Vector2(view.x * 0.5, view.y)
	_list.position.y = -_list.items.size() * ROW - 4.0
	_face.queue_redraw()


func _draw_face() -> void:
	if not is_open():
		_draw_hint()
		return
	var tall := _list.items.size() * ROW + 34.0
	var box := Rect2(-WIDE * 0.5 - 22, -tall, WIDE + 44, tall + 4)
	_face.draw_rect(box, Color(0.05, 0.03, 0.12, 0.9))
	for i in 3: # A lit edge, in the colors of his three states.
		var third := box.size.x / 3.0
		_face.draw_rect(Rect2(box.position.x + third * i, box.position.y, third, 2), KelvinState.COLORS[[KelvinState.ICE, KelvinState.FLOW, KelvinState.FIRE][i]])
	PixelLetters.draw_centered(_face, "CHANGE THE RULES", Vector2(0, -tall + 7), 1.0, KelvinState.BRIGHT[KelvinState.ICE])
	var picked := _list.picked
	var dials := _room.level.dials
	var help: String = MovementTuning.spec_of(dials[picked].key).help if picked < dials.size() else "THE CLOCK STANDS STILL HERE. COME BACK ANY TIME, EVEN IN THE AIR"
	PixelLetters.draw_centered(_face, help.to_upper(), Vector2(0, -tall + 18), minf(1.0, (WIDE + 30.0) / PixelLetters.width(help, 1.0)), MenuList.QUIET)
	for i in dials.size():
		_draw_gauge(dials[i], _list.position.y + i * ROW, i == picked)


## Its whole range, with a notch where the setting is on every other level.
func _draw_gauge(dial: Dictionary, y: float, is_picked: bool) -> void:
	var left := -56.0
	var wide := 108.0
	var at: float = inverse_lerp(dial.from, dial.to, Dials.value(_id, dial))
	var usual := clampf(inverse_lerp(dial.from, dial.to, Dials.normal(dial.key)), 0.0, 1.0)
	_face.draw_rect(Rect2(left, y + 3, wide, 4), Color("2c2547"))
	var tint := TOUCHED if _is_turned(dial) else Color("a98bff")
	_face.draw_rect(Rect2(left + wide * minf(at, usual), y + 3, wide * absf(at - usual), 4), Color(tint, 0.9))
	_face.draw_rect(Rect2(left + wide * usual - 0.5, y, 1, 10), Color(1, 1, 1, 0.55))
	var swell := 1.0 + (0.15 * sin(_time * 6.0) if is_picked else 0.0)
	_face.draw_circle(Vector2(left + wide * at, y + 5), 5.0 * swell, Color(tint, 0.35))
	_face.draw_circle(Vector2(left + wide * at, y + 5), 3.2 * swell, tint.lerp(Color.WHITE, 0.4))


func _draw_hint() -> void:
	if _room.trial == null or _room.trial.is_watching or _room.trial.phase == TimeTrial.Phase.DONE or _room.pause_menu.visible:
		return
	var parts: Array[String] = []
	for dial in _room.level.dials:
		parts.append("%s %s" % [MovementTuning.spec_of(dial.key).label, _text(dial)])
	PixelLetters.draw_centered(_face, TouchControls.hint("TAB  CHANGE THE RULES", "PAUSE TO CHANGE THE RULES"), Vector2(0, -24), 1.0, Color(1, 1, 1, 0.6 + 0.25 * sin(_time * 3.0)))
	PixelLetters.draw_centered(_face, "     ".join(parts).to_upper(), Vector2(0, -12), 1.0, MenuList.QUIET)
