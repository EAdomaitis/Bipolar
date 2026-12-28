class_name MovementTuning
extends RefCounted
## Every number that shapes how Kelvin moves.
##
## SPECS is the single list of values: the slider panel, saving and tests all read it.
## To add a lever, add a variable and a matching SPECS row.

const SPECS: Array[Dictionary] = [
	{"key": "run_speed", "group": "Running", "label": "Run speed", "min": 60.0, "max": 400.0, "step": 5.0, "unit": "px/s", "help": "Top speed when running."},
	{"key": "accel_time", "group": "Running", "label": "Speed-up time", "min": 0.0, "max": 0.5, "step": 0.01, "unit": "s", "help": "Time from standing still to full speed. Lower is snappier."},
	{"key": "stop_time", "group": "Running", "label": "Stopping time", "min": 0.0, "max": 0.5, "step": 0.01, "unit": "s", "help": "Time to stop after letting go. Higher feels slippery."},
	{"key": "turn_time", "group": "Running", "label": "Turning time", "min": 0.0, "max": 0.5, "step": 0.01, "unit": "s", "help": "Time to lose full speed when reversing direction."},

	{"key": "jump_height", "group": "Jumping", "label": "Jump height", "min": 24.0, "max": 160.0, "step": 2.0, "unit": "px", "help": "Height of a full jump. Kelvin is 40 px tall."},
	{"key": "rise_time", "group": "Jumping", "label": "Time to top", "min": 0.15, "max": 0.8, "step": 0.01, "unit": "s", "help": "Time to reach the top of a jump. Higher feels floaty."},
	{"key": "fall_multiplier", "group": "Jumping", "label": "Fall weight", "min": 0.5, "max": 3.0, "step": 0.05, "unit": "x", "help": "How much stronger gravity is on the way down."},
	{"key": "max_fall_speed", "group": "Jumping", "label": "Max fall speed", "min": 150.0, "max": 900.0, "step": 10.0, "unit": "px/s", "help": "The fastest Kelvin can fall."},
	{"key": "short_hop", "group": "Jumping", "label": "Short hop", "min": 0.0, "max": 1.0, "step": 0.05, "unit": "x", "help": "Upward speed kept when jump is released early. Lower gives smaller hops."},
	{"key": "air_control", "group": "Jumping", "label": "Air control", "min": 0.0, "max": 1.5, "step": 0.05, "unit": "x", "help": "Steering strength in the air compared with the ground."},

	{"key": "dash_speed", "group": "Dash and sprint", "label": "Dash speed", "min": 150.0, "max": 900.0, "step": 10.0, "unit": "px/s", "help": "Speed of the dash burst."},
	{"key": "dash_time", "group": "Dash and sprint", "label": "Dash time", "min": 0.05, "max": 0.5, "step": 0.01, "unit": "s", "help": "How long the burst lasts."},
	{"key": "dash_cooldown", "group": "Dash and sprint", "label": "Dash cooldown", "min": 0.0, "max": 1.0, "step": 0.05, "unit": "s", "help": "Wait after a dash before the next one."},
	{"key": "sprint_speed", "group": "Dash and sprint", "label": "Sprint speed", "min": 60.0, "max": 600.0, "step": 5.0, "unit": "px/s", "help": "Speed while dash stays held after the burst."},
	{"key": "momentum_loss", "group": "Dash and sprint", "label": "Air slowdown", "min": 0.0, "max": 1500.0, "step": 25.0, "unit": "px/s²", "help": "How quickly extra speed fades in the air. Lower keeps momentum longer."},

	{"key": "wall_slide_speed", "group": "Walls", "label": "Slide speed", "min": 0.0, "max": 300.0, "step": 5.0, "unit": "px/s", "help": "Fall speed while pushing into a wall."},
	{"key": "wall_jump_height", "group": "Walls", "label": "Wall jump height", "min": 16.0, "max": 160.0, "step": 2.0, "unit": "px", "help": "Height gained from a wall jump."},
	{"key": "wall_jump_push", "group": "Walls", "label": "Wall jump push", "min": 60.0, "max": 500.0, "step": 10.0, "unit": "px/s", "help": "Sideways speed away from the wall."},
	{"key": "wall_push_time", "group": "Walls", "label": "Push time", "min": 0.0, "max": 0.5, "step": 0.01, "unit": "s", "help": "How long steering back to the wall is ignored after a wall jump. Lower climbs a single wall faster."},
	{"key": "shaft_assist", "group": "Walls", "label": "Shaft assist", "min": 0.0, "max": 240.0, "step": 8.0, "unit": "px", "help": "If another wall is this close, a wall jump carries Kelvin across to it even if you hold the old direction. 0 turns it off."},
	{"key": "wall_stick", "group": "Walls", "label": "Wall grip", "min": 0.0, "max": 0.4, "step": 0.01, "unit": "s", "help": "How long Kelvin clings to a wall while you steer away, giving you time to jump."},
	{"key": "wall_grace", "group": "Walls", "label": "Late wall jump", "min": 0.0, "max": 0.4, "step": 0.01, "unit": "s", "help": "How late you can wall jump after leaving a wall."},

	{"key": "rebound_reach", "group": "Rebound", "label": "Reach", "min": 20.0, "max": 200.0, "step": 4.0, "unit": "px", "help": "How close a target must be."},
	{"key": "rebound_speed", "group": "Rebound", "label": "Launch speed", "min": 150.0, "max": 900.0, "step": 10.0, "unit": "px/s", "help": "Speed of the launch."},
	{"key": "rebound_glide", "group": "Rebound", "label": "Straight time", "min": 0.0, "max": 0.4, "step": 0.01, "unit": "s", "help": "How long the launch flies straight before gravity and steering return."},
	{"key": "rebound_aim_time", "group": "Rebound", "label": "Aim time", "min": 0.0, "max": 2.0, "step": 0.05, "unit": "s", "help": "Longest time you can hold to aim. 0 launches instantly."},

	{"key": "element_pace", "group": "Ice and Fire", "label": "Ice and fire pace", "min": 0.5, "max": 1.0, "step": 0.05, "unit": "x", "help": "Speed of a held Ice or Fire dash compared with a Flow State sprint."},
	{"key": "element_time", "group": "Ice and Fire", "label": "Time back to Flow", "min": 0.5, "max": 6.0, "step": 0.1, "unit": "s", "help": "How long a held Ice or Fire dash lasts before Kelvin is back in Flow State."},
	{"key": "skate_grace", "group": "Ice and Fire", "label": "Late step off", "min": 0.0, "max": 0.5, "step": 0.01, "unit": "s", "help": "How long the water still holds you after you let go."},

	{"key": "blast_speed", "group": "Attacks", "label": "Shot speed", "min": 200.0, "max": 1200.0, "step": 20.0, "unit": "px/s", "help": "How fast shots fly."},
	{"key": "max_shots", "group": "Attacks", "label": "Shots at once", "min": 1.0, "max": 10.0, "step": 1.0, "unit": "", "help": "How many shots can be on screen. Up close they come back fast, so you can mash."},
	{"key": "blast_cooldown", "group": "Attacks", "label": "Shot wait", "min": 0.0, "max": 0.6, "step": 0.01, "unit": "s", "help": "Shortest time between two shots."},
	{"key": "hurt_push", "group": "Attacks", "label": "Hit knockback", "min": 0.0, "max": 500.0, "step": 10.0, "unit": "px/s", "help": "How hard a hit throws Kelvin back."},
	{"key": "hurt_safe", "group": "Attacks", "label": "Safe after a hit", "min": 0.2, "max": 3.0, "step": 0.1, "unit": "s", "help": "How long nothing can hit Kelvin after a hit."},

	{"key": "coyote_time", "group": "Forgiveness", "label": "Coyote time", "min": 0.0, "max": 0.3, "step": 0.01, "unit": "s", "help": "How late you can jump after leaving a ledge."},
	{"key": "jump_buffer", "group": "Forgiveness", "label": "Jump buffer", "min": 0.0, "max": 0.3, "step": 0.01, "unit": "s", "help": "How early you can press jump or dash and still have it count."},
	{"key": "corner_nudge", "group": "Forgiveness", "label": "Corner nudge", "min": 0.0, "max": 12.0, "step": 1.0, "unit": "px", "help": "Slides Kelvin around a corner his head clips when jumping."},
]

## Settings only the Experimental Arena has. They are off everywhere else, and they are not in SPECS, because a new
## value there would clear every saved time.
const EXPERIMENTS: Array[Dictionary] = [
	{"key": "extra_jumps", "group": "Experiments", "label": "Extra jumps", "min": 0.0, "max": 9.0, "step": 1.0, "unit": "", "help": "How many more times Kelvin can jump before he lands."},
	{"key": "bounce", "group": "Experiments", "label": "Bounce", "min": 0.0, "max": 1.5, "step": 0.1, "unit": "x", "help": "Over 1, every bounce goes higher. Hold down to stop."},
]
## However far he falls, he bounces no higher than this.
const HIGHEST_BOUNCE := 420.0

var extra_jumps := 0.0
var bounce := 0.0

var run_speed := 180.0
var accel_time := 0.08
var stop_time := 0.06
var turn_time := 0.05

var jump_height := 72.0
var rise_time := 0.36
var fall_multiplier := 1.5
var max_fall_speed := 420.0
var short_hop := 0.45
var air_control := 0.85

var dash_speed := 380.0
var dash_time := 0.18
var dash_cooldown := 0.15
var sprint_speed := 280.0
var momentum_loss := 300.0

var wall_slide_speed := 70.0
var wall_jump_height := 60.0
var wall_jump_push := 210.0
var wall_push_time := 0.12
var shaft_assist := 96.0
var wall_stick := 0.12
var wall_grace := 0.14

var rebound_reach := 72.0
var rebound_speed := 440.0
var rebound_glide := 0.1
var rebound_aim_time := 0.8

var element_pace := 0.9
var element_time := 2.0
var skate_grace := 0.12

var blast_speed := 700.0
var max_shots := 3.0
var blast_cooldown := 0.05
var hurt_push := 230.0
var hurt_safe := 1.0

var coyote_time := 0.1
var jump_buffer := 0.12
var corner_nudge := 5.0


func rise_gravity() -> float:
	return 2.0 * jump_height / (rise_time * rise_time)


func fall_gravity() -> float:
	return rise_gravity() * fall_multiplier


## Upward launch speed that reaches exactly `height`.
func launch_speed(height: float) -> float:
	return sqrt(2.0 * rise_gravity() * height)


func dash_distance() -> float:
	return dash_speed * dash_time


## Path of a full jump over level ground, relative to takeoff.
func jump_arc(horizontal_speed: float) -> PackedVector2Array:
	var points := PackedVector2Array([Vector2.ZERO])
	var dt := 1.0 / 60.0
	var y := 0.0
	var vy := -launch_speed(jump_height)
	for i in range(1, 600):
		var gravity := rise_gravity() if vy < 0.0 else fall_gravity()
		var next_vy := minf(vy + gravity * dt, max_fall_speed)
		y += (vy + next_vy) * 0.5 * dt
		vy = next_vy
		points.append(Vector2(horizontal_speed * dt * i, minf(y, 0.0)))
		if y >= 0.0:
			break
	return points


## Rough path of a rebound with no steering, relative to Kelvin.
func rebound_path(direction: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array([Vector2.ZERO])
	var dt := 1.0 / 60.0
	var at := Vector2.ZERO
	var velocity := direction * rebound_speed
	for i in 42:
		if i * dt >= rebound_glide:
			velocity.y = minf(velocity.y + (rise_gravity() if velocity.y < 0.0 else fall_gravity()) * dt, max_fall_speed)
		at += velocity * dt
		points.append(at)
	return points


## The row that describes a setting, experiments too. Empty for a name nothing has.
static func spec_of(key: String) -> Dictionary:
	for spec: Dictionary in SPECS + EXPERIMENTS:
		if spec.key == key:
			return spec
	return {}


func to_dict() -> Dictionary:
	var data := {}
	for spec in SPECS:
		data[spec.key] = snappedf(get(spec.key), spec.step)
	return data


## Reads known numeric values and keeps them within slider limits. Ignores the rest.
func apply_dict(data: Dictionary) -> void:
	for spec in SPECS:
		var value: Variant = data.get(spec.key)
		if (value is float or value is int) and is_finite(value):
			set(spec.key, clampf(value, spec.min, spec.max))
