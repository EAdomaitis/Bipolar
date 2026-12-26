class_name StoneLight
extends SceneryStone
## The light inside a world's stone, laid over it: `sheet` holds only the parts that shine. It runs through the
## cracks with the music, from Kelvin outward. Pictures only.

const FAINT := 0.10
const BRIGHT := 0.95

var reactor: MusicReactor


func _ready() -> void:
	var look := CanvasItemMaterial.new()
	look.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = look


func _process(_delta: float) -> void:
	var light := reactor.flow.pulse_at(reactor.flow.center.x) * reactor.settings.glow
	modulate = Color(1, 1, 1, lerpf(FAINT, BRIGHT, minf(light, 1.0)))


## The plain wall has nothing that shines.
func _piece(to: Rect2, from: Rect2, tint := Color.WHITE) -> void:
	if not FILL_PLAIN.encloses(from):
		super(to, from, tint)


func _outline(_rect: Rect2, _dark := WALL_SHADE) -> void:
	pass


func _dress(_rect: Rect2) -> void:
	pass
