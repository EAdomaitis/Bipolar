class_name Player
extends CharacterBody2D
## Kelvin's movement in every state. The origin is at his feet.
## This script never draws: visuals read its state, so art cannot change the physics.

signal jumped
signal wall_jumped(wall_side: int)
signal dashed(direction: int)
signal landed(air_time: float)
signal respawned
signal rebound_started
signal rebounded(direction: Vector2)
signal was_hurt(element: StringName)
## A plain hit knocked the wind out of him.
signal dazed
## A plain hit cracked him, coming from `from`. The next one shatters him, unless he is sealed first.
signal cracked(from: Vector2)
signal sealed
signal shattered(from: Vector2)
## Thrown up by a hot floor.
signal blasted
signal slide_started
## Off the lip of an ice slide. `is_perfect` when he jumped right at it.
signal slid_off(is_perfect: bool)

const SOLID_LAYER := 1
const ONE_WAY_LAYER := 2
## Water only holds Kelvin up while he is skating.
const WATER_LAYER := 4
## Thorns stop Kelvin and his shots, but enemies can see through them.
const THORN_LAYER := 5
## Slanted blocks he can run up. Shots do not touch this layer, because a mirror turns them itself.
const RAMP_LAYER := 6
## Reaches down far enough to stay on a ramp while running down it.
const RAMP_SNAP := 14.0
const FLAT_SNAP := 3.0
const SOLID_BIT := 1 << (SOLID_LAYER - 1)
const THORN_BIT := 1 << (THORN_LAYER - 1)
const DROP_THROUGH_TIME := 0.18
const EARLY_SWITCH_TIME := 0.1
const AIM_MEMORY := 0.25
## How long a hit takes away control, and how long nothing can hit him after a rebound.
const STUN_TIME := 0.16
## A plain hit leaves his temperature alone, so it costs time instead: more than going around would.
## These are not in MovementTuning, because a new value there would clear every saved time.
const DAZE_TIME := 0.8
## Nothing can hit him while he is dazed, or for this long after.
const DAZE_SAFE := 0.6
## How quickly he skids to a stop on the ground while dazed.
const DAZE_DRAG := 7.0
const REBOUND_SAFE := 0.35

var tuning := MovementTuning.new()
var controls := PlayerControls.new()
var temperature := Temperature.new()
var attack := KelvinAttack.new()

var facing := 1
var wall_side := 0
var is_dashing := false
var is_sprinting := false
var is_wall_sliding := false
var is_aiming_rebound := false
## Dead or in the water: he stops until the room sends him back.
var is_out := false
## Moved by a recorded run instead of the controls. Nothing can hurt him.
var is_puppet := false

## Set by the room. Without one, there is simply nothing to rebound off.
var rebound_field: ReboundField
var rebound_target: ReboundField.Target
var rebound_direction := Vector2.UP

## Set by the room, like the rebound field. While `ride` is set he is on that slope: `ride_at` pixels down it,
## moving `ride_speed` along it.
var slide_field: SlideField
var ride: SlideField.Slope
var ride_at := 0.0
var ride_speed := 0.0

var last_jump_height := 0.0
var last_jump_distance := 0.0
var last_air_time := 0.0
var takeoff_position := Vector2.ZERO

var _was_on_floor := false
var _coyote_left := 0.0
var _wall_coyote_left := 0.0
var _last_wall_side := 0
var _jump_buffer_left := 0.0
var _dash_buffer_left := 0.0
var _dash_left := 0.0
## Dash was pressed while he aimed a rebound. It comes as soon as the launch has flown its first moment.
var _dash_after_launch := false
var _dash_cooldown_left := 0.0
var _wall_push_left := 0.0
var _shaft_assist_left := 0.0
var _wall_stick_left := 0.0
var _previous_move := 0.0
var _rebound_buffer_left := 0.0
var _aim_left := 0.0
var _aim_keys := Vector2.ZERO
var _aim_age := Vector2.ZERO
var _glide_left := 0.0
var _from_rebound := false
var _touching_side := 0
var _from_slide := false
var _is_coasting := false
var _lip_boost := false
var _lip_left := 0.0
var _dash_carry := 0.0
## How much gravity pulls while he flies from a slide. Only a launch off the lip floats.
var _flight := 1.0
var _from_wall_jump := false
var _drop_left := 0.0
## A charged shot was let go this step. It takes all of his ice or fire.
var _spends := false
var _air_dash_ready := true
## Extra jumps used since he last stood somewhere. Only the Experimental Arena gives him any.
var _air_jumps := 0
var _can_cut_jump := false
var _sprint_ready := false
var _skate_left := 0.0
var _safe_left := 0.0
var _stun_left := 0.0
var _is_dazed := false
var _is_hurt := false
## A plain hit cracks him, and a second one while he is cracked shatters him. Changing state seals the crack.
var is_cracked := false
var _whole_state := KelvinState.FLOW
var _touch := KinematicCollision2D.new()
var _air_time := 0.0
## Where he was a step ago, kept by the room. Only for drawing.
var was_at := Vector2.INF
var _peak_y := 0.0


func _init() -> void:
	temperature.died.connect(func(_step: int) -> void: stop())
	temperature.changed.connect(func(step: int, _cause: StringName) -> void:
		if KelvinState.at_step(step) != _whole_state:
			_whole_state = KelvinState.at_step(step)
			if not temperature.is_dead():
				seal())
	attack.charged.connect(func(_element: StringName) -> void: _spends = true)


func _ready() -> void:
	set_collision_mask_value(THORN_LAYER, true)
	set_collision_mask_value(RAMP_LAYER, true)
	floor_max_angle = deg_to_rad(50.0)
	floor_constant_speed = true


func _physics_process(delta: float) -> void:
	if is_puppet:
		return
	controls.poll()
	if is_out:
		return
	if is_aiming_rebound:
		_aim_rebound(delta)
		return
	_update_timers(delta)
	if is_dazed():
		_move(delta)
		return
	if _try_rebound():
		return
	attack.update(delta, controls, tuning, temperature.state())
	if _spends: # After everyone has seen which element the shot was.
		_spends = false
		temperature.spend()
	if ride != null:
		_ride_slope(delta)
		return
	var was_grounded := is_on_floor()
	_move(delta)
	_catch_slope(delta, was_grounded)


func _move(delta: float) -> void:
	if _stun_left <= 0.0:
		_try_dash()
	_use_element(delta)
	if is_out:
		return
	if _stun_left > 0.0:
		_move_stunned(delta)
		_track_landing(delta)
		return
	_try_jump()
	if is_dashing:
		_move_dashing(delta)
	elif _glide_left > 0.0:
		_move_gliding(delta)
	else:
		_move_normally(delta)
	_track_landing(delta)


## Knocks him away from `from` and shifts his temperature. Returns false when nothing can hit him.
func hurt(from: Vector2, element: StringName) -> bool:
	if is_out or is_puppet or is_aiming_rebound or _safe_left > 0.0:
		return false
	var away := signf(global_position.x - from.x)
	velocity = Vector2(away if away != 0.0 else -facing, -0.6) * tuning.hurt_push
	_safe_left = tuning.hurt_safe
	_is_dazed = element == KelvinState.FLOW
	_stun_left = DAZE_TIME if _is_dazed else STUN_TIME
	if _is_dazed:
		facing = int(-signf(velocity.x)) # He falls back from what struck him.
		_safe_left = maxf(_safe_left, DAZE_TIME + DAZE_SAFE)
	_is_hurt = true
	is_dashing = false
	is_sprinting = false
	is_wall_sliding = false
	_can_cut_jump = false
	_from_wall_jump = false
	_from_rebound = false
	_glide_left = 0.0
	_leave_slope()
	_sprint_ready = controls.dash_held
	was_hurt.emit(element)
	if _is_dazed:
		attack.drop_charge()
		if is_cracked:
			stop()
			shattered.emit(from)
			return true
		is_cracked = true
		cracked.emit(from)
		dazed.emit()
	temperature.absorb(element)
	return true


## Makes him whole again.
func seal() -> void:
	if is_cracked and not is_out:
		is_cracked = false
		sealed.emit()


## True for a moment after a hit or a rebound.
func is_safe() -> bool:
	return _safe_left > 0.0


## True while a plain hit keeps him from doing anything.
func is_dazed() -> bool:
	return _is_dazed and _stun_left > 0.0 and not is_out


## How much of the daze is left, from 1 to 0.
func daze_left() -> float:
	return clampf(_stun_left / DAZE_TIME, 0.0, 1.0) if is_dazed() else 0.0


## True after a hit until he can be hit again.
func is_blinking() -> bool:
	return _is_hurt and is_safe() and not is_out and not is_dazed()


## Which way attacks go: forward, or away from the wall he is sliding down.
func attack_side() -> int:
	return -wall_side if is_wall_sliding else facing


## Throws him straight up so that he rises `height`. Used by hot floors, pods and steam.
func blast_up(height: float) -> void:
	_leave_slope()
	if is_dashing:
		_end_dash()
	is_wall_sliding = false
	_launch(height)
	_can_cut_jump = false
	_from_wall_jump = false
	_from_rebound = false
	_air_dash_ready = true
	_dash_cooldown_left = 0.0
	blasted.emit()


## Flies on without falling for a moment, as after a rebound.
func glide(seconds: float) -> void:
	_glide_left = seconds


## Gives back the air dash, as landing does.
func refresh_air() -> void:
	_air_dash_ready = true


## Puts him somewhere else at once, still moving. Portals use this.
func carry_to(at: Vector2, speed: Vector2) -> void:
	_leave_slope()
	global_position = at
	velocity = speed
	is_wall_sliding = false
	_coyote_left = 0.0
	_can_cut_jump = false
	if speed.x != 0.0:
		facing = int(signf(speed.x))
	takeoff_position = at


## Takes Kelvin out of play until he respawns.
func stop() -> void:
	is_out = true
	_leave_slope()
	velocity = Vector2.ZERO
	is_dashing = false
	is_sprinting = false
	is_wall_sliding = false


func is_skating() -> bool:
	return temperature.element == KelvinState.ICE or (_skate_left > 0.0 and temperature.state() != KelvinState.FIRE)


func is_burning() -> bool:
	return temperature.element == KelvinState.FIRE


## Uses ice or fire for as long as dash is held, even if it was held since before he changed state.
## Jumping and rebounding do not end it. Letting go or reaching Flow State does. The dash itself is free: only what
## he holds after it uses energy.
func _use_element(delta: float) -> void:
	_skate_left -= delta
	var is_used := controls.dash_held
	if is_used and not temperature.is_acting() and temperature.state() != KelvinState.FLOW:
		temperature.begin()
		_sprint_ready = true
	if temperature.is_acting():
		if temperature.element == KelvinState.ICE:
			_skate_left = tuning.skate_grace
		if is_dashing:
			pass
		elif is_used:
			temperature.hold(delta, tuning.element_time)
		else:
			temperature.finish()
	set_collision_mask_value(WATER_LAYER, is_skating())


func respawn(at: Vector2) -> void:
	is_out = false
	is_cracked = false
	_skate_left = 0.0
	_safe_left = 0.0
	_stun_left = 0.0
	_is_dazed = false
	_is_hurt = false
	attack.reset()
	_leave_slope()
	set_collision_mask_value(WATER_LAYER, false)
	temperature.set_step(Temperature.START)
	global_position = at
	velocity = Vector2.ZERO
	facing = 1
	wall_side = 0
	is_dashing = false
	is_sprinting = false
	is_wall_sliding = false
	is_aiming_rebound = false
	rebound_target = null
	_rebound_buffer_left = 0.0
	_glide_left = 0.0
	_from_rebound = false
	_was_on_floor = false
	_coyote_left = 0.0
	_wall_coyote_left = 0.0
	_jump_buffer_left = 0.0
	_dash_buffer_left = 0.0
	_dash_left = 0.0
	_dash_after_launch = false
	_dash_cooldown_left = 0.0
	_wall_push_left = 0.0
	_shaft_assist_left = 0.0
	_wall_stick_left = 0.0
	_previous_move = 0.0
	_touching_side = 0
	_from_wall_jump = false
	_drop_left = 0.0
	_air_dash_ready = true
	_can_cut_jump = false
	_sprint_ready = false
	_air_time = 0.0
	takeoff_position = at
	_peak_y = at.y
	set_collision_mask_value(ONE_WAY_LAYER, true)
	respawned.emit()


## Where to draw him right now. Use this for pictures and the camera, and `global_position` for rules.
func shown_at() -> Vector2:
	return Smooth.between(was_at, global_position)


func shown_chest() -> Vector2:
	return shown_at() + Vector2(0, -20)


func chest() -> Vector2:
	return global_position + Vector2(0, -20)


## True just after a rebound, while Kelvin is still flying from it.
func is_launched() -> bool:
	return _from_rebound and not is_on_floor() and velocity.y < 60.0 and velocity.length() > 160.0


func rebound_time_left() -> float:
	return _aim_left


func _try_rebound() -> bool:
	if _rebound_buffer_left <= 0.0 or rebound_field == null:
		return false
	var target := rebound_field.nearest(chest(), tuning.rebound_reach)
	if target == null:
		return false
	rebound_target = target
	is_aiming_rebound = true
	_leave_slope()
	is_dashing = false
	is_wall_sliding = false
	_rebound_buffer_left = 0.0
	_dash_after_launch = false
	_aim_left = tuning.rebound_aim_time
	_aim_keys = Vector2.ZERO
	rebound_direction = _read_aim(0.0)
	velocity = Vector2.ZERO
	rebound_started.emit()
	return true


## Eight directions from the movement keys. With none chosen, launches straight up.
## Keys can be held together or tapped one after the other. Letting go of every key
## keeps the aim; letting go of one keeps a diagonal for a moment.
func _read_aim(delta: float) -> Vector2:
	var keys := Vector2(controls.move, float(controls.down) - float(controls.up))
	for axis in 2:
		_aim_age[axis] += delta
		if keys[axis] != 0.0:
			_aim_keys[axis] = keys[axis]
			_aim_age[axis] = 0.0
		elif keys != Vector2.ZERO and _aim_age[axis] > AIM_MEMORY:
			_aim_keys[axis] = 0.0
	return _aim_keys.normalized() if _aim_keys != Vector2.ZERO else Vector2.UP


func _aim_rebound(delta: float) -> void:
	_aim_left -= delta
	_dash_after_launch = _dash_after_launch or controls.dash_pressed
	rebound_direction = _read_aim(delta)
	if rebound_direction.x != 0.0:
		facing = int(signf(rebound_direction.x))
	# Drift to the target so every launch starts from the same place.
	var pull := (rebound_target.position - chest()) * (1.0 - exp(-22.0 * delta))
	move_and_collide(pull)
	if controls.rebound_held and _aim_left > 0.0:
		return
	is_aiming_rebound = false
	velocity = rebound_direction * tuning.rebound_speed
	_glide_left = tuning.rebound_glide
	_from_rebound = true
	_from_wall_jump = false
	_can_cut_jump = false
	_coyote_left = 0.0
	_jump_buffer_left = 0.0
	_wall_push_left = 0.0
	_shaft_assist_left = 0.0
	_air_dash_ready = true
	_dash_cooldown_left = 0.0
	is_sprinting = false
	_safe_left = maxf(_safe_left, REBOUND_SAFE)
	_stun_left = 0.0
	_sprint_ready = controls.dash_held
	_dash_buffer_left = tuning.rebound_glide + tuning.jump_buffer if _dash_after_launch else 0.0
	var energy := rebound_target.element
	rebound_field.launch_from(rebound_target, rebound_direction)
	rebound_target = null
	rebounded.emit(rebound_direction)
	temperature.absorb(energy)


## The first moment of a launch flies straight, ignoring gravity and steering.
func _move_gliding(delta: float) -> void:
	_glide_left -= delta
	is_wall_sliding = false
	move_and_slide()


func _move_stunned(delta: float) -> void:
	velocity.y = minf(velocity.y + tuning.fall_gravity() * delta, tuning.max_fall_speed)
	if _is_dazed and is_on_floor():
		velocity.x *= exp(-DAZE_DRAG * delta)
	move_and_slide()


func _update_timers(delta: float) -> void:
	_safe_left -= delta
	_is_hurt = _is_hurt and _safe_left > 0.0
	_stun_left -= delta
	_lip_left -= delta
	_jump_buffer_left = tuning.jump_buffer if controls.jump_pressed else _jump_buffer_left - delta
	_dash_buffer_left = tuning.jump_buffer if controls.dash_pressed else _dash_buffer_left - delta
	_rebound_buffer_left = tuning.jump_buffer if controls.rebound_pressed else _rebound_buffer_left - delta
	_dash_cooldown_left -= delta
	_wall_push_left -= delta
	_shaft_assist_left -= delta
	# Freshly pressing back toward the old wall is deliberate, so the assist lets go.
	# Near the far wall it more likely means getting ready for the next jump.
	var pressed_back := int(controls.move) == _last_wall_side and controls.move != _previous_move
	if pressed_back and _wall_push_left <= 0.0 and _shaft_assist_left > EARLY_SWITCH_TIME:
		_shaft_assist_left = 0.0
	_previous_move = controls.move

	if _drop_left > 0.0:
		_drop_left -= delta
		if _drop_left <= 0.0:
			set_collision_mask_value(ONE_WAY_LAYER, true)

	wall_side = _find_wall()
	if is_on_floor():
		_coyote_left = tuning.coyote_time
		_wall_coyote_left = 0.0
		_air_jumps = 0
		_air_dash_ready = true
		_from_wall_jump = false
		_from_rebound = false
		_is_coasting = _is_coasting or _from_slide
		_from_slide = false
	else:
		_coyote_left -= delta
		if wall_side != 0:
			_wall_coyote_left = tuning.wall_grace
			_last_wall_side = wall_side
		else:
			_wall_coyote_left -= delta


	# Grip starts fresh on contact and only runs out while steering away.
	if wall_side != _touching_side or int(controls.move) != -wall_side:
		_wall_stick_left = tuning.wall_stick
	else:
		_wall_stick_left -= delta
	_touching_side = wall_side


## True while Kelvin clings to a wall even though the player is steering away from it.
func _is_gripping_wall() -> bool:
	return not is_on_floor() and wall_side != 0 and _wall_stick_left > 0.0 \
			and int(controls.move) == -wall_side and velocity.x * wall_side >= 0.0 \
			and (_from_wall_jump or velocity.y > 0.0)


## True while he stands on something slanted.
func is_on_ramp() -> bool:
	return is_on_floor() and get_floor_normal().y > -0.9


func _find_wall() -> int:
	for side: int in [facing, -facing]:
		# A ramp is not a wall.
		if test_move(global_transform, Vector2(side * 2.0, 0.0), _touch) and absf(_touch.get_normal().x) > 0.8:
			return side
	return 0


func _try_dash() -> void:
	if controls.dash_pressed or _glide_left <= 0.0:
		_dash_after_launch = false
	if _dash_after_launch:
		return
	var wants_dash := controls.dash_pressed or _dash_buffer_left > 0.0
	if not wants_dash or is_dashing or _dash_cooldown_left > 0.0:
		return
	var grounded := is_on_floor() or _coyote_left > 0.0
	if not grounded and not _air_dash_ready:
		return
	if is_wall_sliding:
		facing = -wall_side
	elif controls.move != 0.0:
		facing = int(controls.move)
	if not grounded:
		_air_dash_ready = false
	_dash_buffer_left = 0.0
	_dash_left = tuning.dash_time
	_wall_push_left = 0.0
	_shaft_assist_left = 0.0
	_from_wall_jump = false
	_can_cut_jump = false
	is_dashing = true
	is_sprinting = false
	# A dash after a launch never slows him down.
	_dash_carry = absf(velocity.x) if _from_slide and signf(velocity.x) == facing else 0.0
	_from_slide = false
	_is_coasting = false
	_glide_left = 0.0
	_from_rebound = false
	_sprint_ready = true
	temperature.begin()
	dashed.emit(facing)


func _end_dash() -> void:
	is_dashing = false
	_dash_left = 0.0
	_dash_cooldown_left = tuning.dash_cooldown


func _try_jump() -> void:
	if not controls.jump_pressed and _jump_buffer_left <= 0.0:
		return
	if _lip_left > 0.0:
		_lip_left = 0.0
		_jump_buffer_left = 0.0
		_boost_launch()
		return
	if is_on_floor() and controls.down and _drop_through_platform():
		_jump_buffer_left = 0.0
		return
	if is_on_floor() or _coyote_left > 0.0:
		if is_dashing:
			_end_dash()
		is_sprinting = is_sprinting or (controls.dash_held and absf(velocity.x) > tuning.run_speed)
		_launch(tuning.jump_height)
		jumped.emit()
	elif wall_side != 0 or _wall_coyote_left > 0.0:
		var side := wall_side if wall_side != 0 else _last_wall_side
		if is_dashing:
			_end_dash()
		is_sprinting = false
		_launch(tuning.wall_jump_height)
		velocity.x = -side * tuning.wall_jump_push
		facing = -side
		_wall_push_left = tuning.wall_push_time
		_shaft_assist_left = _time_to_opposite_wall(side)
		_from_wall_jump = true
		_from_slide = false
		_last_wall_side = side
		_air_dash_ready = true
		_from_rebound = false
		wall_jumped.emit(side)
	elif controls.jump_pressed and _air_jumps < int(tuning.extra_jumps):
		_air_jumps += 1
		if is_dashing:
			_end_dash()
		_from_rebound = false
		_from_wall_jump = false
		_launch(tuning.jump_height)
		jumped.emit()


## Seconds needed to cross to a wall within shaft_assist, or 0 when there is none.
func _time_to_opposite_wall(from_side: int) -> float:
	var hit := KinematicCollision2D.new()
	var reach := Vector2(-from_side * tuning.shaft_assist, 0.0)
	if reach.x == 0.0 or not test_move(global_transform, reach, hit):
		return 0.0
	return absf(hit.get_travel().x) / tuning.wall_jump_push + 0.05


func _launch(height: float) -> void:
	velocity.y = -tuning.launch_speed(height)
	_jump_buffer_left = 0.0
	_coyote_left = 0.0
	_wall_coyote_left = 0.0
	_can_cut_jump = true
	is_wall_sliding = false
	_glide_left = 0.0


## Returns false when standing on solid ground, so the press becomes a normal jump.
func _drop_through_platform() -> bool:
	set_collision_mask_value(ONE_WAY_LAYER, false)
	if test_move(global_transform, Vector2(0.0, 2.0)):
		set_collision_mask_value(ONE_WAY_LAYER, true)
		return false
	_drop_left = DROP_THROUGH_TIME
	_coyote_left = 0.0
	global_position.y += 1.0
	return true


func _move_dashing(delta: float) -> void:
	is_wall_sliding = false
	# The last step may be shorter, so the dash covers exactly its set distance.
	var step_share := clampf(_dash_left / delta, 0.0, 1.0)
	velocity = Vector2(facing * maxf(tuning.dash_speed, _dash_carry) * step_share, 0.0)
	move_and_slide()
	_dash_left -= delta
	if is_on_wall():
		_end_dash()
		velocity.x = 0.0
	elif _dash_left <= 0.0001:
		_end_dash()
		var exit_speed := maxf(tuning.dash_speed, _dash_carry)
		if is_on_floor():
			exit_speed = minf(exit_speed, _held_speed() if controls.dash_held else tuning.run_speed)
		velocity.x = facing * exit_speed
		_from_slide = _dash_carry > 0.0


func _move_normally(delta: float) -> void:
	_update_sprint()
	_steer(delta)

	if _can_cut_jump and not controls.jump_held and velocity.y < 0.0:
		velocity.y *= tuning.short_hop
		_can_cut_jump = false

	# Half of gravity before the move and half after gives exact jump heights.
	var gravity := tuning.rise_gravity() if velocity.y < 0.0 else tuning.fall_gravity()
	if _from_slide:
		gravity *= _flight
	# After a jump off a fast slide he may fall faster, or he would outrun the slope and never land on it.
	var fastest := SlideField.TOP_SPEED if _from_slide and _flight == 1.0 else tuning.max_fall_speed
	velocity.y = minf(velocity.y + gravity * delta * 0.5, fastest)
	is_wall_sliding = not is_on_floor() and velocity.y > 0.0 \
			and wall_side != 0 and (int(controls.move) == wall_side or _is_gripping_wall())
	if is_wall_sliding:
		velocity.y = minf(velocity.y, tuning.wall_slide_speed)
		facing = wall_side
	floor_snap_length = RAMP_SNAP if is_on_ramp() else FLAT_SNAP
	if velocity.y < 0.0:
		_nudge_around_corner(velocity.y * delta)
	move_and_slide()
	if not is_on_floor() and not is_wall_sliding:
		velocity.y = minf(velocity.y + gravity * delta * 0.5, fastest)


## Speed while dash stays held. Flow State is always the fastest.
func _held_speed() -> float:
	return tuning.sprint_speed * (tuning.element_pace if temperature.is_acting() else 1.0)


func _update_sprint() -> void:
	if not controls.dash_held:
		_sprint_ready = false
	if not controls.dash_held or controls.move == 0.0:
		is_sprinting = false
	elif is_on_floor() and _sprint_ready:
		is_sprinting = true


func _steer(delta: float) -> void:
	var move := controls.move
	if maxf(_wall_push_left, _shaft_assist_left) > 0.0 and int(move) == _last_wall_side:
		return
	if _is_gripping_wall():
		return
	if _from_slide and not is_on_floor():
		_steer_launch(delta)
		return
	# With no direction held, a wall jump keeps carrying Kelvin across.
	if move == 0.0 and (_from_wall_jump or _from_rebound) and not is_on_floor():
		return
	if move != 0.0:
		facing = int(move)

	var top_speed := _held_speed() if is_sprinting else tuning.run_speed
	var target := move * top_speed
	var rate: float
	if move == 0.0:
		rate = _rate(tuning.run_speed, tuning.stop_time)
	elif velocity.x != 0.0 and signf(velocity.x) != move:
		rate = _rate(tuning.run_speed, tuning.turn_time)
	elif absf(velocity.x) > top_speed:
		rate = _rate(tuning.run_speed, tuning.stop_time)
		if not is_on_floor():
			rate = tuning.momentum_loss
		elif _is_coasting:
			rate = SlideField.COAST
	else:
		rate = _rate(tuning.run_speed, tuning.accel_time)
	_is_coasting = _is_coasting and move != 0.0 and absf(velocity.x) > top_speed and signf(velocity.x) == move
	var keeps_momentum := move != 0.0 and absf(velocity.x) > top_speed and signf(velocity.x) == move
	if not is_on_floor() and not keeps_momentum:
		rate *= tuning.air_control
	velocity.x = move_toward(velocity.x, target, rate * delta)


## After a launch he keeps his speed unless he steers against it.
func _steer_launch(delta: float) -> void:
	if controls.move != 0.0 and signf(velocity.x) != controls.move:
		velocity.x = move_toward(velocity.x, 0.0, SlideField.AIR_BRAKE * delta)
	if absf(velocity.x) <= tuning.run_speed:
		_from_slide = false


func is_sliding() -> bool:
	return ride != null and temperature.state() == KelvinState.ICE


## In the air after a slide.
func is_flying() -> bool:
	return _from_slide and not is_on_floor()


func _leave_slope() -> void:
	ride = null
	_from_slide = false
	_is_coasting = false
	_lip_boost = false
	_lip_left = 0.0


## Lands on a slope, or steps onto its top from level ground.
func _catch_slope(delta: float, was_grounded: bool) -> void:
	if slide_field == null or is_out or is_aiming_rebound or ride != null:
		return
	var found := slide_field.under(global_position, 30.0 + velocity.length() * delta * 2.0, was_grounded and velocity.y >= 0.0)
	if found.is_empty():
		return
	var way: Vector2 = found.slope.along(found.far)
	# Still on his way up and off it. Someone standing on it, such as after a hit, is not.
	if not found.steps_on and not is_on_floor() and velocity.dot(Vector2(-way.y, way.x) * found.slope.way) < -1.0:
		return
	ride = found.slope
	ride_at = found.far
	ride_speed = velocity.dot(way)
	if is_dashing:
		_end_dash()
	is_sprinting = false
	is_wall_sliding = false
	_can_cut_jump = false
	_from_wall_jump = false
	_from_rebound = false
	_from_slide = false
	_is_coasting = false
	_glide_left = 0.0
	_lip_boost = false
	_air_dash_ready = true
	global_position = ride.point(ride_at)
	if not was_grounded:
		landed.emit(_air_time)
	_air_time = 0.0
	if is_sliding():
		slide_started.emit()


## On a slope he follows its line exactly, so every slide at the same speed ends the same way.
## Ice is not used up while he slides. Dashing waits until he is off.
func _ride_slope(delta: float) -> void:
	var is_icy := is_sliding()
	var down := ride.along(ride_at)
	if controls.jump_pressed or _jump_buffer_left > 0.0:
		_jump_buffer_left = 0.0
		if is_icy and ride.length - ride_at < maxf(ride_speed, SlideField.START_SPEED) * SlideField.LIP_EARLY:
			_lip_boost = true
		else:
			_go_off(Vector2(down.x * ride_speed, 0.0), is_icy)
			_flight = 1.0
			_launch(tuning.jump_height)
			jumped.emit()
			move_and_slide()
			return
	if is_icy:
		var pull := SlideField.PULL * maxf(down.y, 0.0) / sqrt(0.5)
		if controls.move == -ride.way:
			pull -= SlideField.BRAKE
		ride_speed = clampf(ride_speed + pull * delta, SlideField.START_SPEED, SlideField.TOP_SPEED)
		facing = ride.way
	else:
		ride_speed = move_toward(ride_speed, controls.move * ride.way * SlideField.WADE_SPEED + 30.0 * down.y, 1400.0 * delta)
		if controls.move != 0.0:
			facing = int(controls.move)
	ride_at += ride_speed * delta
	if ride_at >= ride.length:
		var at := ride.points[-1]
		var way := ride.along(ride.length)
		var is_perfect := _lip_boost
		global_position = at
		_go_off(way * ride_speed, is_icy)
		_flight = SlideField.FLIGHT
		if is_icy and is_perfect:
			_boost_launch()
		elif is_icy:
			_lip_left = SlideField.LIP_LATE
			slid_off.emit(false)
		move_and_slide()
	elif ride_at < 0.0:
		var top := ride.points[0]
		var way := ride.way
		_go_off(Vector2(-way * absf(ride_speed), 10.0), false)
		global_position = top + Vector2(-way * 2.0, -0.5)
		move_and_slide()
	else:
		global_position = ride.point(ride_at)
		velocity = ride.along(ride_at) * ride_speed


func _go_off(speed: Vector2, is_launch: bool) -> void:
	_leave_slope()
	velocity = speed
	_from_slide = is_launch
	_sprint_ready = controls.dash_held
	_coyote_left = 0.0
	_can_cut_jump = false
	_air_time = 0.0
	_was_on_floor = false
	takeoff_position = global_position
	_peak_y = global_position.y


func _boost_launch() -> void:
	velocity *= SlideField.LIP_BOOST
	slid_off.emit(true)


## Back up after a fall, when the arena's Bounce is on.
func _bounce(fallen: float) -> void:
	var height := minf(fallen * tuning.bounce, MovementTuning.HIGHEST_BOUNCE)
	if height < 8.0 or controls.down or is_dashing:
		return
	_launch(height)
	_can_cut_jump = false
	jumped.emit()


func _rate(speed: float, time: float) -> float:
	return speed / maxf(time, 0.001)


func _nudge_around_corner(rise: float) -> void:
	var up := Vector2(0.0, rise)
	if not test_move(global_transform, up):
		return
	for distance in range(1, int(tuning.corner_nudge) + 1):
		for side: int in [facing, -facing]:
			var shift := Vector2(side * distance, 0.0)
			if not test_move(global_transform, shift) \
					and not test_move(global_transform.translated(shift), up):
				global_position += shift
				return


func _track_landing(delta: float) -> void:
	var on_floor := is_on_floor()
	if on_floor:
		if not _was_on_floor and _air_time > 0.0:
			last_jump_height = maxf(takeoff_position.y - _peak_y, 0.0)
			last_jump_distance = absf(global_position.x - takeoff_position.x)
			last_air_time = _air_time
			landed.emit(_air_time)
			_bounce(global_position.y - _peak_y)
		takeoff_position = global_position
		_peak_y = global_position.y
		_air_time = 0.0
	else:
		_air_time += delta
		_peak_y = minf(_peak_y, global_position.y)
	_was_on_floor = on_floor
