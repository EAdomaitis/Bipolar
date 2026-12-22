class_name KelvinSprites
extends PlaceholderKelvin
## Kelvin drawn with the approved run and idle art. Trails and dust are unchanged.
## Jump, dash and wall poses borrow run frames until their own art (K4-K6) is made.

const CELL := Vector2(128, 112)
const FOOT := Vector2(64, 104)
const SCALE := 0.5
const IDLE_FPS := 4.0
const RUN := preload("res://art/sprites/kelvin_run.png")
const IDLE := preload("res://art/sprites/kelvin_idle.png")


## Which sheet and frame to show for a pose.
static func frame_for(pose: StringName, phase: float, time: float) -> Array:
	match pose:
		&"idle":
			return [IDLE, int(time * IDLE_FPS) % 4]
		&"run":
			return [RUN, int(phase / TAU * 8.0) % 8]
		&"wall":
			return [RUN, 2]
		&"fall":
			return [RUN, 7]
	return [RUN, 3]


func _draw_scarf() -> void:
	pass # The scarf is part of the art.


func _draw_figure(at: Vector2, side: int, phase: float, pose: StringName, squash: Vector2, tint: Color) -> void:
	var lean := {&"dash": 0.3, &"wall": -0.12, &"fall": -0.06}.get(pose, 0.0) as float
	var picked := frame_for(pose, phase, _time)
	draw_set_transform(at, lean * side, Vector2(squash.x * side, squash.y) * SCALE)
	draw_texture_rect_region(picked[0], Rect2(-FOOT, CELL), Rect2(Vector2(CELL.x * picked[1], 0), CELL),
			tint if tint.a > 0.0 else Color.WHITE)
