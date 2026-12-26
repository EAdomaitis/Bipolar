class_name KelvinSprites
extends PlaceholderKelvin
## Kelvin drawn with his sprite sheets. Timers here only choose pictures; they never affect play.

const CELL := Vector2(128, 112)
const FOOT := Vector2(64, 104)
const MIDDLE := Vector2(0, -22)
const SCALE := 0.5
const IDLE_FPS := 4.0
const RUN_STEPS := 24
const CHANGE_TIME := 0.34
const FLIP_TIME := 0.42
## Each turn after the first adds this much of it.
const EXTRA_TURN := 0.7
## A sideways rebound has no top, so he turns once he is falling this fast.
const FLAT_FLIP_FROM := 90.0
## He has to leave a slide going up at least this fast to turn.
const SLIDE_FLIP_RISE := 60.0
## It starts while he still rises this fast, so it carries him over the peak and is done before he lands.
const SLIDE_FLIP_FROM := -230.0
const STRIP := 4.0
const RUN := preload("res://art/sprites/kelvin_run.png")
const IDLE := preload("res://art/sprites/kelvin_idle.png")
const REBOUND := preload("res://art/sprites/kelvin_rebound.png")
const AIR := preload("res://art/sprites/kelvin_air.png")
const DASH_WALL := preload("res://art/sprites/kelvin_dash_wall.png")
const SHOOT := preload("res://art/sprites/kelvin_shoot.png")
const RUN_SHOOT := preload("res://art/sprites/kelvin_run_shoot.png")
const SLIDE := preload("res://art/sprites/kelvin_slide.png")
## The same sheets in each state's colors.
const SHEETS := {
	KelvinState.FLOW: {RUN: RUN, IDLE: IDLE, REBOUND: REBOUND, AIR: AIR, DASH_WALL: DASH_WALL, SHOOT: SHOOT, RUN_SHOOT: RUN_SHOOT, SLIDE: SLIDE},
	KelvinState.ICE: {
		RUN: preload("res://art/sprites/kelvin_run_ice.png"),
		IDLE: preload("res://art/sprites/kelvin_idle_ice.png"),
		REBOUND: preload("res://art/sprites/kelvin_rebound_ice.png"),
		AIR: preload("res://art/sprites/kelvin_air_ice.png"),
		DASH_WALL: preload("res://art/sprites/kelvin_dash_wall_ice.png"),
		SHOOT: preload("res://art/sprites/kelvin_shoot_ice.png"),
		RUN_SHOOT: preload("res://art/sprites/kelvin_run_shoot_ice.png"),
		SLIDE: preload("res://art/sprites/kelvin_slide_ice.png")},
	KelvinState.FIRE: {
		RUN: preload("res://art/sprites/kelvin_run_fire.png"),
		IDLE: preload("res://art/sprites/kelvin_idle_fire.png"),
		REBOUND: preload("res://art/sprites/kelvin_rebound_fire.png"),
		AIR: preload("res://art/sprites/kelvin_air_fire.png"),
		DASH_WALL: preload("res://art/sprites/kelvin_dash_wall_fire.png"),
		SHOOT: preload("res://art/sprites/kelvin_shoot_fire.png"),
		RUN_SHOOT: preload("res://art/sprites/kelvin_run_shoot_fire.png"),
		SLIDE: preload("res://art/sprites/kelvin_slide_fire.png")},
}
## How long his arm stays out after a shot, and how long the first part of it kicks back.
const AIM_TIME := 0.28
const KICK_TIME := 0.07
const LAND_TIME := 0.16
## Where his palm is in each shooting picture, in the picture's own pixels. A new sheet needs its own.
const PALMS: Array[Vector2] = [Vector2(95, 47), Vector2(92, 47), Vector2(96, 45), Vector2(96, 53), Vector2(101, 70), Vector2(102, 70), Vector2(115, 58), Vector2(106, 69)]
const RUN_PALM := Vector2(101, 57)
## With an arm thrown up in a rebound, and curled up with his hands in front of him.
const LAUNCH_PALM := Vector2(106, 18)
const CURLED_PALM := Vector2(90, 62)
const BRAKE_TIME := 0.12
const WALL_KICK_TIME := 0.16
## The last part of a daze, when he gets back on his feet.
const GET_UP := 0.24
const DROP_IN_TIME := 0.12
const SPRING_TIME := 0.16

var state := KelvinState.FLOW
var effect: StateEffect
var _old_state := KelvinState.FLOW
var _change := 1.0
## Set by the room when he dies: gone in a burst, or frozen or shattered, which ice_death and glass_death draw.
var is_gone := false
var is_frozen := false
var ice_death := IceDeath.new()
var glass_death := GlassDeath.new()
var cracks := CrackArt.new()
## The picture he was last drawn with, and where: [sheet, frame, side]. The cracks are drawn over it.
var shown_picture := []
var shown_place := Transform2D.IDENTITY
## A recorded run sets this, because a puppet has no floor under him to judge by.
var forced_pose := &""
## A somersault after a rebound or a jump off an ice slide: waits for the top, then runs from 0 to 1.
var _flip_ready := false
## He has had his somersault for this flight off a slide.
var _slide_flipped := false
var _flip := 1.0
## How fast he falls before it starts, and how many times he turns.
var _flip_from := 0.0
var _turns := 1
## Seconds since each of these happened.
var _since := {"shot": 9.0, "land": 9.0, "stop": 9.0, "wall": 9.0, "dash": 9.0, "slide": 9.0, "lip": 9.0}
var _was_fast := false


func setup(target: Player) -> void:
	super(target)
	effect = StateEffect.new()
	effect.setup(player)
	add_child(effect)
	cracks.setup(player, self)
	add_child(cracks)
	add_child(ice_death)
	add_child(glass_death)
	var stars := DazeStars.new()
	stars.setup(player)
	add_child(stars)
	player.rebounded.connect(func(direction: Vector2) -> void:
		_flip_ready = direction.y < 0.1
		_flip_from = 0.0 if direction.y < -0.3 else FLAT_FLIP_FROM
		_turns = 1
		_flip = 1.0)
	player.slid_off.connect(func(is_perfect: bool) -> void: _turns = 2 if is_perfect else 1)
	# A dash cuts a somersault short, and he turns once the dash is over instead.
	player.dashed.connect(func(_direction: int) -> void:
		if _flip < 0.6:
			_flip_ready = true
		_flip = 1.0)
	var stop := func(_ignored: Variant = null) -> void: _stop_flip()
	player.rebound_started.connect(stop)
	player.landed.connect(stop)
	player.slide_started.connect(stop)
	player.wall_jumped.connect(stop)
	player.respawned.connect(stop)
	var note := func(what: String) -> Callable: return func(_ignored: Variant = null) -> void: _since[what] = 0.0
	player.attack.fired.connect(note.call("shot"))
	player.attack.charged.connect(note.call("shot"))
	player.wall_jumped.connect(note.call("wall"))
	player.dashed.connect(note.call("dash"))
	player.slide_started.connect(note.call("slide"))
	player.slid_off.connect(note.call("lip"))
	player.landed.connect(func(air_time: float) -> void:
		if air_time > 0.12:
			_since.land = 0.0)
	player.respawned.connect(func() -> void:
		for what: String in _since:
			_since[what] = 9.0
		is_gone = false
		is_frozen = false
		ice_death.stop()
		glass_death.stop())


## Changes his look: the new colors sweep up from his boots to his hair.
func change_state(new_state: StringName) -> void:
	if new_state == state:
		return
	_old_state = state
	state = new_state
	_change = 0.0
	trail_color = KelvinState.COLORS[state]
	effect.burst(state)


## Too hot, and he bursts. Too cold, and he freezes and shatters.
func die(step: int) -> void:
	is_gone = step >= KelvinState.OVERHEATED
	is_frozen = not is_gone
	if is_frozen:
		ice_death.start(player.shown_at(), player.facing, _ground())
		return
	effect.burst(state, 3.2)
	effect.state = KelvinState.FLOW # No more flames once he is gone.


## A second plain hit while he was cracked.
func shatter(_from: Vector2) -> void:
	is_frozen = true
	glass_death.start(state, player.shown_at(), player.facing, _ground())


## How high the floor under him is, for pieces to land on.
func _ground() -> float:
	var at := player.global_position
	if player.is_on_floor():
		return at.y
	var ray := PhysicsRayQueryParameters2D.create(at + Vector2(0, -2), at + Vector2(0, 400), (1 << (Player.SOLID_LAYER - 1)) | (1 << (Player.ONE_WAY_LAYER - 1)))
	var hit := player.get_world_2d().direct_space_state.intersect_ray(ray)
	return INF if hit.is_empty() else hit.position.y


## The look a recorded run saves. Runs have no picture of their own for sliding.
func pose() -> StringName:
	var now := _pose()
	if now == &"dazed":
		return &"idle" if player.is_on_floor() else &"fall"
	return &"dash" if now == &"slide" else &"rise" if now == &"soar" else now


func _draw() -> void:
	if is_gone or is_frozen:
		return
	super()


## Where his palm is on screen when he shoots, whatever he is doing. Shots and charges are drawn from here.
func palm() -> Vector2:
	var pose := _pose()
	var picked := frame_for(_moment(pose), _run_phase, _time, player.velocity.y, KICK_TIME)
	var at := CURLED_PALM
	if picked[0] == SHOOT:
		at = PALMS[picked[1]]
	elif picked[0] == RUN_SHOOT:
		at = RUN_PALM
	elif picked[0] == REBOUND and picked[1] == 1:
		at = LAUNCH_PALM
	var out := (at - FOOT) * SCALE * Vector2(player.attack_side(), 1)
	if pose == &"slide":
		out = out.rotated(player.velocity.angle() if player.velocity.x >= 0.0 else (-player.velocity).angle())
	return player.shown_at() + position + out


func is_flipping() -> bool:
	return _flip < 1.0


func _stop_flip() -> void:
	_flip_ready = false
	_flip = 1.0


func _process(delta: float) -> void:
	super(delta)
	if player == null:
		return
	_change = move_toward(_change, 1.0, delta / CHANGE_TIME)
	for what: String in _since:
		_since[what] += delta
	if player.attack.is_busy or player.attack.charge > 0.0:
		_since.shot = KICK_TIME # His arm stays out while the fire pours, and while he charges.
	var speed := absf(player.velocity.x)
	if _was_fast and speed < 60.0 and player.is_on_floor():
		_since.stop = 0.0
	_was_fast = speed > 200.0 and player.is_on_floor()
	if forced_pose == &"run":
		_run_phase += stride(player.velocity.x) * delta
	if player.is_flying() and player.velocity.y < -SLIDE_FLIP_RISE:
		if not _slide_flipped:
			_slide_flipped = true
			_flip_ready = true
			_flip_from = SLIDE_FLIP_FROM
	elif not player.is_flying():
		_slide_flipped = false
	if player.is_on_floor() or player.ride != null or player.is_wall_sliding or forced_pose in [&"run", &"idle", &"wall"]:
		_stop_flip()
	elif _flip_ready and player.velocity.y >= _flip_from and not player.is_aiming_rebound and not player.is_dashing:
		_flip_ready = false
		_flip = 0.0
	_flip = move_toward(_flip, 1.0, delta / (FLIP_TIME * (1.0 + EXTRA_TURN * (_turns - 1))))


## Holds the launch pose while a rebound is still rising or moving fast.
func _pose() -> StringName:
	if is_flipping():
		return &"coil"
	if forced_pose != &"":
		return forced_pose
	if player.is_dazed():
		return &"dazed"
	if player.is_aiming_rebound:
		return &"coil"
	if player.is_launched():
		return &"launch"
	return super()


## Short in-between pictures, only for the Kelvin being played.
func _moment(pose: StringName) -> StringName:
	match pose:
		&"dazed":
			# Down on his seat, then up again just before he can move.
			if player.is_on_floor() and player.daze_left() < GET_UP:
				return &"land" if player.daze_left() > GET_UP * 0.4 else &"stand"
		&"idle":
			if _since.land < LAND_TIME:
				return &"land" if _since.land < LAND_TIME * 0.6 else &"stand"
			if _since.stop < BRAKE_TIME:
				return &"brake"
		&"slide":
			if _since.slide < DROP_IN_TIME:
				return &"slide_start"
			if player.controls.move == -player.facing:
				return &"slide_brake"
		&"soar":
			if _since.lip < SPRING_TIME:
				return &"spring"
		&"dash":
			if _since.dash < 0.05 and _since.shot > AIM_TIME:
				return &"dash_start"
		&"rise":
			if _since.wall < WALL_KICK_TIME and _since.shot > AIM_TIME:
				return &"kick" if _since.wall < WALL_KICK_TIME * 0.4 else &"leap"
	return pose


## Which picture to show: [sheet, frame, 1 or -1 to mirror it].
## `fall` is his downward speed. `shot` is the time since he last fired.
static func frame_for(pose: StringName, phase: float, time: float, fall := 0.0, shot := 9.0) -> Array:
	var is_aiming := shot < AIM_TIME
	var beat := int(time * 12.0) % 2
	match pose:
		&"idle":
			if is_aiming:
				return [SHOOT, 1 if shot < KICK_TIME else 0, 1]
			return [IDLE, int(time * IDLE_FPS) % 4, 1]
		&"run":
			return [RUN_SHOOT if is_aiming else RUN, posmod(int(phase / TAU * RUN_STEPS), RUN_STEPS), 1]
		&"dash":
			return [SHOOT, 4 + beat, 1] if is_aiming else [DASH_WALL, 1 + beat, 1]
		&"wall":
			# He shoots away from the wall, so that picture is drawn the other way around.
			return [SHOOT, 6, -1] if is_aiming else [DASH_WALL, 4 + beat, 1]
		&"rise":
			if is_aiming:
				return [SHOOT, 2, 1]
			return [AIR, 1 if fall < -230.0 else 2 if fall < -70.0 else 3, 1]
		&"fall":
			if is_aiming:
				return [SHOOT, 3, 1]
			return [AIR, 3 if fall < 60.0 else 4 if fall < 260.0 else 5, 1]
		&"land":
			return [SHOOT, 7, 1] if is_aiming else [AIR, 6, 1]
		&"stand":
			return [SHOOT, 0, 1] if is_aiming else [AIR, 7, 1]
		&"dash_start":
			return [DASH_WALL, 0, 1]
		&"brake":
			return [SHOOT, 0, 1] if is_aiming else [DASH_WALL, 3, 1]
		&"kick":
			return [DASH_WALL, 6, 1]
		&"leap":
			return [DASH_WALL, 7, 1]
		&"slide":
			return [SHOOT, 0, 1] if is_aiming else [SLIDE, 1 + int(time * 10.0) % 3, 1]
		&"slide_start":
			return [SLIDE, 0, 1]
		&"slide_brake":
			return [SHOOT, 0, 1] if is_aiming else [SLIDE, 4 + beat, 1]
		&"spring":
			return [SLIDE, 6, 1]
		&"soar":
			return [SHOOT, 2, 1] if is_aiming else [SLIDE, 7, 1]
		&"dazed":
			return [SLIDE, 4 + int(time * 5.0) % 2, 1]
		&"coil":
			return [REBOUND, 0, 1]
	return [REBOUND, 1, 1]


## He leans with the ramp he slides on, and is thrown back by a plain hit.
func _lean(pose: StringName) -> float:
	if pose == &"dazed" and not player.is_on_floor():
		return -0.5 * player.facing
	if pose != &"slide":
		return 0.0
	return player.velocity.angle() if player.velocity.x >= 0.0 else (-player.velocity).angle()


func _draw_scarf() -> void:
	pass # The scarf is part of the art.


func _draw_figure(at: Vector2, side: int, phase: float, pose: StringName, squash: Vector2, tint: Color) -> void:
	var is_ghost := tint.a > 0.0
	var picked := frame_for(pose if is_ghost else _moment(pose), phase, _time, player.velocity.y, 9.0 if is_ghost else _since.shot)
	side *= picked[2]
	var lean := _lean(pose)
	draw_set_transform(at, lean, Vector2(squash.x * side, squash.y) * SCALE)
	if not is_ghost:
		shown_picture = picked
		shown_place = Transform2D(lean, Vector2(squash.x * side, squash.y) * SCALE, 0.0, at)
	if is_flipping() and not is_ghost:
		# Turn forward around his middle, quickest at the start.
		var turn := TAU * _turns * (1.0 - pow(1.0 - _flip, 1.6)) * side
		var size := Vector2(side, 1) * SCALE
		var spin := Transform2D(turn, size, 0.0, at + MIDDLE)
		shown_place = spin * Transform2D(0.0, -MIDDLE / SCALE)
		draw_set_transform_matrix(shown_place)
	if is_ghost or _change >= 1.0:
		_draw_rows(picked, state, 0.0, CELL.y, tint if is_ghost else Color.WHITE)
		return
	# The new colors climb him in ragged strips: fire leaps about, ice creeps up in points.
	var line := lerpf(FOOT.y + 14.0, -14.0, _change)
	var x := 20.0
	while x < CELL.x - 20.0:
		var ragged := sin(x * 0.7 + _time * 47.0) * 9.0 + sin(x * 1.9 - _time * 61.0) * 6.0 if state == KelvinState.FIRE \
				else (absf(fmod(x, 16.0) - 8.0) - 4.0) * 3.0
		var edge := clampf(roundf(line + ragged), 0.0, CELL.y)
		_draw_rows(picked, _old_state, 0.0, edge, Color.WHITE, x, STRIP)
		_draw_rows(picked, state, edge, CELL.y, Color(1.35, 1.35, 1.35), x, STRIP)
		_draw_rows(picked, state, edge, minf(edge + 7.0, CELL.y), Color(3.5, 3.5, 3.5), x, STRIP)
		x += STRIP


## Draws part of a frame: only the rows of pixels between `top` and `bottom`, and only `wide` columns from `left`.
func _draw_rows(picked: Array, look: StringName, top: float, bottom: float, tint: Color, left := 0.0, wide := CELL.x) -> void:
	if bottom <= top:
		return
	draw_texture_rect_region(SHEETS[look][picked[0]], Rect2(-FOOT + Vector2(left, top), Vector2(wide, bottom - top)),
			Rect2(CELL.x * picked[1] + left, top, wide, bottom - top), tint)
