extends PlayerControls
## Plays a scripted run: always right, with jumps, dashes and aimed rebounds at set places.

var room: MovementRoom
## Each: [x to jump at, steps to hold].
var jumps: Array = []
## Each: [x to start, x to stop].
var dashes: Array = []
## The direction for each rebound, in order.
var aims: Array = []
## Which way to steer in the air after each rebound. Missing ones steer right.
var steers: Array = []
var aim_steps := 9
var used := 0
var _hold := 0
var _aim_hold := 0
var _dashed := false
var _last: ReboundField.Target


func poll() -> void:
	var p := room.player
	var x := p.global_position.x
	jump_pressed = false
	rebound_pressed = false
	if p.is_aiming_rebound:
		var aim: Vector2 = aims[used - 1]
		move = signf(aim.x)
		up = aim.y < 0.0
		down = aim.y > 0.0
		_aim_hold -= 1
		rebound_held = _aim_hold > 0
		_last = p.rebound_target
		return
	up = false
	down = false
	rebound_held = false
	move = 1.0
	if p.is_on_floor():
		_last = null
	elif used > 0 and used <= steers.size():
		move = steers[used - 1]
	for jump: Array in jumps:
		if x >= jump[0] and x < jump[0] + 12.0 and p.is_on_floor():
			jump_pressed = true
			_hold = jump[1]
	_hold -= 1
	jump_held = _hold > 0
	dash_held = dashes.any(func(d: Array) -> bool: return x >= d[0] and x < d[1])
	dash_pressed = dash_held and not _dashed
	_dashed = dash_held
	if used < aims.size() and not p.is_on_floor():
		var near: ReboundField.Target = p.rebound_field.nearest(p.chest(), 46.0)
		if near != null and near != _last:
			used += 1
			_aim_hold = aim_steps
			rebound_pressed = true
			rebound_held = true
