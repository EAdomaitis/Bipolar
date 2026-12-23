class_name MenuStage
extends Node2D
## What sits behind a menu: a world's scenery drifting by, and the music.

var music := MusicReactor.new()
var _backdrop: SceneryBackdrop
var _drift := 0.0


func setup(theme: String) -> void:
	Options.load_saved()
	add_child(music)
	music.settings.load_saved()
	music.apply_volume()
	music.play_saved()
	var level := LevelData.new()
	level.theme = theme
	level.bounds = Rect2(0, -180, 9000, 360)
	_backdrop = SceneryTheme.backdrop_for(level, music)
	add_child(_backdrop)


func _process(delta: float) -> void:
	_drift = fmod(_drift + delta * 14.0, 4000.0)
	music.flow.center = Vector2(320.0, 0.0)
	_backdrop.scroll = Vector2(_drift, 0)
