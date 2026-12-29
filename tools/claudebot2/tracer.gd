class_name Tracer
extends PlayerControls
## Follows a recorded run by working out, step by step, which buttons would make it. A recording keeps where he was,
## how he looked and what he did, but not the buttons.

const EVERY := GhostRun.EVERY
const DT := 1.0 / 60.0
## Charging takes this many steps, and a little more to be sure.
const CHARGE := 46
const T := preload("res://tools/claudebot2/tape.gd")

var run: GhostRun
var player: Player
var step := 0
## The step of the recording he is at. `lead` is how many steps he is ahead of it.
var now := 0
var lead := 0
## The buttons of the recorded run, when they are known. He uses them for as long as he is right on its path.
var guide := PackedInt32Array()
## Jumps and dashes of the recording that he has moved past without doing them yet.
var _owed := {}
## Buttons already settled, played as they are. After them, `forced` ({step: keys}) goes before its own ideas.
var settled := PackedInt32Array()
var forced := {}
## The farthest he has been from the recording, and where he is off by now.
var off := 0.0
var worst := 0.0
var _at := {}
var _attack := {}
var _last := 0
var _held_jump := false


func _init(from: GhostRun, who: Player, keys := PackedInt32Array(), extra := {}) -> void:
	run = from
	player = who
	settled = keys
	forced = extra
	var shots: Array[int] = []
	for event: Array in run.events:
		if not _at.has(event[0]):
			_at[event[0]] = {}
		_at[event[0]][event[1]] = event[2]
		if event[1] == "shot":
			shots.append(event[0])
			_attack[event[0]] = true
		elif event[1] == "charge":
			var from_step: int = event[0] - CHARGE - 4
			for i in range(shots.size() - 1, -1, -1):
				if event[0] - shots[i] >= CHARGE - 2:
					from_step = shots[i]
					break
			for at in range(maxi(from_step, 0), event[0]):
				_attack[at] = true
			_attack.erase(event[0])


## Moves to another step of the recording.
func skip_to(new_lead: int) -> void:
	for at in range(step + lead, step + new_lead):
		for what: String in ["jump", "dash"]:
			if _happens(at, what):
				_owed[what] = true
	lead = new_lead


func poll() -> void:
	now = maxi(step + lead, 0)
	# Where he should be now is known after every second step.
	if now > 0 and (now - 1) % EVERY == 0 and (now - 1) / EVERY < run.places.size():
		off = player.global_position.distance_to(run.places[(now - 1) / EVERY])
		worst = maxf(worst, off)
	var keys: int
	if step < settled.size():
		keys = settled[step]
	elif forced.has(step):
		keys = forced[step]
	elif off < 1.5 and now < guide.size() and _owed.is_empty():
		keys = guide[now]
	else:
		keys = _think()
		_owed.clear()
	_held_jump = keys & T.JUMP != 0
	_last = keys
	move = float(keys & T.R != 0) - float(keys & T.L != 0)
	up = keys & T.U != 0
	down = keys & T.D != 0
	jump_held = _held_jump
	dash_held = keys & T.DASH != 0
	rebound_held = keys & T.REBOUND != 0
	attack_held = keys & T.ATTACK != 0
	turbo_held = keys & T.TURBO != 0
	step += 1


func _place(sample: int) -> Vector2:
	return run.places[clampi(sample, 0, run.places.size() - 1)]


func _look(sample: int) -> int:
	return run.looks[clampi(sample, 0, run.looks.size() - 1)]


func _happens(at: int, what: String) -> bool:
	return at == now and _owed.has(what) or _at.has(at) and _at[at].has(what)


func _think() -> int:
	var next := ceili(now / float(EVERY))
	var look := _look(next)
	var keys := 0
	if _attack.has(now):
		keys |= T.ATTACK
	# Dash is recorded with every place. It is let go just before a new press.
	var is_even := now % EVERY == 0
	var held := GhostRun.is_held(look) if is_even else GhostRun.is_held(_look(next - 1)) and GhostRun.is_held(look)
	if _happens(now, "dash"):
		held = true
	elif _happens(now + 1, "dash"):
		held = false
	if held:
		keys |= T.DASH

	# Aiming a rebound: hold the button and the way it went, and let go when the recording did.
	var coils := GhostRun.pose_of(look) == &"coil"
	if player.is_aiming_rebound or coils:
		var turn := _next_rebound()
		if turn.x >= now:
			keys |= _aim(deg_to_rad(turn.y))
			var starts := player.is_aiming_rebound or is_even or _starts_now(next)
			if now < turn.x and starts:
				keys |= T.REBOUND
			return keys

	if _happens(now, "jump"):
		keys |= T.JUMP
	elif _happens(now + 1, "jump"):
		pass # A new press needs a release first.
	elif _held_jump and player.velocity.y < 0.0 and player._can_cut_jump and _keeps_rising(next):
		keys |= T.JUMP
	elif _held_jump and not player._can_cut_jump and player._jump_buffer_left > 0.0:
		keys |= T.JUMP
	if player.ride != null:
		return keys | _on_slope(next)
	if _drops(next):
		return keys | T.JUMP | T.D
	return keys | _way(_best_move(next, held))


func _way(value: int) -> int:
	return T.R if value > 0 else T.L if value < 0 else 0


func _aim(angle: float) -> int:
	var way := Vector2.from_angle(angle)
	return _way(roundi(way.x)) | (T.U if way.y < -0.3 else 0) | (T.D if way.y > 0.3 else 0)


func _next_rebound() -> Vector2i:
	for at in range(now, now + 60):
		if _happens(at, "rebound"):
			return Vector2i(at, _at[at].rebound)
	return Vector2i(-1, 0)


## True when he stopped to aim in the first of the two steps before this place.
func _starts_now(next: int) -> bool:
	return _place(next).distance_to(player.global_position) < player.velocity.length() * DT * 0.6 + 0.2


## Would he be nearer the recording with jump still held?
func _keeps_rising(next: int) -> bool:
	var steps := next * EVERY - now + 1
	var best := INF
	var keep := true
	for cut in range(0, steps + 3):
		var y := player.global_position.y
		var speed := player.velocity.y
		var miss := 0.0
		for i in steps + 2:
			if i == cut and speed < 0.0:
				speed *= player.tuning.short_hop
			var gravity := player.tuning.rise_gravity() if speed < 0.0 else player.tuning.fall_gravity()
			speed += gravity * DT * 0.5
			y += speed * DT
			speed += gravity * DT * 0.5
			if i == steps - 1:
				miss += absf(y - _place(next).y)
			elif i == steps + 1:
				miss += absf(y - _place(next + 1).y)
		if miss < best - 0.05:
			best = miss
			keep = cut > 0
	return keep


## Down through a thin platform.
func _drops(next: int) -> bool:
	if not player.is_on_floor() or _last & T.JUMP or _place(next + 1).y < player.global_position.y + 1.2:
		return false
	player.set_collision_mask_value(Player.ONE_WAY_LAYER, false)
	var is_thin := not player.test_move(player.global_transform, Vector2(0.0, 2.0))
	player.set_collision_mask_value(Player.ONE_WAY_LAYER, true)
	return is_thin and absf(player.velocity.x) * DT * 3.0 < 40.0 and player.test_move(player.global_transform, Vector2(0.0, 2.0))


func _on_slope(next: int) -> int:
	var slope := player.ride
	if not player.is_sliding():
		return _way(signi(roundi(signf(_place(next + 1).x - player.global_position.x))))
	# Off the end 1.2 times as fast means he jumped right at it.
	var left := slope.length - player.ride_at
	if left < player.ride_speed * SlideField.LIP_EARLY * 0.8 and not player._lip_boost and not _last & T.JUMP:
		var end := slope.points[-1]
		for i in range(next, mini(next + 20, run.places.size() - 2)):
			if (_place(i).x - end.x) * slope.way > 0.0:
				if absf(_place(i + 1).x - _place(i).x) / (EVERY * DT) > absf(slope.along(slope.length).x) * player.ride_speed * 1.1:
					return T.JUMP | _way(slope.way)
				break
	var ahead := (player.global_position.x - _place(next - 1).x) * slope.way
	return _way(-slope.way if ahead > 3.0 else slope.way)


## The move key that brings him nearest to the next two recorded places.
func _best_move(next: int, held: bool) -> int:
	var look := _look(next)
	var side := GhostRun.facing_of(look)
	if _happens(now, "dash"):
		return side if now % EVERY == 0 else GhostRun.facing_of(_look(next))
	if GhostRun.pose_of(look) == &"wall" and not player.is_on_floor():
		return side
	if player.is_dashing or player._glide_left > 0.0:
		return side
	var steps := next * EVERY - now + 1
	var before := signi(int(_last & T.R)) - signi(int(_last & T.L))
	var best := INF
	var pick := before
	var here := _place(next).x
	var after := _place(next + 1).x
	for first: int in [before, 1, 0, -1]:
		for second: int in ([1, 0, -1] if steps > 1 else [0]):
			for third: int in [1, 0, -1]:
				var at := Vector2(player.global_position.x, player.velocity.x)
				at = _steered(at, first, held)
				if steps > 1:
					at = _steered(at, second, held)
				var miss := absf(at.x - here)
				at = _steered(_steered(at, third, held), third, held)
				miss += 0.6 * absf(at.x - after)
				if first != before:
					miss += 0.04
				if first != 0 and first != side:
					miss += 0.12
				if miss < best - 0.001:
					best = miss
					pick = first
	return pick


## x and speed after one now, by the same rules as Player._steer.
func _steered(from: Vector2, way: int, held: bool) -> Vector2:
	var tuning := player.tuning
	var speed := from.y
	var is_free := true
	if maxf(player._wall_push_left, player._shaft_assist_left) > 0.0 and way == player._last_wall_side:
		is_free = false
	elif player._from_slide and not player.is_on_floor():
		if way != 0 and signf(speed) != way:
			speed = move_toward(speed, 0.0, SlideField.AIR_BRAKE * DT)
		is_free = false
	elif way == 0 and (player._from_wall_jump or player._from_rebound) and not player.is_on_floor():
		is_free = false
	if is_free:
		var fast := held and way != 0 and (player.is_sprinting or player.is_on_floor() and player._sprint_ready)
		var top := player._held_speed() if fast else tuning.run_speed
		var rate: float
		var keeps := way != 0 and absf(speed) > top and signf(speed) == way
		if way == 0:
			rate = tuning.run_speed / tuning.stop_time
		elif speed != 0.0 and signf(speed) != way:
			rate = tuning.run_speed / tuning.turn_time
		elif keeps:
			rate = tuning.momentum_loss if not player.is_on_floor() else SlideField.COAST if player._is_coasting else tuning.run_speed / tuning.stop_time
		else:
			rate = tuning.run_speed / tuning.accel_time
		if not player.is_on_floor() and not keeps:
			rate *= tuning.air_control
		speed = move_toward(speed, way * top, rate * DT)
	if player.wall_side != 0 and signf(speed) == player.wall_side:
		return Vector2(from.x, 0.0)
	return Vector2(from.x + speed * DT, speed)
