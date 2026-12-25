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
	await _test_vents()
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
	t.begin(); t.finish()
	check(t.step == 2 and is_zero_approx(t.lean()), "a tapped Ice dash is free")
	t = at(4)
	t.begin(); t.finish()
	check(t.step == 4 and is_zero_approx(t.lean()), "a tapped Fire dash is free")
	for step: int in [2, 4]:
		t = at(step)
		for i in 3:
			t.begin(); t.hold(0.6, 2.0); t.finish()
		check(t.step == step and absf(absf(t.lean()) - 0.9) < 0.01 and not t.is_acting(), "from step %d, short sprints add up, and what is spent stays spent" % step)
		check(signf(t.lean()) == signf(3 - step), "and his marker waits on the way to Flow")
		t.begin(); t.hold(0.3, 2.0)
		check(t.step == 3 and is_zero_approx(t.lean()), "and the last of it ends in Flow State")
	t = at(2)
	t.begin(); t.hold(1.5, 2.0); t.finish(); t.absorb(KelvinState.FIRE); t.absorb(KelvinState.ICE)
	check(t.step == 3, "a mostly spent state counts as Flow for the next moth, even after letting go")
	t = at(2)
	t.begin(); t.hold(0.8, 2.0); t.finish(); t.set_step(2)
	check(is_zero_approx(t.lean()), "a new state starts full")
	for step: int in [2, 4]:
		t = at(step)
		t.begin(); t.hold(1.9, 2.0)
		check(t.step == step and t.is_acting(), "from step %d the power lasts almost 2 seconds" % step)
		for i in 20:
			t.hold(1.0, 2.0)
		check(t.step == 3 and not t.is_acting(), "then he is in Flow State, the power is over and nothing more is charged")
		t.finish()
		check(t.step == 3, "letting go afterward costs nothing")
	var deaths := [0]
	t = at(2)
	t.died.connect(func(_s: int) -> void: deaths[0] += 1)
	t.absorb(KelvinState.ICE); t.absorb(KelvinState.FIRE)
	check(t.step == 1 and deaths[0] == 1, "too much ice freezes him, once, and nothing changes after")
	# [ice held for, energy, step he ends at]
	for case: Array in [[0.5, &"ice", 1], [1.2, &"ice", 2], [0.5, &"fire", 3], [1.2, &"fire", 4]]:
		t = at(2)
		t.begin(); t.hold(case[0], 2.0); t.absorb(case[1])
		check(t.step == case[2] and not t.is_acting(), "%.1f s into a skate, %s energy leaves him at step %d" % case)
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
		check(room.player.temperature.step == step, "a tapped dash from step %d keeps his state" % step)
		room.free()
	var hold := func(s: int) -> String: return "rs" if s >= 5 else "r"
	var skater := _room({"solids": [FLOOR]}, hold, Vector2(-1500, 0), 2)
	await steps(100)
	var pace := skater.player.tuning.sprint_speed * skater.player.tuning.element_pace
	check(absf(skater.player.velocity.x - pace) < 1.0 and skater.player.temperature.step == 2, "a held Ice dash skates at skate speed (%.0f)" % skater.player.velocity.x)
	await steps(55)
	check(skater.player.temperature.step == 3 and not skater.player.is_skating(), "after 2 seconds he is in Flow State and no longer skating")
	check(absf(skater.player.velocity.x - skater.player.tuning.sprint_speed) < 1.0, "and still holding, he speeds up to a sprint (%.0f)" % skater.player.velocity.x)
	await steps(260)
	check(skater.player.temperature.step == 3 and not skater.player.is_out, "holding on never overheats him")
	skater.free()
	var jumper := _room({"solids": [FLOOR]}, func(s: int) -> String: return "rs" + ("j" if s >= 40 and s < 60 else ""), Vector2(-1500, 0), 2)
	await steps(55)
	check(not jumper.player.is_on_floor() and jumper.player.temperature.is_acting(), "jumping does not end a skate")
	jumper.free()


func _test_world() -> void:
	var lake := {"solids": [[-2000, 0, 2000, 50], [480, 0, 900, 50]], "water": [[0, 0, 480, 100]]}
	var crossing := _room(lake.duplicate(), func(s: int) -> String: return "rs" if s < 150 else "r", Vector2(-60, 0), 2)
	var sent_back := [0]
	crossing.player.respawned.connect(func() -> void: sent_back[0] += 1)
	await steps(150)
	check(sent_back[0] == 0 and crossing.player.global_position.x > 480.0, "skating crosses the water (x %.0f)" % crossing.player.global_position.x)
	crossing.free()
	for step: int in [2, 3]:
		var sinks := _room(lake.duplicate(), func(_s: int) -> String: return "r", Vector2(-60, 0), step)
		var sank := [0]
		sinks.player.respawned.connect(func() -> void: sank[0] += 1)
		await steps(110)
		check(sank[0] >= 1, "running onto water without skating falls in (step %d)" % step)
		sinks.free()

	# Shift goes down before the moth and never comes up.
	for case: Array in [["ice", true], ["fire", false], ["flow", false]]:
		var pond := {"solids": [[-2000, 0, 2000, 50], [420, 0, 900, 50]], "water": [[0, 0, 420, 100]], "targets": [{"at": [0, -80], "element": case[0]}]}
		var held := _room(pond, func(s: int) -> String: return "rs" + ("k" if s >= 2 and s < 9 else ""), Vector2(-30, -60))
		var wet := [0]
		held.player.respawned.connect(func() -> void: wet[0] += 1)
		await steps(110)
		check((wet[0] == 0 and held.player.global_position.x > 420.0) == case[1], "holding Shift through %s: %s" % [case[0], "skates straight across" if case[1] else "falls in the water"])
		held.free()
	var long_lake := _room({"solids": [[-2000, 0, 2000, 50]], "water": [[0, 0, 1900, 100]]}, func(_s: int) -> String: return "rs", Vector2(-60, 0), 2)
	var sunk_at := [0.0]
	long_lake.thermal.fell_in.connect(func() -> void: sunk_at[0] = long_lake.player.global_position.x)
	await steps(150)
	check(sunk_at[0] > 400.0, "the water stops holding him once he reaches Flow State (x %.0f)" % sunk_at[0])
	long_lake.free()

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


func _test_vents() -> void:
	var none := func(_s: int) -> String: return ""
	var up := {"at": [0, 0], "way": "up", "reach": 90, "every": 2.0, "lasts": 0.8}
	var room := _room({"solids": [FLOOR], "vents": [up]}, none, Vector2.ZERO)
	var blasts := [0]
	room.vents.blew.connect(func(_at: Vector2) -> void: blasts[0] += 1)
	await steps(60)
	check(room.player.temperature.step == 3, "a resting vent does nothing")
	await steps(25)
	check(room.player.temperature.step == 2 and blasts[0] == 1, "its blast cools him one step")
	await steps(200)
	check(blasts[0] >= 2, "and it blows again on the beat")
	room.vents.start_over()
	check(absf(room.vents.wait_of(room.vents.vents[0]) - 1.2) < 0.01, "going back starts the beat over")
	room.free()
	room = _room({"solids": [FLOOR], "platforms": [[-50, -100, 100]], "vents": [up]}, none, Vector2(0, -100))
	await steps(90)
	check(room.player.temperature.step == 3, "it does not reach further than its blast")
	room.free()
	room = _room({"solids": [FLOOR], "vents": [up, {"at": [1, 2], "way": "sideways"}, {"at": "x", "way": "up"}, 7]}, none, Vector2(-500, 0))
	check(room.level.vents.size() == 1, "broken vents in a level file are left out")
	room.free()
	# Heat: the look follows the room he is in.
	room = _room({"solids": [FLOOR], "climates": [{"kind": "hot", "area": [-2000, -900, 4000, 1200]}]}, none, Vector2(-500, 0))
	await steps(90)
	check(room.climate.heat == 1.0 and room.climate.cold == 0.0, "a hot room looks hot")
	room.free()


func _test_death() -> void:
	for case: Array in [["fire", 4, true], ["ice", 2, false]]:
		var room := _room({"solids": [FLOOR], "targets": [{"at": [0, -100], "element": case[0]}]},
				func(s: int) -> String: return "ruk" if s >= 3 and s < 10 else "r", Vector2(0, -80), case[1])
		var art: KelvinSprites = room.get_node("KelvinArt")
		var backs := [0]
		room.player.respawned.connect(func() -> void: backs[0] += 1)
		var broken := [0]
		art.ice_death.broke.connect(func(_at: Vector2) -> void: broken[0] += 1)
		await steps(20)
		check(art.ice_death.is_on != case[2], "%s" % ("fire leaves no ice behind" if case[2] else "ice closes around him"))
		check(room.player.is_out and art.is_gone == case[2] and art.is_frozen != case[2], "too much %s kills him" % case[0])
		var spot := room.player.global_position
		await steps(20)
		check(room.player.global_position == spot, "he cannot move while dead")
		await steps(45)
		check(case[2] or broken[0] == 1, "he shatters before he comes back" if not case[2] else "a burst has nothing to shatter")
		check(backs[0] == 1 and not room.player.is_out and room.player.temperature.step == 3 and not art.is_gone and not art.is_frozen, "then he is back in Flow State")
		room.free()


## Shift is held from the first step to the last, with the default setup and with a much faster one.
func _test_whole_room() -> void:
	for setup: String in ["Default", "Blazing"]:
		var room: MovementRoom = load("res://scenes/temperature_room.tscn").instantiate()
		room.load_saved_settings = false
		root.add_child(room)
		room.player.tuning.apply_dict(TuningStore.PRESETS[setup])
		var run: PlayerControls = load("res://tools/trailer/stunt.gd").new()
		run.room = room
		var right := Vector2(1, 0)
		var up := Vector2(1, -1)
		run.jumps = [[465.0, 22], [1395.0, 22], [2380.0, 22], [2905.0, 22], [3425.0, 22], [5130.0, 26]]
		run.dashes = [[60.0, 7000.0]]
		run.aims = [right, right, right, right, right, up, up, right, up, up, right, up, up]
		room.player.controls = run
		var backs := [0]
		room.player.respawned.connect(func() -> void: backs[0] += 1)
		var path: Array[String] = []
		room.player.temperature.changed.connect(func(step: int, cause: StringName) -> void:
			path.append("%d(%s %.0f)" % [step, cause, room.player.global_position.x]))
		var time := 0
		while time < 60 * 40 and room.player.global_position.x < 6500.0 and backs[0] == 0:
			await physics_frame
			time += 1
		print("      steps: ", " ".join(path))
		check(room.player.global_position.x >= 6500.0 and backs[0] == 0, "%s setup: the room can be finished with Shift held all the way (%.1f s, x %.0f, %d launches)" % [setup, time / 60.0, room.player.global_position.x, run.used])
		check(room.thermal.walls.all(func(w: ThermalField.Wall) -> bool: return w.is_gone), "all three ice walls burned")
		room.free()
