class_name TuningStore
extends RefCounted
## Two setups to compare (A and B), ready-made presets, and saving between sessions.

## Tests point this at a file of their own.
static var save_path := "user://movement_lab.json"
## The speed every timed level uses, so all runs can be compared. SpankyMcCracken plays on it.
const OFFICIAL := "Blazing"
const PRESETS := {
	"Default": {},
	"ChatGPT lab": {"run_speed": 130, "jump_height": 72, "dash_speed": 380, "dash_time": 0.18, "coyote_time": 0.1, "jump_buffer": 0.12},
	"Blazing": {"run_speed": 240, "accel_time": 0.05, "jump_height": 80, "rise_time": 0.32, "fall_multiplier": 1.7, "max_fall_speed": 520, "dash_speed": 520, "dash_time": 0.15, "sprint_speed": 370, "momentum_loss": 150, "wall_jump_push": 270},
	"Floaty": {"run_speed": 160, "accel_time": 0.14, "stop_time": 0.14, "jump_height": 92, "rise_time": 0.5, "fall_multiplier": 1.0, "max_fall_speed": 280, "air_control": 1.0, "wall_slide_speed": 40},
	"Heavy": {"run_speed": 150, "accel_time": 0.16, "stop_time": 0.1, "turn_time": 0.1, "jump_height": 64, "rise_time": 0.3, "fall_multiplier": 2.1, "max_fall_speed": 620, "air_control": 0.55, "dash_speed": 340, "sprint_speed": 230},
}

var active := 0
var slots: Array[Dictionary] = []


func _init() -> void:
	slots = [preset("Default"), preset("Default")]


static func preset(preset_name: String) -> Dictionary:
	var tuning := MovementTuning.new()
	tuning.apply_dict(PRESETS[preset_name])
	return tuning.to_dict()


func load_saved(path := save_path) -> void:
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or not parsed.get("slots") is Array:
		return
	for i in mini(parsed.slots.size(), slots.size()):
		if parsed.slots[i] is Dictionary:
			var tuning := MovementTuning.new()
			tuning.apply_dict(parsed.slots[i])
			slots[i] = tuning.to_dict()
	active = 1 if parsed.get("active") == 1.0 else 0


func save(path := save_path) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Could not save movement settings")
		return
	file.store_string(JSON.stringify({"active": active, "slots": slots}, "\t"))
