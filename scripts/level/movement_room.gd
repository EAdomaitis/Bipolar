class_name MovementRoom
extends Node2D
## A test room: loads a level file, places Kelvin and connects camera and panel.

@export_file("*.json") var level_path := "res://data/levels/movement_room.json"
@export var load_saved_settings := true

const FALL_MARGIN := 60.0
const DEATH_TIME := 0.9
const SPLASH_TIME := 0.35

## The world picked with T, kept while changing rooms. NO_PICK uses the level's own.
const NO_PICK := "-"
static var picked_world := NO_PICK
## Where Kelvin and the song were when the world changed: {"room", "at", "velocity", "song"}.
static var _carried := {}

var level: LevelData
var _respawn_at := Vector2.ZERO
var scenery: SceneryBackdrop
var meter: TemperatureMeter
var thermal: ThermalField
var combat: CombatField
var _out_left := 0.0

@onready var player: Player = $Player
@onready var lab: MovementLab = $MovementLab
@onready var music: MusicReactor = $Music
@onready var _camera: Camera2D = $Camera
@onready var _backdrop: Backdrop = $Sky/Backdrop


func _ready() -> void:
	level = LevelData.load_file(level_path)
	if level == null:
		set_physics_process(false)
		set_process(false)
		return
	if picked_world != NO_PICK:
		level.theme = picked_world
	$Level.build(level)
	$ReboundField.build(level, player)
	$KelvinArt.setup(player)
	$AbsorbEffect.setup(player, $KelvinArt)
	thermal = ThermalField.new()
	thermal.build(level, player)
	add_child(thermal)
	move_child(thermal, $KelvinArt.get_index())
	combat = CombatField.new()
	combat.build(level, player, $ReboundField, thermal)
	add_child(combat)
	move_child(combat, $KelvinArt.get_index())
	var effects := CombatEffects.new()
	effects.setup(combat, thermal)
	add_child(effects)
	move_child(effects, $Camera.get_index())
	thermal.fell_in.connect(func() -> void: _take_out(SPLASH_TIME))
	player.temperature.changed.connect(_on_temperature_changed)
	player.temperature.died.connect(_on_died)
	if not level.water.is_empty() or not level.ice_walls.is_empty() or not level.enemies.is_empty() or level.targets.any(func(t: Dictionary) -> bool: return t.element != KelvinState.FLOW):
		_show_meter()
	$PathPreview.setup(player)
	if load_saved_settings:
		music.settings.load_saved()
		music.apply_volume()
	$Crystals.setup(level)
	$StageLights.setup(level, music)
	$KelvinArt.reactor = music
	_backdrop.reactor = music
	scenery = SceneryTheme.dress(self, level, music)
	if music.settings.song_path.is_empty() or not music.play_file(music.settings.song_path):
		music.play_demo()
	lab.setup(player, music, load_saved_settings)
	get_window().files_dropped.connect(_on_files_dropped)
	restart()
	if _carried.get("room", "") == level_path:
		player.respawn(_carried.at)
		player.velocity = _carried.velocity
		player.temperature.set_step(_carried.step)
		_camera.global_position = _camera_target()
		music.seek(_carried.song)
	_carried = {}


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_room"):
		restart()
	elif event.is_action_pressed("toggle_music"):
		music.toggle_pause()
	elif event.is_action_pressed("next_world"):
		next_world()
	elif event.is_action_pressed("next_state"):
		next_state()
	elif event.is_action_pressed("room_1"):
		get_tree().change_scene_to_file("res://scenes/movement_room.tscn")
	elif event.is_action_pressed("room_2"):
		get_tree().change_scene_to_file("res://scenes/rebound_room.tscn")
	elif event.is_action_pressed("room_3"):
		get_tree().change_scene_to_file("res://scenes/temperature_room.tscn")
	elif event.is_action_pressed("room_4"):
		get_tree().change_scene_to_file("res://scenes/combat_room.tscn")
	elif event.is_action_pressed("toggle_lab"):
		lab.toggle()
		$PathPreview.show_prediction = lab.is_open()
		$PathPreview.queue_redraw()


## Same room, same place, next look. Skips worlds whose art is not made yet.
func next_world() -> void:
	var worlds := LevelData.THEMES.filter(func(world: String) -> bool: return world == "" or SceneryTheme.has_art(world))
	picked_world = worlds[(worlds.find(level.theme) + 1) % worlds.size()]
	_carried = {"room": level_path, "at": player.global_position, "velocity": player.velocity, "step": player.temperature.step if not player.temperature.is_dead() else Temperature.START, "song": music.position()}
	get_tree().reload_current_scene()


## For practice: C puts Kelvin in the next state, powers included.
func next_state() -> void:
	if player.is_out:
		return
	_show_meter()
	var states := KelvinState.ALL
	var next := states[(states.find(player.temperature.state()) + 1) % states.size()]
	player.temperature.set_step(KelvinState.step_of(next))


func _show_meter() -> void:
	if meter != null:
		return
	var layer := CanvasLayer.new()
	meter = TemperatureMeter.new()
	meter.position = Vector2(get_viewport_rect().size.x * 0.5, 4.0)
	layer.add_child(meter)
	add_child(layer)


func _on_files_dropped(files: PackedStringArray) -> void:
	lab.use_song(files[0])


func restart() -> void:
	_respawn_at = level.spawn
	_send_back()


func _send_back() -> void:
	_out_left = 0.0
	player.respawn(_respawn_at)
	_camera.global_position = _camera_target()


func _take_out(time: float) -> void:
	player.stop()
	_out_left = time


func _on_died(step: int) -> void:
	$KelvinArt.die(step)
	thermal.shake = 1.0
	_take_out(DEATH_TIME)


func _on_temperature_changed(step: int, _cause: StringName) -> void:
	$KelvinArt.change_state(KelvinState.at_step(step))
	if meter != null:
		meter.set_step(step)


func _physics_process(delta: float) -> void:
	if player.is_out:
		_out_left -= delta
		if _out_left <= 0.0:
			_send_back()
		return
	if player.global_position.y > level.bounds.end.y + FALL_MARGIN:
		_send_back()
	elif player.is_on_floor():
		for point in level.checkpoints:
			var offset := player.global_position - point
			if absf(offset.x) < 190.0 and absf(offset.y) < 4.0:
				_respawn_at = point


func _process(delta: float) -> void:
	if meter != null:
		meter.lean = player.temperature.lean()
	# He blinks while nothing can hit him.
	$KelvinArt.self_modulate.a = 0.35 if player.is_blinking() and Engine.get_process_frames() % 10 < 5 else 1.0
	_camera.offset = Vector2(sin(thermal.shake * 71.0), cos(thermal.shake * 57.0)) * thermal.shake * 5.0
	_camera.global_position = _camera.global_position.lerp(_camera_target(), 1.0 - exp(-7.0 * delta))
	_backdrop.scroll = _camera.global_position
	if scenery != null:
		scenery.scroll = _camera.global_position


func _camera_target() -> Vector2:
	var half := get_viewport_rect().size * 0.5
	var panel := MovementLab.WIDTH if lab.is_open() else 0.0
	var target := player.global_position + Vector2(player.velocity.x * 0.18 + panel * 0.5, -50.0)
	target.x = clampf(target.x, level.bounds.position.x + half.x,
			maxf(level.bounds.end.x - half.x + panel, level.bounds.position.x + half.x))
	target.y = clampf(target.y, level.bounds.position.y + half.y,
			maxf(level.bounds.end.y - half.y, level.bounds.position.y + half.y))
	return target
