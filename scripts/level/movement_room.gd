class_name MovementRoom
extends Node2D
## The M1 test room: loads a level file, places Kelvin and connects camera and panel.

@export_file("*.json") var level_path := "res://data/levels/movement_room.json"
@export var load_saved_settings := true

const FALL_MARGIN := 60.0

## The world picked with T, kept while changing rooms. NO_PICK uses the level's own.
const NO_PICK := "-"
static var picked_world := NO_PICK
## Where Kelvin and the song were when the world changed: {"room", "at", "velocity", "song"}.
static var _carried := {}

var level: LevelData
var _respawn_at := Vector2.ZERO
var scenery: SceneryBackdrop
var meter: TemperatureMeter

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
	elif event.is_action_pressed("toggle_lab"):
		lab.toggle()
		$PathPreview.show_prediction = lab.is_open()
		$PathPreview.queue_redraw()


## Same room, same place, next look. Skips worlds whose art is not made yet.
func next_world() -> void:
	var worlds := LevelData.THEMES.filter(func(world: String) -> bool: return world == "" or SceneryTheme.has_art(world))
	picked_world = worlds[(worlds.find(level.theme) + 1) % worlds.size()]
	_carried = {"room": level_path, "at": player.global_position, "velocity": player.velocity, "song": music.position()}
	get_tree().reload_current_scene()


## Previews Kelvin's next look and shows the temperature bar. It does not change how he moves.
func next_state() -> void:
	if meter == null:
		var layer := CanvasLayer.new()
		meter = TemperatureMeter.new()
		meter.position = Vector2(get_viewport_rect().size.x * 0.5, 4.0)
		layer.add_child(meter)
		add_child(layer)
	var art: KelvinSprites = $KelvinArt
	art.change_state(KelvinState.ALL[(KelvinState.ALL.find(art.state) + 1) % KelvinState.ALL.size()])
	meter.set_step(KelvinState.step_of(art.state))


func _on_files_dropped(files: PackedStringArray) -> void:
	lab.use_song(files[0])


func restart() -> void:
	_respawn_at = level.spawn
	_send_back()


func _send_back() -> void:
	player.respawn(_respawn_at)
	_camera.global_position = _camera_target()


func _physics_process(_delta: float) -> void:
	if player.global_position.y > level.bounds.end.y + FALL_MARGIN:
		_send_back()
	elif player.is_on_floor():
		for point in level.checkpoints:
			var offset := player.global_position - point
			if absf(offset.x) < 190.0 and absf(offset.y) < 4.0:
				_respawn_at = point


func _process(delta: float) -> void:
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
