class_name MusicSettings
extends RefCounted
## How strongly the room reacts to music. Purely visual: never read by movement code.

## Tests point this at a file of their own.
static var save_path := "user://music.json"
const SPECS: Array[Dictionary] = [
	{"key": "volume", "group": "Music and glow", "label": "Volume", "min": 0.0, "max": 100.0, "step": 1.0, "unit": "%", "help": "Music volume. The visuals keep reacting at any volume."},
	{"key": "glow", "group": "Music and glow", "label": "Glow", "min": 0.0, "max": 2.0, "step": 0.05, "unit": "x", "help": "Brightness of crystals, edges and light."},
	{"key": "reaction", "group": "Music and glow", "label": "Music reaction", "min": 0.0, "max": 2.0, "step": 0.05, "unit": "x", "help": "How much the visuals move with the music. 0 keeps a steady glow."},
	{"key": "breath", "group": "Music and glow", "label": "Breathing", "min": 0.0, "max": 2.0, "step": 0.05, "unit": "x", "help": "How deeply the whole world breathes in and out, even without music."},
	{"key": "smoothness", "group": "Music and glow", "label": "Smoothness", "min": 0.05, "max": 0.6, "step": 0.01, "unit": "s", "help": "How slowly the glow settles after the music swells."},
	{"key": "particles", "group": "Music and glow", "label": "Particles", "min": 0.0, "max": 2.0, "step": 0.1, "unit": "x", "help": "Number of floating lights and sparks."},
]

var volume := 60.0
var glow := 1.0
var reaction := 1.0
var breath := 1.0
var smoothness := 0.22
var particles := 1.0
var song_path := ""


func load_saved(path := save_path) -> void:
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return
	for spec in SPECS:
		var value: Variant = data.get(spec.key)
		if (value is float or value is int) and is_finite(value):
			set(spec.key, clampf(value, spec.min, spec.max))
	song_path = str(data.get("song_path", ""))


func save(path := save_path) -> void:
	var data := {"song_path": song_path}
	for spec in SPECS:
		data[spec.key] = get(spec.key)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "\t"))
