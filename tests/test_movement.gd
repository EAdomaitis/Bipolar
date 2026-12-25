extends SceneTree
## Movement tests. Run from the project folder:
##   Godot --headless --fixed-fps 60 --path . -s tests/test_movement.gd

class ScriptedControls extends PlayerControls:
	## Holds actions for a range of steps: hold("jump", 5, 20) presses on step 5.
	var step := -1
	var _held := {}

	func hold(action: String, from: int, to := 100000) -> ScriptedControls:
		if not _held.has(action):
			_held[action] = []
		_held[action].append(Vector2i(from, to))
		return self

	func _on(action: String, at: int) -> bool:
		return _held.get(action, []).any(func(r: Vector2i) -> bool: return at >= r.x and at < r.y)

	func poll() -> void:
		step += 1
		move = float(_on("right", step)) - float(_on("left", step))
		down = _on("down", step)
		jump_held = _on("jump", step)
		jump_pressed = jump_held and not _on("jump", step - 1)
		dash_held = _on("dash", step)
		dash_pressed = dash_held and not _on("dash", step - 1)

const FLOOR := [-2000, 0, 4000, 100]
var _failures := 0
var _checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _test_running()
	await _test_jumping()
	await _test_forgiveness()
	await _test_dash_and_sprint()
	await _test_walls()
	await _test_wall_climbing_styles()
	await _test_collisions()
	_test_data()
	_test_keys()
	_test_sprites()
	_test_music()
	await _test_room()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print(("ok    " if condition else "FAIL  ") + label)


func near(actual: float, expected: float, tolerance: float, label: String) -> void:
	check(absf(actual - expected) <= tolerance, "%s (expected %.1f, got %.1f)" % [label, expected, actual])


## Builds an isolated world, lets Kelvin settle, then hands over the scripted input.
func world(solids: Array, input: ScriptedControls, at := Vector2.ZERO, platforms: Array = [], settle := true) -> Player:
	var level := LevelView.new()
	root.add_child(level)
	level.build(LevelData.from_dict({"spawn": [at.x, at.y], "bounds": [-2000, -2000, 2000, 2000],
			"solids": solids, "platforms": platforms}))
	var player: Player = load("res://scenes/player.tscn").instantiate()
	player.controls = ScriptedControls.new()
	root.add_child(player)
	player.respawn(at)
	if settle:
		await steps(5)
	player.controls = input
	return player


func steps(count: int) -> void:
	for i in count:
		await physics_frame


func clear() -> void:
	for child in root.get_children():
		child.free()


func _test_running() -> void:
	var p := await world([FLOOR], ScriptedControls.new().hold("right", 0, 60))
	await steps(30)
	near(p.velocity.x, p.tuning.run_speed, 0.1, "running reaches run speed")
	await steps(40)
	near(p.velocity.x, 0.0, 0.1, "letting go stops")
	near(p.global_position.y, 0.0, 0.2, "running stays on the floor")
	clear()


func _test_jumping() -> void:
	for height: float in [40.0, 72.0, 140.0]:
		var p := await world([FLOOR], ScriptedControls.new().hold("jump", 0))
		p.tuning.jump_height = height
		await steps(100)
		near(p.last_jump_height, height, 1.5, "full jump height")
		clear()
	var hop := await world([FLOOR], ScriptedControls.new().hold("jump", 0, 4))
	await steps(80)
	check(hop.last_jump_height > 5.0 and hop.last_jump_height < 45.0, "early release gives a short hop (%.1f)" % hop.last_jump_height)
	clear()
	var held := await world([FLOOR], ScriptedControls.new().hold("jump", 0))
	var jumps := [0]
	held.jumped.connect(func() -> void: jumps[0] += 1)
	await steps(200)
	check(jumps[0] == 1, "holding jump jumps once")
	clear()
	var far := await world([FLOOR], ScriptedControls.new().hold("right", 0).hold("jump", 30))
	await steps(110)
	var arc := far.tuning.jump_arc(far.tuning.run_speed)
	near(far.last_jump_distance, arc[arc.size() - 1].x, 7.0, "preview matches a real running jump")
	clear()


func _test_forgiveness() -> void:
	# Kelvin's trailing edge leaves the ledge at x = 8; find that step, then jump later.
	for case: Array in [[4, true], [9, false]]:
		var input := ScriptedControls.new().hold("right", 0)
		var p := await world([[-400, 0, 400, 50]], input, Vector2(-60, 0))
		var jumped := [false]
		p.jumped.connect(func() -> void: jumped[0] = true)
		while p.is_on_floor():
			await physics_frame
		input.hold("jump", input.step + case[0])
		await steps(20)
		check(jumped[0] == case[1], "jump %d steps after a ledge %s" % [case[0], "works" if case[1] else "is too late"])
		clear()
	for case: Array in [[4, true], [12, false]]:
		var dry := await world([FLOOR], ScriptedControls.new(), Vector2(0, -60), [], false)
		var fall_steps := 0
		while not dry.is_on_floor():
			await physics_frame
			fall_steps += 1
		clear()
		var press: int = fall_steps - case[0]
		var p := await world([FLOOR], ScriptedControls.new().hold("jump", press, press + 60), Vector2(0, -60), [], false)
		var jumped := [false]
		p.jumped.connect(func() -> void: jumped[0] = true)
		await steps(fall_steps + 20)
		check(jumped[0] == case[1], "jump pressed %d steps before landing %s" % [case[0], "counts" if case[1] else "is too early"])
		clear()


func _test_dash_and_sprint() -> void:
	var p := await world([FLOOR], ScriptedControls.new().hold("dash", 0, 2))
	await steps(60)
	near(p.global_position.x, p.tuning.dash_distance(), 8.0, "tapped dash travels its distance plus a short stop")
	clear()

	var sprint := await world([FLOOR], ScriptedControls.new().hold("right", 0).hold("dash", 0, 60))
	await steps(50)
	near(sprint.velocity.x, sprint.tuning.sprint_speed, 0.1, "holding dash sprints")
	await steps(40)
	near(sprint.velocity.x, sprint.tuning.run_speed, 0.1, "releasing dash returns to a run")
	clear()

	var leap := await world([FLOOR], ScriptedControls.new().hold("right", 0).hold("dash", 0).hold("jump", 50))
	await steps(65)
	check(not leap.is_on_floor(), "sprint jump leaves the ground")
	near(leap.velocity.x, leap.tuning.sprint_speed, 0.1, "sprint jump keeps its speed")
	clear()

	var instant := await world([FLOOR], ScriptedControls.new().hold("right", 0).hold("dash", 0))
	instant.tuning.dash_cooldown = 0.0
	await steps(50)
	near(instant.velocity.x, instant.tuning.sprint_speed, 0.1, "sprint works with no cooldown")
	clear()

	var air := await world([], ScriptedControls.new().hold("dash", 5, 7).hold("dash", 40, 42).hold("dash", 80, 82), Vector2(0, -1500), [], false)
	var dashes := [0]
	air.dashed.connect(func(_d: int) -> void: dashes[0] += 1)
	await steps(110)
	check(dashes[0] == 1, "only one dash per airtime")
	clear()

	var again := await world([FLOOR], ScriptedControls.new().hold("jump", 0, 60).hold("dash", 10, 12).hold("jump", 80, 140).hold("dash", 90, 92))
	dashes[0] = 0
	again.dashed.connect(func(_d: int) -> void: dashes[0] += 1)
	await steps(120)
	check(dashes[0] == 2, "landing restores the air dash")
	clear()


func _test_walls() -> void:
	var wall := [20, -2000, 20, 2000]
	var p := await world([wall], ScriptedControls.new().hold("right", 0), Vector2(11, -800), [], false)
	await steps(60)
	check(p.is_wall_sliding, "pushing into a wall slides")
	near(p.velocity.y, p.tuning.wall_slide_speed, 0.1, "wall slide speed")
	clear()

	var kick := await world([wall], ScriptedControls.new().hold("right", 0).hold("jump", 40), Vector2(11, -800), [], false)
	await steps(39)
	var start_y := kick.global_position.y
	var top := start_y
	for i in 30:
		await physics_frame
		top = minf(top, kick.global_position.y)
		if i == 6:
			check(kick.velocity.x < -100.0, "wall jump pushes away even while steering back")
	near(start_y - top, kick.tuning.wall_jump_height, 5.0, "wall jump height")
	clear()

	# Climb the same 56 px shaft as the room by jumping from side to side.
	var climb := ScriptedControls.new()
	for i in 6:
		climb.hold("right" if i % 2 == 0 else "left", i * 18, i * 18 + 18)
		climb.hold("jump", i * 18 + 16, i * 18 + 30)
	var shaft := await world([[-20, -2000, 20, 2000], [56, -2000, 20, 2000]], climb, Vector2(28, -800), [], false)
	await steps(110)
	check(shaft.global_position.y < -900.0, "wall jumps climb the shaft (rose %.0f px)" % (-800.0 - shaft.global_position.y))
	clear()


## The room's 56 px shaft should be climbable however the player holds the arrow keys.
func _test_wall_climbing_styles() -> void:
	for style: String in ["no direction", "right held", "left held", "keys switched late", "keys switched early"]:
		var input := ScriptedControls.new()
		for i in 7:
			# Start on the left wall; jumps land every 14 steps.
			input.hold("jump", 2 + i * 14, 2 + i * 14 + 11)
			var outward := "right" if i % 2 == 0 else "left"
			if style == "keys switched late":
				input.hold(outward, 2 + i * 14 + 6, 2 + i * 14 + 20)
			elif style == "keys switched early":
				input.hold(outward, 2 + i * 14 - 5, 2 + i * 14 + 9)
		if style == "right held":
			input.hold("right", 0)
		elif style == "left held":
			input.hold("left", 0)
		var p := await world([[-20, -2000, 20, 2000], [56, -2000, 20, 2000]], input, Vector2(8.2, -800), [], false)
		var sides: Array[int] = []
		p.wall_jumped.connect(func(side: int) -> void: sides.append(side))
		await steps(102)
		var alternates := true
		for i in range(1, sides.size()):
			alternates = alternates and sides[i] == -sides[i - 1]
		check(alternates and sides.size() >= 6 and p.global_position.y < -950.0,
				"shaft climb with %s (%d jumps, rose %.0f px)" % [style, sides.size(), -800.0 - p.global_position.y])
		clear()

	var solo := ScriptedControls.new().hold("right", 0)
	for i in 5:
		solo.hold("jump", 10 + i * 34, 10 + i * 34 + 24)
	var one := await world([[20, -2000, 20, 2000]], solo, Vector2(11, -800), [], false)
	var count := [0]
	one.wall_jumped.connect(func(_side: int) -> void: count[0] += 1)
	await steps(170)
	check(count[0] == 5 and one.global_position.y < -850.0, "one straight wall is still climbable (rose %.0f px)" % (-800.0 - one.global_position.y))
	clear()

	var wide := await world([[-20, -2000, 20, 2000], [96, -2000, 20, 2000]],
			ScriptedControls.new().hold("left", 0).hold("jump", 10, 30), Vector2(8.2, -800), [], false)
	await steps(35)
	check(wide.wall_side == 1, "a wall jump reaches an 80 px gap with the old key held")
	clear()
	var back := await world([[-20, -2000, 20, 2000], [96, -2000, 20, 2000]],
			ScriptedControls.new().hold("left", 0, 12).hold("left", 20).hold("jump", 10, 30), Vector2(8.2, -800), [], false)
	await steps(45)
	check(back.wall_side == -1, "pressing back again returns to the first wall")
	clear()

	var leave := await world([[20, -2000, 20, 2000]], ScriptedControls.new().hold("right", 0, 30).hold("left", 30), Vector2(11, -800), [], false)
	await steps(55)
	check(leave.global_position.x < 0.0, "steering away still leaves the wall")
	clear()


func _test_collisions() -> void:
	for speed: float in [900.0, 6000.0]:
		var p := await world([FLOOR, [60, -100, 4, 100]], ScriptedControls.new().hold("right", 0).hold("dash", 0))
		p.tuning.dash_speed = speed
		await steps(40)
		check(p.global_position.x < 53.0, "a %d px/s dash cannot pass a 4 px wall" % speed)
		clear()
	var up := await world([FLOOR], ScriptedControls.new().hold("jump", 0), Vector2.ZERO, [[-40, -50, 80]])
	await steps(90)
	near(up.global_position.y, -50.0, 0.3, "jumps up through a platform and lands on it")
	clear()
	var drop := await world([FLOOR], ScriptedControls.new().hold("down", 0, 30).hold("jump", 5, 8), Vector2(0, -50), [[-40, -50, 80]])
	await steps(70)
	near(drop.global_position.y, 0.0, 0.3, "down and jump drops through a platform")
	clear()
	var solid := await world([FLOOR], ScriptedControls.new().hold("down", 0, 30).hold("jump", 5, 40))
	await steps(20)
	check(solid.global_position.y < -10.0, "down and jump on solid ground still jumps")
	clear()
	var corner := await world([FLOOR, [4, -80, 60, 20]], ScriptedControls.new().hold("jump", 0))
	await steps(20)
	check(corner.global_position.y < -40.0, "a clipped corner nudges Kelvin past it")
	clear()


func _test_data() -> void:
	var tuning := MovementTuning.new()
	var defaults_fit := true
	for spec in MovementTuning.SPECS:
		var value: Variant = tuning.get(spec.key)
		if not value is float or value < spec.min or value > spec.max:
			defaults_fit = false
	check(defaults_fit, "every slider has a valid default")
	tuning.apply_dict({"run_speed": 99999, "jump_height": "high", "script": "bad", "dash_time": NAN})
	check(tuning.run_speed == 400.0 and tuning.jump_height == 72.0 and tuning.dash_time == 0.18, "bad saved settings are clamped or ignored")
	for preset_name: String in TuningStore.PRESETS:
		var known := true
		for key: String in TuningStore.PRESETS[preset_name]:
			known = known and MovementTuning.SPECS.any(func(s: Dictionary) -> bool: return s.key == key)
		check(known, "preset %s uses real settings" % preset_name)
	var path := "user://test_lab.json"
	var store := TuningStore.new()
	store.slots[1] = TuningStore.preset("Floaty")
	store.active = 1
	store.save(path)
	var loaded := TuningStore.new()
	loaded.load_saved(path)
	check(loaded.active == 1 and loaded.slots[1].jump_height == 92.0, "both setups survive saving")
	DirAccess.remove_absolute(path)
	var messy := LevelData.from_dict({"spawn": [0, 0], "bounds": [0, 0, 100, 100], "solids": [[0, 0, 10, 10], "x", [1, 2], [0, 0, -5, 5]]})
	check(messy.solids.size() == 1, "broken level pieces are skipped")


func _test_keys() -> void:
	var expected := {"move_left": [KEY_LEFT], "move_right": [KEY_RIGHT], "move_down": [KEY_DOWN], "aim_up": [KEY_UP],
			"jump": [KEY_Z], "dash": [KEY_C], "attack": [KEY_X], "rebound": [KEY_S]}
	for action: String in expected:
		for code: Key in expected[action]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			event.pressed = true
			check(event.is_action_pressed(action), "%s key triggers %s" % [OS.get_keycode_string(code), action])
	var up := InputEventKey.new()
	up.physical_keycode = KEY_UP
	up.pressed = true
	check(not up.is_action_pressed("jump"), "Up only aims")
	var buttons := {"jump": JOY_BUTTON_A, "attack": JOY_BUTTON_X, "rebound": JOY_BUTTON_B, "pause": JOY_BUTTON_START, "move_left": JOY_BUTTON_DPAD_LEFT}
	for action: String in buttons:
		var button := InputEventJoypadButton.new()
		button.button_index = buttons[action]
		button.pressed = true
		check(button.is_action_pressed(action), "controller button %d triggers %s" % [buttons[action], action])
	for push: Array in [["dash", JOY_AXIS_TRIGGER_RIGHT, 1.0], ["move_left", JOY_AXIS_LEFT_X, -1.0], ["aim_up", JOY_AXIS_LEFT_Y, -1.0]]:
		var motion := InputEventJoypadMotion.new()
		motion.axis = push[1]
		motion.axis_value = push[2]
		check(motion.is_action_pressed(push[0]), "a controller's stick or trigger does %s" % push[0])


func _test_sprites() -> void:
	var seen := {}
	for i in 240:
		var picked := KelvinSprites.frame_for(&"run", i * TAU / 240.0, 0.0)
		seen[picked[1]] = true
	check(seen.size() == KelvinSprites.RUN_STEPS, "a full stride shows every run frame")
	var fits := true
	for pose: StringName in GhostRun.POSES + [&"land", &"stand", &"brake", &"dash_start", &"kick", &"leap"]:
		for shot: float in [9.0, 0.02, 0.2]:
			for fall: float in [-400.0, -100.0, 0.0, 100.0, 500.0]:
				var picked := KelvinSprites.frame_for(pose, 123.4, 56.7, fall, shot)
				fits = fits and (picked[1] + 1) * KelvinSprites.CELL.x <= picked[0].get_width() and picked[0].get_height() == int(KelvinSprites.CELL.y)
	check(fits, "every pose uses a frame that exists")


func _test_music() -> void:
	var reactor := MusicReactor.new()
	var beats := [0]
	reactor.beat.connect(func(_s: float) -> void: beats[0] += 1)
	var peak := 0.0
	for i in 240:
		reactor.feed({"kick": 0.08 if i % 30 < 4 else 0.004, "middle": 0.02, "high": 0.01}, 1.0 / 60.0)
		peak = maxf(peak, reactor.bass)
	check(beats[0] == 8, "eight kicks give eight beats (got %d)" % beats[0])
	check(peak > 0.7 and peak <= 1.0, "bass pulses stay between 0 and 1 (peak %.2f)" % peak)
	for i in 120:
		reactor.feed({}, 1.0 / 60.0)
	check(reactor.bass < 0.02 and beats[0] == 8, "silence fades out with no beats")
	check(not reactor.play_file("/no/such/song.mp3"), "a missing song is refused")
	reactor.free()
	var demo := DemoBeat.create()
	near(demo.get_length(), 4.0, 0.01, "demo beat length in seconds")


func _test_room() -> void:
	var room: MovementRoom = load("res://scenes/movement_room.tscn").instantiate()
	room.load_saved_settings = false
	root.add_child(room)
	room.player.controls = ScriptedControls.new().hold("right", 0)
	await steps(30)
	check(room.player.is_on_floor(), "Kelvin starts on the ground in the room")
	room.lab._rows.run_speed.slider.value = 300.0
	await steps(30)
	near(room.player.velocity.x, 300.0, 0.1, "moving a slider changes the game immediately")
	room.player.controls = ScriptedControls.new()
	room.player.global_position = Vector2(690, 300)
	await steps(60)
	check(room.player.global_position.distance_to(room.level.spawn) < 5.0, "falling in the gap restarts")
	room.lab.load_preset("Heavy")
	check(room.player.tuning.run_speed == 150.0, "presets apply")
	room.lab._show_slot(1)
	check(room.player.tuning.run_speed == 180.0, "setup B is separate from setup A")
	room.player.global_position = Vector2(1000, 100)
	room.restart()
	check(room.player.global_position == room.level.spawn, "restart returns to the start")
	clear()
