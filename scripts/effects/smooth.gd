class_name Smooth
extends RefCounted
## Play moves in 60 steps a second. A faster screen would show each step twice, and at speed the eye
## sees that as two of everything. This draws things gliding from the last step to this one instead.
## Only for drawing: rules, times and records never use it.

## Further than this in one step is a jump to somewhere else, not movement.
const JUMP := 48.0
const FAST_SCREEN := 70.0

static var is_on := false


## Browsers do not say how fast the screen is, so they always get it.
static func check_screen() -> void:
	is_on = DisplayServer.screen_get_refresh_rate() > FAST_SCREEN or OS.has_feature("web")
	if is_on:
		Engine.physics_jitter_fix = 0.0 # It nudges the clock, which would show as a stutter.


## `was` is Vector2.INF for something that has only just appeared.
static func between(was: Vector2, now: Vector2) -> Vector2:
	if not is_on or was.distance_squared_to(now) > JUMP * JUMP:
		return now
	return was.lerp(now, Engine.get_physics_interpolation_fraction())
