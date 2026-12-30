class_name PauseMenu
extends CanvasLayer
## Esc while playing. Everything stops until it closes.

var _root := Node2D.new()
var _list := MenuList.new()
var _settings: SettingsPage
var _music_page: MusicPage
var _board: BoardPage
var _shade := ColorRect.new()


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade.color = Color(0.04, 0.02, 0.10, 0.78)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	add_child(_root)
	_root.draw.connect(_draw_page)
	_root.add_child(_list)
	_list.backed.connect(close)
	visible = false
	get_viewport().size_changed.connect(_find_middle)


func _find_middle() -> void:
	_root.position = Vector2(get_viewport().get_visible_rect().size.x * 0.5, 0)


func open() -> void:
	get_tree().paused = true
	visible = true
	_find_middle()
	_show_list(0)


func close() -> void:
	visible = false
	get_tree().paused = false
	_room().hold_until_release()
	_room().get_node("Level").queue_redraw() # Signs show keys, which may have changed.


func _room() -> MovementRoom:
	return get_parent()


func _show_list(first: int) -> void:
	_list.position = Vector2(0, 122)
	var items: Array[Dictionary] = [
		{"label": "Keep going", "act": close},
		{"label": "Restart", "act": _restart},
		{"label": "Settings", "act": _open_settings},
		{"label": "Music", "act": _open_music},
		{"label": "End the run" if Speedrun.is_on() else Game.exit_name(), "act": func() -> void: Game.leave_level(get_tree())},
	]
	if _can_race():
		items.insert(4, {"label": "Race my best", "act": func() -> void: Game.play(get_tree(), Game.level, "best")})
	if _room().dials != null and not _room().trial.is_watching:
		items.insert(1, {"label": "Change the rules", "act": func() -> void:
			visible = false
			_room().dials.open()})
	if _has_board():
		items.insert(items.size() - 1, {"label": "Leaderboard", "act": _open_board})
	_list.show_items(items, first)
	_root.queue_redraw()


func _can_race() -> bool:
	return _room().trial != null and not Speedrun.is_on() and Game.rival != "best" and Records.run_of("best", Game.level) != null


func _has_board() -> bool:
	return _room().trial != null and not Speedrun.is_on() and not Game.is_building and not Game.is_lab()


## Everyone's times on this level. Anyone on it can be raced or watched from here.
func _open_board() -> void:
	var at := _list.picked
	_list.visible = false
	_root.queue_redraw()
	_board = BoardPage.new()
	_board.info = Game.level
	_root.add_child(_board)
	_board.closed.connect(func() -> void:
		_board.queue_free()
		_board = null
		_show_list(at))


func _restart() -> void:
	close()
	_room().restart()


## The restart key works here too, without going down the list for it.
func _unhandled_input(event: InputEvent) -> void:
	if visible and _list.visible and (Options.is_press(event, "reset_room") or HoldRestart.is_button(event)):
		get_viewport().set_input_as_handled()
		_restart()


func _open_settings() -> void:
	_list.visible = false
	_root.queue_redraw()
	if _settings == null:
		_settings = SettingsPage.new()
		_root.add_child(_settings)
		_settings.setup(_room().music)
		_settings.closed.connect(func() -> void: _show_list(2))
	else:
		_settings.open()


func _open_music() -> void:
	_list.visible = false
	_root.queue_redraw()
	if _music_page == null:
		_music_page = MusicPage.new()
		_root.add_child(_music_page)
		_music_page.setup(_room().music)
		_music_page.closed.connect(func() -> void: _show_list(3))
	else:
		_music_page.open()


func _draw_page() -> void:
	if _list.visible:
		_draw_name()
		_draw_song()


## The level, and the world it is in.
func _draw_name() -> void:
	var name: String = str(Game.level.get("name", "")).to_upper()
	if name == "":
		return
	var size := minf(3.0, 600.0 / PixelLetters.width(name, 1.0))
	PixelLetters.draw_centered(_root, name, Vector2(0, 66), size, Color.WHITE)
	var world: String = "" if Game.is_custom() else Game.world(Game.place).get("name", "")
	PixelLetters.draw_centered(_root, world.to_upper(), Vector2(0, 48), 1.0, MenuList.QUIET)


## Whoever made the song is always credited here.
func _draw_song() -> void:
	var music := _room().music
	if music.artist == "":
		return
	PixelLetters.draw_centered(_root, "NOW PLAYING: " + music.title.to_upper(), Vector2(0, 318), 1.0, Color.WHITE)
	PixelLetters.draw_centered(_root, "BY " + music.artist.to_upper(), Vector2(0, 332), 1.0, MenuList.QUIET)
