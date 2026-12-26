extends SceneTree
## Films the game's own screens for a trailer. SCENE: "map" (the clouds over the four worlds burst), "build" (a level is put together with the
## mouse) or "paste" (a level written as text is taken in on the Build page; LEVEL_FILE). BEAT is the song's beat, so clicks land on it.
## It writes nothing to the player's files and never goes online or touches the clipboard.
var _beat := float(OS.get_environment("BEAT")) * 60.0
var _pointer := Pointer.new()

## The arrow of the mouse, which a film would leave out.
class Pointer:
	extends Node2D
	const SHAPE := ["#", "##", "#.#", "#..#", "#...#", "#....#", "#.....#", "#..####", "#.##.#", "##  #.#", "    #.#", "     #"]
	var press := 0.0
	func _process(delta: float) -> void:
		press = move_toward(press, 0.0, delta * 5.0)
		queue_redraw()
	func _draw() -> void:
		if press > 0.0: draw_arc(Vector2.ZERO, 4.0 + 12.0 * (1.0 - press), 0, TAU, 24, Color(1, 1, 1, press), 1.5)
		for y in SHAPE.size():
			for x in SHAPE[y].length():
				if SHAPE[y][x] != " ": draw_rect(Rect2(x, y, 1, 1), Color.BLACK if SHAPE[y][x] == "#" else Color.WHITE)

func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var tag := "user://test_film_screens_%d" % OS.get_process_id()
	Records.folder = tag; TuningStore.save_path = tag + "_t.json"; MusicSettings.save_path = tag + "_m.json"; Options.save_path = tag + "_o.json"
	Online.is_on = false; Online.save_path = tag + "_n.json"; MyLevels.folder = tag + "_l"
	var quiet := MusicSettings.new(); quiet.load_saved(); quiet.song_path = "res://songs/flow_v4.mp3"; quiet.volume = 0.0; quiet.save()
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var top := CanvasLayer.new(); top.layer = 100; root.add_child(top); top.add_child(_pointer); _pointer.hide()
	await call(OS.get_environment("SCENE"))
	quit()

func _frames(count: float) -> void:
	for i in roundi(count):
		if not DisplayServer.window_can_draw(): RenderingServer.force_draw.call_deferred(false)
		await process_frame

func _note(what: String) -> void: print("AT %.3f %s" % [Engine.get_process_frames() / 60.0, what])

func map() -> void:
	# As it is for a player who has just finished Tutorial Island.
	for info in Game.world("tutorial").levels: Progress.finish(info)
	Game.place = ""
	var screen := MapScreen.new(); root.add_child(screen); _note("start")
	await _frames(60 * 6)

# The mouse.

func _mouse(at: Vector2, button := 0, is_down := false) -> void:
	var event: InputEventMouse
	if button == 0:
		event = InputEventMouseMotion.new()
		event.relative = at - _pointer.position
	else:
		event = InputEventMouseButton.new()
		event.button_index = button
		event.pressed = is_down
		if is_down: _pointer.press = 1.0
	event.position = at
	event.global_position = at
	_pointer.position = at
	root.push_input(event, true)

func _slide(to: Vector2, frames: int) -> void:
	var from := _pointer.position
	for i in frames:
		_mouse(from.lerp(to, smoothstep(0.0, 1.0, (i + 1.0) / frames)).round())
		await _frames(1)

func _click(at: Vector2, frames: int) -> void:
	await _slide(at, frames)
	_mouse(at, MOUSE_BUTTON_LEFT, true); await _frames(2); _mouse(at, MOUSE_BUTTON_LEFT, false)

func _drag(from: Vector2, to: Vector2, frames: int) -> void:
	await _slide(from, frames / 2)
	_mouse(from, MOUSE_BUTTON_LEFT, true)
	await _slide(to, frames / 2)
	_mouse(to, MOUSE_BUTTON_LEFT, false)

func build() -> void:
	LevelEditor.wanted = MyLevels.add(MyLevels.clean(LevelDraft.blank("MY LEVEL", "ember_sanctum")))
	var editor := LevelEditor.new(); root.add_child(editor)
	_pointer.show(); _pointer.scale = Vector2.ONE * 1.6; _pointer.position = Vector2(330, 120)
	await _frames(20)
	var tap := func(label: String, frames: int) -> void:
		editor.panel._lay_out()
		for button in editor.panel._buttons:
			if button.label == label.to_upper(): await _click(button.box.get_center(), frames); return
		push_error("no button " + label)
	_note("start")
	var half := roundi(_beat * 0.5)
	await tap.call("Ground", 6); await tap.call("Ground", 4)
	editor.pick_tool("ground")
	await _drag(Vector2(220, 268), Vector2(300, 316), half)
	await _drag(Vector2(330, 232), Vector2(410, 316), half)
	await tap.call("Danger", 8); await tap.call("Lava", 8)
	await _drag(Vector2(420, 316), Vector2(520, 340), half)
	await tap.call("Moves", 8); await tap.call("Fire moth", 8)
	await _click(Vector2(470, 210), half / 2)
	await tap.call("Enemies", 8); await tap.call("Kettle crab", 8)
	await _click(Vector2(575, 296), half / 2)
	_note("end")
	await _frames(60)

func paste() -> void:
	var title := TitleScreen.new(); root.add_child(title)
	await _frames(10)
	title.call("_open_build")
	var page: MyLevelsPage = title._build
	await _frames(30)
	_note("start")
	for i in 3:
		page._list.move(1); await _frames(_beat * 0.5)
	SoundBoard.menu(page, &"menu_pick"); _note("pick")
	page.take_in(FileAccess.get_file_as_string(OS.get_environment("LEVEL_FILE")))
	await _frames(120)
