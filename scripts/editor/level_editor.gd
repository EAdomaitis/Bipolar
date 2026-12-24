class_name LevelEditor
extends Node2D
## Builds levels with the mouse. Behind the outlines is the real level, exactly as it plays, made again after each
## change. EditorPanel draws the buttons, EditorMarks the outlines and handles, and LevelDraft does the changing.
## Everything is saved as it is made.

const SNAP := 8.0
const REBUILD_AFTER := 0.18
const PAN_SPEED := 620.0
const ZOOMS := [0.25, 0.35, 0.5, 0.75, 1.0, 1.5, 2.0]
const REACH := 7.0
const NOTE_TIME := 3.5

## The level to open.
static var wanted := ""
## The level that was open, with its undo steps and view, so trying it out changes nothing here.
static var _kept := {}
static var _clipboard := {}

var id := ""
var draft: LevelDraft
var picked: Array = []
var tool := ""
var group: String = LevelParts.GROUPS[0]
var zoom := 1.0
var is_connecting := false
var note := ""
var note_left := 0.0
## The box being dragged out in the level, for a new part or to pick several things.
var frame := Rect2()
var room: MovementRoom
var music := MusicReactor.new()
var mouse := Vector2.ZERO
var prompt := TextPrompt.new()
var panel := EditorPanel.new()
var marks := EditorMarks.new()
var best_text := ""

var _camera := Camera2D.new()
var _goal: GoalGate
var _dirty := false
var _rebuild_in := 0.0
## What the mouse is doing: "", "pan", "move", "handle", "draw" or "frame".
var _doing := ""
var _from := Vector2.ZERO
var _handle: Variant = null
var _start_item: Variant = null
var _moved := Vector2.ZERO


func _ready() -> void:
	Options.load_saved()
	add_child(music)
	music.settings.load_saved()
	music.apply_volume()
	music.play_saved()
	add_child(_camera)
	add_child(marks)
	marks.editor = self
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	panel.editor = self
	layer.add_child(panel)
	prompt.visible = false
	layer.add_child(prompt)
	id = wanted
	if _kept.get("id", "") == id and _kept.draft != null:
		draft = _kept.draft
		_camera.position = _kept.at
		zoom = _kept.zoom
		group = _kept.group
	else:
		draft = LevelDraft.new(MyLevels.read(id))
		if draft.data.is_empty():
			Game.open_title.call_deferred(get_tree())
			set_process(false)
			set_process_unhandled_input(false)
			return
		_camera.position = Vector2(draft.data.spawn[0] + 170.0, draft.data.spawn[1] - 100.0)
	_kept = {"id": id, "draft": draft, "at": _camera.position, "zoom": zoom, "group": group}
	_camera.make_current()
	get_viewport().size_changed.connect(panel.queue_redraw)
	rebuild()


func _exit_tree() -> void:
	if draft != null and not draft.data.is_empty():
		_kept.merge({"at": _camera.position, "zoom": zoom, "group": group}, true)


# The level behind the outlines.

func rebuild() -> void:
	_dirty = false
	var level := LevelData.from_dict(draft.to_level())
	var next: MovementRoom = load(Game.LEVEL_SCENE).instantiate()
	next.given = level
	next.guest_music = music
	next.load_saved_settings = false
	add_child(next)
	move_child(next, 0)
	next.get_node("Camera").enabled = false
	_goal = GoalGate.new()
	_goal.position = level.goal
	next.add_child(_goal)
	next.move_child(_goal, next.get_node("KelvinArt").get_index())
	if room != null:
		# Now, not later, so there are never two skies.
		remove_child(room)
		room.queue_free()
	room = next
	_camera.make_current()
	var run := Records.run_of("best", info())
	best_text = GhostRun.time_text(run.ticks) if run != null else ""
	panel.queue_redraw()


func info() -> Dictionary:
	return MyLevels.info_of(id)


func save() -> void:
	draft.to_level()
	if not MyLevels.write(id, draft.data):
		say("Could not save this level")


## Call after any change.
func changed(is_final := true) -> void:
	_dirty = true
	_rebuild_in = REBUILD_AFTER if not is_final else 0.0
	panel.queue_redraw()


func edit(change: Callable) -> void:
	draft.begin()
	change.call()
	if draft.commit():
		save()
		changed()


func say(text: String) -> void:
	note = text
	note_left = NOTE_TIME
	panel.queue_redraw()


func _process(delta: float) -> void:
	if prompt.visible:
		return
	if note_left > 0.0:
		note_left -= delta
		if note_left <= 0.0:
			panel.queue_redraw()
	if not Input.is_key_pressed(KEY_CTRL) and not Input.is_key_pressed(KEY_META):
		var push := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("aim_up", "move_down"))
		_camera.position += push * PAN_SPEED * delta / zoom * (2.0 if Input.is_key_pressed(KEY_SHIFT) else 1.0)
	_camera.zoom = Vector2.ONE * zoom
	if _dirty:
		_rebuild_in -= delta
		if _rebuild_in <= 0.0:
			rebuild()
	music.flow.center = _camera.position
	if room != null:
		room.look_from(_camera.position)
	marks.queue_redraw()


# Mouse.

func to_level(at: Vector2) -> Vector2:
	return (at - get_viewport_rect().size * 0.5) / zoom + _camera.position


func snapped_at(at: Vector2) -> Vector2:
	return at.round() if Input.is_key_pressed(KEY_ALT) else at.snapped(Vector2(SNAP, SNAP))


func _unhandled_input(event: InputEvent) -> void:
	if prompt.visible:
		return
	if event is InputEventMouseMotion:
		mouse = event.position
		_drag(event)
		panel.hover(mouse)
	elif event is InputEventMouseButton:
		mouse = event.position
		_button(event)
	elif event is InputEventPanGesture:
		_camera.position += event.delta * 12.0 / zoom
	elif event is InputEventMagnifyGesture:
		_zoom_to(clampf(zoom * event.factor, ZOOMS[0], ZOOMS[-1]), event.position)
	elif event is InputEventKey and event.pressed:
		if _key(event) and is_inside_tree():
			get_viewport().set_input_as_handled()


func _button(event: InputEventMouseButton) -> void:
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				step_zoom(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1, event.position)
		MOUSE_BUTTON_MIDDLE:
			_doing = "pan" if event.pressed else ""
		MOUSE_BUTTON_RIGHT:
			if event.pressed and _doing == "":
				_right_click(event.position)
		MOUSE_BUTTON_LEFT:
			if event.pressed:
				if not panel.press(event.position):
					_press(event)
			else:
				_release()


func _right_click(at: Vector2) -> void:
	if panel.is_over(at):
		return
	if tool != "" or is_connecting:
		pick_tool("")
		return
	var ref := draft.at_point(to_level(at), 4.0 / zoom)
	if not ref.is_empty():
		delete([ref] if ref not in picked else picked)


func _press(event: InputEventMouseButton) -> void:
	var at := to_level(event.position)
	_from = at
	_moved = Vector2.ZERO
	if is_connecting:
		_connect_to(draft.at_point(at, 6.0 / zoom))
		return
	if Input.is_key_pressed(KEY_SPACE):
		_doing = "pan"
		return
	# Handles come first, then the part in hand, then whatever is under the mouse.
	if picked.size() == 1:
		for handle in LevelParts.handles(draft.part(picked[0]), draft.item(picked[0])):
			if handle.at.distance_to(at) * zoom <= REACH:
				_handle = handle.id
				_doing = "handle"
				draft.begin()
				return
	if tool != "":
		_place(at)
		return
	var ref := draft.at_point(at, 4.0 / zoom)
	if ref.is_empty():
		if not event.shift_pressed:
			pick([])
		_doing = "frame"
		frame = Rect2(at, Vector2.ZERO)
		return
	if event.shift_pressed:
		pick(picked.filter(func(r: Array) -> bool: return r != ref) if ref in picked else picked + [ref])
	elif ref not in picked:
		pick([ref])
	if not picked.is_empty():
		_start_moving()


func _start_moving() -> void:
	_doing = "move"
	draft.begin()
	_start_item = null
	if picked.size() == 1:
		_start_item = draft.item(picked[0]).duplicate(true)


func _place(at: Vector2) -> void:
	var entry := LevelParts.part(tool)
	if entry.form != "spot":
		_doing = "draw"
		frame = Rect2(snapped_at(at), Vector2.ZERO)
		return
	draft.begin()
	if entry.has("room"):
		if draft.data.get("enemies", []).any(func(e: Dictionary) -> bool: return LevelParts.part_of("enemies", e).has("room")):
			draft.commit()
			say("One boss for each level")
			return
		var spot := snapped_at(at)
		var top := draft.floor_near(spot.x, spot.y)
		picked = draft.add_boss(entry, Vector2(spot.x, top if top != INF else spot.y))
		pick_tool("", false)
	else:
		picked = [draft.add(entry, snapped_at(at))]
		draft.settle(picked[0])
	_from = at
	_moved = Vector2.ZERO
	_start_item = draft.item(picked[0]).duplicate(true) if picked.size() == 1 else null
	_doing = "move"
	changed(false)


func _drag(event: InputEventMouseMotion) -> void:
	var at := to_level(event.position)
	match _doing:
		"pan":
			_camera.position -= event.relative / zoom
		"draw", "frame":
			var corner := snapped_at(at) if _doing == "draw" else at
			var start := snapped_at(_from) if _doing == "draw" else _from
			frame = Rect2(start, corner - start).abs()
		"handle":
			var entry := draft.part(picked[0])
			LevelParts.pull(entry, draft.item(picked[0]), _handle, snapped_at(at))
			if entry.id == "portal":
				_settle_portal(_handle)
			changed(false)
		"move":
			_move_to((at - _from).snapped(Vector2(SNAP, SNAP)) if not Input.is_key_pressed(KEY_ALT) else (at - _from).round())


func _settle_portal(end: String) -> void:
	var item: Dictionary = draft.item(picked[0])
	var top := draft.floor_near(item[end][0], item[end][1] + 31.0, 24.0)
	if top != INF and item[end + "_way"] in ["left", "right"]:
		item[end][1] = top - 31.0


func _move_to(by: Vector2) -> void:
	if by == _moved:
		return
	if _start_item != null:
		# From where it began each time, so things can leave a floor again after snapping to it.
		var item: Variant = draft.item(picked[0])
		var fresh: Variant = _start_item.duplicate(true)
		if item is Array:
			for i in item.size():
				item[i] = fresh[i]
		else:
			item.clear()
			item.merge(fresh)
		LevelParts.shift(draft.part(picked[0]), item, by)
		draft.settle(picked[0])
	else:
		for ref: Array in picked:
			LevelParts.shift(draft.part(ref), draft.item(ref), by - _moved)
	_moved = by
	changed(false)


func _release() -> void:
	match _doing:
		"draw":
			_draw_part()
		"frame":
			if frame.size.length() > 6.0 / zoom:
				var found := draft.inside(frame)
				pick(found if not Input.is_key_pressed(KEY_SHIFT) else picked + found.filter(func(r: Array) -> bool: return r not in picked))
		"move", "handle":
			if draft.commit():
				save()
				changed()
	_doing = ""
	frame = Rect2()


func _draw_part() -> void:
	var entry := LevelParts.part(tool)
	var size := frame.size
	# A click without dragging puts down one of the usual size.
	if size.x < SNAP and size.y < SNAP:
		var usual: Array = LevelParts.box_of(entry, entry.item)
		size = Vector2(usual[2], usual[3] if usual.size() > 3 else 0.0)
	size = size.max(Vector2(SNAP, SNAP))
	if tool == "dig":
		edit(func() -> void: draft.dig(Rect2(frame.position, size)))
		return
	edit(func() -> void:
		var ref := draft.add(entry, frame.position)
		var box := LevelParts.box_of(entry, draft.item(ref))
		box[2] = maxf(size.x, 16.0)
		if entry.form == "box":
			box[3] = maxf(size.y, 16.0)
		draft.settle(ref)
		if entry.get("digs", false):
			draft.dig_for(ref)
		picked = [ref])


# Doing things.

func pick(refs: Array) -> void:
	picked = refs
	is_connecting = false
	panel.queue_redraw()


func pick_tool(part_id: String, clears := true) -> void:
	tool = "" if part_id == tool else part_id
	is_connecting = false
	if clears:
		picked = []
	panel.queue_redraw()


func delete(refs: Array) -> void:
	var going := refs.filter(func(r: Array) -> bool: return r[0] not in ["spawn", "goal"])
	if going.is_empty():
		say("Every level needs a start and a finish")
		return
	edit(func() -> void: draft.remove(going))
	pick([])


func start_connecting() -> void:
	is_connecting = true
	say("Click what to connect it to")


func _connect_to(ref: Array) -> void:
	is_connecting = false
	if ref.is_empty() or picked.is_empty():
		panel.queue_redraw()
		return
	var said := [""]
	edit(func() -> void: said[0] = draft.connect_items(picked[0], ref))
	say(said[0])


func undo() -> void:
	_travel(draft.can_undo(), draft.undo)


func redo() -> void:
	_travel(draft.can_redo(), draft.redo)


func _travel(can: bool, way: Callable) -> void:
	if can and _doing == "":
		way.call()
		pick([])
		save()
		changed()


func copy() -> void:
	if not picked.is_empty():
		_clipboard = draft.copy(picked)
		say("Copied")


func paste() -> void:
	if _clipboard.is_empty():
		return
	var area := Rect2()
	for key: String in _clipboard:
		for item: Variant in _clipboard[key]:
			var box := LevelParts.rect_of(LevelParts.part_of(key, item), item)
			area = box if not area.has_area() else area.merge(box)
	var added := []
	edit(func() -> void: added.append_array(draft.paste(_clipboard, snapped_at(to_level(mouse) - area.get_center()))))
	pick_tool("")
	pick(added)


func step_zoom(by: int, around := get_viewport_rect().size * 0.5) -> void:
	var at := 0
	for i in ZOOMS.size():
		if absf(ZOOMS[i] - zoom) < absf(ZOOMS[at] - zoom):
			at = i
	_zoom_to(ZOOMS[clampi(at + by, 0, ZOOMS.size() - 1)], around)


## The place under the mouse stays under the mouse.
func _zoom_to(size: float, around: Vector2) -> void:
	var before := to_level(around)
	zoom = size
	_camera.position += before - to_level(around)


func next_world(by := 1) -> void:
	var worlds := LevelData.THEMES.slice(1)
	edit(func() -> void: draft.data.theme = worlds[posmod(worlds.find(draft.data.theme) + by, worlds.size())])


func rename() -> void:
	_ask("Name this level", draft.data.name, MyLevels.LONGEST_NAME, func(text: String) -> void:
		var name := MyLevels.clean_name(text)
		if name != "":
			edit(func() -> void: draft.data.name = name))


func write_sign() -> void:
	var item: Array = draft.item(picked[0])
	_ask("Words on the sign", item[2].replace("\n", " / "), 100, func(text: String) -> void:
		if text != "":
			# Key names are written in small letters, like {jump}.
			var keys := RegEx.create_from_string("\\{[A-Z_]+\\}")
			for found in keys.search_all(text):
				text = text.replace(found.get_string(), found.get_string().to_lower())
			edit(func() -> void: item[2] = text.replace(" / ", "\n")))


func _ask(title: String, text: String, most: int, then: Callable) -> void:
	for link in prompt.answered.get_connections():
		prompt.answered.disconnect(link.callable)
	prompt.position = get_viewport_rect().size * 0.5
	prompt.answered.connect(then, CONNECT_ONE_SHOT)
	prompt.ask(title, text, most)


## Plays it, from the start or from a place in the level.
func play(from := Vector2.INF) -> void:
	if _doing != "":
		_release()
	save()
	Game.try_out(get_tree(), info(), from)


func play_from_here() -> void:
	var at := to_level(mouse) if not panel.is_over(mouse) else _camera.position
	var top := draft.floor_near(at.x, at.y, 160.0)
	play(Vector2(at.x, top if top != INF else at.y))


func leave() -> void:
	save()
	TitleScreen.opens_build_at = id
	Game.open_title(get_tree())


## Returns whether the key did something.
func _key(event: InputEventKey) -> bool:
	if event.is_command_or_control_pressed():
		match event.keycode:
			KEY_Z:
				redo() if event.shift_pressed else undo()
			KEY_Y:
				redo()
			KEY_C:
				copy()
			KEY_X:
				copy()
				delete(picked)
			KEY_V:
				paste()
			KEY_D:
				copy()
				paste()
			_:
				return false
		return true
	if event.is_echo():
		return false
	match event.keycode:
		KEY_TAB:
			play_from_here() if event.shift_pressed else play()
		KEY_DELETE, KEY_BACKSPACE:
			if not picked.is_empty():
				delete(picked)
		KEY_ESCAPE:
			if tool != "" or is_connecting or not picked.is_empty():
				pick_tool("")
			else:
				leave()
		KEY_EQUAL, KEY_KP_ADD:
			step_zoom(1)
		KEY_MINUS, KEY_KP_SUBTRACT:
			step_zoom(-1)
		_:
			return false
	return true
