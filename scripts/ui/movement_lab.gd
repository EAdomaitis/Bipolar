class_name MovementLab
extends CanvasLayer
## In-game slider panel. Every change applies immediately while you play.
## Controls never take keyboard focus, so movement keys always reach Kelvin.

const WIDTH := 196.0
const ACCENT := Color("a98bff")
const TEXT := Color("d9d2f0")
const MUTED := Color("948bb5")

var player: Player
var store := TuningStore.new()
var persist := true
var reactor: MusicReactor

var _panel: PanelContainer
var _stats: Label
var _status: Label
var _song: Label
var _rows := {}
var _slot_buttons: Array[Button] = []
var _loading := false
var _save_timer: Timer


func setup(target: Player, music: MusicReactor, load_settings := true) -> void:
	player = target
	reactor = music
	persist = load_settings
	if persist:
		store.load_saved()
	_build_stats()
	_build_panel()
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = 0.5
	_save_timer.timeout.connect(_save)
	add_child(_save_timer)
	_show_slot(store.active)


func is_open() -> bool:
	return _panel.visible


func toggle() -> void:
	_panel.visible = not _panel.visible


func _exit_tree() -> void:
	if persist and _save_timer != null and not _save_timer.is_stopped():
		_save()


func _save() -> void:
	store.save()
	reactor.settings.save()


func _process(_delta: float) -> void:
	if player == null:
		return
	var state := "Running" if absf(player.velocity.x) > 12.0 else "Standing"
	if player.is_aiming_rebound:
		state = "Aiming"
	elif player.is_dashing:
		state = "Dashing"
	elif player.is_wall_sliding:
		state = "Wall sliding"
	elif not player.is_on_floor():
		state = "Rising" if player.velocity.y < 0.0 else "Falling"
	elif player.is_sprinting:
		state = "Sprinting"
	_stats.text = "%s   %d px/s\nLast jump   %d px high   %d px far   %.2f s" % [
		state, roundi(absf(player.velocity.x)), roundi(player.last_jump_height),
		roundi(player.last_jump_distance), player.last_air_time]


func _build_stats() -> void:
	_stats = _label("", 8, TEXT)
	_stats.position = Vector2(10, 8)
	_stats.add_theme_color_override("font_outline_color", Color("0b0a1d"))
	_stats.add_theme_constant_override("outline_size", 3)
	add_child(_stats)
	var hint := _label("TAB  sliders      R  restart      M  music      %sT  world      V  state" % ("" if Game.is_lab() else "1 / 2 / 3 / 4  room      "), 8, TEXT)
	hint.add_theme_color_override("font_outline_color", Color("0b0a1d"))
	hint.add_theme_constant_override("outline_size", 3)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position += Vector2(10, -8)
	add_child(hint)


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -WIDTH - 6.0
	_panel.offset_right = -6.0
	_panel.offset_top = 6.0
	_panel.offset_bottom = -6.0
	_panel.add_theme_stylebox_override("panel", _box(Color(0.07, 0.06, 0.13, 0.93), 6, 8, Color("3b2f66")))
	add_child(_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	_panel.add_child(column)
	column.add_child(_label("Movement Lab", 12, Color.WHITE))

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	column.add_child(top)
	for i in 2:
		var button := _button("Setup " + ["A", "B"][i], _show_slot.bind(i))
		button.toggle_mode = true
		button.tooltip_text = "Keep two setups and switch between them while playing."
		_slot_buttons.append(button)
		top.add_child(button)

	var presets := GridContainer.new()
	presets.columns = 3
	presets.add_theme_constant_override("h_separation", 4)
	presets.add_theme_constant_override("v_separation", 4)
	column.add_child(presets)
	for preset_name: String in TuningStore.PRESETS:
		var button := _button(preset_name, load_preset.bind(preset_name))
		button.tooltip_text = "Replace this setup with the %s preset." % preset_name
		presets.add_child(button)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 1)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 5)
	margin.add_child(list)
	scroll.add_child(margin)
	_build_music(list)
	var group := ""
	for spec in MovementTuning.SPECS:
		if spec.group != group:
			group = spec.group
			var heading := _label(group.to_upper(), 8, ACCENT)
			heading.custom_minimum_size.y = 17
			heading.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			list.add_child(heading)
		list.add_child(_slider_row(spec, _on_slider))

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 4)
	column.add_child(bottom)
	bottom.add_child(_button("Copy settings", _copy))
	_status = _label("", 8, MUTED)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(_status)


func _build_music(list: VBoxContainer) -> void:
	list.add_child(_label("MUSIC AND GLOW", 8, ACCENT))
	_song = _label("", 8, MUTED)
	_song.clip_text = true
	_song.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	list.add_child(_song)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 4)
	list.add_child(buttons)
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE): # Not in browsers.
		buttons.add_child(_button("Choose song", choose_song))
	buttons.add_child(_button("Game song", func() -> void:
		reactor.play_first()
		_queue_save()))
	for spec in MusicSettings.SPECS:
		list.add_child(_slider_row(spec, _on_music_slider))
		_rows[spec.key].slider.set_value_no_signal(reactor.settings.get(spec.key))
		_update_value(spec.key)
	reactor.song_changed.connect(_show_song)
	_show_song(reactor.title)


func _show_song(song_title: String) -> void:
	_song.text = song_title


func choose_song() -> void:
	DisplayServer.file_dialog_show("Choose a song", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,
			PackedStringArray(["*.wav,*.mp3,*.ogg;Songs"]),
			func(accepted: bool, paths: PackedStringArray, _filter: int) -> void:
				if accepted and not paths.is_empty():
					use_song.call_deferred(paths[0]))


func use_song(path: String) -> void:
	if reactor.play_file(path):
		_queue_save()
	else:
		_say("Can't play that")


func _on_music_slider(value: float, key: String) -> void:
	reactor.settings.set(key, value)
	reactor.apply_volume()
	_update_value(key)
	_queue_save()


func _slider_row(spec: Dictionary, on_change: Callable) -> Control:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", -2)
	row.tooltip_text = spec.help
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(line)
	var title := _label(spec.label, 8, TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(title)
	var value := _label("", 8, Color.WHITE)
	line.add_child(value)
	var slider := HSlider.new()
	slider.focus_mode = Control.FOCUS_NONE
	slider.scrollable = false
	slider.min_value = spec.min
	slider.max_value = spec.max
	slider.step = spec.step
	slider.custom_minimum_size.y = 12
	slider.tooltip_text = spec.help
	slider.add_theme_stylebox_override("slider", _box(Color("2c2547"), 2, 2))
	slider.add_theme_stylebox_override("grabber_area", _box(Color("7a5bd6"), 2, 2))
	slider.add_theme_stylebox_override("grabber_area_highlight", _box(ACCENT, 2, 2))
	for icon: String in ["grabber", "grabber_highlight"]:
		slider.add_theme_icon_override(icon, _knob())
	slider.value_changed.connect(on_change.bind(spec.key))
	row.add_child(slider)
	_rows[spec.key] = {"slider": slider, "value": value, "spec": spec}
	return row


func load_preset(preset_name: String) -> void:
	store.slots[store.active] = TuningStore.preset(preset_name)
	_show_slot(store.active)
	_say(preset_name + " loaded")


func _show_slot(index: int) -> void:
	store.active = index
	for i in _slot_buttons.size():
		_slot_buttons[i].set_pressed_no_signal(i == index)
	player.tuning.apply_dict(store.slots[index])
	_loading = true
	for spec in MovementTuning.SPECS:
		_rows[spec.key].slider.value = player.tuning.get(spec.key)
		_update_value(spec.key)
	_loading = false
	_queue_save()


func _on_slider(value: float, key: String) -> void:
	if _loading:
		return
	player.tuning.set(key, value)
	store.slots[store.active] = player.tuning.to_dict()
	_update_value(key)
	_queue_save()


func _update_value(key: String) -> void:
	var row: Dictionary = _rows[key]
	var is_music := MusicSettings.SPECS.has(row.spec)
	var number: float = reactor.settings.get(key) if is_music else player.tuning.get(key)
	var pattern := "%.2f %s" if row.spec.step < 1.0 else "%d %s"
	row.value.text = pattern % [number, row.spec.unit]


func _queue_save() -> void:
	if persist and _save_timer.is_inside_tree():
		_save_timer.start()


func _copy() -> void:
	DisplayServer.clipboard_set(JSON.stringify(player.tuning.to_dict(), "\t"))
	_say("Copied")


func _say(message: String) -> void:
	_status.text = message
	get_tree().create_timer(1.6).timeout.connect(func() -> void:
		if _status.text == message:
			_status.text = "")


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 8)
	button.add_theme_stylebox_override("normal", _box(Color("2c2547"), 4, 4))
	button.add_theme_stylebox_override("hover", _box(Color("3b3160"), 4, 4))
	button.add_theme_stylebox_override("pressed", _box(Color("6a4bc4"), 4, 4))
	button.add_theme_stylebox_override("hover_pressed", _box(Color("7a5bd6"), 4, 4))
	button.pressed.connect(action)
	return button


func _box(color: Color, radius: int, padding: int, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(padding)
	if border.a > 0.0:
		box.set_border_width_all(1)
		box.border_color = border
	return box


func _knob() -> Texture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.set_offset(0, 0.86)
	gradient.set_offset(1, 1.0)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 9
	texture.height = 9
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture
