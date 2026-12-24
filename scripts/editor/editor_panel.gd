class_name EditorPanel
extends Node2D
## The editor's buttons: what to build on the left, the picked thing on the right, and the level along the top.

const LEFT := 104.0
const RIGHT := 132.0
const TOP := 20.0
const FOOT := 16.0
const ROW := 14.0
const BACK := Color(0.06, 0.04, 0.14, 0.93)
const LINE := Color("4a3f78")
const COLORS := {"Ground": Color("b79cff"), "Moves": Color("6fe6f5"), "Danger": Color("ff7a2e"), "Puzzle": Color("ffd27a"), "Enemies": Color("ff5fae"), "Bosses": Color("ff5050")}

var editor: LevelEditor
var _buttons: Array[Dictionary] = []
var _over := -1


func is_over(at: Vector2) -> bool:
	var view := get_viewport_rect().size
	return at.x < LEFT or at.y < TOP or at.y > view.y - FOOT or (not editor.picked.is_empty() and Rect2(view.x - RIGHT, TOP, RIGHT, _picked_tall()).has_point(at))


func hover(at: Vector2) -> void:
	var now := -1
	for i in _buttons.size():
		if _buttons[i].box.has_point(at):
			now = i
	if now != _over:
		_over = now
		queue_redraw()


## Returns whether the click was on the panel.
func press(at: Vector2) -> bool:
	_lay_out() # A quick second click can come before the next redraw.
	for button in _buttons:
		if button.box.has_point(at):
			SoundBoard.menu(self, &"menu_pick")
			button.act.call()
			queue_redraw()
			return true
	return is_over(at)


func _add(box: Rect2, label: String, act: Callable, more := {}) -> void:
	_buttons.append({"box": box, "label": label.to_upper(), "act": act}.merged(more))


func _lay_out() -> void:
	_buttons.clear()
	var view := get_viewport_rect().size
	_add(Rect2(2, 2, 58, 16), "< Levels", editor.leave, {"about": "Everything is saved already"})
	_add(Rect2(62, 2, 40, 16), "Undo", editor.undo, {"is_dim": not editor.draft.can_undo()})
	_add(Rect2(LEFT + 2, 2, 40, 16), "Redo", editor.redo, {"is_dim": not editor.draft.can_redo()})
	_add(Rect2(LEFT + 46, 2, 154, 16), editor.draft.data.name, editor.rename, {"about": "Click to rename this level", "tint": Color.WHITE})
	_add(Rect2(LEFT + 204, 2, 104, 16), editor.draft.data.theme.replace("_", " "), editor.next_world, {"about": "The world it looks like. Click for the next one", "tint": KelvinState.BRIGHT[KelvinState.ICE]})
	_add(Rect2(view.x - 148, 2, 74, 16), "From here", _play_middle, {"about": "Start in the middle of the screen. Shift + Tab starts at the mouse"})
	_add(Rect2(view.x - 72, 2, 70, 16), "Play  Tab", editor.play, {"is_on": true, "about": "Play it from the start. Tab brings you back here"})
	for i in LevelParts.GROUPS.size():
		var name: String = LevelParts.GROUPS[i]
		_add(Rect2(2 + (i % 2) * 51, TOP + 3 + (i / 2) * 16, 49, 15), name, func() -> void:
			editor.group = name
			editor.pick_tool(""), {"is_on": editor.group == name, "tint": COLORS[name]})
	var y := TOP + 56.0
	_add(Rect2(2, y, LEFT - 4, ROW), "Select", func() -> void: editor.pick_tool(""), {"is_on": editor.tool == "", "about": "Click a thing to change it. Drag it to move it. Right click removes it"})
	y += ROW + 4.0
	for entry in LevelParts.in_group(editor.group):
		_add(Rect2(2, y, LEFT - 4, ROW), entry.name, editor.pick_tool.bind(entry.id), {"is_on": editor.tool == entry.id, "about": LevelParts.about(entry), "tint": COLORS[editor.group], "is_left": true})
		y += ROW + 1.0
	_lay_out_picked(view)


func _play_middle() -> void:
	editor.mouse = Vector2.ZERO
	editor.play_from_here()


func _fields() -> Array:
	return editor.draft.part(editor.picked[0]).get("fields", []) if editor.picked.size() == 1 else []


func _can_connect() -> bool:
	if editor.picked.size() != 1:
		return false
	return editor.draft.part(editor.picked[0]).get("links", false) or (editor.picked[0][0] == "enemies" and editor.draft.data.get("pieces", []).any(func(p: Dictionary) -> bool: return p.kind == "gate"))


func _picked_tall() -> float:
	var extra := int(_can_connect()) + int(_is_sign())
	return 24.0 + _fields().size() * 26.0 + (extra + 1) * 19.0 + 4.0


func _is_sign() -> bool:
	return editor.picked.size() == 1 and editor.picked[0][0] == "signs"


func _lay_out_picked(view: Vector2) -> void:
	if editor.picked.is_empty():
		return
	var x := view.x - RIGHT
	var y := TOP + 24.0
	for field: Dictionary in _fields():
		for by: int in [-1, 1]:
			_add(Rect2(x + 6 if by < 0 else view.x - 22, y + 8, 16, 15), "<" if by < 0 else ">", func() -> void:
				editor.edit(func() -> void: LevelParts.change(editor.draft.item(editor.picked[0]), field, by)))
		y += 26.0
	if _is_sign():
		_add(Rect2(x + 6, y, RIGHT - 12, 16), "Change words", editor.write_sign)
		y += 19.0
	if _can_connect():
		_add(Rect2(x + 6, y, RIGHT - 12, 16), "Connect to", editor.start_connecting, {"is_on": editor.is_connecting, "about": "Switch to gate, enemy to gate, fuse to bridge, twin to twin"})
		y += 19.0
	if editor.picked.any(func(r: Array) -> bool: return r[0] not in ["spawn", "goal"]):
		_add(Rect2(x + 6, y, RIGHT - 12, 16), "Remove", func() -> void: editor.delete(editor.picked), {"tint": COLORS.Danger})


func _draw() -> void:
	if editor == null or editor.draft == null or editor.draft.data.is_empty():
		return
	_lay_out()
	var view := get_viewport_rect().size
	draw_rect(Rect2(0, 0, view.x, TOP), BACK)
	draw_rect(Rect2(0, TOP, LEFT, view.y - TOP), BACK)
	draw_rect(Rect2(LEFT, view.y - FOOT, view.x - LEFT, FOOT), BACK)
	draw_line(Vector2(LEFT, TOP), Vector2(LEFT, view.y), LINE)
	draw_line(Vector2(0, TOP), Vector2(view.x, TOP), LINE)
	var hot := _over if _over < _buttons.size() else -1
	if not editor.picked.is_empty():
		_draw_picked(view)
	for i in _buttons.size():
		_draw_button(_buttons[i], i == hot)
	_draw_foot(view, _buttons[hot].get("about", "") if hot >= 0 else "")


func _draw_button(button: Dictionary, is_hot: bool) -> void:
	var box: Rect2 = button.box
	var tint: Color = button.get("tint", Color("d9d2f0"))
	var is_on: bool = button.get("is_on", false)
	draw_rect(box, Color(tint, 0.30 if is_on else 0.18 if is_hot else 0.07))
	if is_on or is_hot:
		draw_rect(box, Color(tint, 0.9 if is_on else 0.5), false, 1.0)
	var color := Color(MenuList.QUIET, 0.4) if button.get("is_dim", false) else Color.WHITE if is_on or is_hot else tint.lerp(Color.WHITE, 0.45)
	var y := box.position.y + (box.size.y - 7.0) * 0.5
	if button.get("is_left", false):
		draw_rect(Rect2(box.position.x + 4, y + 1, 5, 5), tint)
		PixelLetters.draw(self, button.label, Vector2(box.position.x + 14, y), 1.0, color)
	else:
		PixelLetters.draw(self, button.label, Vector2(roundf(box.get_center().x - PixelLetters.width(button.label, 1.0) * 0.5), y), 1.0, color)


func _draw_picked(view: Vector2) -> void:
	var x := view.x - RIGHT
	draw_rect(Rect2(x, TOP, RIGHT, _picked_tall()), BACK)
	draw_rect(Rect2(x, TOP, RIGHT, _picked_tall()), LINE, false, 1.0)
	var title: String = "%d things" % editor.picked.size()
	if editor.picked.size() == 1:
		title = editor.draft.part(editor.picked[0]).get("name", "")
	PixelLetters.draw(self, title.to_upper(), Vector2(x + 7, TOP + 8), 1.0, EditorMarks.PICKED)
	var y := TOP + 24.0
	for field: Dictionary in _fields():
		PixelLetters.draw(self, field.name.to_upper(), Vector2(x + 7, y - 1), 1.0, MenuList.QUIET)
		var value := LevelParts.value_text(editor.draft.item(editor.picked[0]), field).to_upper()
		PixelLetters.draw(self, value, Vector2(roundf(x + RIGHT * 0.5 - PixelLetters.width(value, 1.0) * 0.5), y + 12), 1.0, Color.WHITE)
		y += 26.0


func _draw_foot(view: Vector2, about: String) -> void:
	var text := about
	var color := Color("d9d2f0")
	if editor.note_left > 0.0:
		text = editor.note
		color = EditorMarks.PICKED
	elif text == "" and editor.tool != "":
		text = LevelParts.about(LevelParts.part(editor.tool)) + ". Right click to stop"
	elif text == "":
		text = "WASD moves the view. Wheel zooms. Click things to change them"
	PixelLetters.draw(self, text.to_upper(), Vector2(LEFT + 6, view.y - 11), 1.0, color)
	var state := "Beaten  " + editor.best_text if editor.best_text != "" else "Not beaten yet"
	state = state.to_upper()
	if PixelLetters.width(text, 1.0) + PixelLetters.width(state, 1.0) < view.x - LEFT - 20.0:
		PixelLetters.draw(self, state, Vector2(view.x - 6 - PixelLetters.width(state, 1.0), view.y - 11), 1.0, KelvinState.BRIGHT[KelvinState.ICE] if editor.best_text != "" else MenuList.QUIET)
