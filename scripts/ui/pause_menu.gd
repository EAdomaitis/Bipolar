class_name PauseMenu
extends CanvasLayer
## Esc while playing. Everything stops until it closes.

var _root := Node2D.new()
var _list := MenuList.new()
var _settings: SettingsPage
var _shade := ColorRect.new()


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade.color = Color(0.04, 0.02, 0.10, 0.78)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	add_child(_root)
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


func _room() -> MovementRoom:
	return get_parent()


func _show_list(first: int) -> void:
	_list.position = Vector2(0, 130)
	_list.show_items([
		{"label": "Keep going", "act": close},
		{"label": "Restart", "act": func() -> void:
			close()
			_room().restart()},
		{"label": "Settings", "act": _open_settings},
		{"label": "Map", "act": func() -> void: Game.open_map(get_tree(), "" if Game.is_lab() else Game.place)},
	], first)


func _open_settings() -> void:
	_list.visible = false
	if _settings == null:
		_settings = SettingsPage.new()
		_root.add_child(_settings)
		_settings.setup(_room().music)
		_settings.closed.connect(func() -> void: _show_list(2))
	else:
		_settings.open()
