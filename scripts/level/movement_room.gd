class_name MovementRoom
extends Node2D
## The M1 test room: loads a level file, places Kelvin and connects camera and panel.

@export_file("*.json") var level_path := "res://data/levels/movement_room.json"
@export var load_saved_settings := true

const FALL_MARGIN := 60.0

var level: LevelData

@onready var player: Player = $Player
@onready var lab: MovementLab = $MovementLab
@onready var _camera: Camera2D = $Camera
@onready var _backdrop: Backdrop = $Sky/Backdrop


func _ready() -> void:
	level = LevelData.load_file(level_path)
	if level == null:
		set_physics_process(false)
		set_process(false)
		return
	$Level.build(level)
	$KelvinArt.setup(player)
	$PathPreview.setup(player)
	lab.setup(player, load_saved_settings)
	restart()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_room"):
		restart()
	elif event.is_action_pressed("toggle_lab"):
		lab.toggle()
		$PathPreview.show_prediction = lab.is_open()
		$PathPreview.queue_redraw()


func restart() -> void:
	player.respawn(level.spawn)
	_camera.global_position = _camera_target()


func _physics_process(_delta: float) -> void:
	if player.global_position.y > level.bounds.end.y + FALL_MARGIN:
		restart()


func _process(delta: float) -> void:
	_camera.global_position = _camera.global_position.lerp(_camera_target(), 1.0 - exp(-7.0 * delta))
	_backdrop.scroll = _camera.global_position


func _camera_target() -> Vector2:
	var half := get_viewport_rect().size * 0.5
	var panel := MovementLab.WIDTH if lab.is_open() else 0.0
	var target := player.global_position + Vector2(player.velocity.x * 0.18 + panel * 0.5, -50.0)
	target.x = clampf(target.x, level.bounds.position.x + half.x,
			maxf(level.bounds.end.x - half.x + panel, level.bounds.position.x + half.x))
	target.y = clampf(target.y, level.bounds.position.y + half.y,
			maxf(level.bounds.end.y - half.y, level.bounds.position.y + half.y))
	return target
