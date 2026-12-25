extends SceneTree
## Rebound tests, including a bot that plays the whole practice room.
##   Godot --headless --audio-driver Dummy --fixed-fps 60 --path . -s tests/test_rebound.gd

class Plan extends PlayerControls:
	## `plan` receives the step number and returns the held actions as letters:
	## l r u d for directions, j jump, s dash, k rebound.
	var plan: Callable
	var step := -1
	var _before := ""

	func poll() -> void:
		step += 1
		var now: String = plan.call(step)
		move = float(now.contains("r")) - float(now.contains("l"))
		up = now.contains("u")
		down = now.contains("d")
		jump_held = now.contains("j")
		jump_pressed = jump_held and not _before.contains("j")
		dash_held = now.contains("s")
		dash_pressed = dash_held and not _before.contains("s")
		rebound_held = now.contains("k")
		rebound_pressed = rebound_held and not _before.contains("k")
		_before = now

class Bot extends PlayerControls:
	## Runs right, jumps at ledges, and aims each rebound at the next goal.
	const NEXT := {0: 1, 1: "0", 2: 3, 3: 4, 4: "1", 5: 6, 6: 7, 7: "2"}
	const JUMP_AT := [450.0, 1130.0, 1478.0, 2216.0]
	var room: MovementRoom
	var last: ReboundField.Target
	var goal := Vector2.INF
	var hold := 0
	var jump_hold := 0

	func poll() -> void:
		var p := room.player
		jump_pressed = false
		rebound_pressed = false
		if p.is_aiming_rebound:
			hold -= 1
			rebound_held = hold > 0
			goal = _goal_after(p.rebound_target)
			last = p.rebound_target
			_aim_at(goal)
			return
		up = false
		down = false
		rebound_held = false
		if p.is_on_floor():
			goal = Vector2.INF
			last = null
			move = 1.0
			for x: float in JUMP_AT:
				if p.global_position.x > x and p.global_position.x < x + 14.0:
					jump_pressed = true
					jump_hold = 30
		elif goal != Vector2.INF:
			var offset := goal.x - p.global_position.x
			move = signf(offset) if absf(offset) > 10.0 else 0.0
		jump_hold -= 1
		jump_held = jump_hold > 0
		if not p.is_on_floor():
			var near := room.get_node("ReboundField").nearest(p.chest(), p.tuning.rebound_reach) as ReboundField.Target
			if near != null and near != last and not near.was_redirected:
				rebound_pressed = true
				rebound_held = true
				hold = 8

	func _goal_after(target: ReboundField.Target) -> Vector2:
		var field: ReboundField = room.get_node("ReboundField")
		var here := room.player.chest()
		if target.is_shot:
			if here.x > 2560.0:
				return room.level.checkpoints[3] + Vector2(30, -20)
			for other in field.targets:
				if other.is_shot and other.position.x > here.x + 70.0:
					return other.position
			return room.level.checkpoints[3]
		var next: Variant = NEXT[field.targets.find(target)]
		return field.targets[next].position if next is int else room.level.checkpoints[int(next)] + Vector2(20, -20)

	func _aim_at(point: Vector2) -> void:
		var best := INF
		for x: int in [-1, 0, 1]:
			for y: int in [-1, 0, 1]:
				if x == 0 and y == 0:
					continue
				var miss := INF
				for step in room.player.tuning.rebound_path(Vector2(x, y).normalized()):
					miss = minf(miss, (room.player.chest() + step).distance_to(point))
				if miss < best:
					best = miss
					move = x
					up = y < 0
					down = y > 0

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _test_move()
	await _test_room()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print(("ok    " if condition else "FAIL  ") + label)


func steps(count: int) -> void:
	for i in count:
		await physics_frame


func clear() -> void:
	for child in root.get_children():
		child.free()


func world(targets: Array, plan: Callable, solids: Array = [], at := Vector2(0, 20)) -> Player:
	var level := LevelData.from_dict({"spawn": [0, 0], "bounds": [-5000, -5000, 5000, 5000], "solids": solids, "targets": targets})
	var view := LevelView.new()
	root.add_child(view)
	view.build(level)
	var field := ReboundField.new()
	root.add_child(field)
	var player: Player = load("res://scenes/player.tscn").instantiate()
	var controls := Plan.new()
	controls.plan = plan
	player.controls = controls
	root.add_child(player)
	field.build(level, player)
	player.respawn(at)
	return player


func _test_move() -> void:
	var orb := {"type": "float", "at": [0, 0]}
	var aims := {"": Vector2(0, -1), "r": Vector2(1, 0), "l": Vector2(-1, 0), "d": Vector2(0, 1), "ru": Vector2(1, -1), "ld": Vector2(-1, 1)}
	for keys: String in aims:
		var launched := [Vector2.ZERO]
		var p := world([orb], func(s: int) -> String: return keys + ("k" if s >= 3 and s < 12 else ""))
		p.rebounded.connect(func(d: Vector2) -> void: launched[0] = d)
		await steps(16)
		check(launched[0].is_equal_approx(aims[keys].normalized()), "aiming '%s' launches %s" % [keys, launched[0].snapped(Vector2(0.1, 0.1))])
		clear()

	var far := world([{"type": "float", "at": [300, 0]}], func(s: int) -> String: return "k" if s > 3 else "")
	await steps(20)
	check(not far.is_aiming_rebound, "a target out of reach does nothing")
	clear()
	var blocked := world([{"type": "float", "at": [50, 0]}], func(s: int) -> String: return "k" if s > 3 else "", [[20, -200, 8, 400]])
	await steps(8)
	check(not blocked.is_aiming_rebound, "a target behind a wall does nothing")
	clear()

	var sloppy := [Vector2.ZERO]
	var fingers := world([orb], func(s: int) -> String: return ("r" if s < 9 else "") + ("u" if s < 11 else "") + ("k" if s >= 3 and s < 12 else ""))
	fingers.rebounded.connect(func(d: Vector2) -> void: sloppy[0] = d)
	await steps(16)
	check(sloppy[0].x > 0.5 and sloppy[0].y < -0.5, "a diagonal survives lifting keys one at a time")
	clear()

	# Each plan lists when keys are down: [first step, last step, keys].
	var ways := {
		"up then right, tapped in turn": [[[3, 24, "k"], [5, 9, "u"], [12, 16, "r"]], Vector2(1, -1)],
		"left held while up is tapped": [[[0, 24, "l"], [3, 19, "k"], [5, 9, "u"]], Vector2(-1, -1)],
		"both let go before launching": [[[3, 24, "k"], [5, 12, "ur"]], Vector2(1, -1)],
		"changing from up-right to right": [[[3, 34, "k"], [5, 10, "u"], [5, 34, "r"]], Vector2(1, 0)],
	}
	for way: String in ways:
		var went := [Vector2.ZERO]
		var keys: Array = ways[way][0]
		var aimer := world([orb], func(s: int) -> String:
			var now := ""
			for part: Array in keys:
				if s >= part[0] and s < part[1]:
					now += part[2]
			return now)
		aimer.rebounded.connect(func(d: Vector2) -> void: went[0] = d)
		await steps(40)
		check(went[0].is_equal_approx((ways[way][1] as Vector2).normalized()), "aim: %s" % way)
		clear()

	var held := world([orb], func(s: int) -> String: return "k" if s >= 3 else "")
	await steps(30)
	check(held.is_aiming_rebound and held.velocity == Vector2.ZERO, "holding hangs in the air")
	await steps(40)
	check(not held.is_aiming_rebound, "holding too long launches by itself")
	clear()

	var up := world([orb], func(s: int) -> String: return ("u" if s >= 2 and s < 30 else "") + ("j" if s >= 5 and s < 30 else "") + ("k" if s >= 3 and s < 12 else ""))
	var jumps := [0]
	up.jumped.connect(func() -> void: jumps[0] += 1)
	var top := 0.0
	for i in 60:
		await physics_frame
		top = minf(top, up.global_position.y - 20.0)
	check(jumps[0] == 0, "using W to aim does not also jump")
	check(top < -115.0 and top > -155.0, "an upward launch rises about 130 px (%.0f)" % -top)
	clear()

	var eager := world([orb], func(s: int) -> String: return ("u" if s < 12 else "r") + ("k" if s >= 3 and s < 12 else "") + ("s" if s >= 8 and s < 11 else ""))
	var bursts := [0, 0.0]
	eager.dashed.connect(func(_way: int) -> void:
		bursts[0] += 1
		bursts[1] = eager.chest().y)
	await steps(50)
	check(bursts[0] == 1 and bursts[1] < -20.0, "a dash pressed while aiming comes after the launch has risen (%d, at %.0f)" % bursts)
	clear()

	var drift := world([orb], func(s: int) -> String: return "rk" if s >= 3 and s < 10 else "")
	await steps(28)
	check(drift.velocity.x > 400.0, "letting go of the arrows keeps launch speed (%.0f)" % drift.velocity.x)
	clear()

	var dash := world([orb], func(s: int) -> String: return ("s" if s in [1, 26] else "") + ("k" if s >= 16 and s < 22 else ""), [], Vector2(-40, 20))
	var dashes := [0]
	dash.dashed.connect(func(_d: int) -> void: dashes[0] += 1)
	await steps(32)
	check(dashes[0] == 2, "a rebound restores the air dash (%d dashes)" % dashes[0])
	clear()

	var chain: Array = []
	for i in 7:
		chain.append({"type": "float", "at": [i * 170, 0]})
	var count := [0]
	var runner := world(chain, func(_s: int) -> String: return "")
	runner.rebounded.connect(func(_d: Vector2) -> void: count[0] += 1)
	var field := runner.rebound_field
	runner.controls.plan = func(s: int) -> String:
		if runner.is_aiming_rebound:
			return "ru"
		var near := field.nearest(runner.chest(), 40.0)
		return "ruk" if near != null and near.position.x > runner.global_position.x - 20.0 and s > 2 else "r"
	await steps(330)
	check(count[0] >= 5, "chains five or more launches without landing (%d)" % count[0])
	clear()

	var shot := world([{"type": "shooter", "at": [150, 0], "velocity": [-200, 0], "every": 60.0}], func(s: int) -> String: return "rk" if s >= 40 and s < 46 else "", [[-50, 20, 100, 10]])
	await steps(52)
	var thrown: Array = shot.rebound_field.targets.filter(func(t: ReboundField.Target) -> bool: return t.was_redirected)
	check(thrown.size() == 1 and thrown[0].velocity.x < 0.0, "a caught shot is thrown the other way")
	clear()

	var bad := LevelData.from_dict({"spawn": [0, 0], "bounds": [0, 0, 9, 9], "targets": ["x", {"at": [1]}, {"type": "shooter", "at": [0, 0]}, {"at": [5, 5]}]})
	check(bad.targets.size() == 1, "broken targets in a level file are skipped")


func _test_room() -> void:
	var room: MovementRoom = load("res://scenes/rebound_room.tscn").instantiate()
	room.load_saved_settings = false
	root.add_child(room)
	var bot := Bot.new()
	bot.room = room
	room.player.controls = bot
	var falls := [0]
	var launches := [0]
	room.player.respawned.connect(func() -> void: falls[0] += 1)
	room.player.rebounded.connect(func(_d: Vector2) -> void: launches[0] += 1)
	var effect: AbsorbEffect = room.get_node("AbsorbEffect")
	var brightest := 0.0
	var most_sparks := 0
	var time := 0
	var reached := -1
	while time < 60 * 60 and room.player.global_position.x < 2850.0:
		await physics_frame
		time += 1
		brightest = maxf(brightest, effect.flash)
		most_sparks = maxi(most_sparks, effect.sparks.size())
		if room.player.is_on_floor():
			for i in room.level.checkpoints.size():
				if i > reached and room._respawn_at == room.level.checkpoints[i]:
					reached = i
					print("      checkpoint %d after %.1f s, %d falls" % [i + 1, time / 60.0, falls[0]])
	check(most_sparks > 20 and brightest > 0.5, "rebounds pull energy into Kelvin (%d sparks, flash %.2f)" % [most_sparks, brightest])
	await steps(120)
	check(effect.sparks.is_empty(), "absorbed sparks all clear away")
	check(room.player.global_position.x >= 2850.0, "a bot finishes the practice room (%.1f s, %d falls, %d launches)" % [time / 60.0, falls[0], launches[0]])
	room.player.controls = PlayerControls.new()
	room.player.global_position = Vector2(2600, 500)
	await steps(3)
	check(room.player.global_position.distance_to(room.level.checkpoints[3]) < 5.0, "falling returns to the last checkpoint")
	room.restart()
	check(room.player.global_position == room.level.spawn, "restart returns to the beginning")
	clear()
