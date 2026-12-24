class_name PauseMenu
extends CanvasLayer
## Esc while playing. Everything stops until it closes.

var _root := Node2D.new()
var _list := MenuList.new()
var _settings: SettingsPage
var _music_page: MusicPage
var _shade := ColorRect.new()


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade.color = Color(0.04, 0.02, 0.10, 0.78)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	add_child(_root)
	_root.draw.connect(_draw_song)
	_root.add_child(_list)
	_list.backed.connect(close)
	visible = false


func open() -> void:
	get_tree().paused = true
	visible = true
	_root.position = Vector2(get_viewport().get_visible_rect().size.x * 0.5, 0)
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
	_list.show_items([
		{"label": "Keep going", "act": close},
		{"label": "Restart", "act": func() -> void:
			close()
			_room().restart()},
		{"label": "Settings", "act": _open_settings},
		{"label": "Music", "act": _open_music},
		{"label": "End the run" if Speedrun.is_on() else "Level times" if Game.is_from_times else "Map", "act": func() -> void: Game.leave_level(get_tree())},
	], first)
	_root.queue_redraw()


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


## Whoever made the song is always credited here.
func _draw_song() -> void:
	var music := _room().music
	if not _list.visible or music.artist == "":
		return
	PixelLetters.draw_centered(_root, "NOW PLAYING: " + music.title.to_upper(), Vector2(0, 318), 1.0, Color.WHITE)
	PixelLetters.draw_centered(_root, "BY " + music.artist.to_upper(), Vector2(0, 332), 1.0, MenuList.QUIET)
