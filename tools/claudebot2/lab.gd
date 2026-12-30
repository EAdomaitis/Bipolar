extends SceneTree
## The movement lab: tries every timing of a move in the real game and keeps the numbers.
##   PART=ground godot --headless --fixed-fps 1 --path . --audio-driver Dummy -s tools/claudebot2/lab.gd
## Parts: ground, climb_narrow, climb_middle, climb_wide, climb_one, slide, steam_ice, steam_flow, steam_fire, rebound, small, skate_ground, skate_water, portal. Each writes builds/claudebot2/lab_<part>.json.

const T := preload("res://tools/claudebot2/tape.gd")
var rooms: RunRoom
var player: Player
var out := {}
var _least := 9999


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	RunRoom.use_scratch()
	rooms = RunRoom.new(self)
	var part := OS.get_environment("PART")
	var began := Time.get_ticks_msec()
	await call(part)
	DirAccess.make_dir_recursive_absolute("res://builds/claudebot2")
	FileAccess.open("res://builds/claudebot2/lab_%s.json" % part, FileAccess.WRITE).store_string(JSON.stringify(out, "\t"))
	print(part, ": ", rooms.played, " steps in ", (Time.get_ticks_msec() - began) / 1000.0, " s")
	RunRoom.clean_scratch()
	quit()


## Opens a made-up level.
func room(data: Dictionary) -> void:
	var full := {"name": "Lab", "theme": "", "spawn": [100, 0], "bounds": [0, -3000, 12000, 900], "solids": [[-16, -3000, 16, 3400], [0, 0, 12000, 96]]}
	full.merge(data, true)
	var path := "user://claudebot2_lab_%d.json" % OS.get_process_id()
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(full))
	rooms.open({"id": "lab", "name": "Lab", "path": path})
	player = rooms.room.player
	DirAccess.remove_absolute(path)


## Plays keys and gives back the steps it took to reach `there` (a test of the player), or 9999, with how fast he was going.
func time_to(keys: PackedInt32Array, there: Callable, most := 900, element := &"") -> Array:
	var found := [9999, Vector2.ZERO, Vector2.ZERO]
	await rooms.play(keys, most, func(step: int) -> bool:
		if step == 0 and element != &"":
			player.temperature.set_step(KelvinState.step_of(element))
		if there.call():
			# Set piece by piece: a function inside a function only gets a copy of plain variables.
			found[0] = step + 1
			found[1] = player.velocity
			found[2] = player.global_position
			return true
		return false)
	return found


func tape(length: int, base: int) -> PackedInt32Array:
	var keys := PackedInt32Array()
	keys.resize(length)
	keys.fill(base)
	return keys


func hold(keys: PackedInt32Array, from: int, steps: int, what: int) -> void:
	for i in range(maxi(from, 0), mini(from + steps, keys.size())):
		keys[i] |= what


## How long a try may take: a little over the best so far.
func cap(rows: Array, most: int) -> int:
	_least = most if rows.is_empty() else mini(_least, rows[-1][0])
	return mini(most, _least + 6)


## Best first.
func rank(rows: Array) -> Array:
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return rows


## Level ground, 1500 pixels.
func ground() -> void:
	room({})
	var there := func() -> bool: return player.global_position.x >= 1600.0
	out.run = (await time_to(tape(900, T.R), there))[0]
	out.sprint = (await time_to(tape(900, T.R | T.DASH), there))[0]
	# Dash over and over, without jumping.
	var rows := []
	for every in range(16, 40):
		var keys := tape(900, T.R)
		for at in range(0, 900, every):
			hold(keys, at, every - 1, T.DASH)
		rows.append([(await time_to(keys, there))[0], every])
	out.redash = rank(rows).slice(0, 8)
	# Dash, jump out of it, dash again on landing or in the air.
	rows = []
	for jump in range(1, 12, 2):
		for held: int in [1, 4, 9, 24]:
			for every in range(14, 56, 3):
				rows.append([(await time_to(_hops(jump, held, every), there, cap(rows, 560)))[0], jump, held, every])
	rows = rank(rows)
	var fine := []
	var seen := {}
	for best: Array in rows.slice(0, 4):
		for jump in range(best[1] - 1, best[1] + 2):
			for held in range(maxi(best[2] - 2, 1), best[2] + 3, 2):
				for every in range(best[3] - 1, best[3] + 2):
					var key := "%d %d %d" % [jump, held, every]
					if jump < 1 or seen.has(key):
						continue
					seen[key] = true
					fine.append([(await time_to(_hops(jump, held, every), there, cap(fine, 560)))[0], jump, held, every])
	out.dash_jump = rank(fine).slice(0, 12)
	# How much being off by a few steps costs, around the best.
	var b: Array = fine[0]
	out.jump_curve = []
	for jump in range(1, 16):
		out.jump_curve.append([jump, (await time_to(_hops(jump, b[2], b[3]), there))[0]])
	out.every_curve = []
	for every in range(12, 60):
		out.every_curve.append([every, (await time_to(_hops(b[1], b[2], every), there))[0]])
	# One dash and jump with sprint held all along, and the simple way: full jumps while sprinting.
	rows = []
	for every in range(26, 60, 2):
		var keys := tape(900, T.R | T.DASH)
		for at in range(10, 900, every):
			hold(keys, at, 20, T.JUMP)
		rows.append([(await time_to(keys, there))[0], every])
	out.sprint_jump = rank(rows).slice(0, 5)


func _hops(jump: int, held: int, every: int) -> PackedInt32Array:
	var keys := tape(900, T.R)
	for at in range(0, 900, every):
		hold(keys, at, mini(jump + 2, every - 1), T.DASH)
		hold(keys, at + jump, mini(held, every - 2), T.JUMP)
	return keys


## Up a shaft 700 high, and up one wall.
func climb_narrow() -> void:
	await _climb([48, 64, 80])


func climb_middle() -> void:
	await _climb([96, 128])


func climb_wide() -> void:
	await _climb([160, 200])


func _climb(widths: Array) -> void:
	for wide: int in widths:
		# He is 20 or so wide, and stands against the left wall.
		room({"spawn": [60, 0], "solids": [[-16, -3000, 60, 3400], [44, 0, 600, 96], [44 + wide, -3000, 200, 2960]]})
		var there := func() -> bool: return player.global_position.y <= -700.0
		var rows := []
		for every in range(6, 34, 2):
			for held: int in [2, 9, 30]:
				for steer: int in [0, 2]:
					rows.append([(await time_to(_zigzag(every, held, steer, false), there, cap(rows, 420)))[0], every, held, steer, 0])
					if wide >= 96 and every >= 10:
						rows.append([(await time_to(_zigzag(every, held, steer, true), there, cap(rows, 420)))[0], every, held, steer, 1])
		out["shaft_%d" % wide] = rank(rows).slice(0, 5)
		var b: Array = rows[0]
		var curve := []
		for every in range(5, 40):
			curve.append([every, (await time_to(_zigzag(every, b[2], b[3], b[4] == 1), there, 700))[0]])
		out["shaft_%d_curve" % wide] = curve


func climb_one() -> void:
	room({"spawn": [60, 0], "solids": [[-16, -3000, 60, 3400], [44, 0, 2000, 96]]})
	var up := func() -> bool: return player.global_position.y <= -700.0
	var one := []
	for every in range(8, 40, 2):
		for held: int in [2, 7, 15, 30]:
			for away: int in [0, 4, 9]:
				one.append([(await time_to(_one_wall(every, held, away), up, cap(one, 600)))[0], every, held, away])
	out.one_wall = rank(one).slice(0, 8)


## Jumps from wall to wall. steer: 0 pushes toward the next wall, 1 pushes nothing, 2 always holds right.
func _zigzag(every: int, held: int, steer: int, dashes: bool) -> PackedInt32Array:
	var keys := tape(720, 0)
	hold(keys, 0, 2, T.L)
	hold(keys, 1, held, T.JUMP)
	var way := T.R
	var at := 1 + every
	# The first jump is off the floor, so the first wall jump leaves the left wall.
	while at < 720:
		hold(keys, at, held if held < every - 1 else every - 1, T.JUMP)
		if steer == 0:
			hold(keys, at, every, way)
		elif steer == 2:
			hold(keys, at, every, T.R)
		if dashes:
			hold(keys, at + 3, 3, T.DASH)
		way = T.L if way == T.R else T.R
		at += every
	if steer == 0:
		hold(keys, 1, every, T.L)
	return keys


func _one_wall(every: int, held: int, away: int) -> PackedInt32Array:
	var keys := tape(720, 0)
	hold(keys, 0, every, T.L)
	var at := 1
	while at < 720:
		hold(keys, at, mini(held, every - 1), T.JUMP)
		hold(keys, at + away, every - away, T.L)
		at += every
	return keys


## Down an ice slide and 1600 pixels past its lip. When to jump, and what coming in fast is worth.
func slide() -> void:
	room({"spawn": [100, 0], "bounds": [0, -2000, 9000, 2200], "solids": [[-16, -2000, 16, 2000], [0, 0, 700, 96], [0, 1000, 9000, 96]],
			"slides": [{"at": [700, 0], "way": "right", "drop": 400, "base": 1000}]})
	var lip: float = rooms.room.slides.slopes[0].points[-1].x
	out.lip = lip
	var there := func() -> bool: return player.global_position.x >= lip + 1600.0
	for entry: String in ["run", "sprint", "dash", "dash_jump"]:
		var base := func() -> PackedInt32Array:
			var keys := tape(700, T.R)
			if entry == "sprint":
				hold(keys, 0, 700, T.DASH)
			elif entry == "dash":
				hold(keys, 0, 12, T.DASH)
				hold(keys, 74, 12, T.DASH)
			elif entry == "dash_jump":
				hold(keys, 0, 6, T.DASH)
				hold(keys, 4, 4, T.JUMP)
				hold(keys, 32, 6, T.DASH)
				hold(keys, 36, 4, T.JUMP)
			return keys
		var at_lip: Array = await time_to(base.call(), func() -> bool: return player.global_position.x >= lip - 1.0, 700, KelvinState.ICE)
		var plain: Array = await time_to(base.call(), there, 700, KelvinState.ICE)
		var curve := []
		for early in range(-24, 14):
			var keys: PackedInt32Array = base.call()
			for i in range(at_lip[0] + early - 2, 700):
				keys[i] &= ~T.JUMP
			hold(keys, at_lip[0] + early, 6, T.JUMP)
			curve.append([early, (await time_to(keys, there, 700, KelvinState.ICE))[0]])
		out[entry] = {"to_lip": at_lip[0], "lip_speed": at_lip[1].length(), "no_jump": plain[0], "curve": curve}
	# Not in Ice State.
	out.flow = (await time_to(tape(900, T.R | T.DASH), there, 900))[0]


## Onto a ledge 300 up, by steam. Each state, and when to leave.
func steam_ice() -> void:
	await _steam(KelvinState.ICE)


func steam_flow() -> void:
	await _steam(KelvinState.FLOW)


func steam_fire() -> void:
	await _steam(KelvinState.FIRE)


func _steam(only: StringName) -> void:
	room({"pieces": [{"kind": "steam", "at": [400, 0], "reach": 340}], "solids": [[-16, -3000, 16, 3400], [0, 0, 480, 96], [480, -300, 4000, 396]]})
	var there := func() -> bool: return player.global_position.x >= 1000.0 and player.global_position.y <= -295.0
	for state: StringName in [only]:
		var rows := []
		for go in range(24, 54, 5):
			for jump: int in [-1, 0, 10, 22]:
				for leave in range(6, 130, 8):
					var keys := tape(420, 0)
					hold(keys, 0, go, T.R)
					hold(keys, 0, 8, T.DASH)
					if jump >= 0:
						hold(keys, go - 6 + jump, 24, T.JUMP)
					hold(keys, go + leave, 420, T.R)
					hold(keys, go + leave + 1, 8, T.DASH)
					rows.append([(await time_to(keys, there, cap(rows, 260), state))[0], go, jump, leave])
		out[state] = rank(rows).slice(0, 6)
		var none := rows.filter(func(r: Array) -> bool: return r[2] == -1)
		out["%s_no_jump" % state] = none.slice(0, 2)


## A moth over level ground: is a launch faster than running past, and how long should he aim?
func rebound() -> void:
	room({"targets": [{"type": "float", "at": [600, -70], "element": "flow", "look": "moth"}]})
	var there := func() -> bool: return player.global_position.x >= 1600.0
	out.dash_jumps = (await time_to(_hops(4, 4, 34), there))[0]
	var rows := []
	for press in range(28, 76, 4):
		for held: int in [1, 4, 16]:
			for aim: int in [T.R, T.R | T.U, T.R | T.D]:
				for dash: int in [-1, 2, 10]:
					var keys := _hops(4, 4, 34)
					for i in range(press - 2, 900):
						keys[i] = T.R
					for i in range(press, press + held + 1):
						keys[i] = aim
					hold(keys, press, held, T.REBOUND)
					if dash >= 0:
						hold(keys, press + held + dash, 200, T.DASH)
					rows.append([(await time_to(keys, there, cap(rows, 260)))[0], press, held, aim, dash])
	out.best = rank(rows).slice(0, 8)
	for held: int in [1, 4, 16]:
		out["held_%d" % held] = rows.filter(func(r: Array) -> bool: return r[2] == held)[0]
	for dash: int in [-1, 2, 10]:
		out["dash_%d" % dash] = rows.filter(func(r: Array) -> bool: return r[4] == dash)[0]


## Turning around, stepping off a ledge against jumping off it, and climbing one step.
func small() -> void:
	room({"spawn": [6000, 0]})
	var back := func() -> bool: return player.global_position.x <= 5700.0
	var rows := []
	for turn: int in [0, 1]:
		for dash in range(0, 12):
			var keys := tape(300, T.L)
			for i in 30:
				keys[i] = T.R | (T.DASH if turn == 1 else 0)
			hold(keys, 30 + dash, 8, T.DASH)
			rows.append([(await time_to(keys, back, 300))[0], "sprint" if turn == 1 else "run", dash])
	out.turn = rank(rows).slice(0, 6)
	out.turn_no_dash = (await time_to((func() -> PackedInt32Array:
		var keys := tape(300, T.L)
		for i in 30:
			keys[i] = T.R
		return keys).call(), back))[0]
	room({"spawn": [100, -400], "solids": [[-16, -3000, 16, 3400], [0, -400, 500, 500], [0, 0, 12000, 96]]})
	var far := func() -> bool: return player.global_position.x >= 1600.0
	rows = []
	for first in range(24, 74, 1):
		for held: int in [0, 1, 4, 10, 24]:
			var keys := tape(400, T.R)
			hold(keys, 0, 8, T.DASH)
			hold(keys, first, 60, T.DASH)
			if held > 0:
				hold(keys, first + 4, held, T.JUMP)
			for more in range(first + 70, 400, 34):
				hold(keys, more, 6, T.DASH)
				hold(keys, more + 4, 4, T.JUMP)
			rows.append([(await time_to(keys, far, 400))[0], first, held])
	out.ledge = rank(rows).slice(0, 5)
	for held: int in [0, 1, 4, 10, 24]:
		out["ledge_held_%d" % held] = rows.filter(func(r: Array) -> bool: return r[2] == held)[0]


## Jump, dash right after it, land, again: how SpankyMcCracken moves. On ground and over water in Ice State, against
## plain running, sprinting and dashing first. Also keeps how much of his ice each way used up, from 0 to 1.
func skate_ground() -> void:
	room({})
	await _skate(func() -> bool: return player.global_position.x >= 1950.0 and player.is_on_floor(), &"")


func skate_water() -> void:
	room({"solids": [[-16, -3000, 16, 3400], [0, 0, 400, 96], [400, 80, 1500, 16], [1900, 0, 4000, 96]], "water": [[400, 0, 1500, 80]]})
	await _skate(func() -> bool: return player.global_position.x >= 1950.0 and player.is_on_floor(), KelvinState.ICE)


func _skate(there: Callable, element: StringName) -> void:
	var play_it := func(keys: PackedInt32Array, most := 500) -> Array:
		var r: Array = await time_to(keys, there, most, element)
		return [r[0], snappedf(absf(player.temperature.lean()), 0.01), String(player.temperature.state())]
	out.run = await play_it.call(tape(500, T.R))
	out.sprint = await play_it.call(tape(500, T.R | T.DASH))
	var rows := []
	for gap in range(1, 12, 2):
		for tap: int in [2, 6, 11]:
			for held: int in [1, 4, 12]:
				for every in range(18, 48, 3):
					rows.append(await play_it.call(_skates(gap, tap, held, every), cap(rows, 500)) + [gap, tap, held, every])
	rank(rows)
	var fine := []
	for b: Array in rows.slice(0, 3):
		for gap in range(maxi(b[3] - 1, 1), b[3] + 2):
			for every in range(b[6] - 2, b[6] + 3):
				for held: int in [1, b[5]]:
					fine.append(await play_it.call(_skates(gap, b[4], held, every), cap(fine, 500)) + [gap, b[4], held, every])
	out.jump_dash = rank(fine).slice(0, 8)
	var best: Array = fine[0]
	out.gap_curve = []
	for gap in range(1, 20):
		out.gap_curve.append([gap, (await play_it.call(_skates(gap, best[4], best[5], best[6])))[0]])
	out.every_curve = []
	for every in range(maxi(best[6] - 10, 12), best[6] + 14):
		out.every_curve.append([every, (await play_it.call(_skates(best[3], best[4], best[5], every)))[0]])
	rows = []
	for jump in range(1, 12, 2):
		for held: int in [1, 4, 12]:
			for every in range(18, 48, 3):
				rows.append(await play_it.call(_hops(jump, held, every), cap(rows, 500)) + [jump, held, every])
	out.dash_jump = rank(rows).slice(0, 4)


func _skates(gap: int, tap: int, held: int, every: int) -> PackedInt32Array:
	var keys := tape(500, T.R)
	for at in range(6, 500, every):
		hold(keys, at, held, T.JUMP)
		hold(keys, at + gap, mini(tap, every - 1), T.DASH)
	return keys


## A dash jump into a portal: it keeps his rise for a moment, so he comes out climbing. How high, and where he comes down.
func portal() -> void:
	room({"solids": [[-16, -3000, 16, 3400], [0, 0, 720, 96], [700, -200, 24, 200], [1976, -200, 24, 296], [2000, 0, 6000, 96]],
		"pieces": [{"kind": "portal", "a": [693, -31], "a_way": "left", "b": [2031, -31], "b_way": "right"}]})
	var states: Array = [StringName(OS.get_environment("STATE"))] if OS.has_environment("STATE") else [KelvinState.FLOW, KelvinState.ICE, KelvinState.FIRE]
	for element: StringName in states:
		var rows := []
		for how: String in ["tap", "hold", "none"]:
			for dash in range(90, 170, 4) if how != "none" else [0]:
				for jump in range(2, 38, 4) if how != "none" else range(140, 200, 4):
					var keys := tape(420, T.R)
					hold(keys, dash, {"tap": 4, "hold": 400, "none": 0}[how], T.DASH)
					hold(keys, dash + jump, 40, T.JUMP)
					var seen := {"top": 0.0, "x": 0.0, "in": Vector2.ZERO, "is_through": false, "last": Vector2.ZERO}
					var end := await time_to(keys, func() -> bool:
						var at := player.global_position
						if not seen.is_through:
							if at.x > 1900.0:
								seen.is_through = true
								seen.in = player.velocity
						elif at.y < seen.top:
							seen.top = at.y
							seen.x = at.x
						return seen.is_through and (player.is_on_floor() or at.y > seen.top + 8.0), 420, element)
					if end[0] < 9999:
						rows.append([-roundi(seen.top), roundi(seen.x - 2031), roundi(end[2].x - 2031), roundi(seen.in.x), roundi(seen.in.y), how, dash, jump])
		rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		out[element] = rows.slice(0, 40)
		print(element, " height, across at the top, where it stopped, speed out, up out, dash, dash at, jump after")
		for how: String in ["tap", "hold", "none"]:
			var of := rows.filter(func(r: Array) -> bool: return r[5] == how)
			print("  ", of.slice(0, 4), " of ", of.size(), ", over 200: ", of.filter(func(r: Array) -> bool: return r[0] > 200).size())
