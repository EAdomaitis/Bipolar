extends SceneTree
## Temperature rules, Ice and Fire dashes, water, ice walls, moths, and a full run of the room.
##   Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_temperature.gd

class Plan extends PlayerControls:
	## `plan` receives the step number and returns held actions as letters:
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

const FLOOR := [-2000, 0, 4000, 50]

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_rules()
	await _test_moves()
	await _test_world()
	await _test_death()
	await _test_whole_room()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func check(ok: bool, what: String) -> void:
	_checks += 1
	_failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func at(step: int) -> Temperature:
	var t := Temperature.new()
	t.set_step(step)
	return t


func _test_rules() -> void:
	var t := at(3)
	t.begin(); t.hold(9.0, 2.0); t.finish()
	check(t.step == 3, "Flow State dashes are free")
	t = at(2)
	t.begin(); t.hold(0.3, 2.0); t.finish(); t.finish()
	check(t.step == 3, "a short Ice dash costs exactly one step")
	t = at(4)
	t.begin(); t.hold(0.3, 2.0); t.finish()
	check(t.step == 3, "a short Fire dash costs exactly one step")
	t = at(2)
	t.begin(); t.hold(2.0, 2.0)
	check(t.step == 3 and t.element == KelvinState.ICE, "a held Ice dash pays at 2 seconds and stays ice")
	t.finish()
	check(t.step == 3, "letting go after paying costs nothing more")
	t = at(2)
	var deaths := [0]
	t.died.connect(func(_s: int) -> void: deaths[0] += 1)
	t.begin()
	for i in 10:
		t.hold(1.0, 2.0)
	check(t.step == 5 and deaths[0] == 1, "holding it far too long overheats, once")
	t.absorb(KelvinState.ICE)
	check(t.step == 5, "nothing changes after death")
	t = at(2)
	t.absorb(KelvinState.ICE)
	check(t.step == 1 and t.is_dead(), "too much ice freezes him solid")
	t = at(2)
	t.begin(); t.hold(0.5, 2.0); t.absorb(KelvinState.ICE)
	check(t.step == 2 and not t.is_dead(), "an ice moth mid-skate keeps him in Ice State")
	t = at(3)
	t.absorb(KelvinState.FLOW)
	check(t.step == 3, "a neutral target changes nothing")


func _room(data: Dictionary, plan: Callable, start: Vector2, step := 3) -> MovementRoom:
	data.merge({"spawn": [start.x, start.y], "bounds": [-2000, -900, 4000, 300]})
	var path := "user://test_temperature_%d.json" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var room: MovementRoom = load("res://scenes/temperature_room.tscn").instantiate()
	room.level_path = path
	room.load_saved_settings = false
	root.add_child(room)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var controls := Plan.new()
	controls.plan = plan
	room.player.controls = controls
	room.player.temperature.set_step(step)
	return room


func steps(count: int) -> void:
	for i in count:
		await physics_frame


func _test_moves() -> void:
	var tap := func(s: int) -> String: return "rs" if s >= 5 and s < 8 else "r"
	for step: int in [2, 3, 4]:
		var room := _room({"solids": [FLOOR]}, tap, Vector2.ZERO, step)
		await steps(60)
		check(room.player.temperature.step == 3, "a tapped dash from step %d ends in Flow State" % step)
		room.free()
	var hold := func(s: int) -> String: return "rs" if s >= 5 else "r"
	var skater := _room({"solids": [FLOOR]}, hold, Vector2(-1500, 0), 2)
	await steps(100)
	check(absf(skater.player.velocity.x - skater.player.tuning.skate_speed) < 1.0 and skater.player.temperature.step == 2, "a held Ice dash skates at skate speed (%.0f)" % skater.player.velocity.x)
	await steps(40)
	check(skater.player.temperature.step == 3 and skater.player.is_skating(), "after 2 seconds he turns Flow but keeps skating")
	skater.free()
	var jumper := _room({"solids": [FLOOR]}, func(s: int) -> String: return "rs" + ("j" if s >= 40 and s < 60 else ""), Vector2(-1500, 0), 2)
	await steps(55)
	check(not jumper.player.is_on_floor() and jumper.player.temperature.is_acting(), "jumping does not end a skate")
	jumper.free()


func _test_world() -> void:
	var lake := {"solids": [[-2000, 0, 2000, 50], [600, 0, 900, 50]], "water": [[0, 0, 600, 100]]}
	var crossing := _room(lake.duplicate(), func(s: int) -> String: return "rs" if s < 150 else "r", Vector2(-60, 0), 2)
	var sent_back := [0]
	crossing.player.respawned.connect(func() -> void: sent_back[0] += 1)
	await steps(150)
	check(sent_back[0] == 0 and crossing.player.global_position.x > 600.0, "skating crosses the water (x %.0f)" % crossing.player.global_position.x)
	crossing.free()
	for step: int in [2, 3]:
		var sinks := _room(lake.duplicate(), func(_s: int) -> String: return "r", Vector2(-60, 0), step)
		var sank := [0]
		sinks.player.respawned.connect(func() -> void: sank[0] += 1)
		await steps(110)
		check(sank[0] >= 1, "running onto water without skating falls in (step %d)" % step)
		sinks.free()

	var wall := {"solids": [FLOOR], "ice_walls": [[100, 0]]}
	for case: Array in [[4, true, "a Fire dash burns the ice wall"], [3, false, "a Flow dash is stopped by it"], [2, false, "an Ice dash is stopped by it"]]:
		var room := _room(wall.duplicate(), func(s: int) -> String: return "rs" if s >= 3 else "r", Vector2.ZERO, case[0])
		await steps(50)
		check((room.player.global_position.x > 130.0) == case[1], case[2])
		room.free()
	var close := _room(wall.duplicate(), func(s: int) -> String: return "rs" if s >= 20 and s < 23 else "r", Vector2(60, 0), 4)
	await steps(60)
	check(close.player.global_position.x > 130.0, "a tapped Fire dash works while pressed against the wall")
	close.restart()
	check(not close.thermal.walls[0].is_gone, "starting over brings the wall back")
	close.free()

	var grab := func(s: int) -> String: return "ruk" if s >= 3 and s < 10 else ""
	for case: Array in [["ice", 2], ["fire", 4], ["flow", 3]]:
		var room := _room({"solids": [FLOOR], "targets": [{"at": [0, -100], "element": case[0], "look": "moth"}]}, grab, Vector2(0, -80))
		await steps(20)
		check(room.player.temperature.step == case[1], "the %s moth leaves him at step %d" % case)
		if case[0] == "ice":
			var field: ReboundField = room.get_node("ReboundField")
			check(field.targets[0].rest > 2.0, "the moth is used up")
			await steps(250)
			check(field.targets[0].rest <= 0.0, "and another comes back later")
		room.free()
	var bad := LevelData.from_dict({"spawn": [0, 0], "bounds": [0, 0, 9, 9], "water": ["x", [1, 2, -3, 4], [0, 0, 5, 5]], "ice_walls": [[1], [2, 3]], "targets": [{"at": [5, 5], "element": "lava"}]})
	check(bad.water.size() == 1 and bad.ice_walls.size() == 1 and bad.targets[0].element == KelvinState.FLOW, "broken water, walls and elements in a level file are skipped")


func _test_death() -> void:
	for case: Array in [["fire", 4, true], ["ice", 2, false]]:
		var room := _room({"solids": [FLOOR], "targets": [{"at": [0, -100], "element": case[0]}]},
				func(s: int) -> String: return "ruk" if s >= 3 and s < 10 else "r", Vector2(0, -80), case[1])
		var art: KelvinSprites = room.get_node("KelvinArt")
		var backs := [0]
		room.player.respawned.connect(func() -> void: backs[0] += 1)
		await steps(20)
		check(room.player.is_out and art.is_gone == case[2] and art.is_frozen != case[2], "too much %s kills him" % case[0])
		var spot := room.player.global_position
		await steps(20)
		check(room.player.global_position == spot, "he cannot move while dead")
		await steps(45)
		check(backs[0] == 1 and not room.player.is_out and room.player.temperature.step == 3 and not art.is_gone and not art.is_frozen, "then he is back in Flow State")
		room.free()


func _test_whole_room() -> void:
	var room: MovementRoom = load("res://scenes/temperature_room.tscn").instantiate()
	room.load_saved_settings = false
	root.add_child(room)
	var run: PlayerControls = load("res://tools/trailer/stunt.gd").new()
	run.room = room
	var right := Vector2(1, 0)
	var up := Vector2(1, -1)
	run.jumps = [[465.0, 22], [1395.0, 22], [2380.0, 22], [2980.0, 22], [3820.0, 22], [5130.0, 26]]
	run.dashes = [[600.0, 1242.0], [1690.0, 2040.0], [2520.0, 4310.0]]
	run.aims = [right, right, right, right, right, up, up, right, up, up, right, up, up]
	room.player.controls = run
	var backs := [0]
	room.player.respawned.connect(func() -> void:
		backs[0] += 1)
	var path: Array[String] = []
	room.player.temperature.changed.connect(func(step: int, cause: StringName) -> void:
		path.append("%d(%s %.0f)" % [step, cause, room.player.global_position.x]))
	var time := 0
	while time < 60 * 45 and room.player.global_position.x < 6500.0 and backs[0] == 0:
		await physics_frame
		time += 1
	print("      steps: ", " ".join(path))
	check(room.player.global_position.x >= 6500.0 and backs[0] == 0, "a scripted run finishes the temperature room without dying (%.1f s, x %.0f, %d launches)" % [time / 60.0, room.player.global_position.x, run.used])
	check(room.thermal.walls.all(func(w: ThermalField.Wall) -> bool: return w.is_gone), "all three ice walls burned")
	room.free()
